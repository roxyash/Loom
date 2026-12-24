#include <windows.h>
#include <d3d11.h>
#include <dwmapi.h>
#include <dxgi1_2.h>
#include <intrin.h>
#include <psapi.h>
#include <tlhelp32.h>
#include <winternl.h>

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <set>
#include <string>
#include <vector>

namespace {

constexpr long long warmUp = 30;

struct Mark {
    long long wall;
    unsigned long long mainCycles, processCycles, dwmCycles, stamp;
    long long mainTimes, processTimes, presented, shown;
};

struct Thread {
    std::string name, origin;
    unsigned long long cycles;
};

HANDLE mainThread;
DWORD mainThreadId;
HANDLE desktopCompositor;
std::vector<Mark> marks;
std::map<DWORD, Thread> before;
long long ticks, presented, lastPresent, photos, photosRefused, photoPaints;
DWORD firstMarker, lastMarker;
std::string adapter;
bool ticked;

long long setting(const char *name) {
    const char *value = std::getenv(name);
    return value ? std::atoll(value) : 0;
}

long long frequency() {
    static const long long value = [] {
        LARGE_INTEGER found;
        QueryPerformanceFrequency(&found);
        return found.QuadPart;
    }();
    return value;
}

long long counter() {
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    return now.QuadPart;
}

long long ticksOf(const FILETIME &time) { return static_cast<long long>(time.dwHighDateTime) << 32 | time.dwLowDateTime; }

std::string narrow(const wchar_t *text) {
    char made[512] = "";
    WideCharToMultiByte(CP_UTF8, 0, text, -1, made, sizeof made - 1, nullptr, nullptr);
    std::string clean;
    for (const char *at = made; *at; at++)
        if (*at != '"' && *at != '\\' && static_cast<unsigned char>(*at) >= 0x20) clean += *at;
    return clean;
}

void describe(IUnknown *device) {
    IDXGIDevice *dxgi = nullptr;
    IDXGIAdapter *found = nullptr;
    DXGI_ADAPTER_DESC description {};
    if (SUCCEEDED(device->QueryInterface(&dxgi)) && SUCCEEDED(dxgi->GetAdapter(&found)) && SUCCEEDED(found->GetDesc(&description))) {
        adapter = narrow(description.Description);
    }
    if (found) found->Release();
    if (dxgi) dxgi->Release();
}

void openCompositor() {
    HANDLE token;
    if (OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES, &token)) {
        TOKEN_PRIVILEGES wanted {};
        wanted.PrivilegeCount = 1;
        wanted.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
        if (LookupPrivilegeValueW(nullptr, L"SeDebugPrivilege", &wanted.Privileges[0].Luid)) AdjustTokenPrivileges(token, FALSE, &wanted, 0, nullptr, nullptr);
        CloseHandle(token);
    }
    DWORD session = 0;
    ProcessIdToSessionId(GetCurrentProcessId(), &session);
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    PROCESSENTRY32W entry { sizeof entry };
    for (BOOL more = Process32FirstW(snapshot, &entry); more; more = Process32NextW(snapshot, &entry)) {
        DWORD other = 0;
        if (_wcsicmp(entry.szExeFile, L"dwm.exe") == 0 && ProcessIdToSessionId(entry.th32ProcessID, &other) && other == session) {
            desktopCompositor = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, entry.th32ProcessID);
        }
    }
    CloseHandle(snapshot);
}

std::string origin(HANDLE thread) {
    using Query = LONG(WINAPI *)(HANDLE, int, void *, ULONG, ULONG *);
    static const auto query = reinterpret_cast<Query>(GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtQueryInformationThread"));
    void *start = nullptr;
    HMODULE module = nullptr;
    wchar_t path[MAX_PATH] = L"";
    if (!query || query(thread, 9, &start, sizeof start, nullptr) < 0) return "";
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, static_cast<LPCWSTR>(start), &module)) return "";
    GetModuleFileNameW(module, path, MAX_PATH);
    const wchar_t *name = wcsrchr(path, L'\\');
    return narrow(name ? name + 1 : path);
}

