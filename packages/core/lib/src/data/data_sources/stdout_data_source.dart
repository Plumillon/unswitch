import 'dart:io';

/// The process standard output, which an agent reads back from its hook.
class StdoutDataSource {
  void write(String text) => stdout.write(text);
}
