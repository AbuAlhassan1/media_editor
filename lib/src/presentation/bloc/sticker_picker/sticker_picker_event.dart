part of 'sticker_picker_bloc.dart';

@internal
sealed class StickerPickerEvent extends Equatable {
  const StickerPickerEvent();

  @override
  List<Object?> get props => [];
}

@internal
final class StickerPickerOpened extends StickerPickerEvent {
  const StickerPickerOpened();
}

@internal
final class StickerPickerMoreRequested extends StickerPickerEvent {
  const StickerPickerMoreRequested();
}

@internal
final class StickerPickerSettingsRequested extends StickerPickerEvent {
  const StickerPickerSettingsRequested();
}

@internal
final class StickerPickerResumed extends StickerPickerEvent {
  const StickerPickerResumed();
}

@internal
final class StickerPickerManageRequested extends StickerPickerEvent {
  const StickerPickerManageRequested();
}
