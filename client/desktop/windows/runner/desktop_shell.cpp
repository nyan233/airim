#define NOMINMAX
#include <windows.h>
#include <shellapi.h>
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
HWND card{};
NOTIFYICONDATAW tray{};
std::wstring ringing;
UINT explorer;
constexpr UINT kTray = WM_APP + 8, kAction = WM_APP + 9;
constexpr auto kClass = L"AirIM.Core.Tray";
constexpr auto kCard = L"AirIM.Core.Ring";
const wchar_t* app_id = L"io.airim.desktop";
DWORD registration;
struct ToastActivation : winrt::implements<ToastActivation, INotificationActivationCallback> {
  HRESULT __stdcall Activate(LPCWSTR app, LPCWSTR args,
      const NOTIFICATION_USER_INPUT_DATA*, ULONG) noexcept override {
    if (!app || wcscmp(app, app_id) != 0) return E_INVALIDARG;
    // Legacy targets can only open the safe conversation list.
    callback(5, args && wcsnlen_s(args, 33) == 32 ? args : L"");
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
bool locked = false;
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

// The launch value is an opaque reference. The host checks the current
// account, membership and unread row again before performing navigation.
bool notify(const std::wstring& ref, const std::wstring& text) {
  if (!allowed()) return false;
  winrt::Windows::Data::Xml::Dom::XmlDocument xml;
  xml.LoadXml(L"<toast><visual><binding template='ToastGeneric'><text>AirIM</text>"
              L"<text/></binding></visual></toast>");
  xml.DocumentElement().SetAttribute(L"launch", ref);
  xml.GetElementsByTagName(L"text").Item(1).InnerText(locked ? L"收到新消息" : text);
  ToastNotification toast(xml);
  toast.Tag(ref.substr(0, 16));
  toast.Group(L"AirIM");
  if (!registration) toast.Activated([ref](auto&&, auto&&) { callback(5, ref.c_str()); });
  ToastNotificationManager::CreateToastNotifier(app_id).Show(toast);
  return true;
}

void silence() {
  if (card) DestroyWindow(card);
  card = nullptr;
  ringing.clear();
}

LRESULT CALLBACK incoming(HWND w, UINT m, WPARAM a, LPARAM b) {
  switch (m) {
    case WM_COMMAND:
      if (!locked && (LOWORD(a) == IDYES || LOWORD(a) == IDNO)) {
        callback(LOWORD(a) == IDYES ? 3 : 4, ringing.c_str());
      }
      return 0;
    case WM_CLOSE:
      // Dismissing this device does not reject on the other devices.
      silence();
      return 0;
    case WM_TIMER:
      if (!locked) MessageBeep(MB_ICONEXCLAMATION);
      return 0;
  }
  return DefWindowProcW(w, m, a, b);
}

bool ring(const std::wstring& ref, const std::wstring& title) {
  if (locked || !allowed()) return false;
  if (card && ringing == ref) return true;
  silence();
  RECT r{};
  SystemParametersInfoW(SPI_GETWORKAREA, 0, &r, 0);
  card = CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW, kCard, L"AirIM",
      WS_POPUP | WS_CAPTION | WS_SYSMENU, r.right - 360, r.bottom - 178,
      340, 158, nullptr, nullptr, GetModuleHandleW(nullptr), nullptr);
  if (!card) return false;
  ringing = ref;
  auto add = [](const wchar_t* cls, const wchar_t* name, int x, int y, int width, int id) {
    HWND child = CreateWindowW(cls, name, WS_CHILD | WS_VISIBLE | WS_TABSTOP,
          x, y, width, 36, card, reinterpret_cast<HMENU>(static_cast<INT_PTR>(id)),
          GetModuleHandleW(nullptr), nullptr);
    SendMessageW(child, WM_SETFONT, reinterpret_cast<WPARAM>(GetStockObject(DEFAULT_GUI_FONT)), TRUE);
    return child;
  };
  if (!add(L"STATIC", title.c_str(), 22, 18, 294, 0) ||
      !add(L"BUTTON", L"拒绝", 22, 63, 132, IDNO) ||
      !add(L"BUTTON", L"接听", 178, 63, 132, IDYES)) {
    silence();
    return false;
  }
  ShowWindow(card, SW_SHOWNOACTIVATE);
  MessageBeep(MB_ICONEXCLAMATION);
  SetTimer(card, 1, 3000, nullptr);
  return true;
}

struct Request {
  std::wstring ref, text;
  HANDLE done = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  LRESULT result{};
  ~Request() { if (done) CloseHandle(done); }
};

LRESULT CALLBACK dispatch(HWND w, UINT m, WPARAM a, LPARAM b) {
  if (explorer && m == explorer) {
    callback(9, install() ? L"ready" : nullptr);
    return 0;
  }
  switch (m) {
    case kAction: {
      auto& q = *reinterpret_cast<Request*>(b);
      // WinRT activation can require a COM call out of this STA. A
      // cross-thread SendMessage would keep the STA in a synchronous send.
      q.result = [&]() -> LRESULT {
      try {
        switch (a) {
          case 0: PostQuitMessage(0); return TRUE;
          case 1: return notify(q.ref, q.text);
          case 2:
            ToastNotificationManager::History().Remove(q.ref.substr(0, 16), L"AirIM", app_id);
            return TRUE;
          case 3: return ring(q.ref, q.text);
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
              if (item.Group() == L"AirIM" && item.Tag() == q.ref.substr(0, 16)) return TRUE;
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
                                              const wchar_t* text) {
  Request q{ref, text};
  HWND window = sink.load();
  if (!window) return 0;
  if (!q.done || !PostMessageW(window, kAction, kind, reinterpret_cast<LPARAM>(&q))) return 0;
  WaitForSingleObject(q.done, INFINITE);
  return static_cast<int>(q.result);
}

extern "C" __declspec(dllexport) void AirimLoop(Callback cb, uintptr_t enableCom) {
  callback = cb;
  winrt::init_apartment(winrt::apartment_type::single_threaded);
  SetCurrentProcessExplicitAppUserModelID(app_id);
  auto instance = GetModuleHandleW(nullptr);
  WNDCLASSW cls{};
  cls.hInstance = instance;
  cls.lpszClassName = kClass;
  cls.lpfnWndProc = dispatch;
  RegisterClassW(&cls);
  cls.lpszClassName = kCard;
  cls.hCursor = LoadCursor(nullptr, IDC_ARROW);
  cls.hbrBackground = GetSysColorBrush(COLOR_WINDOW);
  cls.lpfnWndProc = incoming;
  RegisterClassW(&cls);
  explorer = RegisterWindowMessageW(L"TaskbarCreated");
  HWND w = CreateWindowW(kClass, L"AirIM Core", WS_OVERLAPPED, 0, 0, 0, 0,
                          nullptr, nullptr, instance, nullptr);
  if (!w) { callback(0, nullptr); return; }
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
  Shell_NotifyIconW(NIM_DELETE, &tray);
  if (registration) CoRevokeClassObject(registration);
  WTSUnRegisterSessionNotification(w);
  DestroyWindow(w);
  winrt::uninit_apartment();
}
