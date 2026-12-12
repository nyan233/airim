import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'secret_store.dart';

class PlatformSecretStore implements SecretStore {
  final FlutterSecureStorage storage = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  @override
  Future<String?> read(String key) => storage.read(key: key);
  @override
  Future<void> write(String key, String value) async {
    await storage.write(key: key, value: value);
    if (await storage.read(key: key) != value) {
      throw StateError('系统安全存储未能保存设备密钥，已停止私密发送');
    }
  }
}
