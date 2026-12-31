#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <filesystem>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  if (!GetEnvironmentVariableW(L"AIRIM_CHILD", nullptr, 0) &&
      !GetEnvironmentVariableW(L"AIRIM_SINGLE_PROCESS", nullptr, 0)) {
    wchar_t path[32768];
    auto length = GetModuleFileNameW(nullptr, path, 32768);
    if (!length || length == 32768) return EXIT_FAILURE;
    auto dir = std::filesystem::path(path).parent_path();
    auto host = dir / L"airim-host.exe";
    if (std::filesystem::exists(host)) {
      STARTUPINFOW si{};
      si.cb = sizeof(si);
      PROCESS_INFORMATION pi{};
      if (!CreateProcessW(host.c_str(), nullptr, nullptr, nullptr, FALSE,
                          CREATE_UNICODE_ENVIRONMENT, nullptr, dir.c_str(), &si, &pi)) {
        MessageBoxW(nullptr, L"AirIM Core could not start.", L"AirIM", MB_ICONERROR);
        return EXIT_FAILURE;
      }
      AllowSetForegroundWindow(pi.dwProcessId);
      CloseHandle(pi.hThread);
      CloseHandle(pi.hProcess);
      return EXIT_SUCCESS;
    }
  }
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"AirIM", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  // window_manager can post WM_QUIT without destroying the window first.
  // OnDestroy clears the controller before teardown sends more window messages.
  window.Destroy();
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
