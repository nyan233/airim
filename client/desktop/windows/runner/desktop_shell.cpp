#define NOMINMAX
#include <windows.h>
#include <shellapi.h>
#include <shlwapi.h>
#include <memory>
#include <chrono>
#include <vector>
#include <algorithm>
#include "call_popup.h"
#include <NotificationActivationCallback.h>
#include <shobjidl.h>
#include <wtsapi32.h>
#include <winrt/Windows.Data.Xml.Dom.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.UI.Notifications.h>
#include <atomic>
#include <string>

namespace {
using namespace winrt::Windows::UI::Notifications;
using Callback = uintptr_t(WINAPI*)(uintptr_t, const wchar_t*);
Callback callback;
std::atomic<HWND> sink{};
std::unique_ptr<CallPopup> popup;
std::wstring fallback;
std::atomic<bool> locked{false};
constexpr int kCallId = 1; // Only one authorized call on the current device.
enum class Stage : unsigned { Incoming, Answering, Outgoing, Connecting, Ongoing, Finished };
struct Request {
  std::wstring ref, text, title, photo;
  uintptr_t flags;
  int64_t expires;
  HANDLE done = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  LRESULT result{};
  ~Request() { if (done) CloseHandle(done); }
  bool english() const { return (flags & 1) != 0; }
  bool video() const { return (flags & 2) != 0; }
  Stage stage() const { return static_cast<Stage>(flags >> 8); }
};
std::atomic<Request*> activeRequest{};
NOTIFYICONDATAW tray{};
std::wstring ringing;
UINT explorer;
constexpr UINT kTray = WM_APP + 8, kAction = WM_APP + 9;
constexpr auto kClass = L"AirIM.Core.Tray";
void activate(const std::wstring& ref) {
  if (ref.size() == 34 && ref[1] == L'/') {
    if (locked) return;
    const int action = ref[0] == L'a' ? 3 : ref[0] == L'r' ? 4 :
                       ref[0] == L'e' ? 10 : ref[0] == L'o' ? 7 : 0;
    if (action) callback(action, ref.c_str() + 2);
    return;
  }
  callback(5, ref.size() == 32 ? ref.c_str() : L"");
}
const wchar_t* app_id = L"io.airim.desktop";
DWORD registration;
struct ToastActivation : winrt::implements<ToastActivation, INotificationActivationCallback> {
  HRESULT __stdcall Activate(LPCWSTR app, LPCWSTR args,
      const NOTIFICATION_USER_INPUT_DATA*, ULONG) noexcept override {
    if (!app || wcscmp(app, app_id) != 0) return E_INVALIDARG;
    // Legacy targets can only open the safe conversation list.
    try { activate(args && wcsnlen_s(args, 35) < 35 ? args : L""); }
    catch (...) { return winrt::to_hresult(); }
    return S_OK;
  }
};
struct ToastFactory : winrt::implements<ToastFactory, IClassFactory> {
  HRESULT __stdcall CreateInstance(IUnknown* outer, REFIID iid, void** result) noexcept override {
    if (outer) return CLASS_E_NOAGGREGATION;
    try {
      return winrt::make_self<ToastActivation>()->QueryInterface(iid, result);
    } catch (...) { return winrt::to_hresult(); }
  }
  HRESULT __stdcall LockServer(BOOL) noexcept override { return S_OK; }
};
bool installed = false;

bool install() {
  tray.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE;
  installed = Shell_NotifyIconW(NIM_ADD, &tray) || Shell_NotifyIconW(NIM_MODIFY, &tray);
  return installed;
}

bool allowed() {
  try {
    return ToastNotificationManager::CreateToastNotifier(app_id).Setting() ==
           NotificationSetting::Enabled;
  } catch (winrt::hresult_error const& e) {
    return e.code().value == HRESULT_FROM_WIN32(ERROR_NOT_FOUND);
  }
}

// Match main's native card selection. Windows handles focus assist,
// high-contrast themes and screen readers through the system template.
bool allowPopup() {
  QUERY_USER_NOTIFICATION_STATE state{};
  if (FAILED(SHQueryUserNotificationState(&state)) || state != QUNS_ACCEPTS_NOTIFICATIONS)
    return false;
  HIGHCONTRASTW contrast{sizeof(contrast)};
  BOOL reader = FALSE;
  SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(contrast), &contrast, 0);
  SystemParametersInfoW(SPI_GETSCREENREADER, 0, &reader, 0);
  if (reader || (contrast.dwFlags & HCF_HIGHCONTRASTON)) return false;
  const auto mode = ToastNotificationManager::GetDefault().try_as<IToastNotificationManagerForUser3>();
  return !mode || mode.NotificationMode() == ToastNotificationMode::Unrestricted;
}

