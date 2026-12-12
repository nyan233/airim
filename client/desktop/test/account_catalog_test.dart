import 'dart:io';
import 'package:airim_desktop/core/account_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Accounts survive restart with isolated paths and legacy state preserved',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'airim-account-catalog-',
      );
      final catalog = AccountCatalog(directory);
      await catalog.load();
      const gateway = 'http://localhost:8080';
      final original = catalog.statePath(gateway, '');
      final slot = catalog.newSlot();
      await catalog.remember(gateway, '', '9', '原账号');
      await Future.wait([
        catalog.remember(gateway, slot, '17', '小鹿'),
        catalog.select(gateway, slot),
      ]);
      final restored = AccountCatalog(directory);
      await restored.load();
      expect(restored.active(gateway), slot);
      expect(restored.accounts(gateway).length, 2);
      expect(restored.statePath(gateway, ''), original);
      expect(restored.statePath(gateway, slot), isNot(original));
      expect(
        restored.statePath('http://another:8080', slot),
        isNot(restored.statePath(gateway, slot)),
      );
      expect(restored.accounts('http://another:8080'), isEmpty);
      expect(
        restored.statePath(gateway, '', override: '/tmp/demo.pb'),
        '/tmp/demo.pb',
      );
      expect(
        restored.statePath(gateway, slot, override: '/tmp/demo.pb'),
        isNot('/tmp/demo.pb'),
      );
      await restored.select(gateway, '');
      expect(restored.accounts(gateway).length, 2);
      expect(restored.statePath(gateway, ''), original);
    },
  );
}
