cmake_minimum_required(VERSION 3.22)
project(AlvariumMpv LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 REQUIRED COMPONENTS Quick Qml OpenGL)
qt_policy(SET QTP0001 NEW)
find_package(PkgConfig REQUIRED)
pkg_check_modules(MPV REQUIRED IMPORTED_TARGET mpv)
qt_add_library(alvariummpv SHARED)
qt_add_qml_module(alvariummpv
    URI Alvarium.Mpv VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/qml/Alvarium/Mpv"
    SOURCES MpvVideo.h MpvVideo.cpp)
target_link_libraries(alvariummpv PRIVATE Qt6::Quick Qt6::Qml Qt6::OpenGL PkgConfig::MPV)
