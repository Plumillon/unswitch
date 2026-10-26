import 'package:unswitch_core/unswitch_core.dart';

import '../data_sources/login_item_data_source.dart';

class LoginItemRepositoryImpl implements LoginItemRepository {
  final LoginItemDataSource _loginItemDataSource;

  LoginItemRepositoryImpl(this._loginItemDataSource);

  @override
  bool get isSupported => _loginItemDataSource.isSupported;

  @override
  bool get isEnabled => _loginItemDataSource.isEnabled;

  @override
  bool setEnabled(bool enabled) =>
      enabled ? _loginItemDataSource.enable() : _loginItemDataSource.disable();
}
