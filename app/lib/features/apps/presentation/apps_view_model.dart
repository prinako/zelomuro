import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/inventory_platform_data_source.dart';
import '../data/inventory_repository_impl.dart';
import '../domain/entities/app_inventory.dart';
import '../domain/entities/app_permission.dart';
import '../domain/entities/installed_app.dart';
import '../domain/entities/settings_launch_result.dart';
import '../domain/repositories/inventory_repository.dart';
import '../domain/usecases/load_inventory_usecase.dart';
import '../domain/usecases/open_app_settings_usecase.dart';
import '../domain/usecases/open_privacy_settings_usecase.dart';

enum AppsSortMode { nameAsc, sensitiveGrantsDesc }

@immutable
class AppsViewState {
  const AppsViewState({
    required this.inventory,
    this.searchQuery = '',
    this.showSystemApps = false,
    this.sortMode = AppsSortMode.nameAsc,
    this.selectedCategory,
  });

  final AppInventory inventory;
  final String searchQuery;
  final bool showSystemApps;
  final AppsSortMode sortMode;
  final PermissionCategory? selectedCategory;

  List<InstalledApp> get visibleApps {
    final query = searchQuery.trim().toLowerCase();
    final filtered = inventory.apps.where((app) {
      if (!showSystemApps && app.isSystem) {
        return false;
      }
      if (selectedCategory != null) {
        final perm = app.permissionFor(selectedCategory!);
        if (perm == null || !perm.isGrantedOrLimited) {
          return false;
        }
      }
      if (query.isNotEmpty) {
        final matchesName = app.label.toLowerCase().contains(query);
        final matchesPkg = app.packageName.toLowerCase().contains(query);
        if (!matchesName && !matchesPkg) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (sortMode) {
        case AppsSortMode.nameAsc:
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        case AppsSortMode.sensitiveGrantsDesc:
          final diff = b.sensitiveGrantCount.compareTo(a.sensitiveGrantCount);
          if (diff != 0) {
            return diff;
          }
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      }
    });
    return filtered;
  }

  Map<PermissionCategory, int> get grantCounts {
    final baseApps = showSystemApps
        ? inventory.apps
        : inventory.apps.where((a) => !a.isSystem);
    final counts = <PermissionCategory, int>{
      for (final c in PermissionCategory.values) c: 0,
    };
    for (final app in baseApps) {
      for (final perm in app.reviewedPermissions) {
        if (perm.isGrantedOrLimited) {
          counts[perm.category] = (counts[perm.category] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  AppsViewState copyWith({
    AppInventory? inventory,
    String? searchQuery,
    bool? showSystemApps,
    AppsSortMode? sortMode,
    PermissionCategory? selectedCategory,
    bool clearCategory = false,
  }) {
    return AppsViewState(
      inventory: inventory ?? this.inventory,
      searchQuery: searchQuery ?? this.searchQuery,
      showSystemApps: showSystemApps ?? this.showSystemApps,
      sortMode: sortMode ?? this.sortMode,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
    );
  }
}

final inventoryDataSourceProvider = Provider<InventoryPlatformDataSource>(
  (ref) => PigeonInventoryDataSource(),
);

final inventoryRepositoryProvider = Provider<InventoryRepository>(
  (ref) => InventoryRepositoryImpl(ref.watch(inventoryDataSourceProvider)),
);

final loadInventoryUseCaseProvider = Provider<LoadInventoryUseCase>(
  (ref) => LoadInventoryUseCase(ref.watch(inventoryRepositoryProvider)),
);

final openAppSettingsUseCaseProvider = Provider<OpenAppSettingsUseCase>(
  (ref) => OpenAppSettingsUseCase(ref.watch(inventoryRepositoryProvider)),
);

final openPrivacySettingsUseCaseProvider = Provider<OpenPrivacySettingsUseCase>(
  (ref) => OpenPrivacySettingsUseCase(ref.watch(inventoryRepositoryProvider)),
);

class AppsViewModel extends AsyncNotifier<AppsViewState> {
  bool _pendingRefreshAfterSettings = false;

  @override
  Future<AppsViewState> build() async {
    final inventory = await ref.read(loadInventoryUseCaseProvider)();
    return AppsViewState(inventory: inventory);
  }

  Future<void> refresh() async {
    final previous = state.asData?.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final inventory = await ref.read(loadInventoryUseCaseProvider)();
      if (previous == null) {
        return AppsViewState(inventory: inventory);
      }
      return previous.copyWith(inventory: inventory);
    });
  }

  void setSearchQuery(String query) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(searchQuery: query));
  }

  void setShowSystemApps(bool value) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(showSystemApps: value));
  }

  void setSortMode(AppsSortMode mode) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(sortMode: mode));
  }

  void toggleCategoryFilter(PermissionCategory category) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    if (current.selectedCategory == category) {
      state = AsyncData(current.copyWith(clearCategory: true));
    } else {
      state = AsyncData(current.copyWith(selectedCategory: category));
    }
  }

  Future<SettingsLaunchResult> openAppSettings(String packageName) async {
    final result = await ref.read(openAppSettingsUseCaseProvider)(packageName);
    if (result == SettingsLaunchResult.opened) {
      _pendingRefreshAfterSettings = true;
    }
    return result;
  }

  Future<SettingsLaunchResult> openPrivacySettings() async {
    final result = await ref.read(openPrivacySettingsUseCaseProvider)();
    if (result == SettingsLaunchResult.opened) {
      _pendingRefreshAfterSettings = true;
    }
    return result;
  }

  Future<void> onAppResumed() async {
    if (!_pendingRefreshAfterSettings) {
      return;
    }
    _pendingRefreshAfterSettings = false;
    await refresh();
  }
}

final appsViewModelProvider =
    AsyncNotifierProvider<AppsViewModel, AppsViewState>(AppsViewModel.new);

final appIconProvider = FutureProvider.family<Uint8List?, String>((
  ref,
  packageName,
) {
  return ref
      .watch(inventoryRepositoryProvider)
      .loadAppIcon(packageName, sizePx: 96);
});
