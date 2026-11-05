import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/data.dart';

import '../../data/data_sources/login_item_data_source.dart';
import '../../data/data_sources/system_data_source.dart';
import 'use_case_providers.dart';

/// `unswitch` is the only writer of `events.jsonl`; the app writes only the
/// person's own inputs (settings, the test warning, fatigue scores).
final fileDataSourceProvider = Provider<FileDataSource>(
  (ref) => FileDataSource(FileDataSource.defaultFolder(Platform.environment)),
);

final loginItemDataSourceProvider = Provider<LoginItemDataSource>(
  (ref) => LoginItemDataSource(),
);

final configFileDataSourceProvider = Provider<ConfigFileDataSource>(
  (ref) => ConfigFileDataSource(),
);

final systemDataSourceProvider = Provider<SystemDataSource>(
  (ref) => SystemDataSource(ref.watch(ingestCommandProvider)),
);
