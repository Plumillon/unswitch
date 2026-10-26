import 'dart:convert';
import 'dart:io';

/// The process standard input, where agents write their native payloads.
class StdinDataSource {
  Future<String> readAll() async {
    if (stdin.hasTerminal) return '';
    return utf8.decoder.bind(stdin).join();
  }
}
