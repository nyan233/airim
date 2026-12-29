#include "notification_settings.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <winrt/Windows.UI.Notifications.h>

void RegisterNotificationSettings(flutter::BinaryMessenger* messenger) {
  using Value = flutter::EncodableValue;
  using namespace winrt::Windows::UI::Notifications;
  flutter::MethodChannel<Value> channel(
      messenger, "airim/notifications", &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([](const flutter::MethodCall<Value>& call,
                                  std::unique_ptr<flutter::MethodResult<Value>> result) {
    if (call.method_name() != "permission") return result->NotImplemented();
    try {
      const auto notifier = ToastNotificationManager::CreateToastNotifier(L"io.airim.desktop");
      result->Success(Value(notifier.Setting() == NotificationSetting::Enabled));
    } catch (const winrt::hresult_error&) {
      result->Error("unavailable");
    }
  });
}
