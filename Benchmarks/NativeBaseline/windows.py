import ctypes
import struct
import time
import zlib
from ctypes import wintypes

user = ctypes.WinDLL("user32", use_last_error=True)
gdi = ctypes.WinDLL("gdi32", use_last_error=True)
kernel = ctypes.WinDLL("kernel32", use_last_error=True)
user.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))

ENUM = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
user.EnumWindows.argtypes = [ENUM, wintypes.LPARAM]
for name, result, arguments in [
    ("GetWindowThreadProcessId", wintypes.DWORD, [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]),
    ("IsWindowVisible", wintypes.BOOL, [wintypes.HWND]),
    ("GetClientRect", wintypes.BOOL, [wintypes.HWND, ctypes.POINTER(wintypes.RECT)]),
    ("ClientToScreen", wintypes.BOOL, [wintypes.HWND, ctypes.POINTER(wintypes.POINT)]),
    ("SetForegroundWindow", wintypes.BOOL, [wintypes.HWND]),
    ("PrintWindow", wintypes.BOOL, [wintypes.HWND, wintypes.HDC, wintypes.UINT]),
    ("GetForegroundWindow", wintypes.HWND, []),
    ("GetDC", wintypes.HDC, [wintypes.HWND]),
    ("ReleaseDC", ctypes.c_int, [wintypes.HWND, wintypes.HDC]),
]:
    getattr(user, name).restype = result
    getattr(user, name).argtypes = arguments
for name, result, arguments in [
    ("CreateCompatibleDC", wintypes.HDC, [wintypes.HDC]),
    ("CreateCompatibleBitmap", wintypes.HBITMAP, [wintypes.HDC, ctypes.c_int, ctypes.c_int]),
    ("SelectObject", wintypes.HGDIOBJ, [wintypes.HDC, wintypes.HGDIOBJ]),
    ("BitBlt", wintypes.BOOL, [wintypes.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, wintypes.HDC, ctypes.c_int, ctypes.c_int, wintypes.DWORD]),
    ("GetDIBits", ctypes.c_int, [wintypes.HDC, wintypes.HBITMAP, wintypes.UINT, wintypes.UINT, ctypes.c_void_p, ctypes.c_void_p, wintypes.UINT]),
    ("DeleteObject", wintypes.BOOL, [wintypes.HGDIOBJ]),
    ("DeleteDC", wintypes.BOOL, [wintypes.HDC]),
]:
    getattr(gdi, name).restype = result
    getattr(gdi, name).argtypes = arguments
kernel.OpenProcess.restype = wintypes.HANDLE
kernel.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
kernel.CloseHandle.argtypes = [wintypes.HANDLE]


class Counters(ctypes.Structure):
    _fields_ = [("cb", wintypes.DWORD), ("PageFaultCount", wintypes.DWORD)] + [(name, ctypes.c_size_t) for name in [
        "PeakWorkingSetSize", "WorkingSetSize", "QuotaPeakPagedPoolUsage", "QuotaPagedPoolUsage", "QuotaPeakNonPagedPoolUsage", "QuotaNonPagedPoolUsage",
        "PagefileUsage", "PeakPagefileUsage", "PrivateUsage"]]


kernel.K32GetProcessMemoryInfo.argtypes = [wintypes.HANDLE, ctypes.POINTER(Counters), wintypes.DWORD]


def memory(pid):
    process = kernel.OpenProcess(0x1000, False, pid)
    if not process:
        return None
    counters = Counters(cb=ctypes.sizeof(Counters))
    found = kernel.K32GetProcessMemoryInfo(process, ctypes.byref(counters), counters.cb)
    kernel.CloseHandle(process)
    if not found or not counters.PrivateUsage:
        return None
    return {"Private": counters.PrivateUsage / 1048576, "WorkingSet": counters.WorkingSetSize / 1048576}


def window(pid, timeout=60):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        found = []

        @ENUM
        def look(handle, _):
            owner, area = wintypes.DWORD(), wintypes.RECT()
            user.GetWindowThreadProcessId(handle, ctypes.byref(owner))
            if owner.value == pid and user.IsWindowVisible(handle) and user.GetClientRect(handle, ctypes.byref(area)) and area.right > 200:
                found.append(handle)
            return True

        user.EnumWindows(look, 0)
        if found:
            return found[0]
        time.sleep(0.05)
    return None