void removeToast(const std::wstring& ref) {
  ToastNotificationManager::History().Remove(ref.substr(0, 16), L"AirIM", app_id);
}

void silence() {
  if (popup) popup->Clear(kCallId);
  if (!fallback.empty()) {
    try { removeToast(fallback); } catch (...) {}
    fallback.clear();
  }
  ringing.clear();
}

std::vector<uint8_t> portrait(const std::wstring& path) {
  if (path.empty()) return {};
  HANDLE file = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE,
                            nullptr, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, nullptr);
  if (file == INVALID_HANDLE_VALUE) return {};
  BY_HANDLE_FILE_INFORMATION info{};
  std::vector<uint8_t> bytes;
  if (GetFileInformationByHandle(file, &info) && !(info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) &&
      !info.nFileSizeHigh && info.nFileSizeLow && info.nFileSizeLow <= 1024 * 1024) {
    bytes.resize(info.nFileSizeLow);
    DWORD read{};
    if (!ReadFile(file, bytes.data(), info.nFileSizeLow, &read, nullptr) || read != bytes.size())
      bytes.clear();
  }
  CloseHandle(file);
  return bytes;
}

void showToast(const Request& q, const CallCard* call = nullptr) {
  using namespace winrt::Windows::Data::Xml::Dom;
  XmlDocument xml;
  xml.LoadXml(L"<toast><visual><binding template='ToastGeneric'><text/><text/></binding></visual></toast>");
  const auto root = xml.DocumentElement();
  root.SetAttribute(L"launch", call ? L"o/" + q.ref : q.ref);
  std::wstring title = locked ? L"AirIM" : q.title;
  std::wstring body = locked ? (q.english() ? L"New message" : L"收到新消息") : q.text;
  xml.GetElementsByTagName(L"text").Item(0).InnerText(title);
  xml.GetElementsByTagName(L"text").Item(1).InnerText(body);
  if (!locked && !q.photo.empty()) {
    wchar_t url[4096]{};
    DWORD size = ARRAYSIZE(url);
    if (SUCCEEDED(UrlCreateFromPathW(q.photo.c_str(), url, &size, 0))) {
      auto image = xml.CreateElement(L"image");
      image.SetAttribute(L"src", url);
      image.SetAttribute(L"placement", L"appLogoOverride");
      image.SetAttribute(L"hint-crop", L"circle");
      xml.GetElementsByTagName(L"binding").Item(0).AppendChild(image);
    }
  }
  if (call) {
    if (call->ring) root.SetAttribute(L"scenario", L"incomingCall");
    else {
      auto audio = xml.CreateElement(L"audio");
      audio.SetAttribute(L"silent", L"true");
      root.AppendChild(audio);
    }
    if (!call->actions.empty()) {
      auto actions = xml.CreateElement(L"actions");
      for (const auto& a : call->actions) {
        auto button = xml.CreateElement(L"action");
        button.SetAttribute(L"content", a.label);
        button.SetAttribute(L"arguments", winrt::to_hstring(a.target));
        actions.AppendChild(button);
      }
      root.AppendChild(actions);
    }
  }
  ToastNotification toast(xml);
  toast.Tag(q.ref.substr(0, 16));
  toast.Group(L"AirIM");
  if (call && call->expires > 0) {
    auto expiry = std::chrono::system_clock::time_point(std::chrono::milliseconds(call->expires));
    toast.ExpirationTime(winrt::box_value(winrt::clock::from_sys(expiry))
      .as<winrt::Windows::Foundation::IReference<winrt::Windows::Foundation::DateTime>>());
  }
  if (!registration) {
    toast.Activated([](auto&&, auto&& args) {
      if (auto event = args.template try_as<ToastActivatedEventArgs>()) activate(event.Arguments().c_str());
    });
  }
  ToastNotificationManager::CreateToastNotifier(app_id).Show(toast);
}

