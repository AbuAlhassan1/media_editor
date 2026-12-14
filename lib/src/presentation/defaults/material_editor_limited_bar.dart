// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../config/media_editor_config.dart';
import '../config/media_editor_scope.dart';

@internal
class MaterialEditorLimitedBar extends StatelessWidget {
  const MaterialEditorLimitedBar({required this.onManage, super.key});

  static const double padding = 16;
  static const double iconSize = 20;

  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: padding * scale),
      child: Row(
        children: [
          Icon(Icons.photo_library_outlined, size: iconSize * scale),
          const Spacer(),
          TextButton(onPressed: onManage, child: Text(config.strings.manage)),
        ],
      ),
    );
  }
}
