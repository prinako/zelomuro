import '../entities/app_inventory.dart';
import '../repositories/inventory_repository.dart';

class LoadInventoryUseCase {
  const LoadInventoryUseCase(this._repository);

  final InventoryRepository _repository;

  Future<AppInventory> call() => _repository.loadInventory();
}