bool showCard(const Request& q) {
  if (locked || !allowed() || !popup) return false;
  const bool same = q.ref == ringing;
  const bool finished = q.stage() == Stage::Finished;
  // Never resurrect a card that the user already dismissed.
  if (finished && (!same || !popup->Visible(kCallId))) {
    if (same) silence();
    return false;
  }
  if (!same) silence();
  CallCard card;
  card.id = kCallId;
  card.name = q.title;
  card.detail = q.text;
  card.video = q.video();
  card.expires = q.expires;
  card.finished = finished;
  card.ring = q.stage() == Stage::Incoming;
  const auto ref = winrt::to_string(winrt::hstring(q.ref));
  card.open = "o/" + ref;
  const bool en = q.english();
  switch (q.stage()) {
    case Stage::Incoming:
      card.actions = {{en ? L"Decline" : L"拒接", "r/" + ref, "reject"},
                      {en ? L"Answer" : L"接听", "a/" + ref, "answer"}};
      break;
    case Stage::Outgoing:
      card.actions = {{en ? L"Cancel call" : L"取消呼叫", "e/" + ref, "cancel"}};
      break;
    case Stage::Connecting:
    case Stage::Ongoing:
      card.actions = {{en ? L"Return to call" : L"返回通话", card.open, "open"},
                      {en ? L"Hang up" : L"挂断", "e/" + ref, "hangup"}};
      break;
    default: break;
  }
  if ((same && popup->Visible(kCallId)) || (fallback.empty() && allowPopup())) {
    CallColors colors;
    if (!(q.flags & 4)) {
      colors = {0xffffffff, 0xff1a2426, 0xff59656a, 0xffe8edec,
                0xfff3f5f6, 0xffeef2f2, 0xff07865f, 0xffba1a1a};
    }
    popup->SetColors(colors);
    card.photo = portrait(q.photo);
    if (popup->Show(card) && popup->Visible(kCallId)) {
      ringing = q.ref;
      return true;
    }
  }
  if (finished) return false;
  showToast(q, &card);
  ringing = fallback = q.ref;
  return true;
}

LRESULT CALLBACK dispatch(HWND w, UINT m, WPARAM a, LPARAM b) {
  if (explorer && m == explorer) {
    callback(9, install() ? L"ready" : nullptr);
    return 0;
  }
  switch (m) {
    case kAction: {
      auto request = reinterpret_cast<Request*>(b);
      if (!request || !activeRequest.compare_exchange_strong(request, nullptr)) return 0;
      auto& q = *request;
      // WinRT activation can require a COM call out of this STA. A
      // cross-thread SendMessage would keep the STA in a synchronous send.
      q.result = [&]() -> LRESULT {
      try {
        switch (a) {
          case 0: PostQuitMessage(0); return TRUE;
          case 1:
            if (!allowed()) return FALSE;
            showToast(q);
            return TRUE;
          case 2:
            ToastNotificationManager::History().Remove(q.ref.substr(0, 16), L"AirIM", app_id);
            return TRUE;
          case 3: return showCard(q);
          case 9:
            if (q.ref == ringing && popup) popup->Update(kCallId, q.text);
            return TRUE;
          case 4: if (q.ref == ringing) silence(); return TRUE;
          case 5:
            tray.uFlags = NIF_TIP;
            wcscpy_s(tray.szTip, q.text.c_str());
            return Shell_NotifyIconW(NIM_MODIFY, &tray);
          case 6: return allowed();
          case 8:
            try {
              return 1 + static_cast<int>(ToastNotificationManager::CreateToastNotifier(app_id).Setting());
            } catch (winrt::hresult_error const& e) {
              return e.code().value;
            }
          case 7:
            for (const auto& item : ToastNotificationManager::History().GetHistory(app_id)) {
              if (item.Group() == L"AirIM" && item.Tag() == q.ref.substr(0, 16)) {
                if (q.text.empty()) return TRUE;
                const auto fields = item.Content().GetElementsByTagName(L"text");
                return fields.Length() >= 2 && fields.Item(0).InnerText() == q.title &&
                       fields.Item(1).InnerText() == q.text;
              }
            }
            return FALSE;
        }
      } catch (...) { return FALSE; }
      return FALSE;
      }();
      SetEvent(q.done);
      return 0;
    }
    case WM_TIMER:
      if (!installed && install()) callback(9, L"ready");
      break;
    case WM_POWERBROADCAST:
      if (a == PBT_APMRESUMEAUTOMATIC) callback(8, nullptr);
      break;
    case WM_WTSSESSION_CHANGE:
      if (a == WTS_SESSION_LOCK) { locked = true; silence(); }
      if (a == WTS_SESSION_UNLOCK) { locked = false; callback(8, nullptr); }
      break;
    case WM_ENDSESSION:
      if (a) callback(2, nullptr);
      break;
    case kTray:
      if (b == WM_LBUTTONUP || b == NIN_KEYSELECT) callback(1, nullptr);
      if (b == WM_RBUTTONUP) {
        POINT pt{};
        GetCursorPos(&pt);
        auto menu = CreatePopupMenu();
        AppendMenuW(menu, MF_STRING, 1, L"打开 AirIM");
        AppendMenuW(menu, MF_STRING, 7, L"返回通话");
        AppendMenuW(menu, MF_STRING, 6, L"通知设置");
        AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
        AppendMenuW(menu, MF_STRING, 2, L"退出 AirIM");
        SetForegroundWindow(w);
        int choice = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, pt.x, pt.y, 0, w, nullptr);
        DestroyMenu(menu);
        if (choice) callback(choice, nullptr);
      }
      return 0;
    case WM_CLOSE: callback(2, nullptr); return 0;
  }
  return DefWindowProcW(w, m, a, b);
}
}  // namespace

