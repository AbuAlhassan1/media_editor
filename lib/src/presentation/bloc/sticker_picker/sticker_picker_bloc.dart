import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/library_access.dart';
import '../../../domain/entities/library_photo.dart';
import '../../../domain/entities/library_photo_page.dart';
import '../../../domain/entities/media_editor_failure.dart';
import '../../../domain/resources/data_state.dart';
import '../../../domain/usecase/usecase.dart';
import '../../../domain/usecases/check_library_access.dart';
import '../../../domain/usecases/load_library_photos.dart';
import '../../../domain/usecases/manage_library_access.dart';
import '../../../domain/usecases/open_library_settings.dart';
import '../../../domain/usecases/request_library_access.dart';

part 'sticker_picker_event.dart';
part 'sticker_picker_state.dart';

@internal
class StickerPickerBloc extends Bloc<StickerPickerEvent, StickerPickerState> {
  StickerPickerBloc(
    this._requestAccess,
    this._checkAccess,
    this._loadPage,
    this._openSettings,
    this._manageAccess,
  ) : super(const StickerPickerState()) {
    on<StickerPickerOpened>(_onOpened);
    on<StickerPickerResumed>(_onResumed);
    on<StickerPickerMoreRequested>(_onMoreRequested);
    on<StickerPickerSettingsRequested>(_onSettingsRequested);
    on<StickerPickerManageRequested>(_onManageRequested);
  }

  static const int pageSize = 60;

  final RequestLibraryAccess _requestAccess;
  final CheckLibraryAccess _checkAccess;
  final LoadLibraryPhotos _loadPage;
  final OpenLibrarySettings _openSettings;
  final ManageLibraryAccess _manageAccess;
  int _latest = 0;

  Future<void> _onSettingsRequested(
    StickerPickerSettingsRequested event,
    Emitter<StickerPickerState> emit,
  ) => _openSettings(const NoParams());

  Future<void> _onOpened(
    StickerPickerOpened event,
    Emitter<StickerPickerState> emit,
  ) async {
    final int current = ++_latest;
    emit(state.copyWith(status: StickerPickerStatus.loading));
    final DataState<LibraryAccess> access = await _requestAccess(
      const NoParams(),
    );
    if (current != _latest) return;
    switch (access) {
      case DataSuccess(:final data):
        await _show(emit, data, current);
      case DataFailed(:final failure):
        emit(
          state.copyWith(status: StickerPickerStatus.failed, failure: failure),
        );
    }
  }

  Future<void> _onResumed(
    StickerPickerResumed event,
    Emitter<StickerPickerState> emit,
  ) async {
    if (state.status == StickerPickerStatus.loading) return;
    final DataState<LibraryAccess> access = await _checkAccess(
      const NoParams(),
    );
    if (access case DataSuccess(:final data)
        when data != state.access || data == LibraryAccess.limited) {
      await _show(emit, data, ++_latest);
    }
  }

  Future<void> _onManageRequested(
    StickerPickerManageRequested event,
    Emitter<StickerPickerState> emit,
  ) async {
    await _manageAccess(const NoParams());
    final DataState<LibraryAccess> access = await _checkAccess(
      const NoParams(),
    );
    if (access case DataSuccess(:final data)) {
      await _show(emit, data, ++_latest);
    }
  }

  Future<void> _show(
    Emitter<StickerPickerState> emit,
    LibraryAccess access,
    int current,
  ) async {
    if (access == LibraryAccess.denied) {
      emit(
        state.copyWith(
          status: StickerPickerStatus.denied,
          access: access,
          items: const [],
          hasMore: false,
        ),
      );
      return;
    }
    final DataState<LibraryPhotoPage> page = await _loadPage(
      const LoadLibraryPhotosParams(index: 0, size: pageSize),
    );
    if (current != _latest) return;
    emit(switch (page) {
      DataSuccess(:final data) => state.copyWith(
        status: StickerPickerStatus.ready,
        access: access,
        items: data.items,
        hasMore: data.hasMore,
        isLoadingMore: false,
      ),
      DataFailed(:final failure) => state.copyWith(
        status: StickerPickerStatus.failed,
        access: access,
        failure: failure,
      ),
    });
  }

  Future<void> _onMoreRequested(
    StickerPickerMoreRequested event,
    Emitter<StickerPickerState> emit,
  ) async {
    if (state.isLoadingMore ||
        !state.hasMore ||
        state.status != StickerPickerStatus.ready) {
      return;
    }
    final int current = _latest;
    emit(state.copyWith(isLoadingMore: true));
    final DataState<LibraryPhotoPage> page = await _loadPage(
      LoadLibraryPhotosParams(
        index: state.items.length ~/ pageSize,
        size: pageSize,
      ),
    );
    if (current != _latest) return;
    emit(switch (page) {
      DataSuccess(:final data) => state.copyWith(
        items: [...state.items, ...data.items],
        hasMore: data.hasMore,
        isLoadingMore: false,
      ),
      DataFailed(:final failure) => state.copyWith(
        hasMore: false,
        isLoadingMore: false,
        failure: failure,
      ),
    });
  }
}
