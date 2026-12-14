## 0.1.2

- No analyzer infos on Flutter 3.50, where `package:flutter/material.dart` is deprecated. Files that only need widgets import `package:flutter/widgets.dart`. The editor and its Material defaults still use the SDK's Material, so they keep finding the theme, localizations and `ScaffoldMessenger` of a `MaterialApp` built from `flutter/material`.

## 0.1.1

- The trash turns red and gives haptic feedback when a dragged layer is over it. Leaving the trash brings back its fill, and each new entry taps again.
- New `MediaEditorTheme.danger` color: the trash fill while a layer is held over it. It is optional and defaults to `MediaEditorTheme.defaultDanger`, the red `MediaEditorTheme.dark()` uses, so existing themes keep compiling.
- With two fingers on a layer, only the finger that holds it decides whether it is over the trash, as when it is dropped.

## 0.1.0

Initial release.

- `MediaEditor`: a full-screen editor for one photo or video, in two steps.
  - Trim and crop: trim a video to 1–60 seconds on a frame strip, crop freely or to 9:16, 1:1 or 4:5, and rotate in quarter turns.
  - Decorate: add text layers (seven colors, plain or filled background, adjustable size) and stickers from the photo library (five shapes), then move, pinch, rotate or drag them to the trash.
- Exports an MP4 or a JPEG on a 9:16 canvas of at most 1080×1920, with progress and cancel, and hands it to `onExported`.
- Fully themeable through `MediaEditorConfig`: `MediaEditorTheme`, `MediaEditorStrings` and `MediaEditorComponents`, with `scale` for apps that size their UI by a design factor.
- Ready-made defaults: `MediaEditorConfig.material()`, `MediaEditorTheme.dark()`, `MediaEditorStrings.english()` and `MaterialMediaEditorComponents`.
- Right-to-left layouts: the controls mirror, while the media, crop and trim timeline keep their physical direction.
- Replaceable services through `MediaEditorServices`: `MediaLibrary` (`photo_manager`), `VideoRenderer` (`pro_video_editor`), `PhotoRenderer` and `VideoPlayback` (`video_player`).
