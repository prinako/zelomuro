import '../entities/settings_launch_result.dart';
import '../repositories/inventory_repository.dart';

class OpenAppSettingsUseCase {
  const OpenAppSettingsUseCase(this._repository);

  final InventoryRepository _repository;

  Future<SettingsLaunchResult> call(String packageName) =>
      _repository.openAppSettings(packageName);
}