std::map<DWORD, Thread> threads() {
    std::map<DWORD, Thread> found;
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    THREADENTRY32 entry { sizeof entry };
    for (BOOL more = Thread32First(snapshot, &entry); more; more = Thread32Next(snapshot, &entry)) {
        if (entry.th32OwnerProcessID != GetCurrentProcessId()) continue;
        HANDLE thread = OpenThread(THREAD_QUERY_INFORMATION, FALSE, entry.th32ThreadID);
        if (!thread) continue;
        unsigned long long cycles = 0;
        QueryThreadCycleTime(thread, &cycles);
        PWSTR description = nullptr;
        std::string name;
        if (SUCCEEDED(GetThreadDescription(thread, &description))) {
            name = narrow(description);
            LocalFree(description);
        }
        found[entry.th32ThreadID] = { name, origin(thread), cycles };
        CloseHandle(thread);
    }
    CloseHandle(snapshot);
    return found;
}

PROCESS_MEMORY_COUNTERS_EX memory(HANDLE process) {
    PROCESS_MEMORY_COUNTERS_EX counters {};
    counters.cb = sizeof counters;
    GetProcessMemoryInfo(process, reinterpret_cast<PROCESS_MEMORY_COUNTERS *>(&counters), sizeof counters);
    return counters;
}

Mark take() {
    Mark mark {};
    mark.wall = counter();
    mark.stamp = __rdtsc();
    QueryThreadCycleTime(mainThread, &mark.mainCycles);
    QueryProcessCycleTime(GetCurrentProcess(), &mark.processCycles);
    if (desktopCompositor) QueryProcessCycleTime(desktopCompositor, &mark.dwmCycles);
    FILETIME created, exited, kernel, user;
    if (GetThreadTimes(mainThread, &created, &exited, &kernel, &user)) mark.mainTimes = ticksOf(kernel) + ticksOf(user);
    if (GetProcessTimes(GetCurrentProcess(), &created, &exited, &kernel, &user)) mark.processTimes = ticksOf(kernel) + ticksOf(user);
    mark.presented = presented;
    return mark;
}

BOOL CALLBACK widest(HWND window, LPARAM found) {
    DWORD process = 0;
    GetWindowThreadProcessId(window, &process);
    RECT area {};
    if (process == GetCurrentProcessId() && IsWindowVisible(window) && GetClientRect(window, &area)) {
        HWND &best = *reinterpret_cast<HWND *>(found);
        RECT known {};
        if (best) GetClientRect(best, &known);
        if (area.right * area.bottom > known.right * known.bottom) best = window;
    }
    return TRUE;
}

DWORD WINAPI fit(void *window) {
    const HWND handle = static_cast<HWND>(window);
    int width = 0, height = 0;
    const char *wanted = std::getenv("FRAME_METER_SIZE");
    RECT outer {}, inner {};
    POINT origin {};
    if (!wanted || sscanf_s(wanted, "%dx%d", &width, &height) != 2 || !GetWindowRect(handle, &outer) || !GetClientRect(handle, &inner) || !ClientToScreen(handle, &origin)) return 0;
    const int left = static_cast<int>(origin.x - outer.left), top = static_cast<int>(origin.y - outer.top);
    const int below = static_cast<int>(GetSystemMetrics(SM_CYSCREEN)) - height;
    SetWindowPos(handle, HWND_TOPMOST, -left, (below < 0 ? below : 0) - top, width + static_cast<int>(outer.right - outer.left - inner.right),
                 height + static_cast<int>(outer.bottom - outer.top - inner.bottom), SWP_NOSENDCHANGING | SWP_NOACTIVATE);
    return 0;
}

