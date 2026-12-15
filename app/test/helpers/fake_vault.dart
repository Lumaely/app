import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely/app.dart';
import 'package:lumaely/core/time/clock_provider.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely/data/settings/device_settings.dart';
import 'package:lumaely/data/vault/vault.dart';
import 'package:lumaely/data/vault/vault_state.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_crypto/lumaely_crypto.dart';

import 'fake_entry_repository.dart';
import 'memory_device_settings.dart';

/// a vault that loads whatever the test says, without files or keys
/// - [onCreate]: what creating a diary does (it must open it)
class FakeVault extends Vault {
  new(this.load, {this.onCreate});

  final Future<VaultState> Function() load;
  final Future<VaultOpen> Function(String password)? onCreate;

  @override
  Future<VaultState> build() => load();

  @override
  Future<RecoveryKey> create(String password) async {
    final opened = await onCreate!(password);
    state = AsyncData(opened);
    return opened.newRecoveryKey!;
  }

  void set(VaultState next) => state = AsyncData(next);
}

/// pumps the whole app on a [FakeVault] that loads with [load]
/// - [entries]: used instead of the entries of the open diary, none by default
/// - [clock]: used instead of the device's clock
/// - [settings]: the device settings, empty by default
Future<FakeVault> launchApp(
  WidgetTester tester,
  Future<VaultState> Function() load, {
  Future<VaultOpen> Function(String password)? onCreate,
  EntryRepository? entries,
  Clock? clock,
  DeviceSettings? settings,
}) async {
  final vault = FakeVault(load, onCreate: onCreate);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        vaultProvider.overrideWith(() => vault),
        entryRepositoryProvider.overrideWithValue(
          entries ?? FakeEntryRepository(),
        ),
        if (clock != null) clockProvider.overrideWithValue(clock),
        deviceSettingsProvider.overrideWithValue(
          settings ?? MemoryDeviceSettings(),
        ),
      ],
      child: const App(),
    ),
  );
  return vault;
}
