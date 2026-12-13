import 'package:flutter_test/flutter_test.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure.dart';
import 'package:media_editor/src/domain/entities/media_editor_failure_kind.dart';
import 'package:media_editor/src/domain/resources/data_state.dart';
import 'package:media_editor/src/domain/entities/library_access.dart';
import 'package:media_editor/src/domain/usecases/check_library_access.dart';
import 'package:media_editor/src/domain/usecases/load_library_photos.dart';
import 'package:media_editor/src/domain/usecases/manage_library_access.dart';
import 'package:media_editor/src/domain/usecases/open_library_settings.dart';
import 'package:media_editor/src/domain/usecases/request_library_access.dart';
import 'package:media_editor/src/presentation/bloc/sticker_picker/sticker_picker_bloc.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeStickerLibraryRepository library;
  late StickerPickerBloc bloc;

  setUp(() {
    library = FakeStickerLibraryRepository(items: samplePhotos(90));
    bloc = StickerPickerBloc(
      RequestLibraryAccess(library),
      CheckLibraryAccess(library),
      LoadLibraryPhotos(library),
      OpenLibrarySettings(library),
      ManageLibraryAccess(library),
    );
  });

  tearDown(() => bloc.close());

  Future<void> send(StickerPickerEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  test('opening asks for access and loads the newest photos', () async {
    await send(const StickerPickerOpened());

    expect(library.requests, 1);
    expect(bloc.state.status, StickerPickerStatus.ready);
    expect(bloc.state.items, hasLength(StickerPickerBloc.pageSize));
    expect(bloc.state.hasMore, isTrue);
  });

  test('limited access still shows what was shared', () async {
    library
      ..requested = LibraryAccess.limited
      ..items = samplePhotos(4);

    await send(const StickerPickerOpened());

    expect(bloc.state.status, StickerPickerStatus.ready);
    expect(bloc.state.items, hasLength(4));
    expect(bloc.state.hasMore, isFalse);
    expect(bloc.state.access, LibraryAccess.limited);
    expect(bloc.state.isLimited, isTrue);
  });

  test('full access is not limited', () async {
    await send(const StickerPickerOpened());

    expect(bloc.state.access, LibraryAccess.full);
    expect(bloc.state.isLimited, isFalse);
  });

  test('no photos at all is ready and empty', () async {
    library.items = [];

    await send(const StickerPickerOpened());

    expect(bloc.state.status, StickerPickerStatus.ready);
    expect(bloc.state.items, isEmpty);
    expect(bloc.state.isEmpty, isTrue);
  });

  test(
    'managing limited access checks it again and reloads the photos',
    () async {
      library
        ..requested = LibraryAccess.limited
        ..current = LibraryAccess.limited
        ..items = [];
      await send(const StickerPickerOpened());
      expect(bloc.state.isEmpty, isTrue);

      library.items = samplePhotos(3);
      await send(const StickerPickerManageRequested());

      expect(library.manages, 1);
      expect(library.checks, 1);
      expect(library.pages, [0, 0]);
      expect(bloc.state.items, hasLength(3));
      expect(bloc.state.isEmpty, isFalse);
    },
  );

  test('coming back with wider access reloads the photos', () async {
    library
      ..requested = LibraryAccess.limited
      ..items = samplePhotos(2);
    await send(const StickerPickerOpened());

    library
      ..current = LibraryAccess.full
      ..items = samplePhotos(5);
    await send(const StickerPickerResumed());

    expect(library.checks, 1);
    expect(bloc.state.access, LibraryAccess.full);
    expect(bloc.state.isLimited, isFalse);
    expect(bloc.state.items, hasLength(5));
  });

  test('coming back with limited access reloads the shared photos', () async {
    library
      ..requested = LibraryAccess.limited
      ..current = LibraryAccess.limited
      ..items = samplePhotos(2);
    await send(const StickerPickerOpened());

    library.items = samplePhotos(4);
    await send(const StickerPickerResumed());

    expect(library.pages, [0, 0]);
    expect(bloc.state.items, hasLength(4));
  });

  test('coming back with the same full access loads nothing', () async {
    await send(const StickerPickerOpened());

    await send(const StickerPickerResumed());

    expect(library.checks, 1);
    expect(library.pages, [0]);
  });

  test(
    'coming back after a denial with access granted shows the photos',
    () async {
      library.requested = LibraryAccess.denied;
      await send(const StickerPickerOpened());
      expect(bloc.state.status, StickerPickerStatus.denied);

      library.current = LibraryAccess.full;
      await send(const StickerPickerResumed());

      expect(bloc.state.status, StickerPickerStatus.ready);
      expect(bloc.state.items, isNotEmpty);
    },
  );

  test('denied access shows the denied state and loads nothing', () async {
    library.requested = LibraryAccess.denied;

    await send(const StickerPickerOpened());

    expect(bloc.state.status, StickerPickerStatus.denied);
    expect(library.pages, isEmpty);
  });

  test('an access or page failure shows the failed state', () async {
    library.requestResult = const DataFailed(
      MediaEditorFailure(MediaEditorFailureKind.gallery),
    );
    await send(const StickerPickerOpened());

    expect(bloc.state.status, StickerPickerStatus.failed);
    expect(
      bloc.state.failure,
      const MediaEditorFailure(MediaEditorFailureKind.gallery),
    );

    library
      ..requestResult = null
      ..pageResult = const DataFailed(
        MediaEditorFailure(MediaEditorFailureKind.media),
      );
    await send(const StickerPickerOpened());

    expect(bloc.state.status, StickerPickerStatus.failed);
    expect(
      bloc.state.failure,
      const MediaEditorFailure(MediaEditorFailureKind.media),
    );
  });

  test('scrolling on loads the next page of photos once', () async {
    await send(const StickerPickerOpened());

    bloc
      ..add(const StickerPickerMoreRequested())
      ..add(const StickerPickerMoreRequested());
    await pumpEventQueue();

    expect(library.pages, [0, 1]);
    expect(bloc.state.items, hasLength(90));
    expect(bloc.state.hasMore, isFalse);
    expect(bloc.state.isLoadingMore, isFalse);

    await send(const StickerPickerMoreRequested());

    expect(library.pages, [0, 1]);
  });

  test('a failed next page stops paging and keeps the photos', () async {
    await send(const StickerPickerOpened());
    library.pageResult = const DataFailed(
      MediaEditorFailure(MediaEditorFailureKind.media),
    );

    await send(const StickerPickerMoreRequested());

    expect(bloc.state.status, StickerPickerStatus.ready);
    expect(bloc.state.items, hasLength(StickerPickerBloc.pageSize));
    expect(bloc.state.hasMore, isFalse);
  });

  test('settings opens the system settings', () async {
    await send(const StickerPickerSettingsRequested());

    expect(library.settings, 1);
  });
}
