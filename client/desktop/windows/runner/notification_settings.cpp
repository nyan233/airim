#include "notification_settings.h"

#include <windows.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <winrt/Windows.UI.Notifications.h>

namespace {
bool CanShowToast(const winrt::Windows::UI::Notifications::ToastNotifier& notifier) {
  try {
    return notifier.Setting() ==
           winrt::Windows::UI::Notifications::NotificationSetting::Enabled;
  } catch (const winrt::hresult_error& error) {
    // An unpackaged app may have no settings record until its first toast.
    // Let Windows evaluate that first Show(). Respect all explicit blocks.
    if (error.code().value == HRESULT_FROM_WIN32(ERROR_NOT_FOUND)) return true;
    throw;
  }
}
}  // namespace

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
      result->Success(Value(CanShowToast(notifier)));
    } catch (const winrt::hresult_error&) {
      result->Error("unavailable");
    }
  });
}
