// The SDK's Material rather than material_ui: these widgets look up the
// Theme, MaterialLocalizations and ScaffoldMessenger of the host app's
// MaterialApp, and most apps still build it from flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/editor_layer.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';
import '../../helpers/editor_spacing.dart';
import '../../helpers/editor_text_styles.dart';

@internal
class TextEditorField extends StatefulWidget {
  const TextEditorField({required this.maxWidth, super.key});

  static const double caretHeight = 26;
  static const double minWidth = 40;

  final double maxWidth;

  @override
  State<TextEditorField> createState() => _TextEditorFieldState();
}

class _TextEditorFieldState extends State<TextEditorField> {
  late final TextEditingController _controller = TextEditingController(
    text: context.read<MediaEditorBloc>().state.textDraft?.text ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextLayer draft = context.select<MediaEditorBloc, TextLayer>(
      (bloc) => bloc.state.textDraft ?? const TextLayer(id: 0),
    );
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;
    final TextStyle style = EditorTextStyles.of(config.theme, draft);

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: TextEditorField.minWidth * scale,
        maxWidth: widget.maxWidth,
      ),
      child: IntrinsicWidth(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: EditorTextStyles.fillOf(config.theme, draft),
            borderRadius: BorderRadius.circular(
              config.theme.stripRadius * scale,
            ),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: EditorSpacing.s14 * scale,
              vertical: EditorSpacing.s8 * scale,
            ),
            child: TextField(
              controller: _controller,
              autofocus: true,
              maxLines: null,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.multiline,
              style: style,
              cursorColor: config.theme.caret,
              cursorWidth: config.theme.frameWidth * scale,
              cursorHeight: TextEditorField.caretHeight * scale,
              decoration: InputDecoration.collapsed(
                hintText: config.strings.textHint,
                hintStyle: style.copyWith(
                  color: style.color?.withValues(
                    alpha: config.theme.hintOpacity,
                  ),
                ),
              ),
              onChanged: (text) => context.read<MediaEditorBloc>().add(
                MediaEditorTextChanged(text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
