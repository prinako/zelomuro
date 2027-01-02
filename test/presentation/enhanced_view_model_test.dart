import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/monitor/domain/enhanced_models.dart';
import 'package:zelomuro/features/monitor/presentation/enhanced_view_model.dart';

import '../helpers/fake_enhanced_data_source.dart';

void main() {
  test(
    'EnhancedViewModel loads status, switches method, and undoes changes',
    () async {
      final fake = FakeEnhancedDataSource()
        ..ownedChanges = const [
          OwnedChangeEntry(
            pkg: 'com.example.app',
            uid: 10150,
            action: 'revoke',
            target: 'android.permission.CAMERA',
            timestampMs: 1000,
          ),
        ];

      final container = ProviderContainer(
        overrides: [enhancedDataSourceProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      final initial = await container.read(enhancedViewModelProvider.future);
      expect(initial.status.activeMethod, ConnectionBackend.wireless);
      expect(initial.ownedChanges.length, 1);

      await container
          .read(enhancedViewModelProvider.notifier)
          .setAccessMethod(ConnectionBackend.root);
      final updated = container.read(enhancedViewModelProvider).requireValue;
      expect(updated.status.activeMethod, ConnectionBackend.root);
      expect(updated.status.executionIdentity, 'root');

      await container
          .read(enhancedViewModelProvider.notifier)
          .undoAppChanges('com.example.app');
      expect(
        container.read(enhancedViewModelProvider).requireValue.ownedChanges,
        isEmpty,
      );
    },
  );

  test('CapabilityDef defines all 25 Jiumi capabilities in 4 groups', () {
    expect(CapabilityDef.all25.length, 25);
    expect(CapabilityDef.all25.where((c) => c.section == 'common').length, 12);
    expect(
      CapabilityDef.all25.where((c) => c.section == 'background').length,
      5,
    );
    expect(CapabilityDef.all25.where((c) => c.section == 'special').length, 6);
    expect(CapabilityDef.all25.where((c) => c.section == 'system').length, 2);
  });
}
