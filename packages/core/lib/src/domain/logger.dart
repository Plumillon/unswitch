/// Implemented by the outer layer that owns the process (CLI, app).
abstract class Logger {
  void info(String message);
  void error(Object error, [StackTrace? stackTrace]);
}
