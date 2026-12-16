import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/media_filter.dart';
import '../../bloc/media_editor/media_editor_bloc.dart';
import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';

@internal
class EditorFilterChips extends StatelessWidget {
  const EditorFilterChips({super.key});

  @override
  Widget build(BuildContext context) {
    final MediaFilter filter = context.select<MediaEditorBloc, MediaFilter>(
      (bloc) => bloc.state.edit.filter,
    );
    final MediaEditorBloc bloc = context.read<MediaEditorBloc>();
    final MediaEditorConfig config = MediaEditorScope.of(context).config;

    return config.components.choiceChips<MediaFilter>(
      items: MediaFilter.values,
      value: filter,
      itemLabel: config.strings.filter,
      onChanged: (item) => bloc.add(MediaEditorFilterSelected(item)),
    );
  }
}
