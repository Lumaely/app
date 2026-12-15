import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'device_settings.g.dart';

/// small choices of this device, not of the diary (e.g. the journal view)
/// - kept in clear (UserDefaults, SharedPreferences): never diary content
/// - keys and values are stored: never rename them
abstract interface class DeviceSettings {
  String? read(String key);

  Future<void> write(String key, String value);
}

/// [DeviceSettings] in the platform's preferences
final class SharedPreferencesDeviceSettings implements DeviceSettings {
  new(this._preferences);

  final SharedPreferencesWithCache _preferences;

  /// every key there is, the others are never read
  static const keys = {'journal_view'};

  static Future<SharedPreferencesDeviceSettings> load() async =>
      SharedPreferencesDeviceSettings(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: keys,
          ),
        ),
      );

  @override
  String? read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}

/// the settings of this device, loaded once at startup by the bootstrap
@Riverpod(keepAlive: true)
DeviceSettings deviceSettings(Ref ref) =>
    throw UnimplementedError('Provided by bootstrap()');
