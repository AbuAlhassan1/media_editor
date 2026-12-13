/// The crop aspects a user can pick on the trim and crop step.
enum MediaAspect {
  /// Any shape.
  free(null),

  /// Portrait 9:16.
  portrait(9 / 16),

  /// Square 1:1.
  square(1),

  /// Portrait 4:5.
  fourFive(4 / 5);

  const MediaAspect(this.ratio);

  /// The width divided by the height, or null for [free].
  final double? ratio;
}
