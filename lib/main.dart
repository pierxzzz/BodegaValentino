import 'package:flutter/material.dart';

import 'features/dashboard/dashboard_page.dart';
import 'features/auth/login_page.dart';
import 'database/store.dart';
import 'shared/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.i.init();
  runApp(const ValentinoApp());
}

class ValentinoApp extends StatelessWidget {
  const ValentinoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Valentino Inventario',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: ListenableBuilder(
          listenable: Store.i,
          builder: (context, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Store.i.current == null ? const LoginPage(key: ValueKey('login')) : const DashboardPage(key: ValueKey('dashboard')),
          ),
        ),
      );
}
