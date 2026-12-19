## 0.2.4

- New `MediaEditorConfig.filtersAsTool`: on the decorate step the filters stay hidden until a Filters tool, under the text tool, is tapped; a second tap hides them. Off by default.
- New `MediaEditorConfig.dottedCropFrame`: the crop frame is a dotted line. Off by default.
- New `MediaEditorConfig.toolLabels`: set it to false to make the decorate step's tools round icon buttons, with their names kept for screen readers.
- New `MediaEditorStrings.filters`, the Filters tool's label, defaulting to `Filters`, and `MediaEditorIcon.filter`, its icon, drawn by default as three overlapping rings. An app with its own `MediaEditorComponents.icon` needs to draw it.

## 0.2.3

- Six more color filters: `MediaFilter.fade`, `sepia`, `noir`, `golden`, `dramatic` and `rose`. An app that gives its own `MediaEditorStrings.filter` needs names for them, and a `switch` over `MediaFilter` needs the new cases.
- New `MediaEditorConfig.shareOnTop`: Share sits at the top of the decorate step, across from the close button, with the tools under it. Off by default.

## 0.2.2

- New `MediaEditorConfig.filterPreviews`: the color filters are offered as small portrait tiles, each showing the media with that filter and its name under it, instead of chips with the names alone. Off by default.

## 0.2.1

- New `MediaEditorConfig.aspects`: the crop aspects offered, in order. The editor opens with the first, and with only one no aspect choice is shown.
- New `MediaEditorConfig.fullScreenCrop`: the trim and crop step shows the whole media on the whole screen, fitted inside it, with the crop frame, the title, the controls and Next over it, like the decorate step. Off by default.
- New `MediaEditorConfig.rotate`: set it to false to hide Rotate.
- New `MediaEditorConfig.filtersOnDecorate`: the color filters are offered on the decorate step, above Share, instead of on the trim and crop step.

## 0.2.0

- **Breaking:** `MediaEditorStrings` has a new required `filter`, the label of each color filter. `MediaEditorStrings.english()` has it already.
- Color filters on the trim and crop step: Original, B&W, Warm, Cool and Vivid (`MediaFilter`). The preview shows the filter on both steps, and the exported photo or video has it. Text and stickers keep their colors.
- New `MediaEditorConfig.limits` (`MediaEditorLimits`):
  - `maxVideoLength`: the longest part of a video that can be kept, 60 seconds unless you set it. A longer video opens with its first `maxVideoLength` selected.
  - `maxVideoBytes`: the video is encoded at a bitrate that keeps the MP4 below this size, and an export that still ends up larger fails.
  - `maxPhotoBytes`: the JPEG quality is lowered until the photo fits, and an export that cannot fit fails.
- Exported MP4s have their index at the start (fast start), so they can be streamed and uploaded to services that require it.
- `VideoRenderJob` and `PhotoRenderJob` have optional `maxBytes` and `colorMatrix`, and `JpegImageCodec.encode` takes an optional `quality`.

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
