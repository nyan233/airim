cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Loaded by the Go process. Keep this adapter free of Flutter dependencies.
add_library(airim_shell SHARED desktop_shell.cpp call_popup.cpp shell_icon.rc)
target_compile_features(airim_shell PRIVATE cxx_std_20)
target_compile_options(airim_shell PRIVATE /utf-8 /EHsc)
target_compile_definitions(airim_shell PRIVATE UNICODE _UNICODE)
target_link_libraries(airim_shell PRIVATE windowsapp.lib wtsapi32.lib gdiplus.lib shlwapi.lib winmm.lib)
set_target_properties(airim_shell PROPERTIES ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/shell")

# Keep Flutter's generated files intact. Move only the expensive registrations
# into callable functions in the build tree, preserving the original registrar
# names and all other plugins. Reconfigure on plugin additions and removals.
set(registrant "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${registrant}")
file(READ "${registrant}" startup_plugins)
foreach(plugin FlutterWebRTCPlugin LiveKitPlugin MediaKitLibsWindowsVideoPluginCApi MediaKitVideoPluginCApi)
  string(REGEX MATCH "${plugin}RegisterWithRegistrar[(][^;]+;" call "${startup_plugins}")
  if(NOT call)
    message(FATAL_ERROR "Missing Flutter registration for ${plugin}")
  endif()
  string(REPLACE "${call}" "" startup_plugins "${startup_plugins}")
  string(APPEND startup_plugins "\nvoid Load${plugin}(flutter::PluginRegistry* registry) { ${call} }\n")
endforeach()
file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/plugins.cc" CONTENT "${startup_plugins}")

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "flutter_window.cpp"
  "main.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${CMAKE_CURRENT_BINARY_DIR}/plugins.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Keep C++/WinRT and exception handling local to the platform adapters.
add_library(contact_camera STATIC contact_camera.cpp notification_settings.cpp call_popup.cpp)
# The runner directory also serves as the distributable bundle.
set_target_properties(contact_camera PROPERTIES ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/camera")
target_compile_features(contact_camera PRIVATE cxx_std_20)
target_compile_definitions(contact_camera PRIVATE NOMINMAX)
target_link_libraries(contact_camera PRIVATE flutter flutter_wrapper_app windowsapp.lib
  gdiplus.lib shlwapi.lib winmm.lib)
target_link_libraries(${BINARY_NAME} PRIVATE contact_camera)

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")
target_include_directories(${BINARY_NAME} PRIVATE "${FLUTTER_MANAGED_DIR}")
if(MSVC)
  target_link_libraries(${BINARY_NAME} PRIVATE delayimp)
  target_link_options(${BINARY_NAME} PRIVATE
    /DELAYLOAD:flutter_webrtc_plugin.dll
    /DELAYLOAD:livekit_client_plugin.dll
    /DELAYLOAD:media_kit_libs_windows_video_plugin.dll
    /DELAYLOAD:media_kit_video_plugin.dll)
endif()

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)
