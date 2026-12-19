# media_editor

A full-screen photo and video editor for Flutter. Trim, crop and rotate, add text and stickers, and export a new 9:16 story-style file. Every color, text and widget can be replaced, and it works right to left.

## Features

- **Trim and crop**
  - Trim a video to 1–60 seconds, or to your own limit, on a strip of its frames, with a looping preview.
  - Crop freely or to 9:16, 1:1 or 4:5, and rotate in quarter turns.
  - Color filters: B&W, Warm, Cool and Vivid, on photos and videos.
- **Decorate**
  - Text layers with seven colors, a plain or filled background and an adjustable size.
  - Stickers from the photo library, in five shapes: square, rounded square, original, rounded original and circle.
  - Move, pinch and rotate any layer, and drag it to the trash to delete it. The trash turns red, with a haptic tap, while a layer is over it.
- **Export**
  - An MP4 for a video or a JPEG for a photo, on a 9:16 canvas of at most 1080×1920, with progress and cancel.
  - Optional limits on the video's length and on the size of the exported files.
- **Yours to style**
  - `MediaEditorTheme`, `MediaEditorStrings` and `MediaEditorComponents`, or the ready-made `MediaEditorConfig.material()`.
- **Right to left**
  - The controls mirror; the media, the crop and the trim timeline keep their physical direction.

Screenshots will be added in a later release.

## Install

```sh
flutter pub add media_editor
```

## Platform setup

The editor reads the photo library through [photo_manager](https://pub.dev/packages/photo_manager), and plays and exports videos through [video_player](https://pub.dev/packages/video_player) and [pro_video_editor](https://pub.dev/packages/pro_video_editor).

### iOS

iOS 13.0 or newer, which `pro_video_editor` and `video_player` need. Apps created with current Flutter versions already target a newer iOS.

Add to `ios/Runner/Info.plist`:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Pick a photo or video to edit, and use your photos as stickers.</string>
```

Optionally, to stop iOS from asking again on its own when the user allowed only some photos (the editor offers a Manage button instead):

```xml
<key>PHPhotoLibraryPreventAutomaticLimitedAccessAlert</key>
<true/>
```

### Android

`minSdk` 24 or newer in `android/app/build.gradle.kts`:

```kotlin
defaultConfig {
    minSdk = 24
}
```

Add to `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
<uses-permission
    android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
```

## Quick start

Push a `MediaEditor` with the file to edit. `onExported` receives the new file; return `true` to close the editor, or `false` to delete the file and keep editing. `onClosed` tells you when to pop.

```dart
import 'package:flutter/material.dart';
import 'package:media_editor/media_editor.dart';

Future<MediaEditorResult?> editMedia(
  BuildContext context, {
  required String path,
  required bool isVideo,
}) async {
  MediaEditorResult? exported;
  await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (editorContext) => MediaEditor(
        input: MediaEditorInput(path: path, isVideo: isVideo),
        config: MediaEditorConfig.material(),
        onExported: (result) async {
          exported = result;
          return true;
        },
        onClosed: (done) => Navigator.of(editorContext).pop(done),
      ),
    ),
  );
  return exported;
}
```

The exported file is written to the system temp folder (or `MediaEditorServices.folder`). Move or upload it inside `onExported` if you need to keep it.

`MediaEditorConfig.material()` needs a `MaterialApp` above the editor. The `example/` app shows the whole flow: it asks for access, lists recent photos and videos with `MediaLibrary`, edits one and shows the exported path.

## Your own theme, strings and components

`MediaEditorConfig` takes three parts, a scale, and optional limits and crop options:

```dart
const double scale = 1;

