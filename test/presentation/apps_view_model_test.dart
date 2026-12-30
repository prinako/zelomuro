import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/apps/domain/entities/app_permission.dart';
import 'package:zelomuro/features/apps/presentation/apps_view_model.dart';

import '../helpers/fake_inventory_data_source.dart';

void main() {
  ProviderContainer createContainer(FakeInventoryDataSource fake) {
    final container = ProviderContainer(
      overrides: [inventoryDataSourceProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('loads inventory and hides system apps by default', () async {
    final fake = FakeInventoryDataSource();
    final container = createContainer(fake);

    final state = await container.read(appsViewModelProvider.future);
    expect(state.inventory.totalCount, 3);
    expect(state.visibleApps.length, 2);

    container.read(appsViewModelProvider.notifier).setShowSystemApps(true);
    expect(container.read(appsViewModelProvider).value!.visibleApps.length, 3);
  });

  test('filters by search query and permission category', () async {
    final fake = FakeInventoryDataSource();
    final container = createContainer(fake);
    await container.read(appsViewModelProvider.future);

    final vm = container.read(appsViewModelProvider.notifier);
    vm.setSearchQuery('beta');
    var visible = container.read(appsViewModelProvider).value!.visibleApps;
    expect(visible.map((a) => a.packageName), ['example.beta.maps']);

    vm.setSearchQuery('');
    vm.toggleCategoryFilter(PermissionCategory.camera);
    visible = container.read(appsViewModelProvider).value!.visibleApps;
    expect(visible.map((a) => a.packageName), ['example.alpha.notes']);

    vm.toggleCategoryFilter(PermissionCategory.camera); // clears filter
    expect(container.read(appsViewModelProvider).value!.visibleApps.length, 2);
  });

  test('refreshes inventory when resumed after opening settings', () async {
    final fake = FakeInventoryDataSource();
    final container = createContainer(fake);
    await container.read(appsViewModelProvider.future);
    expect(fake.loadCount, 1);

    final vm = container.read(appsViewModelProvider.notifier);
    await vm.onAppResumed(); // no settings launch yet
    expect(fake.loadCount, 1);

    await vm.openAppSettings('example.alpha.notes');
    await vm.onAppResumed();
    expect(fake.loadCount, 2);
  });

  test('exposes error state when platform call fails', () async {
    final fake = FakeInventoryDataSource(shouldThrow: true);
    final container = createContainer(fake);

    final sub = container.listen(appsViewModelProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(container.read(appsViewModelProvider).hasError, isTrue);
  });
}