void write(long long count) {
    const char *path = std::getenv("FRAME_METER_OUT");
    FILE *file = nullptr;
    if (!path || fopen_s(&file, path, "w")) return;
    const Mark &first = marks.front(), &last = marks.back();
    const double perMillisecond = static_cast<double>(last.stamp - first.stamp) / (static_cast<double>(last.wall - first.wall) * 1000 / frequency());
    const auto cyclesToNs = [&](unsigned long long cycles) { return static_cast<long long>(cycles / perMillisecond * 1e6); };
    const auto wallToNs = [&](long long value) { return static_cast<long long>(value * 1e9 / frequency()); };

    HWND window = nullptr;
    EnumWindows(widest, reinterpret_cast<LPARAM>(&window));
    RECT area {};
    if (window) GetClientRect(window, &area);
    DWM_TIMING_INFO timing { sizeof timing };
    double refresh = 0;
    if (SUCCEEDED(DwmGetCompositionTimingInfo(nullptr, &timing)) && timing.rateRefresh.uiDenominator) {
        refresh = static_cast<double>(timing.rateRefresh.uiNumerator) / timing.rateRefresh.uiDenominator;
    }
    std::fprintf(file, "{\"pid\":%lu,\"presented\":%lld,\"adapter\":\"%s\",\"window\":[%ld,%ld,%u],\"refresh\":%.2f,\"cyclesPerMs\":%.0f,", GetCurrentProcessId(),
                 last.presented - first.presented, adapter.c_str(), area.right, area.bottom, window ? GetDpiForWindow(window) : 0, refresh, perMillisecond);
    std::fprintf(file, "\"photos\":%lld,\"photosRefused\":%lld,\"photoPaints\":%lld,", photos, photosRefused, photoPaints);
    std::fprintf(file, "\"profile\":{\"main\":%lu,\"first\":%lu,\"last\":%lu},", mainThreadId, firstMarker, lastMarker);
    std::fprintf(file, "\"foreground\":%s,", window && GetForegroundWindow() == window ? "true" : "false");

    const auto own = memory(GetCurrentProcess());
    std::fprintf(file, "\"memory\":{\"privateBytes\":%zu,\"peakPrivateBytes\":%zu,\"workingSet\":%zu,\"peakWorkingSet\":%zu},", own.PrivateUsage, own.PeakPagefileUsage, own.WorkingSetSize,
                 own.PeakWorkingSetSize);
    const auto compositor = desktopCompositor ? memory(desktopCompositor) : PROCESS_MEMORY_COUNTERS_EX {};
    std::fprintf(file, "\"compositor\":{\"seen\":%s,\"ns\":%lld,\"privateBytes\":%zu},", desktopCompositor ? "true" : "false", cyclesToNs(last.dwmCycles - first.dwmCycles),
                 compositor.PrivateUsage);
    std::fprintf(file, "\"mainTimesNs\":%lld,\"processTimesNs\":%lld,", (last.mainTimes - first.mainTimes) * 100, (last.processTimes - first.processTimes) * 100);

    std::fprintf(file, "\"threads\":[");
    bool comma = false;
    for (const auto &[id, thread] : threads()) {
        const auto old = before.find(id);
        const auto spent = thread.cycles - (old == before.end() ? 0 : old->second.cycles);
        if (!spent) continue;
        std::fprintf(file, "%s{\"id\":%lu,\"name\":\"%s\",\"origin\":\"%s\",\"ns\":%lld}", comma ? "," : "", id == mainThreadId ? GetCurrentProcessId() : id, thread.name.c_str(),
                     thread.origin.c_str(), cyclesToNs(spent));
        comma = true;
    }
    std::fprintf(file, "],\"marks\":[");
    for (size_t i = 0; i < marks.size(); i++) {
        const Mark &mark = marks[i];
        std::fprintf(file, "%s[%lld,%lld,%lld,%lld]", i ? "," : "", wallToNs(mark.wall), cyclesToNs(mark.mainCycles), cyclesToNs(mark.processCycles), mark.presented - first.presented);
    }
    std::fprintf(file, "],\"frames\":[");
    for (long long i = 0; i < count && i + 1 < static_cast<long long>(marks.size()); i++) {
        const long long end = marks[i].shown;
        std::fprintf(file, "%s%.4f", i ? "," : "", end ? (end - marks[i].wall) * 1000.0 / frequency() : -1.0);
    }
    std::fprintf(file, "]}\n");
    std::fclose(file);
}

