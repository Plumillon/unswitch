import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/data.dart';

/// The app only reads the data folder; `unswitch` is its only writer.
final fileDataSourceProvider = Provider<FileDataSource>(
  (ref) => FileDataSource(FileDataSource.defaultFolder(Platform.environment)),
);
