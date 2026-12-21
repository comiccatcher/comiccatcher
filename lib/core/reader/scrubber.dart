// The page scrubber's position-to-page mapping.
//
// port: ui/base_reader.py (ThumbnailSlider._page_at)

/// The page under [x] on a scrubber [width] wide with [pageCount] pages.
/// Every page gets an equal-width zone (floor bucketing), as in Python;
/// [inverted] (right-to-left reading) runs the pages from the right.
int scrubberPageAt(double x, double width, int pageCount, {bool inverted = false}) {
  final last = pageCount - 1;
  if (last <= 0) return 0;
  var ratio = (x / (width < 1 ? 1 : width)).clamp(0.0, 1.0);
  if (inverted) ratio = 1.0 - ratio;
  final i = (ratio * pageCount).floor();
  return i.clamp(0, last);
}

/// Where page [index]'s thumb and segment mark sit on a scrubber [width]
/// wide: evenly from the start (page 1) to the end (the last page), as a
/// slider draws its value. Each such point lies inside that page's zone of
/// [scrubberPageAt], so pressing on a mark selects its page.
double scrubberXOf(int index, double width, int pageCount, {bool inverted = false}) {
  if (pageCount <= 1) return inverted ? width : 0;
  final ratio = index / (pageCount - 1);
  return (inverted ? 1.0 - ratio : ratio) * width;
}