void shown() {
    presented++;
    lastPresent = counter();
}

void stop() {
    if (const char *path = std::getenv("FRAME_METER_STOPPED")) {
        FILE *file = nullptr;
        if (!fopen_s(&file, path, "w")) std::fclose(file);
    }
    for (;;) {
        MSG message;
        MsgWaitForMultipleObjectsEx(0, nullptr, INFINITE, QS_SENDMESSAGE, 0);
        PeekMessageW(&message, nullptr, 0, 0, PM_NOREMOVE | PM_QS_SENDMESSAGE);
    }
}

DWORD marker() {
    DWORD id = 0;
    if (!setting("FRAME_METER_PROFILE")) return id;
    const HANDLE thread = CreateThread(nullptr, 0, [](void *) -> DWORD { return 0; }, nullptr, 0, &id);
    if (thread) CloseHandle(thread);
    return id;
}

void advance() {
    static const long long count = setting("FRAME_METER_COUNT"), halt = setting("FRAME_METER_STOP");
    const long long index = ticks++ - warmUp;
    static const long long began = counter();
    if ((index + warmUp) % 100 == 0) std::fprintf(stderr, "frame meter: frame %lld after %.1f s, %lld presents, %lld photos, %lld refused, %lld photo draws\n", index + warmUp, static_cast<double>(counter() - began) / frequency(), presented, photos, photosRefused, photoPaints);
    std::fflush(stderr);
    if (index + warmUp == 1) {
        HWND window = nullptr;
        EnumWindows(widest, reinterpret_cast<LPARAM>(&window));
        if (window) CloseHandle(CreateThread(nullptr, 0, fit, window, 0, nullptr));
    }
    if (halt && index + warmUp == halt) stop();
    if (!count || index < 0 || index > count) return;
    if (index == 0) {
        mainThreadId = GetCurrentThreadId();
        DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &mainThread, 0, FALSE, DUPLICATE_SAME_ACCESS);
        openCompositor();
        before = threads();
        marks.reserve(static_cast<size_t>(count) + 1);
        firstMarker = marker();
    } else {
        marks.back().shown = lastPresent > marks.back().wall ? lastPresent : 0;
    }
    marks.push_back(take());
    if (index == count) {
        lastMarker = marker();
        write(count);
        if (setting("FRAME_METER_EXIT")) ExitProcess(0);
    }
}

using PresentCall = HRESULT(STDMETHODCALLTYPE *)(IDXGISwapChain *, UINT, UINT);
using PresentPartCall = HRESULT(STDMETHODCALLTYPE *)(IDXGISwapChain1 *, UINT, UINT, const DXGI_PRESENT_PARAMETERS *);
PresentCall realPresent;
PresentPartCall realPresentPart;

void identify(IDXGISwapChain *chain) {
    if (!adapter.empty()) return;
    IUnknown *device = nullptr;
    if (SUCCEEDED(chain->GetDevice(__uuidof(IDXGIDevice), reinterpret_cast<void **>(&device)))) {
        describe(device);
        device->Release();
    }
}

HRESULT STDMETHODCALLTYPE present(IDXGISwapChain *chain, UINT interval, UINT flags) {
    const HRESULT result = realPresent(chain, interval, flags);
    identify(chain);
    shown();
    return result;
}

HRESULT STDMETHODCALLTYPE presentPart(IDXGISwapChain1 *chain, UINT interval, UINT flags, const DXGI_PRESENT_PARAMETERS *parameters) {
    const HRESULT result = realPresentPart(chain, interval, flags, parameters);
    identify(chain);
    shown();
    return result;
}

