/// The color filters a user can pick on the trim and crop step.
enum MediaFilter {
  /// The media's own colors.
  none(null),

  /// Black and white.
  mono(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]),

  /// Warmer: more red and less blue.
  warm(<double>[
    1.1, 0, 0, 0, 8, //
    0, 1, 0, 0, 0, //
    0, 0, 0.88, 0, 0, //
    0, 0, 0, 1, 0, //
  ]),

  /// Cooler: more blue and less red.
  cool(<double>[
    0.9, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1.12, 0, 8, //
    0, 0, 0, 1, 0, //
  ]),

  /// Stronger colors.
  vivid(<double>[
    1.27559, -0.25032, -0.02527, 0, 0, //
    -0.07441, 1.09968, -0.02527, 0, 0, //
    -0.07441, -0.25032, 1.32473, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  const MediaFilter(this.matrix);

  /// The 4x5 color matrix of the filter, in row-major order with offsets
  /// from 0 to 255 as `ColorFilter.matrix` takes it, or null for [none].
  final List<double>? matrix;
}