extern "C" __declspec(dllexport) int AirimPost(uintptr_t kind, const wchar_t* ref,
                                              const wchar_t* text, const wchar_t* title,
                                              const wchar_t* photo, uintptr_t flags, int64_t expires) {
  Request q{ref, text, title, photo, flags, expires};
  HWND window = sink.load();
  if (!window) return 0;
  if (!q.done) return 0;
  activeRequest.store(&q);
  if (!PostMessageW(window, kAction, kind, reinterpret_cast<LPARAM>(&q))) {
    activeRequest.store(nullptr);
    return 0;
  }
  WaitForSingleObject(q.done, INFINITE);
  return static_cast<int>(q.result);
}

extern "C" __declspec(dllexport) void AirimLoop(Callback cb, uintptr_t enableCom) {
  callback = cb;
  SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  winrt::init_apartment(winrt::apartment_type::single_threaded);
  SetCurrentProcessExplicitAppUserModelID(app_id);
  auto instance = GetModuleHandleW(nullptr);
  WNDCLASSW cls{};
  cls.hInstance = instance;
  cls.lpszClassName = kClass;
  cls.lpfnWndProc = dispatch;
  RegisterClassW(&cls);
  explorer = RegisterWindowMessageW(L"TaskbarCreated");
  HWND w = CreateWindowW(kClass, L"AirIM Core", WS_OVERLAPPED, 0, 0, 0, 0,
                          nullptr, nullptr, instance, nullptr);
  if (!w) { callback(0, nullptr); return; }
  popup = std::make_unique<CallPopup>(w, [](const std::string& target) {
    activate(std::wstring(target.begin(), target.end()));
  });
  sink.store(w);
  if (enableCom) {
    CLSID id{};
    CLSIDFromString(L"{9db33c52-eeed-4668-bbc9-8713c9297e27}", &id);
    auto factory = winrt::make_self<ToastFactory>();
    CoRegisterClassObject(id, static_cast<IClassFactory*>(factory.get()), CLSCTX_LOCAL_SERVER,
                          REGCLS_MULTIPLEUSE, &registration);
  }
  WTSRegisterSessionNotification(w, NOTIFY_FOR_THIS_SESSION);
  tray.cbSize = sizeof(tray);
  tray.hWnd = w;
  tray.uID = 1;
  tray.uCallbackMessage = kTray;
  tray.hIcon = ExtractIconW(instance, L"airim_desktop.exe", 0);
  if (!tray.hIcon) tray.hIcon = LoadIcon(nullptr, IDI_APPLICATION);
  wcscpy_s(tray.szTip, L"AirIM");
  SetTimer(w, 1, 10000, nullptr);
  callback(0, install() ? L"ready" : nullptr);
  MSG msg{};
  while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
    TranslateMessage(&msg);
    DispatchMessageW(&msg);
  }
  sink.store(nullptr);
  silence();
  popup.reset();
  Shell_NotifyIconW(NIM_DELETE, &tray);
  if (registration) CoRevokeClassObject(registration);
  WTSUnRegisterSessionNotification(w);
  DestroyWindow(w);
  winrt::uninit_apartment();
}
