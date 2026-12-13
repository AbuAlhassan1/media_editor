import 'package:meta/meta.dart';

@internal
enum CropHandle {
  move,
  north,
  south,
  east,
  west,
  northEast,
  northWest,
  southEast,
  southWest;

  bool get isCorner =>
      this == northEast ||
      this == northWest ||
      this == southEast ||
      this == southWest;

  bool get pullsWest => this == west || this == northWest || this == southWest;

  bool get pullsEast => this == east || this == northEast || this == southEast;

  bool get pullsNorth =>
      this == north || this == northEast || this == northWest;

  bool get pullsSouth =>
      this == south || this == southEast || this == southWest;
}