void replace(void **slot, void *with, void **old) {
    DWORD protection;
    VirtualProtect(slot, sizeof *slot, PAGE_EXECUTE_READWRITE, &protection);
    if (old) *old = *slot;
    *slot = with;
    VirtualProtect(slot, sizeof *slot, protection, &protection);
}

void watchSwapChains() {
    static bool watching = false;
    if (watching) return;
    watching = true;
    ID3D11Device *device = nullptr;
    IDXGIDevice *dxgi = nullptr;
    IDXGIAdapter *found = nullptr;
    IDXGIFactory2 *factory = nullptr;
    IDXGISwapChain1 *chain = nullptr;
    DXGI_SWAP_CHAIN_DESC1 description {};
    description.Width = description.Height = 8;
    description.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
    description.SampleDesc.Count = 1;
    description.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    description.BufferCount = 2;
    description.SwapEffect = DXGI_SWAP_EFFECT_FLIP_SEQUENTIAL;
    description.AlphaMode = DXGI_ALPHA_MODE_PREMULTIPLIED;
    if (SUCCEEDED(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_WARP, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT, nullptr, 0, D3D11_SDK_VERSION, &device, nullptr, nullptr)) &&
        SUCCEEDED(device->QueryInterface(&dxgi)) && SUCCEEDED(dxgi->GetAdapter(&found)) && SUCCEEDED(found->GetParent(__uuidof(IDXGIFactory2), reinterpret_cast<void **>(&factory))) &&
        SUCCEEDED(factory->CreateSwapChainForComposition(device, &description, nullptr, &chain))) {
        void **methods = *reinterpret_cast<void ***>(chain);
        replace(methods + 8, reinterpret_cast<void *>(present), reinterpret_cast<void **>(&realPresent));
        replace(methods + 22, reinterpret_cast<void *>(presentPart), reinterpret_cast<void **>(&realPresentPart));
    } else {
        std::fprintf(stderr, "frame meter: no swap chain to watch\n");
    }
    for (IUnknown *made : { static_cast<IUnknown *>(chain), static_cast<IUnknown *>(factory), static_cast<IUnknown *>(found), static_cast<IUnknown *>(dxgi), static_cast<IUnknown *>(device) })
        if (made) made->Release();
}

using TickCall = double (*)();
using FrameCall = void (*)(float, float, float, double);
using OnTick = void (*)(TickCall);
using Run = bool (*)(const char *, float, float, FrameCall, void *, void *, void *);
TickCall hostTick;
FrameCall hostFrame;
OnTick realOnTick;
Run realRun;

struct Bytes {
    const unsigned char *pointer;
    size_t length;
};

using PushCall = bool (*)(unsigned, unsigned, unsigned, Bytes);
PushCall realPush;

std::set<unsigned> photoIds;

bool push(unsigned id, unsigned width, unsigned height, Bytes rgba) {
    const bool kept = realPush(id, width, height, rgba);
    if (width != 152) {
        if (kept) {
            photos++;
            photoIds.insert(id);
        } else {
            photosRefused++;
        }
    }
    return kept;
}

using PaintCall = bool (*)(unsigned, double, float, float, float, float, float, float, float, float, float, float, float, float, unsigned, float);
PaintCall realPaint;

bool paint(unsigned id, double time, float x, float y, float w, float h, float ix, float iy, float iw, float ih, float a, float b, float c, float d, unsigned tint, float opacity) {
    const bool drawn = realPaint(id, time, x, y, w, h, ix, iy, iw, ih, a, b, c, d, tint, opacity);
    if (drawn && photoIds.count(id)) photoPaints++;
    return drawn;
}

using Drain = void (*)(void *);
Drain drain;

void drainMainQueue() { drain(nullptr); }

