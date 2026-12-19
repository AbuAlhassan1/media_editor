import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_crop.dart';
import '../../config/media_editor_scope.dart';
import '../../config/media_editor_theme.dart';
import '../../helpers/crop_frame_geometry.dart';
import '../../helpers/crop_handle.dart';
import '../../helpers/editor_opacity.dart';
import '../../helpers/editor_scale.dart';
import '../crop/crop_overlay_painter.dart';

@internal
class CropFrame extends StatefulWidget {
  const CropFrame({
    required this.mediaRect,
    required this.crop,
    required this.onChanged,
    this.ratio,
    this.onTap,
    super.key,
  });

  static const double reach = 24;
  static const double minSide = 48;

  final Rect mediaRect;
  final MediaCrop crop;
  final double? ratio;
  final ValueChanged<MediaCrop> onChanged;
  final VoidCallback? onTap;

  @override
  State<CropFrame> createState() => _CropFrameState();
}

class _CropFrameState extends State<CropFrame> {
  CropHandle? _handle;
  Rect? _start;
  Rect? _current;
  Offset _delta = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final MediaEditorTheme theme = MediaEditorScope.of(context).config.theme;
    final double scale = EditorScale.of(context);
    final Rect media = widget.mediaRect;
    final MediaCrop crop = widget.crop;
    final Rect shown =
        _current ??
        Rect.fromLTWH(
          media.left + crop.left * media.width,
          media.top + crop.top * media.height,
          crop.width * media.width,
          crop.height * media.height,
        );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onPanStart: (details) => setState(() {
        _handle = CropFrameGeometry.handleAt(
          shown,
          details.localPosition,
          reach: CropFrame.reach * scale,
          keepsRatio: widget.ratio != null,
        );
        _start = shown;
        _delta = Offset.zero;
      }),
      onPanUpdate: (details) {
        final CropHandle? handle = _handle;
        final Rect? start = _start;
        if (handle == null || start == null || media.isEmpty) return;
        _delta += details.delta;
        final Rect next = CropFrameGeometry.drag(
          start,
          handle,
          _delta,
          bounds: media,
          minSide: CropFrame.minSide * scale,
          ratio: widget.ratio,
        );
        setState(() => _current = next);
        widget.onChanged(
          MediaCrop(
            left: (next.left - media.left) / media.width,
            top: (next.top - media.top) / media.height,
            width: next.width / media.width,
            height: next.height / media.height,
          ),
        );
      },
      onPanEnd: (_) => setState(() {
        _handle = null;
        _start = null;
        _current = null;
      }),
      child: CustomPaint(
        size: Size.infinite,
        painter: CropOverlayPainter(
          cropRect: shown,
          radius: 0,
          dimColor: theme.shade.withValues(alpha: EditorOpacity.dim),
          frameColor: theme.frame,
          frameWidth: theme.frameWidth * scale,
          gridOpacity: _handle == null ? 0 : 1,
          dotted: MediaEditorScope.of(context).config.dottedCropFrame,
        ),
      ),
    );
  }
}
