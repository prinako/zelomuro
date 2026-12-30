import '../entities/settings_launch_result.dart';
import '../repositories/inventory_repository.dart';

class OpenPrivacySettingsUseCase {
  const OpenPrivacySettingsUseCase(this._repository);

  final InventoryRepository _repository;

  Future<SettingsLaunchResult> call() => _repository.openPrivacySettings();
}
