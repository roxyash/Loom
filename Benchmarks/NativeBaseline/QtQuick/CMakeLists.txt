cmake_minimum_required(VERSION 3.22)
project(NativeBaseline CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 6.4 REQUIRED COMPONENTS Quick ShaderTools)

qt_add_executable(native-baseline
    src/main.cpp src/Records.cpp src/Script.cpp src/Pictures.cpp src/Models.cpp src/SearchModel.cpp src/FormattedText.cpp src/StreamedText.cpp src/Sticker.cpp src/Shapes.cpp src/Runner.cpp src/ZoomGrid.cpp)

set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(native-baseline
    URI Baseline
    VERSION 1.0
    RESOURCE_PREFIX /qt/qml
    QML_FILES qml/Main.qml qml/Theme.qml qml/Avatar.qml qml/MediaGridFling.qml qml/MediaTile.qml qml/MediaGridZoom.qml qml/BackdropBar.qml
        qml/SearchTyping.qml qml/StickerGridFling.qml qml/ChatFlingLive.qml qml/ChatStreamBurst.qml qml/MessageDelegates.qml qml/ChatHeader.qml qml/Composer.qml qml/TypingDots.qml qml/Bubble.qml qml/Photo.qml qml/ReactionChip.qml qml/Home.qml qml/PreciseWheel.qml qml/StandIn.qml qml/CrossfadeText.qml qml/FadingScrollBar.qml
    SOURCES src/Records.h src/Script.h src/Pictures.h src/Models.h src/SearchModel.h src/FormattedText.h src/StreamedText.h src/Sticker.h src/Shapes.h src/Runner.h src/ZoomGrid.h)

qt_add_shaders(native-baseline shaders PREFIX / FILES shaders/shrink.frag shaders/blur.frag shaders/backdrop.frag shaders/rounded.frag shaders/bubble.frag shaders/tile.frag)
qt_add_shaders(native-baseline batched BATCHABLE PREFIX / FILES shaders/tile.vert)

target_include_directories(native-baseline PRIVATE src)
target_link_libraries(native-baseline PRIVATE Qt6::Quick Qt6::QuickPrivate Qt6::GuiPrivate Qt6::QmlPrivate)