void serveMainQueue() {
    static const auto signal = [] {
        using Work = void (*)();
        using Signal = void (*)();
        using Attend = void (*)(Work);
        Signal found = nullptr;
        if (!setting("FRAME_METER_MAIN_QUEUE")) return found;
        HMODULE dispatch = GetModuleHandleW(L"dispatch.dll"), host = GetModuleHandleW(L"loom_gpui.dll");
        drain = dispatch ? reinterpret_cast<Drain>(GetProcAddress(dispatch, "_dispatch_main_queue_callback_4CF")) : nullptr;
        const auto attend = host ? reinterpret_cast<Attend>(GetProcAddress(host, "loom_host_attend")) : nullptr;
        if (drain && attend) {
            attend(drainMainQueue);
            found = reinterpret_cast<Signal>(GetProcAddress(host, "loom_host_signal"));
        }
        std::fprintf(stderr, "frame meter: main queue %s\n", found ? "served" : "not served");
        return found;
    }();
    if (signal) signal();
}

double markedTick() {
    watchSwapChains();
    advance();
    ticked = true;
    serveMainQueue();
    return hostTick();
}

void markedFrame(float width, float height, float scale, double time) {
    if (!ticked) advance();
    ticked = false;
    hostFrame(width, height, scale, time);
}

void onTick(TickCall tick) {
    hostTick = tick;
    realOnTick(markedTick);
}

bool run(const char *title, float width, float height, FrameCall frame, void *mouse, void *scroll, void *key) {
    hostFrame = frame;
    return realRun(title, width, height, markedFrame, mouse, scroll, key);
}

int imported;

void patchImports() {
    auto *base = reinterpret_cast<BYTE *>(GetModuleHandleW(nullptr));
    auto *header = reinterpret_cast<IMAGE_NT_HEADERS *>(base + reinterpret_cast<IMAGE_DOS_HEADER *>(base)->e_lfanew);
    const auto &directory = header->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    if (!directory.VirtualAddress) return;
    for (auto *library = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR *>(base + directory.VirtualAddress); library->Name; library++) {
        if (_stricmp(reinterpret_cast<const char *>(base + library->Name), "loom_gpui.dll")) continue;
        auto *names = reinterpret_cast<IMAGE_THUNK_DATA *>(base + library->OriginalFirstThunk);
        auto *addresses = reinterpret_cast<IMAGE_THUNK_DATA *>(base + library->FirstThunk);
        for (; names->u1.AddressOfData; names++, addresses++) {
            if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
            const char *name = reinterpret_cast<IMAGE_IMPORT_BY_NAME *>(base + names->u1.AddressOfData)->Name;
            auto **slot = reinterpret_cast<void **>(&addresses->u1.Function);
            if (!std::strcmp(name, "loom_host_on_tick")) replace(slot, reinterpret_cast<void *>(onTick), reinterpret_cast<void **>(&realOnTick));
            if (!std::strcmp(name, "loom_host_run")) replace(slot, reinterpret_cast<void *>(run), reinterpret_cast<void **>(&realRun));
            if (!std::strcmp(name, "loom_image_push")) replace(slot, reinterpret_cast<void *>(push), reinterpret_cast<void **>(&realPush));
            if (!std::strcmp(name, "loom_image_paint")) replace(slot, reinterpret_cast<void *>(paint), reinterpret_cast<void **>(&realPaint));
            if (!std::strncmp(name, "loom_host_", 10)) imported++;
        }
    }
}

}

extern "C" __declspec(dllexport) void frame_meter_tick() { advance(); }

extern "C" __declspec(dllexport) void frame_meter_presented() { shown(); }

extern "C" __declspec(dllexport) void frame_meter_device(IUnknown *device) { describe(device); }

BOOL WINAPI DllMain(HINSTANCE, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        patchImports();
        std::fprintf(stderr, "frame meter: %d imports of loom_gpui.dll, tick %s, run %s\n", imported, realOnTick ? "watched" : "not found", realRun ? "watched" : "not found");
        std::fflush(stderr);
    }
    return TRUE;
}
