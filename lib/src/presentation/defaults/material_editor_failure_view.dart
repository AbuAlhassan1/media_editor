// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/media_editor_failure_kind.dart';
import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';
import '../helpers/media_editor_handlers.dart';

@internal
class MaterialEditorFailureView extends StatelessWidget {
  const MaterialEditorFailureView({required this.onRetry, super.key});

  static const double padding = 24;
  static const double gap = 16;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return Scaffold(
      backgroundColor: config.theme.shade,
      appBar: AppBar(
        backgroundColor: config.theme.shade,
        foregroundColor: config.theme.onMediaIcon,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: config.strings.close,
          onPressed: () => closeMediaEditor(context),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsetsDirectional.all(padding * scale),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: gap * scale,
            children: [
              Text(
                config.strings.failure(MediaEditorFailureKind.media),
                textAlign: TextAlign.center,
                style: config.theme.status.copyWith(
                  color: config.theme.onMedia,
                ),
              ),
              FilledButton(
                onPressed: onRetry,
                child: Text(config.strings.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
