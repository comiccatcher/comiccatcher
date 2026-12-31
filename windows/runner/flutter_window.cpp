#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>
#include <vector>

#include "clipboard_image.h"
#include "flutter/generated_plugin_registrant.h"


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
    // A pinch's gesture message, bubbled up from the Flutter view untaken:
    // left to DefWindowProc, Windows turns it into mouse-wheel steps (the
    // reader's page turns, while Flutter zooms from the touches themselves).
    // Taken here, nothing more comes of it.
    case WM_GESTURE:
      CloseGestureInfoHandle(reinterpret_cast<HGESTUREINFO>(lparam));
      return 0;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
