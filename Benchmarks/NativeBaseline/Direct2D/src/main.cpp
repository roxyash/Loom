#include "Scene.h"
#include <chrono>
#include <cstdio>
#include <dwmapi.h>
#include <exception>
#include <shellapi.h>

namespace {

constexpr int warmUp = 30;

struct Meter {
    void (*tick)() = nullptr;
    void (*presented)() = nullptr;
    void (*device)(IUnknown *) = nullptr;

    Meter() {
        HMODULE module = GetModuleHandleW(L"frame_meter.dll");
        if (!module) return;
        tick = reinterpret_cast<void (*)()>(GetProcAddress(module, "frame_meter_tick"));
        presented = reinterpret_cast<void (*)()>(GetProcAddress(module, "frame_meter_presented"));
        device = reinterpret_cast<void (*)(IUnknown *)>(GetProcAddress(module, "frame_meter_device"));
    }
};

struct Options {
    std::wstring scene, data;
    int frames = 240, settle = 620;
    bool home = false;
};

class App {
public:
    explicit App(Options options) : options(std::move(options)) {}

    int run() {
        if (options.home) {
            width = 960;
            height = 1360;
        } else {
            open(options.scene);
        }
        createWindow();
        graphics = std::make_unique<Graphics>(window, width, height);
        if (meter.device) meter.device(graphics->deviceUnknown());
        pictures = std::make_unique<Pictures>(*graphics, options.data + L"\\pictures");
        if (options.home) return interact();
        build();
        return play();
    }

    void message(UINT kind, WPARAM first) {
        if (!options.home) return;
        if (kind == WM_KEYDOWN && first == VK_ESCAPE && scene) close();
        if (kind == WM_MOUSEWHEEL && scene) {
            Step step;
            step.kind = Step::Kind::Wheel;
            step.dy = float(GET_WHEEL_DELTA_WPARAM(first)) / WHEEL_DELTA * 60;
            scene->apply(step, seconds());
        }
    }

    void click(int x, int y) {
        if (!options.home || scene || x < 24 || x > 324 || y < 66 || y > 110) return;
        open(L"chat-fling-live");
        clearHome();
        build();
    }

private:
    void open(const std::wstring &name) {
        script = std::make_unique<Script>(options.data + L"\\" + name + L".jsonl");
        if (!options.home) {
            width = script->width;
            height = script->height;
            script->readAhead();
        }
    }

    void build() {
        const Context context { *graphics, *pictures, float(script->width), float(script->height) };
        const auto &name = script->name;
        if (name == L"media-grid-fling") scene = makeMediaGrid(context, *script);
        else if (name == L"media-grid-zoom") scene = makeMediaZoom(context, *script);
        else if (name == L"sticker-grid-fling") scene = makeStickerGrid(context, *script);
        else if (name == L"search-typing") scene = makeSearch(context, *script);
        else scene = makeChat(context, *script);
        script->dropState();
    }

    void createWindow();

    bool pump() {
        MSG message;
        while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) {
            if (message.message == WM_QUIT) return false;
            TranslateMessage(&message);
            DispatchMessageW(&message);
        }
        return true;
    }

    void frame(double time) {
        const auto keys = pictures->deliver();
        if (scene) {
            if (!keys.empty()) scene->arrived(keys);
            scene->update(time);
        }
    }

    int play() {
        for (int index = -warmUp; index < options.frames + options.settle; index++) {
            DwmFlush();
            if (!pump()) break;
            if (meter.tick) meter.tick();
            const double time = double(index + warmUp) / 120;
            if (index >= 0 && index < options.frames)
                for (const auto &step : script->next()) scene->apply(step, time);
            frame(time);
            if (graphics->changed) {
                graphics->commit();
                if (meter.presented) meter.presented();
            }
        }
        return 0;
    }

    double seconds() const { return std::chrono::duration<double>(std::chrono::steady_clock::now() - began).count(); }

    int interact() {
        showHome();
        while (pump()) {
            if (!scene) {
                if (graphics->changed) graphics->commit();
                WaitMessage();
                continue;
            }
            DwmFlush();
            frame(seconds());
            if (graphics->changed) graphics->commit();
        }
        return 0;
    }

