#include <windows.h>

#include <cstdio>
#include <string>

namespace {

std::wstring quoted(const wchar_t *argument) {
    std::wstring made = L"\"";
    size_t slashes = 0;
    for (const wchar_t *at = argument; *at; at++) {
        if (*at == L'\\') {
            slashes++;
        } else {
            if (*at == L'"') made.append(slashes + 1, L'\\');
            slashes = 0;
        }
        made += *at;
    }
    made.append(slashes, L'\\');
    return made + L"\"";
}

bool load(HANDLE process, HANDLE thread, const std::wstring &library) {
    const SIZE_T size = (library.size() + 1) * sizeof(wchar_t);
    void *path = VirtualAllocEx(process, nullptr, size, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!path || !WriteProcessMemory(process, path, library.c_str(), size, nullptr)) return false;
    auto entry = reinterpret_cast<PAPCFUNC>(GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "LoadLibraryW"));
    return QueueUserAPC(entry, thread, reinterpret_cast<ULONG_PTR>(path)) != 0;
}

}

int wmain(int count, wchar_t **arguments) {
    if (count < 2) {
        std::fprintf(stderr, "usage: frame-meter <program> [argument...]\n");
        return 2;
    }
    wchar_t own[MAX_PATH];
    GetModuleFileNameW(nullptr, own, MAX_PATH);
    std::wstring library = own;
    library = library.substr(0, library.find_last_of(L'\\') + 1) + L"frame_meter.dll";
    std::wstring line;
    for (int i = 1; i < count; i++) line += (i > 1 ? L" " : L"") + quoted(arguments[i]);

    HANDLE job = CreateJobObjectW(nullptr, nullptr);
    JOBOBJECT_EXTENDED_LIMIT_INFORMATION limits {};
    limits.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
    SetInformationJobObject(job, JobObjectExtendedLimitInformation, &limits, sizeof limits);
    STARTUPINFOW startup { sizeof startup };
    PROCESS_INFORMATION program {};
    if (!CreateProcessW(arguments[1], line.data(), nullptr, nullptr, TRUE, CREATE_SUSPENDED, nullptr, nullptr, &startup, &program)) {
        std::fprintf(stderr, "frame-meter: cannot start the program, error %lu\n", GetLastError());
        return 1;
    }
    AssignProcessToJobObject(job, program.hProcess);
    if (!load(program.hProcess, program.hThread, library)) {
        std::fprintf(stderr, "frame-meter: cannot load the meter\n");
        TerminateProcess(program.hProcess, 1);
        return 1;
    }
    std::printf("%lu\n", program.dwProcessId);
    std::fflush(stdout);
    ResumeThread(program.hThread);
    WaitForSingleObject(program.hProcess, INFINITE);
    DWORD status = 1;
    GetExitCodeProcess(program.hProcess, &status);
    return static_cast<int>(status);
}
