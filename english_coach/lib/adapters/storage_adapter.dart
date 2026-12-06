import 'package:shared_preferences/shared_preferences.dart';

import '../domain/ports.dart';

/// Adaptador de almacenamiento local (solo en el teléfono).
class StorageAdapter implements StoragePort {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async =>
      (await SharedPreferences.getInstance()).setString(key, value);
}
