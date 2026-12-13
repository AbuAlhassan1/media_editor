import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import '../config/media_editor_scope.dart';

@internal
abstract final class EditorScale {
  static double of(BuildContext context) =>
      MediaEditorScope.of(context).config.scale;
}
