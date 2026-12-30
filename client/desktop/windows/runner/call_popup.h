#pragma once

#include <windows.h>

#include <cstdint>
#include <functional>
#include <string>
#include <vector>

// Fallback until the Flutter theme has been resolved (e.g. early startup).
struct CallColors {
  uint32_t surface = 0xff202729, ink = 0xffecf3f1, secondary = 0xffb2bfbe;
  uint32_t edge = 0xff323d3e, button = 0xff2c3537, hover = 0xff334141;
  uint32_t brand = 0xff5addad, danger = 0xffffb4ab;
};

// Owned by the existing Windows runner. No second engine or account session.
struct CallCard {
  struct Action {
    std::wstring label;
    std::string target;
    std::string kind;
  };

  int id = 0;
  std::wstring name;
  std::wstring detail;
  std::string open;
  std::vector<uint8_t> photo;
  std::vector<Action> actions;
  bool video = false;
  bool finished = false;
  bool ring = false;
  int64_t expires = 0;
};

class CallPopup {
 public:
  explicit CallPopup(HWND app, std::function<void(std::string)> activate);
  ~CallPopup();
  bool Show(CallCard card);
  bool Visible(int id) const;
  void Clear(int id);
  void Update(int id, const std::wstring& text);
  void SetColors(CallColors colors);

 private:
  static LRESULT CALLBACK Dispatch(HWND, UINT, WPARAM, LPARAM);
  LRESULT Message(UINT message, WPARAM wp, LPARAM lp);
  void Position();
  void Paint(HDC dc);
  int Hit(POINT point) const;
  void Hide();

  HWND app_;
  HWND window_ = nullptr;
  std::function<void(std::string)> activate_;
  CallCard card_;
  CallColors colors_;
  ULONG_PTR graphics_ = 0;
  float scale_ = 1;
  int hover_ = -1;
  int pressed_ = -1;
  bool sounding_ = false;
};
