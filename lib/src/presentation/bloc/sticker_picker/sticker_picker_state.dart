part of 'sticker_picker_bloc.dart';

@internal
enum StickerPickerStatus { loading, ready, denied, failed }

@internal
class StickerPickerState extends Equatable {
  const StickerPickerState({
    this.status = StickerPickerStatus.loading,
    this.access,
    this.items = const [],
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
  });

  final StickerPickerStatus status;
  final LibraryAccess? access;
  final List<LibraryPhoto> items;
  final bool hasMore;
  final bool isLoadingMore;
  final MediaEditorFailure? failure;

  bool get isLimited => access == LibraryAccess.limited;

  bool get isEmpty => status == StickerPickerStatus.ready && items.isEmpty;

  StickerPickerState copyWith({
    StickerPickerStatus? status,
    LibraryAccess? access,
    List<LibraryPhoto>? items,
    bool? hasMore,
    bool? isLoadingMore,
    MediaEditorFailure? failure,
  }) {
    return StickerPickerState(
      status: status ?? this.status,
      access: access ?? this.access,
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    access,
    items,
    hasMore,
    isLoadingMore,
    failure,
  ];
}
