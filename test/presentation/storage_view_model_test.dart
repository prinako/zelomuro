import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/storage/data/pigeon/storage_api.g.dart';
import 'package:zelomuro/features/storage/domain/entities/vault_models.dart';
import 'package:zelomuro/features/storage/presentation/storage_view_model.dart';

import '../helpers/fake_storage_data_source.dart';

void main() {
  ProviderContainer createContainer(FakeStorageDataSource fake) {
    final container = ProviderContainer(
      overrides: [storageDataSourceProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('persists expiry, limit, secure screen, and onboarding seen', () async {
    final fake = FakeStorageDataSource();
    final container = createContainer(fake);
    await container.read(storageViewModelProvider.future);
    final vm = container.read(storageViewModelProvider.notifier);

    await vm.setExpiryHours(168);
    await vm.setMaxHistoryEntries(1000);
    await vm.setSecureScreenEnabled(true);
    await vm.markOnboardingSeen();

    expect(fake.prefs?.expiryHours, 168);
    expect(fake.prefs?.maxHistoryEntries, 1000);
    expect(fake.secureScreenEnabled, isTrue);
    expect(fake.prefs?.onboardingSeen, isTrue);
  });

  test('handles invalid signature rule import and wipe all data', () async {
    final fake = FakeStorageDataSource(
      importResult: RuleImportResult(
        status: RuleImportStatus.invalidSignature,
        ruleCount: 0,
        errorDetail: 'signature_mismatch',
      ),
    );
    final container = createContainer(fake);
    await container.read(storageViewModelProvider.future);
    final vm = container.read(storageViewModelProvider.notifier);

    final outcome = await vm.importSignedRuleFile();
    expect(outcome.status, StorageRuleImportStatus.invalidSignature);

    await vm.setSecureScreenEnabled(true);
    await vm.wipeAllData();
    expect(fake.wipeCalls, 1);
    expect(fake.prefs, isNull);
    expect(fake.secureScreenEnabled, isFalse);
  });
}
