#include "call_popup.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <memory>
#include <utility>

#include <mmsystem.h>
#include <shlwapi.h>
#include <windowsx.h>
#include <wrl/client.h>
// GDI+ headers in older Windows SDKs expect unqualified min and max.
using std::max;
using std::min;
#include <gdiplus.h>

#include "resource.h"

namespace {
using namespace Gdiplus;
constexpr wchar_t kClass[] = L"AirIM.CallPopup";
constexpr int kWidth = 365, kHeight = 176, kShort = 111;
constexpr int kBody = 0, kClose = 1, kFirstButton = 2;
constexpr int kLeft = 15, kTop = 116, kButtonHeight = 44, kGap = 8;

RectF Button(int index, size_t count) {
  const float width = count == 1 ? kWidth - 2 * kLeft : (kWidth - 2 * kLeft - kGap) / 2.f;
  return RectF(kLeft + index * (width + kGap), kTop, width, kButtonHeight);
}

void Rounded(Graphics& g, RectF r, float radius, Color fill, Color edge) {
  const float d = radius * 2;
  GraphicsPath outline;
  outline.AddArc(r.X, r.Y, d, d, 180, 90);
  outline.AddArc(r.GetRight() - d, r.Y, d, d, 270, 90);
  outline.AddArc(r.GetRight() - d, r.GetBottom() - d, d, d, 0, 90);
  outline.AddArc(r.X, r.GetBottom() - d, d, d, 90, 90);
  outline.CloseFigure();
  SolidBrush brush(fill);
  Pen pen(edge, 1.f);
  g.FillPath(&brush, &outline);
  g.DrawPath(&pen, &outline);
}

void Label(Graphics& g, const std::wstring& value, RectF rect, float size, Color color,
           bool bold = false, bool center = false) {
  Font font(L"Microsoft YaHei UI", size, bold ? FontStyleBold : FontStyleRegular, UnitPixel);
  Font fallback(L"Segoe UI", size, bold ? FontStyleBold : FontStyleRegular, UnitPixel);
  StringFormat format(StringFormatFlagsNoWrap);
  format.SetLineAlignment(StringAlignmentCenter);
  format.SetAlignment(center ? StringAlignmentCenter : StringAlignmentNear);
  format.SetTrimming(StringTrimmingEllipsisCharacter);
  SolidBrush brush(color);
  g.DrawString(value.c_str(), -1, font.IsAvailable() ? &font : &fallback, rect, &format,
               &brush);
}

// The same handset in the incoming and in-call controls.
void Glyph(Graphics& g, float x, float y, float size, Color color, bool down,
           bool video = false) {
  auto saved = g.Save();
  g.TranslateTransform(x + size / 2, y + size / 2);
  g.ScaleTransform(size / 24.f, size / 24.f);
  SolidBrush brush(color);
  if (video) {
    Pen pen(color, 2.f);
    g.DrawRectangle(&pen, -10, -6, 13, 12);
    const Point points[] = {{3, -2}, {10, -6}, {10, 6}, {3, 2}};
    g.DrawLines(&pen, points, 4);
  } else {
    if (!down) g.RotateTransform(-135.f);
    GraphicsPath path;
    path.AddBezier(-12, 1, -8, -6, 8, -6, 12, 1);
    path.AddLine(12, 1, 9, 5);
    path.AddLine(9, 5, 4, 2);
    path.AddLine(4, 2, 4, -1);
    path.AddBezier(4, -1, 2, -2, -2, -2, -4, -1);
    path.AddLine(-4, -1, -4, 2);
    path.AddLine(-4, 2, -9, 5);
    path.CloseFigure();
    g.FillPath(&brush, &path);
  }
  g.Restore(saved);
}

void Portrait(Graphics& g, const CallCard& card, RectF rect) {
  GraphicsPath circle;
  circle.AddEllipse(rect);
  const auto saved = g.Save();
  g.SetClip(&circle);
  Microsoft::WRL::ComPtr<IStream> stream;
  if (!card.photo.empty()) {
    stream.Attach(SHCreateMemStream(card.photo.data(), static_cast<UINT>(card.photo.size())));
  }
  bool drawn = false;
  if (stream) {
    Bitmap image(stream.Get());
    if (image.GetLastStatus() == Ok && image.GetHeight() && image.GetWidth()) {
      const float side = static_cast<float>(min(image.GetWidth(), image.GetHeight()));
      drawn = g.DrawImage(&image, rect, (image.GetWidth() - side) / 2,
                          (image.GetHeight() - side) / 2, side, side, UnitPixel) == Ok;
    }
  }
  if (!drawn) {
    SolidBrush mint(Color(0xff127f66));
    g.FillEllipse(&mint, rect);
    const size_t letters = !card.name.empty() && IS_HIGH_SURROGATE(card.name.front()) ? 2 : 1;
    Label(g, card.name.substr(0, letters), rect, 21, Color::White, true, true);
  }
  g.Restore(saved);
}

int64_t Now() {
  using namespace std::chrono;
  return duration_cast<milliseconds>(system_clock::now().time_since_epoch()).count();
}
}  // namespace

