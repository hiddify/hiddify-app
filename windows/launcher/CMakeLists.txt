# The launcher at the top of the portable zip (see main.cpp). It is built with the app but not
# installed into the Release tree, so Setup.exe and the MSIX do not carry it; the Makefile's
# windows-zip-release target copies it into the zip as Hiddify.exe.
cmake_minimum_required(VERSION 3.14)
project(portable_launcher LANGUAGES CXX)

# The C++ runtime goes into the exe (/MT, not /MD): the launcher is alone in its folder, while the
# runtime DLLs are in app\, so with /MD it did not start on a Windows without the Visual C++
# redistributable. It then needs only DLLs that are part of Windows (make windows-zip-release checks it).
foreach(flags CMAKE_CXX_FLAGS CMAKE_CXX_FLAGS_DEBUG CMAKE_CXX_FLAGS_PROFILE CMAKE_CXX_FLAGS_RELEASE)
  string(REPLACE "/MD" "/MT" ${flags} "${${flags}}")
endforeach()

add_executable(portable_launcher WIN32 "main.cpp" "launcher.rc")
apply_standard_settings(portable_launcher)
set_target_properties(portable_launcher PROPERTIES
  OUTPUT_NAME "HiddifyPortableLauncher"
  # the same for a CMake that keeps the runtime out of the flags above (policy CMP0091)
  MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
target_link_libraries(portable_launcher PRIVATE "shell32.lib")
