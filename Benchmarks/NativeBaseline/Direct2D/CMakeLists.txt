cmake_minimum_required(VERSION 3.22)
project(NativeBaselineDirect2D CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

add_executable(native-baseline WIN32
    src/main.cpp src/Script.cpp src/Graphics.cpp src/Text.cpp src/Pictures.cpp src/List.cpp
    src/Widgets.cpp src/MediaGrid.cpp src/MediaZoom.cpp src/StickerGrid.cpp src/Search.cpp src/Chat.cpp)

target_compile_definitions(native-baseline PRIVATE UNICODE _UNICODE NOMINMAX WIN32_LEAN_AND_MEAN)
target_compile_options(native-baseline PRIVATE /W4 /utf-8 /permissive- /Zi)
target_link_options(native-baseline PRIVATE /ENTRY:wmainCRTStartup /DEBUG /OPT:REF /OPT:ICF)
target_link_libraries(native-baseline PRIVATE d3d11 dxgi d2d1 dwrite dcomp dwmapi windowscodecs ole32 user32 dxguid)
