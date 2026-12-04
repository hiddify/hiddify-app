# The launcher at the top of the portable zip (see main.cpp). It is built with the app but not
# installed into the Release tree, so Setup.exe and the MSIX do not carry it; the Makefile's
# windows-zip-release target copies it into the zip as Hiddify.exe.
cmake_minimum_required(VERSION 3.14)
project(portable_launcher LANGUAGES CXX)

add_executable(portable_launcher WIN32 "main.cpp" "launcher.rc")
apply_standard_settings(portable_launcher)
set_target_properties(portable_launcher PROPERTIES OUTPUT_NAME "HiddifyPortableLauncher")
target_link_libraries(portable_launcher PRIVATE "shell32.lib")
