import '../repositories/login_item_repository.dart';
import 'use_case.dart';

/// Null when launching at login is not supported, else whether it is on.
class GetLaunchAtLoginUseCase extends FutureUseCase<void, bool?> {
  final LoginItemRepository _loginItemRepository;

  GetLaunchAtLoginUseCase(super._logger, this._loginItemRepository);

  @override
  Future<bool?> call({required void param}) async =>
      _loginItemRepository.isSupported ? _loginItemRepository.isEnabled : null;
}

/// Turns launching at login on or off; returns the resulting state.
class SetLaunchAtLoginUseCase extends FutureUseCase<bool, bool> {
  final LoginItemRepository _loginItemRepository;

  SetLaunchAtLoginUseCase(super._logger, this._loginItemRepository);

  @override
  Future<bool> call({required bool param}) async {
    _loginItemRepository.setEnabled(param);
    return _loginItemRepository.isEnabled;
  }
}
