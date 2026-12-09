import 'package:flutter_test/flutter_test.dart';

import 'package:valentino/database/store.dart';

void main() {
  final store = Store.i;

  setUp(() {
    store.accounts.clear();
    store.suppliers.clear();
    store.current = null;
  });

  test('requires an administrator before supplier registration', () {
    final error = store.register(
      role: 'proveedor',
      name: 'Proveedor',
      username: 'proveedor',
      password: 'secure-password',
      company: 'Empresa',
      phone: '123456',
    );

    expect(error, 'Crea primero una cuenta de administrador');
    expect(store.suppliers, isEmpty);
    expect(store.accounts, isEmpty);
  });
}
