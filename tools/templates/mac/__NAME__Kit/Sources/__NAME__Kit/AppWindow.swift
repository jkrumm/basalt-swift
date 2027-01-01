/// Everything the app shows on its own, by the id of its scene. Each case has a picture in __NAME__Snapshots.
public enum AppWindow: String, CaseIterable, Sendable {
  /// The menu bar item's popover, which only the user opens.
  case popover
  case main
  case settings
  // __IF_GALLERY__
  case gallery
  // __END__
}
