import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../config/media_editor_config.dart';
import '../../config/media_editor_scope.dart';

@internal
class TrimHandle extends StatelessWidget {
  const TrimHandle({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  static const double width = 10;
  static const Duration step = Duration(seconds: 1);

  final String label;
  final Duration value;
  final ValueChanged<Duration> onChanged;

  @override
  Widget build(BuildContext context) {
    final Duration lower = value - step;
    final Duration decreased = lower < Duration.zero ? Duration.zero : lower;
    final MediaEditorConfig config = MediaEditorScope.of(context).config;
    final double scale = config.scale;

    return Semantics(
      slider: true,
      label: label,
      value: config.strings.duration(value),
      increasedValue: config.strings.duration(value + step),
      decreasedValue: config.strings.duration(decreased),
      onIncrease: () => onChanged(value + step),
      onDecrease: () => onChanged(decreased),
      child: SizedBox(
        width: width * scale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: config.theme.frame,
            borderRadius: BorderRadius.circular(
              config.theme.handleRadius * scale,
            ),
          ),
        ),
      ),
    );
  }
}