CallPopup::CallPopup(HWND app, std::function<void(std::string)> activate)
    : app_(app), activate_(std::move(activate)) {}

CallPopup::~CallPopup() {
  Hide();
  if (window_) DestroyWindow(window_);
  if (graphics_) Gdiplus::GdiplusShutdown(graphics_);
}

bool CallPopup::Show(CallCard card) {
  if (!graphics_) {
    Gdiplus::GdiplusStartupInput options;
    if (Gdiplus::GdiplusStartup(&graphics_, &options, nullptr) != Gdiplus::Ok) return false;
  }
  if (!window_) {
    WNDCLASSW wc{};
    wc.hInstance = GetModuleHandleW(nullptr);
    wc.lpszClassName = kClass;
    wc.lpfnWndProc = Dispatch;
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    wc.style = CS_DROPSHADOW;
    if (!RegisterClassW(&wc) && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) return false;
    // A minimized owner would hide the popup as well. Keep this an independent
    // tool window and release it with the runner's messenger.
    if (!CreateWindowExW(WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST, kClass, L"AirIM",
                         WS_POPUP, 0, 0, 1, 1, nullptr, nullptr, wc.hInstance, this))
      return false;
  }
  if (sounding_) PlaySoundW(nullptr, nullptr, 0);
  sounding_ = false;
  pressed_ = hover_ = -1;
  card_ = std::move(card);
  SetWindowTextW(window_, (L"AirIM - " + card_.detail).c_str());
  KillTimer(window_, 1);
  if (card_.expires) {
    const auto remaining = card_.expires - Now();
    if (remaining <= 0) {
      Hide();
      return true;
    }
    SetTimer(window_, 1, static_cast<UINT>(min<int64_t>(remaining, 30000)), nullptr);
  }
  Position();
  InvalidateRect(window_, nullptr, FALSE);
  if (card_.ring) {
    sounding_ =
        PlaySoundW(L"Notification.Looping.Call", nullptr,
                   SND_ASYNC | SND_ALIAS | SND_LOOP | SND_NODEFAULT | SND_SYSTEM) != FALSE;
  }
  return true;
}

void CallPopup::Position() {
  MONITORINFO info{sizeof(MONITORINFO)};
  GetMonitorInfoW(MonitorFromWindow(app_, MONITOR_DEFAULTTONEAREST), &info);
  const auto& area = info.rcWork;
  const auto dpi = GetDpiForWindow(app_);
  scale_ = (dpi ? dpi : 96) / 96.f;
  const int width = lround(kWidth * scale_);
  const int height = lround((card_.actions.empty() ? kShort : kHeight) * scale_);
  const int margin = lround(14 * scale_), diameter = lround(20 * scale_);
  HRGN clip = CreateRoundRectRgn(0, 0, width + 1, height + 1, diameter, diameter);
  if (!SetWindowRgn(window_, clip, FALSE)) DeleteObject(clip);
  SetWindowPos(window_, HWND_TOPMOST, area.right - width - margin,
               area.bottom - height - margin, width, height, SWP_SHOWWINDOW | SWP_NOACTIVATE);
}

