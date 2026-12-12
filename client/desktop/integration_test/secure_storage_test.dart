import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:airim_desktop/core/platform_secret_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Native secure storage persists and reads back identity material',
    (tester) async {
      final store = PlatformSecretStore();
      final key =
          'airim-storage-check-${DateTime.now().microsecondsSinceEpoch}';
      const value = 'non-secret-storage-probe';
      await store.write(key, value);
      expect(await PlatformSecretStore().read(key), value);
    },
  );
}
