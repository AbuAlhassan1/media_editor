import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

/// How much of the photo library the app may read.
enum MediaLibraryAccess {
  /// Every photo and video.
  full,

  /// Only the photos and videos the user picked.
  limited,

  /// Nothing.
  denied,
}

/// A photo or video in the library.
class LibraryItem {
  /// Creates an item.
  const LibraryItem({
    required this.id,
    required this.isVideo,
    this.duration = Duration.zero,
  });

  /// The library's id of the item.
  final String id;

  /// Whether the item is a video.
  final bool isVideo;

  /// The length of a video, or zero for a photo.
  final Duration duration;
}

/// The device's photo library.
abstract interface class MediaLibrary {
  /// Asks the user for access if needed, and returns the access granted.
  Future<MediaLibraryAccess> requestAccess();

  /// The current access, without asking.
  Future<MediaLibraryAccess> access();

  /// Opens the app's page in the system settings.
  Future<void> openSettings();

  /// Lets the user change which photos the app may read, when access is
  /// limited.
  Future<void> manageLimited();

  /// The newest items first, [size] per page, starting at [page] 0. Set
  /// [photosOnly] to leave out videos.
  Future<List<LibraryItem>> recent({
    required int page,
    required int size,
    bool photosOnly = false,
  });

  /// The original file of the item [id], or null when it is gone.
  Future<File?> file(String id);

  /// A square thumbnail of the item [id], [size] pixels wide.
  Future<Uint8List?> thumbnailBytes(String id, {required int size});

  /// The photo [id] as a PNG whose longer side is at most [maxSide] pixels.
  Future<Uint8List?> imageBytes(String id, {required int maxSide});

  /// A square thumbnail of the item [id], [size] pixels wide, for an `Image`.
  ImageProvider thumbnail(String id, {required int size});
}

/// The [MediaLibrary] over the `photo_manager` package.
class PhotoManagerMediaLibrary implements MediaLibrary {
  static const PermissionRequestOption _option = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.common,
      mediaLocation: false,
    ),
  );
  static const int _imageType = 1;

  final Map<String, AssetEntity> _entities = <String, AssetEntity>{};

  @override
  Future<MediaLibraryAccess> requestAccess() async => _accessOf(
    await PhotoManager.requestPermissionExtend(requestOption: _option),
  );

  @override
  Future<MediaLibraryAccess> access() async =>
      _accessOf(await PhotoManager.getPermissionState(requestOption: _option));

  @override
  Future<void> openSettings() => PhotoManager.openSetting();

  @override
  Future<void> manageLimited() =>
      PhotoManager.presentLimited(type: RequestType.common);

  @override
  Future<List<LibraryItem>> recent({
    required int page,
    required int size,
    bool photosOnly = false,
  }) async {
    final List<AssetEntity> entities = await PhotoManager.getAssetListPaged(
      page: page,
      pageCount: size,
      type: photosOnly ? RequestType.image : RequestType.common,
      filterOption: FilterOptionGroup(
        orders: const [OrderOption(type: OrderOptionType.createDate)],
      ),
    );
    return [for (final AssetEntity entity in entities) _remember(entity)];
  }

  @override
  Future<File?> file(String id) async => (await _entityOf(id))?.file;

  @override
  Future<Uint8List?> thumbnailBytes(String id, {required int size}) async =>
      (await _entityOf(id))?.thumbnailDataWithSize(ThumbnailSize.square(size));

  @override
  Future<Uint8List?> imageBytes(String id, {required int maxSide}) async {
    final AssetEntity? entity = await _entityOf(id);
    if (entity == null) return null;
    final Size size = entity.orientatedSize;
    final double scale = math.min(
      1,
      maxSide / math.max(1, math.max(size.width, size.height)),
    );
    return entity.thumbnailDataWithSize(
      ThumbnailSize(
        math.max(1, (size.width * scale).round()),
        math.max(1, (size.height * scale).round()),
      ),
      format: ThumbnailFormat.png,
    );
  }

  @override
  ImageProvider thumbnail(String id, {required int size}) =>
      AssetEntityImageProvider(
        _entities[id] ??
            AssetEntity(id: id, typeInt: _imageType, width: size, height: size),
        isOriginal: false,
        thumbnailSize: ThumbnailSize.square(size),
      );

  LibraryItem _remember(AssetEntity entity) {
    _entities[entity.id] = entity;
    return LibraryItem(
      id: entity.id,
      isVideo: entity.type == AssetType.video,
      duration: entity.videoDuration,
    );
  }

  Future<AssetEntity?> _entityOf(String id) async =>
      _entities[id] ?? await AssetEntity.fromId(id);

  static MediaLibraryAccess _accessOf(PermissionState state) => switch (state) {
    PermissionState.authorized => MediaLibraryAccess.full,
    PermissionState.limited => MediaLibraryAccess.limited,
    _ => MediaLibraryAccess.denied,
  };
}