def focus(handle):
    user.keybd_event(0x12, 0, 0, 0)
    user.SetForegroundWindow(handle)
    user.keybd_event(0x12, 0, 2, 0)
    return user.GetForegroundWindow() == handle


def place(handle, x, y):
    point = wintypes.POINT(x, y)
    user.ClientToScreen(handle, ctypes.byref(point))
    return point.x, point.y


def click(handle, x, y):
    user.SetCursorPos(*place(handle, x, y))
    time.sleep(0.1)
    user.mouse_event(2, 0, 0, 0, 0)
    user.mouse_event(4, 0, 0, 0, 0)


def wheel(handle, x, y, notches, repeat, delay=0.02):
    user.SetCursorPos(*place(handle, x, y))
    for _ in range(repeat):
        user.mouse_event(0x800, 0, 0, ctypes.c_uint32(notches * 120), 0)
        time.sleep(delay)


def escape():
    user.keybd_event(0x1B, 0, 0, 0)
    user.keybd_event(0x1B, 0, 2, 0)


def png(path, width, height, rgb):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    lines = b"".join(b"\0" + rgb[row * width * 3:(row + 1) * width * 3] for row in range(height))
    with open(path, "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(lines, 6)) + chunk(b"IEND", b""))


def capture(handle, path):
    area = wintypes.RECT()
    user.GetClientRect(handle, ctypes.byref(area))
    width, height = area.right, area.bottom
    screen = user.GetDC(None)
    copy = gdi.CreateCompatibleDC(screen)
    bitmap = gdi.CreateCompatibleBitmap(screen, width, height)
    old = gdi.SelectObject(copy, bitmap)
    user.PrintWindow(handle, copy, 3)
    gdi.SelectObject(copy, old)
    header = ctypes.create_string_buffer(struct.pack("<IiiHHIIiiII", 40, width, -height, 1, 32, 0, 0, 0, 0, 0, 0), 1024)
    pixels = ctypes.create_string_buffer(width * height * 4)
    gdi.GetDIBits(copy, bitmap, 0, height, pixels, header, 0)
    gdi.DeleteObject(bitmap)
    gdi.DeleteDC(copy)
    user.ReleaseDC(None, screen)
    raw = pixels.raw
    rgb = bytearray(width * height * 3)
    rgb[0::3], rgb[1::3], rgb[2::3] = raw[2::4], raw[1::4], raw[0::4]
    png(path, width, height, bytes(rgb))


class Mode(ctypes.Structure):
    _fields_ = [("dmDeviceName", ctypes.c_wchar * 32), ("dmSpecVersion", wintypes.WORD), ("dmDriverVersion", wintypes.WORD), ("dmSize", wintypes.WORD),
                ("dmDriverExtra", wintypes.WORD), ("dmFields", wintypes.DWORD), ("dmPosition", ctypes.c_byte * 16), ("dmColor", ctypes.c_short),
                ("dmDuplex", ctypes.c_short), ("dmYResolution", ctypes.c_short), ("dmTTOption", ctypes.c_short), ("dmCollate", ctypes.c_short),
                ("dmFormName", ctypes.c_wchar * 32), ("dmLogPixels", wintypes.WORD), ("dmBitsPerPel", wintypes.DWORD), ("dmPelsWidth", wintypes.DWORD),
                ("dmPelsHeight", wintypes.DWORD), ("dmDisplayFlags", wintypes.DWORD), ("dmDisplayFrequency", wintypes.DWORD), ("rest", ctypes.c_byte * 32)]


def largest_display():
    modes, index = [], 0
    while True:
        mode = Mode(dmSize=ctypes.sizeof(Mode))
        if not user.EnumDisplaySettingsW(None, index, ctypes.byref(mode)):
            break
        if mode.dmBitsPerPel == 32:
            modes.append(mode)
        index += 1
    print("display modes:", sorted({(m.dmPelsWidth, m.dmPelsHeight, m.dmDisplayFrequency) for m in modes}))
    for mode in sorted(modes, key=lambda m: (min(m.dmPelsHeight, 1440), min(m.dmPelsWidth, 1920), m.dmDisplayFrequency), reverse=True):
        if user.ChangeDisplaySettingsW(ctypes.byref(mode), 0) == 0:
            break
    time.sleep(2)
    return user.GetSystemMetrics(0), user.GetSystemMetrics(1)


if __name__ == "__main__":
    print("display:", largest_display())
