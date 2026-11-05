import 'dart:io';

/// Runs the bundled `unswitch` and a few system tools for the feedback
/// report. A failing command gives its error text, never an exception.
class SystemDataSource {
  /// The `unswitch` this app calls; null when none was found.
  final String? unswitch;

  SystemDataSource(this.unswitch);

  Future<String> runUnswitch(List<String> arguments) async {
    final executable = unswitch;
    if (executable == null) return 'no unswitch command found';
    return _run(executable, arguments);
  }

  Future<String> macOSVersion() => _run('sw_vers', ['-productVersion']);

  Future<String> machine() => _run('uname', ['-m']);

  /// This app's version, from its Info.plist.
  Future<String> appVersion() {
    final contents = File(Platform.resolvedExecutable).parent.parent.path;
    return _run('defaults', [
      'read',
      '$contents/Info',
      'CFBundleShortVersionString',
    ]);
  }

  String get desktop => '${Platform.environment['HOME'] ?? '/tmp'}/Desktop';

  Future<void> reveal(String path) => Process.run('open', ['-R', path]);

  void write(String path, String text) => File(path).writeAsStringSync(text);

  Future<String> _run(String executable, List<String> arguments) async {
    try {
      final result = await Process.run(executable, arguments);
      final out = '${result.stdout}'.trimRight();
      return out.isEmpty ? '${result.stderr}'.trimRight() : out;
    } on ProcessException catch (e) {
      return 'unavailable (${e.message})';
    }
  }
}
