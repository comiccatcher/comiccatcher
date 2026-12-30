#ifndef RUNNER_CLIPBOARD_IMAGE_H_
#define RUNNER_CLIPBOARD_IMAGE_H_

#include <windows.h>

#include <cstdint>
#include <vector>

// Puts an image on the clipboard (the reader's clips): as a 32-bit bitmap
// with alpha (CF_DIBV5, from |rgba|: |width| x |height| pixels, straight
// alpha, top row first), which every app reads, Windows deriving the older
// bitmap formats from it; and as "PNG" (|png|), which browsers, chat apps
// and Office take first. False when the clipboard can't be had.
// Tested by windows/test/clipboard_image_test.cpp (built on Windows).
bool CopyImage(HWND owner, const std::vector<uint8_t>& png, int width, int height, const std::vector<uint8_t>& rgba);

#endif  // RUNNER_CLIPBOARD_IMAGE_H_
