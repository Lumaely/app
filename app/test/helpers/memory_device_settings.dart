import 'package:lumaely/data/settings/device_settings.dart';

/// device settings kept in memory, for tests
class MemoryDeviceSettings implements DeviceSettings {
  final Map<String, String> values = {};

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}
