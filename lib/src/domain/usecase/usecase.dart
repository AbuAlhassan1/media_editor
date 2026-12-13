import 'package:meta/meta.dart';

@internal
abstract class UseCase<Result, Params> {
  Future<Result> call(Params params);
}

@internal
abstract class StreamUseCase<Result, Params> {
  Stream<Result> call(Params params);
}

@internal
final class NoParams {
  const NoParams();
}
