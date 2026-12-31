#include "flutter_window.h"
#include "contact_camera.h"
#include "notification_settings.h"

#include <optional>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

// Generated alongside RegisterPlugins by the runner CMake target.
void LoadLiveKitPlugin(flutter::PluginRegistry* registry);
void LoadFlutterWebRTCPlugin(flutter::PluginRegistry* registry);
void LoadMediaKitLibsWindowsVideoPluginCApi(flutter::PluginRegistry* registry);
void LoadMediaKitVideoPluginCApi(flutter::PluginRegistry* registry);

namespace {
void RegisterOptionalPlugins(flutter::FlutterEngine* engine) {
  using Value = flutter::EncodableValue;
  flutter::MethodChannel<Value> channel(engine->messenger(), "airim/plugins",
                                        &flutter::StandardMethodCodec::GetInstance());
  struct Loaded { bool rtc = false; bool playback = false; };
  channel.SetMethodCallHandler(
      [engine, loaded = std::make_shared<Loaded>()](
          const flutter::MethodCall<Value>& call,
          std::unique_ptr<flutter::MethodResult<Value>> result) {
        if (call.method_name() == "rtc") {
          if (!loaded->rtc) {
            LoadFlutterWebRTCPlugin(engine);
            LoadLiveKitPlugin(engine);
            loaded->rtc = true;
          }
        } else if (call.method_name() == "playback") {
          if (!loaded->playback) {
            LoadMediaKitLibsWindowsVideoPluginCApi(engine);
            LoadMediaKitVideoPluginCApi(engine);
            loaded->playback = true;
          }
        } else {
          result->NotImplemented();
          return;
        }
        result->Success();
      });
}
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterOptionalPlugins(flutter_controller_->engine());
  RegisterContactCamera(flutter_controller_->engine()->messenger());
  RegisterNotificationSettings(flutter_controller_->engine()->messenger(),
                               GetHandle());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
