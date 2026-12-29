#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <cstring>
#include <optional>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Puts an image on the clipboard (the reader's clips): as a 32-bit bitmap
// with alpha (CF_DIBV5, from |rgba|: |width| x |height| pixels, straight
// alpha, top row first), which every app reads, Windows deriving the older
// bitmap formats from it; and as "PNG" (|png|), which browsers, chat apps
// and Office take first. False when the clipboard can't be had.
bool CopyImage(HWND owner, const std::vector<uint8_t>& png, int width, int height, const std::vector<uint8_t>& rgba) {
  const size_t row = static_cast<size_t>(width) * 4;
  if (width <= 0 || height <= 0 || rgba.size() != row * height) return false;
  HGLOBAL dib = GlobalAlloc(GMEM_MOVEABLE, sizeof(BITMAPV5HEADER) + rgba.size());
  if (dib == nullptr) return false;
  auto* header = static_cast<BITMAPV5HEADER*>(GlobalLock(dib));
  ZeroMemory(header, sizeof(BITMAPV5HEADER));
  header->bV5Size = sizeof(BITMAPV5HEADER);
  header->bV5Width = width;
  header->bV5Height = height;  // bottom row first, as most readers expect
  header->bV5Planes = 1;
  header->bV5BitCount = 32;
  header->bV5Compression = BI_BITFIELDS;
  header->bV5SizeImage = static_cast<DWORD>(rgba.size());
  header->bV5RedMask = 0x00FF0000;
  header->bV5GreenMask = 0x0000FF00;
  header->bV5BlueMask = 0x000000FF;
  header->bV5AlphaMask = 0xFF000000;
  header->bV5CSType = LCS_sRGB;
  header->bV5Intent = LCS_GM_IMAGES;
  auto* pixels = reinterpret_cast<uint8_t*>(header + 1);
  for (int y = 0; y < height; y++) {
    const uint8_t* from = rgba.data() + row * y;
    uint8_t* to = pixels + row * (height - 1 - y);
    for (int x = 0; x < width; x++, from += 4, to += 4) {
      to[0] = from[2];  // blue
      to[1] = from[1];
      to[2] = from[0];  // red
      to[3] = from[3];
    }
  }
  GlobalUnlock(dib);

  HGLOBAL encoded = png.empty() ? nullptr : GlobalAlloc(GMEM_MOVEABLE, png.size());
  if (encoded != nullptr) {
    std::memcpy(GlobalLock(encoded), png.data(), png.size());
    GlobalUnlock(encoded);
  }
  if (!OpenClipboard(owner)) {
    GlobalFree(dib);
    if (encoded != nullptr) GlobalFree(encoded);
    return false;
  }
  EmptyClipboard();
  // The clipboard owns what it takes; what it refuses is ours to free.
  const bool copied = SetClipboardData(CF_DIBV5, dib) != nullptr;
  if (!copied) GlobalFree(dib);
  if (encoded != nullptr && SetClipboardData(RegisterClipboardFormatW(L"PNG"), encoded) == nullptr) GlobalFree(encoded);
  CloseClipboard();
  return copied;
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

  device_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "comiccatcher/device",
      &flutter::StandardMethodCodec::GetInstance());
  device_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "copyImage") {
      result->NotImplemented();
      return;
    }
    // {png, width, height, rgba}: see lib/data/platform/clipboard_image.dart.
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    auto get = [args](const char* key) -> const flutter::EncodableValue* {
      if (args == nullptr) return nullptr;
      const auto found = args->find(flutter::EncodableValue(key));
      return found == args->end() ? nullptr : &found->second;
    };
    const auto* png = get("png") ? std::get_if<std::vector<uint8_t>>(get("png")) : nullptr;
    const auto* rgba = get("rgba") ? std::get_if<std::vector<uint8_t>>(get("rgba")) : nullptr;
    const auto* width = get("width") ? std::get_if<int32_t>(get("width")) : nullptr;
    const auto* height = get("height") ? std::get_if<int32_t>(get("height")) : nullptr;
    const bool copied = png != nullptr && rgba != nullptr && width != nullptr && height != nullptr &&
                        CopyImage(GetHandle(), *png, *width, *height, *rgba);
    result->Success(flutter::EncodableValue(copied));
  });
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
  device_channel_ = nullptr;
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
