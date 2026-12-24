cmake_minimum_required(VERSION 3.22)
project(NativeBaselineGtk CXX)

set(CMAKE_CXX_STANDARD 20)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(PkgConfig REQUIRED)
find_package(nlohmann_json 3.11 REQUIRED)
pkg_check_modules(GTK REQUIRED IMPORTED_TARGET gtk4>=4.14)

add_executable(native-baseline-gtk src/main.cpp src/Records.cpp src/Script.cpp src/Pictures.cpp src/Drawing.cpp src/Stage.cpp src/ZoomGrid.cpp src/MediaGrid.cpp src/MarkedText.cpp src/SearchList.cpp src/Scenes.cpp)
target_compile_options(native-baseline-gtk PRIVATE -Wall -Wextra -Wno-missing-field-initializers)
target_link_libraries(native-baseline-gtk PRIVATE PkgConfig::GTK nlohmann_json::nlohmann_json)
