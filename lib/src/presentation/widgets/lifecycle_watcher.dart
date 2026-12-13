import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

@internal
class LifecycleWatcher extends StatefulWidget {
  const LifecycleWatcher({
    required this.child,
    this.onResume,
    this.onShow,
    this.onHide,
    super.key,
  });

  final Widget child;
  final VoidCallback? onResume;
  final VoidCallback? onShow;
  final VoidCallback? onHide;

  @override
  State<LifecycleWatcher> createState() => _LifecycleWatcherState();
}

class _LifecycleWatcherState extends State<LifecycleWatcher> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: () => widget.onResume?.call(),
      onShow: () => widget.onShow?.call(),
      onHide: () => widget.onHide?.call(),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
