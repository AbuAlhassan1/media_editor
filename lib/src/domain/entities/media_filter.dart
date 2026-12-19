/// The color filters a user can pick.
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
  ]),

  /// Soft and matte: lower contrast with lifted blacks.
  fade(<double>[
    0.8, 0, 0, 0, 32, //
    0, 0.8, 0, 0, 32, //
    0, 0, 0.8, 0, 32, //
    0, 0, 0, 1, 0, //
  ]),

  /// Brown vintage tones.
  sepia(<double>[
    0.393, 0.769, 0.189, 0, 0, //
    0.349, 0.686, 0.168, 0, 0, //
    0.272, 0.534, 0.131, 0, 0, //
    0, 0, 0, 1, 0, //
  ]),

  /// High-contrast black and white.
  noir(<double>[
    0.2976, 1.0013, 0.1011, 0, -51, //
    0.2976, 1.0013, 0.1011, 0, -51, //
    0.2976, 1.0013, 0.1011, 0, -51, //
    0, 0, 0, 1, 0, //
  ]),

  /// A warm, golden glow.
  golden(<double>[
    1.15, 0.05, 0, 0, 10, //
    0.05, 1.05, 0, 0, 4, //
    0, 0, 0.8, 0, -4, //
    0, 0, 0, 1, 0, //
  ]),

  /// More contrast with slightly muted colors.
  dramatic(<double>[
    1.0953, 0.1859, 0.0188, 0, -38, //
    0.0553, 1.1144, 0.0188, 0, -38, //
    0.0553, 0.1859, 1.0588, 0, -38, //
    0, 0, 0, 1, 0, //
  ]),

  /// A light pink tint.
  rose(<double>[
    1.08, 0, 0, 0, 10, //
    0, 0.95, 0, 0, 0, //
    0, 0, 1, 0, 12, //
    0, 0, 0, 1, 0, //
  ]);

  const MediaFilter(this.matrix);

  /// The 4x5 color matrix of the filter, in row-major order with offsets
  /// from 0 to 255 as `ColorFilter.matrix` takes it, or null for [none].
  final List<double>? matrix;
}