bool CallPopup::Visible(int id) const {
  return window_ && card_.id == id && IsWindowVisible(window_);
}

void CallPopup::Clear(int id) {
  if (!id || card_.id == id) Hide();
}

void CallPopup::Hide() {
  if (!window_) return;
  if (sounding_) PlaySoundW(nullptr, nullptr, 0);
  sounding_ = false;
  KillTimer(window_, 1);
  ShowWindow(window_, SW_HIDE);
  card_ = {};
  SetWindowTextW(window_, L"AirIM");
}

void CallPopup::Update(int id, const std::wstring& text) {
  if (!Visible(id)) return;
  card_.detail = text;
  InvalidateRect(window_, nullptr, FALSE);
}

void CallPopup::SetColors(CallColors colors) {
  colors_ = colors;
  // Repaint in place. A theme change must not re-alert or reopen a closed card.
  if (window_ && IsWindowVisible(window_)) InvalidateRect(window_, nullptr, FALSE);
}

void CallPopup::Paint(HDC dc) {
  using namespace Gdiplus;
  RECT bounds{};
  GetClientRect(window_, &bounds);
  Bitmap image(bounds.right, bounds.bottom, PixelFormat32bppPARGB);
  {
    Graphics g(&image);
    g.ScaleTransform(scale_, scale_);
    g.SetSmoothingMode(SmoothingModeAntiAlias);
    g.SetInterpolationMode(InterpolationModeHighQualityBicubic);
    g.SetTextRenderingHint(TextRenderingHintClearTypeGridFit);
    const Color bg(colors_.surface), ink(colors_.ink), detail(colors_.secondary);
    g.Clear(bg);
    const float height = static_cast<float>(card_.actions.empty() ? kShort : kHeight);
    Rounded(g, RectF(.5f, .5f, kWidth - 1.f, height - 1.f), 10, bg, Color(colors_.edge));
    // This source is linked into both the runner and the resident shell.
    HMODULE module = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                       GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, kClass, &module);
    auto icon = LoadIconW(module, MAKEINTRESOURCEW(IDI_APP_ICON));
    if (icon) {
      Bitmap logo(icon);
      g.DrawImage(&logo, Rect(15, 15, 18, 18));
    }
    Label(g, L"AirIM", RectF(38, 10, 140, 28), 12, ink, true);
    if (hover_ == kClose) {
      Rounded(g, RectF(321, 5, 38, 36), 6, Color(colors_.hover), Color(colors_.hover));
    }
    Pen close(detail, 1.4f);
    g.DrawLine(&close, 336, 19, 344, 27);
    g.DrawLine(&close, 344, 19, 336, 27);

    const bool shortCard = card_.actions.empty();
    const float side = shortCard ? 42.f : 50.f;
    const float left = kLeft + side + 13.f;
    Portrait(g, card_, RectF(kLeft, 49, side, side));
    Label(g, card_.name, RectF(left - 2, 46, kWidth - left - 12, 25), shortCard ? 15.f : 16.f,
          ink, true);
    Glyph(g, left, 77, 15, detail, false, card_.video);
    Label(g, card_.detail, RectF(left + 19, 72, kWidth - left - 29, 24), 14, detail);

    for (int i = 0; i < static_cast<int>(card_.actions.size()); i++) {
      const auto& a = card_.actions[i];
      const auto rect = Button(i, card_.actions.size());
      const bool hot = hover_ == kFirstButton + i;
      Rounded(g, rect, 6, Color(hot ? colors_.hover : colors_.button), Color(colors_.edge));
      const bool down = a.kind != "answer" && a.kind != "open";
      const Color tint = down ? Color(colors_.danger)
                              : a.kind == "answer" ? Color(colors_.brand) : ink;
      Font font(L"Microsoft YaHei UI", 14, FontStyleRegular, UnitPixel);
      RectF measure;
      g.MeasureString(a.label.c_str(), -1, &font, PointF(0, 0), &measure);
      const float textWidth = min(rect.Width - 36.f, measure.Width);
      const float iconX = rect.X + (rect.Width - textWidth - 24.f) / 2;
      Glyph(g, iconX, rect.Y + 13, 18, tint, down, card_.video && a.kind == "answer");
      Label(g, a.label, RectF(iconX + 24, rect.Y, textWidth + 1, rect.Height), 14,
            ink, false, true);
    }
  }
  Graphics(dc).DrawImage(&image, 0, 0);
}