final MediaEditorConfig config = MediaEditorConfig(
  theme: const MediaEditorTheme.dark(),
  strings: myStrings,
  components: const MaterialMediaEditorComponents(scale: scale),
  scale: scale,
);
```

- **`MediaEditorTheme`**: colors, text styles, corner radii, line widths, opacities and the sticker animation. Start from `MediaEditorTheme.dark()` or pass every value. `danger`, the trash fill while a layer is held over it, is optional and defaults to `MediaEditorTheme.defaultDanger`.
- **`MediaEditorStrings`**: every visible and spoken text. `MediaEditorStrings.english()` is ready-made; build one per locale from your own translations for other languages. Formatting callbacks such as `duration` and `percent` let you use local digits.
- **`MediaEditorComponents`**: the buttons, icons, chips, loaders, sheets and messages. Extend it to use your design system's widgets, or use `MaterialMediaEditorComponents`. Its methods document which sizes are design units and which are logical pixels, and which widgets must include their extra touch area.
- **`scale`**: every fixed size of the editor, including the sizes in the theme, is multiplied by it. Leave it at 1 for logical pixels. If your app sizes its UI by a design factor, pass that factor, for example `scale: 1.r` with flutter_screenutil.
  - `MaterialMediaEditorComponents` sizes its own widgets with its own `scale`, which must be the same value as `MediaEditorConfig.scale`. `MediaEditorConfig.material(scale: ...)` sets both for you.

## Limits

By default a video can be trimmed to at most 60 seconds and the exported files have no size limit. Pass `limits` to change that, for example for a service that takes videos of at most 20 seconds and 15 MB, and photos of at most 5 MB:

```dart
final MediaEditorConfig config = MediaEditorConfig.material(
  limits: const MediaEditorLimits(
    maxVideoLength: Duration(seconds: 20),
    maxVideoBytes: 15 * 1000 * 1000,
    maxPhotoBytes: 5 * 1000 * 1000,
  ),
);
```

- **`maxVideoLength`**: a longer video opens with its first `maxVideoLength` selected, and the trim handles cannot select more.
- **`maxVideoBytes`**: the video is encoded at a bitrate that keeps the MP4 below this size. Encoders do not hit a bitrate exactly, so an export that still ends up larger fails with `MediaEditorFailureKind.export`.
- **`maxPhotoBytes`**: the JPEG quality is lowered from 90 until the photo fits. An export that cannot fit fails the same way.

## The crop step

By default the trim and crop step offers every `MediaAspect`, Rotate and the color filters, and shows the media between the title and the controls. These options change that:

```dart
final MediaEditorConfig config = MediaEditorConfig.material(
  aspects: const [MediaAspect.free],
  fullScreenCrop: true,
  rotate: false,
  filtersOnDecorate: true,
);
```

- **`aspects`**: the aspects offered, in order. The editor opens with the first one. With a single aspect, the aspect choice is hidden.
- **`fullScreenCrop`**: the whole media fills the screen, fitted inside it as on the decorate step, and the crop frame, the title, the controls and Next sit over it.
- **`rotate`**: false hides Rotate.
- **`filtersOnDecorate`**: the color filters move to the decorate step, above Share. With the four options above, the crop step shows only the crop frame, the title, a video's trim bar and Next.
- **`filterPreviews`**: each color filter is a small portrait tile showing the media with that filter, with its name under it, in place of a chip.
- **`shareOnTop`**: Share sits at the top of the decorate step, across from the close button, with the tools under it.
- **`filtersAsTool`**: the decorate step's filters stay hidden until the Filters tool, under the text tool, is tapped.
- **`dottedCropFrame`**: the crop frame is a dotted line.
- **`toolLabels`**: false makes the decorate step's tools round icon buttons without their names.

To replace the platform services, for example with fakes in tests, pass `services: MediaEditorServices(library: ..., videos: ..., photos: ..., playback: ...)`.

## Right to left

The editor follows the ambient `Directionality`. In Arabic, Hebrew, Persian or Kurdish, the close button, tools and buttons move to the mirrored side. The media, the crop frame, the layer canvas and the trim timeline stay left to right because they work in physical pixels; text inside a layer keeps the app's direction.

## Export output

- **Canvas**: always 9:16, sized to the cropped media's resolution (rounded down to a multiple of 18 pixels wide) and at most 1080×1920. The cropped media is fitted inside and centered on black.
- **Video**: an MP4 of the trimmed part, with its index at the start (fast start), the filter applied and the text and stickers burned in. `MediaEditorResult.duration` is its length and `cover` a preview image of its first frame (or the input's `cover` if none could be made).
- **Photo**: a JPEG at quality 90 (lower when `maxPhotoBytes` needs it), with the filter applied and the text and stickers drawn on. `cover` holds the same bytes.

## Limits

- A trimmed video is at least 1 second long, and at most 60 seconds unless `MediaEditorLimits.maxVideoLength` says otherwise.
- The filters are a fixed set.
- The output is always 9:16, at most 1080×1920.
- Stickers come from the device's photo library, read at most 720 pixels on their longer side.
- Android and iOS only.

## Credits

Built on:

- [pro_video_editor](https://pub.dev/packages/pro_video_editor): video metadata, frames and export.
- [photo_manager](https://pub.dev/packages/photo_manager) and [photo_manager_image_provider](https://pub.dev/packages/photo_manager_image_provider): the photo library.
- [video_player](https://pub.dev/packages/video_player): the preview.
- [image](https://pub.dev/packages/image): JPEG encoding.
- [flutter_bloc](https://pub.dev/packages/flutter_bloc) and [equatable](https://pub.dev/packages/equatable): state.

## License

BSD 3-Clause. See the LICENSE file.
