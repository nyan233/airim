#include "notification_settings.h"
#include "call_popup.h"

#include <shellapi.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <winrt/Windows.UI.Notifications.h>
#include <winrt/Windows.Foundation.h>

#include <memory>

namespace {
using Value = flutter::EncodableValue;
using Map = flutter::EncodableMap;

bool AllowCallPopup() {
  using namespace winrt::Windows::UI::Notifications;
  QUERY_USER_NOTIFICATION_STATE state{};
  if (FAILED(SHQueryUserNotificationState(&state)) || state != QUNS_ACCEPTS_NOTIFICATIONS)
    return false;
  HIGHCONTRASTW contrast{sizeof(contrast)};
  BOOL reader = FALSE;
  SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(contrast), &contrast, 0);
  SystemParametersInfoW(SPI_GETSCREENREADER, 0, &reader, 0);
  if (reader || (contrast.dwFlags & HCF_HIGHCONTRASTON)) return false;
  const auto manager = ToastNotificationManager::GetDefault();
  const auto mode = manager.try_as<IToastNotificationManagerForUser3>();
  return !mode || mode.NotificationMode() == ToastNotificationMode::Unrestricted;
}

std::wstring Text(const Value& value) {
  return winrt::to_hstring(std::get<std::string>(value)).c_str();
}

CallCard ReadCard(const Map& args) {
  CallCard card;
  card.id = std::get<int>(args.at(Value("id")));
  card.name = Text(args.at(Value("title")));
  card.detail = Text(args.at(Value("body")));
  card.open = std::get<std::string>(args.at(Value("target")));
  card.video = std::get<bool>(args.at(Value("video")));
  card.expires = args.at(Value("expiresAt")).LongValue();
  const auto& stage = std::get<std::string>(args.at(Value("stage")));
  card.finished = stage == "finished";
  card.ring = stage == "incoming" && !std::get<bool>(args.at(Value("silent")));
  if (const auto photo = std::get_if<std::vector<uint8_t>>(&args.at(Value("avatar"))))
    card.photo = *photo;
  const auto& actions = std::get<Map>(args.at(Value("actions")));
  // EncodableMap sorts keys. The decline button must remain on the left.
  for (auto kind : {"reject", "answer", "open", "hangup", "cancel"}) {
    const auto item = actions.find(Value(kind));
    if (item == actions.end()) continue;
    const auto& parts = std::get<flutter::EncodableList>(item->second);
    card.actions.push_back({Text(parts.at(0)), std::get<std::string>(parts.at(1)), kind});
  }
  return card;
}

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

void RegisterNotificationSettings(flutter::BinaryMessenger* messenger, HWND window) {
  using namespace winrt::Windows::UI::Notifications;
  auto channel = std::make_shared<flutter::MethodChannel<Value>>(
      messenger, "airim/notifications", &flutter::StandardMethodCodec::GetInstance());
  auto popup = std::make_shared<CallPopup>(window, [channel](std::string target) {
    channel->InvokeMethod("open", std::make_unique<Value>(std::move(target)));
  });
  channel->SetMethodCallHandler([window, popup](
                                    const flutter::MethodCall<Value>& call,
                                    std::unique_ptr<flutter::MethodResult<Value>> result) {
    if (call.method_name() == "hasTrayIcon") {
      // tray_manager 0.5.2 uses ID 1 on the top-level window and reports
      // success even if Explorer rejected the icon.
      NOTIFYICONIDENTIFIER icon{};
      icon.cbSize = sizeof(icon);
      icon.hWnd = window;
      icon.uID = 1;
      RECT bounds{};
      result->Success(Value(SUCCEEDED(Shell_NotifyIconGetRect(&icon, &bounds))));
      return;
    }
    try {
      const auto& method = call.method_name();
      if (method == "callColors") {
        const auto& args = std::get<Map>(*call.arguments());
        const auto color = [&](const char* key) {
          return static_cast<uint32_t>(args.at(Value(key)).LongValue());
        };
        popup->SetColors({color("surface"), color("ink"), color("secondary"),
                          color("edge"), color("button"), color("hover"),
                          color("brand"), color("danger")});
        return result->Success();
      }
      if (method == "clearCall") {
        popup->Clear(std::get<int>(*call.arguments()));
        return result->Success();
      }
      if (method == "callVisible")
        return result->Success(Value(popup->Visible(std::get<int>(*call.arguments()))));
      if (method == "updateCall") {
        const auto& args = std::get<Map>(*call.arguments());
        popup->Update(std::get<int>(args.at(Value("id"))), Text(args.at(Value("body"))));
        return result->Success();
      }
      if (method == "showCall") {
        const auto& args = std::get<Map>(*call.arguments());
        auto card = ReadCard(args);
        if (!popup->Visible(card.id) && !AllowCallPopup()) {
          return result->Success(Value(false));
        }
        return result->Success(Value(popup->Show(std::move(card))));
      }
      if (method != "permission") return result->NotImplemented();
      const auto notifier = ToastNotificationManager::CreateToastNotifier(L"io.github.nyan233.airim");
      result->Success(Value(CanShowToast(notifier)));
    } catch (const winrt::hresult_error&) {
      result->Error("unavailable");
    } catch (const std::exception&) {
      result->Error("bad_call_notification");
    }
  });
}