int CallPopup::Hit(POINT pt) const {
  const float x = pt.x / scale_, y = pt.y / scale_;
  if (x >= 318 && y <= 43) return kClose;
  for (int i = 0; i < static_cast<int>(card_.actions.size()); i++) {
    if (Button(i, card_.actions.size()).Contains(x, y)) return kFirstButton + i;
  }
  return !card_.finished && x >= 0 && x < kWidth && y >= 0 && y <= 105 ? kBody : -1;
}

LRESULT CALLBACK CallPopup::Dispatch(HWND hwnd, UINT message, WPARAM wp, LPARAM lp) {
  auto self = reinterpret_cast<CallPopup*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
  if (message == WM_NCCREATE) {
    self = static_cast<CallPopup*>(reinterpret_cast<CREATESTRUCTW*>(lp)->lpCreateParams);
    self->window_ = hwnd;
    SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
  }
  return self ? self->Message(message, wp, lp) : DefWindowProcW(hwnd, message, wp, lp);
}

LRESULT CallPopup::Message(UINT message, WPARAM wp, LPARAM lp) {
  const POINT point{GET_X_LPARAM(lp), GET_Y_LPARAM(lp)};
  switch (message) {
    case WM_PAINT: {
      PAINTSTRUCT ps{};
      auto dc = BeginPaint(window_, &ps);
      Paint(dc);
      EndPaint(window_, &ps);
      return 0;
    }
    case WM_PRINTCLIENT:
      Paint(reinterpret_cast<HDC>(wp));
      return 0;
    case WM_MOUSEACTIVATE:
      return MA_NOACTIVATE;
    case WM_MOUSEMOVE: {
      TRACKMOUSEEVENT track{sizeof(track), TME_LEAVE, window_, 0};
      TrackMouseEvent(&track);
      const auto target = Hit(point);
      SetCursor(LoadCursor(nullptr, target < 0 ? IDC_ARROW : IDC_HAND));
      if (hover_ != target) {
        hover_ = target;
        InvalidateRect(window_, nullptr, FALSE);
      }
      return 0;
    }
    case WM_MOUSELEAVE:
      hover_ = -1;
      InvalidateRect(window_, nullptr, FALSE);
      return 0;
    case WM_LBUTTONDOWN:
      pressed_ = Hit(point);
      SetCapture(window_);
      return 0;
    case WM_LBUTTONUP: {
      const int hit = std::exchange(pressed_, -1);
      ReleaseCapture();
      if (hit < 0 || hit != Hit(point)) return 0;
      if (hit == kClose) {
        Hide();
      } else {
        activate_(hit == kBody ? card_.open : card_.actions[hit - kFirstButton].target);
      }
      return 0;
    }
    case WM_CAPTURECHANGED:
      pressed_ = -1;
      return 0;
    case WM_DISPLAYCHANGE:
    case WM_SETTINGCHANGE:
      if (IsWindowVisible(window_)) Position();
      break;
    case WM_TIMER:
      if (wp == 1 && card_.expires && Now() >= card_.expires) Hide();
      return 0;
    case WM_CLOSE:
      Hide();
      return 0;
  }
  return DefWindowProcW(window_, message, wp, lp);
}
