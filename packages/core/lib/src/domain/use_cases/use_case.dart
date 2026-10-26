import '../logger.dart';

abstract class FutureUseCase<Param, Result> {
  final Logger _logger;

  FutureUseCase(this._logger);

  Future<Result> execute({required Param param}) async {
    try {
      final result = await call(param: param);
      _logger.info('$runtimeType: done');
      return result;
    } catch (error, stackTrace) {
      _logger.error(error, stackTrace);
      rethrow;
    }
  }

  Future<Result> call({required Param param});
}

abstract class StreamUseCase<Param, Result> {
  final Logger _logger;

  StreamUseCase(this._logger);

  Stream<Result> execute({required Param param}) =>
      call(param: param).handleError((Object error, StackTrace stackTrace) {
        _logger.error(error, stackTrace);
        throw error;
      });

  Stream<Result> call({required Param param});
}
