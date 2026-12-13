import 'package:meta/meta.dart';

@internal
class EditorGate {
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  Future<T?> run<T>(Future<T?> Function() open) async {
    if (_isOpen) return null;
    _isOpen = true;
    try {
      return await open();
    } finally {
      _isOpen = false;
    }
  }
}
