import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_editor/media_editor.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'media_editor example',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const LibraryPage(),
    );
  }
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  static const int _pageSize = 60;
  static const int _columns = 3;
  static const double _gap = 2;

  final MediaLibrary _library = PhotoManagerMediaLibrary();
  MediaLibraryAccess? _access;
  List<LibraryItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final MediaLibraryAccess access = await _library.requestAccess();
    final List<LibraryItem> items = access == MediaLibraryAccess.denied
        ? const []
        : await _library.recent(page: 0, size: _pageSize);
    if (!mounted) return;
    setState(() {
      _access = access;
      _items = items;
    });
  }

  Future<void> _edit(LibraryItem item) async {
    final File? file = await _library.file(item.id);
    if (file == null || !mounted) return;
    MediaEditorResult? exported;
    final bool? done = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (editorContext) => MediaEditor(
          input: MediaEditorInput(path: file.path, isVideo: item.isVideo),
          config: MediaEditorConfig.material(),
          services: MediaEditorServices(library: _library),
          onExported: (result) async {
            exported = result;
            return true;
          },
          onClosed: (done) => Navigator.of(editorContext).pop(done),
        ),
      ),
    );
    final MediaEditorResult? result = exported;
    if (done != true || result == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Exported to ${result.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick a photo or video')),
      body: switch (_access) {
        null => const Center(child: CircularProgressIndicator()),
        MediaLibraryAccess.denied => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Allow access to your photos to try the editor.'),
              TextButton(
                onPressed: _library.openSettings,
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ),
        _ => GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _columns,
            mainAxisSpacing: _gap,
            crossAxisSpacing: _gap,
          ),
          itemCount: _items.length,
          itemBuilder: (context, index) => _LibraryCell(
            item: _items[index],
            library: _library,
            onPressed: () => _edit(_items[index]),
          ),
        ),
      },
    );
  }
}

class _LibraryCell extends StatelessWidget {
  const _LibraryCell({
    required this.item,
    required this.library,
    required this.onPressed,
  });

  static const int _thumbnailSize = 300;
  static const double _badgePadding = 4;

  final LibraryItem item;
  final MediaLibrary library;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: library.thumbnail(item.id, size: _thumbnailSize),
            fit: BoxFit.cover,
          ),
          if (item.isVideo)
            const PositionedDirectional(
              end: _badgePadding,
              bottom: _badgePadding,
              child: Icon(Icons.videocam, color: Colors.white),
            ),
        ],
      ),
    );
  }
}
