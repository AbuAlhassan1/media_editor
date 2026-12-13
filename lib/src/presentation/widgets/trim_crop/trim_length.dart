import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';

@internal
class TrimLength extends StatelessWidget {
  const TrimLength({super.key});

  @override
  Widget build(BuildContext context) {
    final Duration length = context.select<MediaEditorBloc, Duration>(
      (bloc) => bloc.state.edit.length,
    );
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final String text = config.strings.duration(length);

    return Semantics(
      label: config.strings.length(text),
      child: ExcludeSemantics(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: config.theme.caption.copyWith(color: config.theme.onMedia),
        ),
      ),
    );
  }
}
