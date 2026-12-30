#include "clipboard_image.h"

#include <cstring>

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
