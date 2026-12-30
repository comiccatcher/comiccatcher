// Tests windows/runner/clipboard_image.cpp's CopyImage on a real Windows
// clipboard: a 2x2 image of known colours is copied, then read back as
// other apps read it (the bitmap formats Paint takes, and PNG). Built and
// run on Windows by windows/test/clipboard_image_test.bat; prints each
// check and exits non-zero when one fails.

#include <windows.h>

#include <cstdio>
#include <cstring>
#include <vector>

#include "../runner/clipboard_image.h"

namespace {

int failures = 0;

void Check(bool ok, const char* what) {
  std::printf("%s %s\n", ok ? "ok  " : "FAIL", what);
  if (!ok) failures++;
}

// The pixel at (x, y), top row first, from a packed DIB (header, then any
// colour masks, then the bottom-up rows), as 0xAARRGGBB.
DWORD DibPixel(const BITMAPINFOHEADER* header, int x, int y) {
  const auto* bytes = reinterpret_cast<const uint8_t*>(header) + header->biSize;
  if (header->biCompression == BI_BITFIELDS && header->biSize == sizeof(BITMAPINFOHEADER)) bytes += 3 * sizeof(DWORD);
  const int height = header->biHeight;
  const int row = height > 0 ? height - 1 - y : y;
  return *reinterpret_cast<const DWORD*>(bytes + (static_cast<size_t>(row) * header->biWidth + x) * 4);
}

}  // namespace

int main() {
  // The clipboard's owner: a window, as the app's.
  HWND owner = CreateWindowExW(0, L"STATIC", L"clipboard test", 0, 0, 0, 0, 0, HWND_MESSAGE, nullptr, nullptr, nullptr);
  Check(owner != nullptr, "a window to own the clipboard");

  // Top row: red, green; bottom row: blue, white. Opaque.
  const std::vector<uint8_t> rgba = {
      255, 0, 0, 255, 0, 255, 0, 255,
      0, 0, 255, 255, 255, 255, 255, 255,
  };
  const std::vector<uint8_t> png = {0x89, 'P', 'N', 'G', 13, 10, 26, 10};  // only its bytes are checked
  Check(CopyImage(owner, png, 2, 2, rgba), "CopyImage says it copied");

  if (!OpenClipboard(owner)) {
    Check(false, "the clipboard opens to read back");
    return 1;
  }
  Check(IsClipboardFormatAvailable(CF_DIBV5) != 0, "CF_DIBV5 offered");
  Check(IsClipboardFormatAvailable(CF_DIB) != 0, "CF_DIB offered (derived)");
  Check(IsClipboardFormatAvailable(CF_BITMAP) != 0, "CF_BITMAP offered (derived; Paint)");
  const UINT png_format = RegisterClipboardFormatW(L"PNG");
  Check(IsClipboardFormatAvailable(png_format) != 0, "PNG offered");

  if (HANDLE dib = GetClipboardData(CF_DIB)) {
    const auto* header = static_cast<const BITMAPINFOHEADER*>(GlobalLock(dib));
    std::printf("     CF_DIB: %ldx%ld, %u bits, compression %lu, header %lu bytes\n", header->biWidth, header->biHeight,
                header->biBitCount, header->biCompression, header->biSize);
    Check(header->biWidth == 2 && (header->biHeight == 2 || header->biHeight == -2), "CF_DIB is 2x2");
    if (header->biBitCount == 32) {
      const DWORD tl = DibPixel(header, 0, 0), tr = DibPixel(header, 1, 0), bl = DibPixel(header, 0, 1);
      std::printf("     pixels: top left %08lx, top right %08lx, bottom left %08lx\n", tl, tr, bl);
      Check((tl & 0xFFFFFF) == 0xFF0000, "top left is red");
      Check((tr & 0xFFFFFF) == 0x00FF00, "top right is green");
      Check((bl & 0xFFFFFF) == 0x0000FF, "bottom left is blue");
    }
    GlobalUnlock(dib);
  } else {
    Check(false, "CF_DIB readable");
  }

  if (HANDLE bitmap = GetClipboardData(CF_BITMAP)) {
    BITMAP info = {};
    GetObjectW(bitmap, sizeof(info), &info);
    std::printf("     CF_BITMAP: %ldx%ld, %u bits\n", info.bmWidth, info.bmHeight, info.bmBitsPixel);
    Check(info.bmWidth == 2 && info.bmHeight == 2, "CF_BITMAP is 2x2");
  } else {
    Check(false, "CF_BITMAP readable");
  }

  if (HANDLE data = GetClipboardData(png_format)) {
    Check(GlobalSize(data) >= png.size() && std::memcmp(GlobalLock(data), png.data(), png.size()) == 0, "PNG's bytes as given");
    GlobalUnlock(data);
  } else {
    Check(false, "PNG readable");
  }
  CloseClipboard();
  DestroyWindow(owner);
  std::printf("%s\n", failures == 0 ? "all passed" : "FAILED");
  return failures == 0 ? 0 : 1;
}