    void showHome() {
        home = graphics->layer();
        homeSurface = graphics->surface(width, height);
        graphics->draw(homeSurface, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, float(width), float(height)), theme::background);
            auto title = Text::make(*graphics, L"Native baseline", { .size = 22, .weight = 600 });
            title.draw(painter, 24, 24, theme::text);
            painter.fill(D2D1::RectF(24, 66, 324, 110), 10.f, theme::card);
            auto button = Text::make(*graphics, L"Open the chat", { .size = 14 });
            button.draw(painter, 24 + (300 - button.width) / 2, 66 + (44 - button.height) / 2, theme::text);
        });
        home.content(homeSurface);
        graphics->root.add(home);
    }

    void clearHome() {
        graphics->root.clear();
        home = {};
        homeSurface = {};
    }

    void close() {
        graphics->root.clear();
        scene.reset();
        script.reset();
        pictures->release();
        graphics->trim();
        showHome();
    }

    Options options;
    Meter meter;
    HWND window = nullptr;
    int width = 0, height = 0;
    std::unique_ptr<Graphics> graphics;
    std::unique_ptr<Pictures> pictures;
    std::unique_ptr<Script> script;
    std::unique_ptr<Scene> scene;
    Layer home;
    Surface homeSurface;
    std::chrono::steady_clock::time_point began = std::chrono::steady_clock::now();
};

LRESULT CALLBACK procedure(HWND window, UINT kind, WPARAM first, LPARAM second) {
    auto *app = reinterpret_cast<App *>(GetWindowLongPtrW(window, GWLP_USERDATA));
    switch (kind) {
    case WM_DESTROY:
        PostQuitMessage(0);
        return 0;
    case WM_GETMINMAXINFO: {
        auto *limits = reinterpret_cast<MINMAXINFO *>(second);
        limits->ptMaxTrackSize = { 8192, 8192 };
        return 0;
    }
    case WM_LBUTTONUP:
        if (app) app->click(short(LOWORD(second)), short(HIWORD(second)));
        return 0;
    case WM_KEYDOWN:
    case WM_MOUSEWHEEL:
        if (app) app->message(kind, first);
        return 0;
    default:
        return DefWindowProcW(window, kind, first, second);
    }
}

void App::createWindow() {
    WNDCLASSW type {};
    type.lpfnWndProc = procedure;
    type.hInstance = GetModuleHandleW(nullptr);
    type.lpszClassName = L"NativeBaseline";
    type.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    RegisterClassW(&type);
    const std::wstring title = options.home ? L"Native baseline" : options.scene;
    window = CreateWindowExW(WS_EX_NOREDIRECTIONBITMAP, type.lpszClassName, title.c_str(), WS_POPUP, 0, 0, width, height, nullptr, nullptr, type.hInstance, nullptr);
    check(window ? S_OK : HRESULT_FROM_WIN32(GetLastError()), "CreateWindowEx");
    SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));
    ShowWindow(window, SW_SHOW);
    SetForegroundWindow(window);
}

}

int wmain(int count, wchar_t **arguments) {
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    check(CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED), "CoInitializeEx");
    Options options;
    for (int i = 1; i < count; i++) {
        const std::wstring name = arguments[i];
        const auto value = [&] { return i + 1 < count ? std::wstring(arguments[++i]) : std::wstring(); };
        if (name == L"--scene") options.scene = value();
        else if (name == L"--data") options.data = value();
        else if (name == L"--frames") options.frames = std::stoi(value());
        else if (name == L"--settle") options.settle = std::stoi(value());
        else if (name == L"--home") options.home = true;
    }
    if (options.data.empty() || (options.scene.empty() && !options.home)) {
        std::fprintf(stderr, "usage: native-baseline --scene <name> --data <folder> [--frames 240] [--settle 620] | --home --data <folder>\n");
        return 2;
    }
    try {
        App app(options);
        return app.run();
    } catch (const std::exception &error) {
        std::fprintf(stderr, "native-baseline: %s\n", error.what());
        return 1;
    }
}
