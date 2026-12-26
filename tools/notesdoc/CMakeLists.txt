cmake_minimum_required(VERSION 3.21)
project(wacos-notesdoc LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 REQUIRED COMPONENTS Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.8)
qt_add_qml_module(wacosnotes URI WacOS.Notes VERSION 1.0 PLUGIN_TARGET wacosnotes
	OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/WacOS/Notes
	SOURCES notedoc.h notedoc.cpp)
target_link_libraries(wacosnotes PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)
