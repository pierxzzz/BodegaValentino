import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../inventory/inventory_page.dart';
import 'overview_page.dart';
import '../reports/reports_page.dart';
import '../sales/sales_page.dart';
import '../suppliers/supplier_home_page.dart';
import '../suppliers/suppliers_page.dart';
import '../warehouse/warehouse_page.dart';

class _Tab {
  const _Tab(this.id, this.label, this.icon, this.selected);
  final String id;
  final String label;
  final IconData icon;
  final IconData selected;
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final s = Store.i;
  int index = 0;

  static const adminTabs = [
    _Tab('resumen', 'Resumen', Icons.space_dashboard_outlined, Icons.space_dashboard),
    _Tab('inventario', 'Inventario', Icons.inventory_2_outlined, Icons.inventory_2),
    _Tab('ventas', 'Ventas', Icons.point_of_sale_outlined, Icons.point_of_sale),
    _Tab('reportes', 'Reportes', Icons.insights_outlined, Icons.insights),
    _Tab('almacen', 'Almacén', Icons.warehouse_outlined, Icons.warehouse),
    _Tab('proveedores', 'Proveedores', Icons.local_shipping_outlined, Icons.local_shipping),
  ];

  static const supplierTabs = [
    _Tab('inicio', 'Inicio', Icons.home_outlined, Icons.home),
    _Tab('productos', 'Mis productos', Icons.inventory_2_outlined, Icons.inventory_2),
  ];

  List<_Tab> get tabs => s.isSupplier ? supplierTabs : adminTabs;

  void go(String id) {
    final i = tabs.indexWhere((t) => t.id == id);
    if (i != -1) setState(() => index = i);
  }

  Widget _page(String id) => switch (id) {
        'resumen' => OverviewPage(onGo: go),
        'inventario' => const InventoryPage(),
        'ventas' => const SalesPage(),
        'reportes' => const ReportsPage(),
        'almacen' => const WarehousePage(),
        'inicio' => SupplierHomePage(onGo: go),
        'productos' => const SupplierProductsPage(),
        _ => const SuppliersPage(),
      };

  /// Cambio de contraseña (para proveedores; el administrador lo hace en Ajustes).
  void _password() {
    final oldPass = TextEditingController();
    final newPass = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Row(children: [Icon(Icons.lock_reset, color: brandRed), SizedBox(width: 10), Text('Mi cuenta')]),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: oldPass, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña actual', prefixIcon: Icon(Icons.lock_outline))),
            const SizedBox(height: 10),
            TextField(controller: newPass, obscureText: true, decoration: const InputDecoration(labelText: 'Nueva contraseña', prefixIcon: Icon(Icons.lock_reset))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final error = s.changePassword(oldPass.text, newPass.text);
              if (error != null) {
                toast(context, error, error: true);
                return;
              }
              Navigator.pop(c);
              toast(context, 'Contraseña actualizada');
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  /// Lista de cuentas (solo administrador): ver y eliminar.
  void _users() {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Row(children: [Icon(Icons.groups, color: brandRed), SizedBox(width: 10), Text('Usuarios y accesos')]),
        content: SizedBox(
          width: 460,
          child: ListenableBuilder(
            listenable: s,
            builder: (_, __) => Column(mainAxisSize: MainAxisSize.min, children: [
              for (final a in s.accounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(backgroundColor: (a.isAdmin ? brandRed : brandBlue).withValues(alpha: .14), foregroundColor: a.isAdmin ? brandRed : brandBlue, child: Icon(a.isAdmin ? Icons.admin_panel_settings : Icons.local_shipping)),
                  title: Text(a.display, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('@${a.username} · ${a.roleLabel}${a.isSupplier ? ' · ${s.supplierById(a.supplierId)?.name ?? ''}' : ''}'),
                  trailing: a.username == s.current?.username
                      ? const Chip(label: Text('Tú'), visualDensity: VisualDensity.compact)
                      : IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline, color: stockRed),
                          onPressed: () async {
                            final ok = await confirm(c, 'Eliminar cuenta', '¿Eliminar el acceso de ${a.display}?', action: 'Eliminar');
                            if (!ok || !c.mounted) return;
                            final error = s.deleteAccount(a);
                            if (error != null) toast(c, error, error: true);
                          },
                        ),
                ),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
      ),
    );
  }

  void _settings() {
    final st = s.settings;
    final business = TextEditingController(text: st.business);
    final ruc = TextEditingController(text: st.ruc);
    final address = TextEditingController(text: st.address);
    final phone = TextEditingController(text: st.phone);
    final yape = TextEditingController(text: st.yape);
    final holder = TextEditingController(text: st.yapeHolder);
    final limit = TextEditingController(text: st.yapeLimit.toStringAsFixed(0));
    final oldPass = TextEditingController();
    final newPass = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Row(children: [Icon(Icons.settings, color: brandRed), SizedBox(width: 10), Text('Ajustes del negocio')]),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 440,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Datos del comprobante', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(controller: business, decoration: const InputDecoration(labelText: 'Nombre de la bodega / empresa', prefixIcon: Icon(Icons.storefront))),
              const SizedBox(height: 10),
              TextField(controller: ruc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'RUC', prefixIcon: Icon(Icons.badge_outlined))),
              const SizedBox(height: 10),
              TextField(controller: address, decoration: const InputDecoration(labelText: 'Dirección', prefixIcon: Icon(Icons.place_outlined))),
              const SizedBox(height: 10),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono', prefixIcon: Icon(Icons.phone_outlined))),
              const SizedBox(height: 18),
              const Text('Yape', style: TextStyle(fontWeight: FontWeight.w800, color: yapePurple)),
              const SizedBox(height: 10),
              TextField(controller: holder, decoration: const InputDecoration(labelText: 'Nombre del titular (como sale en Yape)', prefixIcon: Icon(Icons.person_outline, color: yapePurple))),
              const SizedBox(height: 10),
              TextField(controller: yape, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Número de Yape', prefixIcon: Icon(Icons.phone_android, color: yapePurple))),
              const SizedBox(height: 10),
              TextField(controller: limit, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Límite mensual de Yape (S/)', prefixIcon: Icon(Icons.shield_outlined, color: yapePurple), helperText: 'Por defecto 26 750 (5 UIT). Ajústalo si tu límite cambia.')),
              const SizedBox(height: 18),
              OutlinedButton.icon(onPressed: _users, icon: const Icon(Icons.groups), label: const Text('Usuarios y accesos')),
              const SizedBox(height: 18),
              const Text('Seguridad', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(controller: oldPass, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña actual', prefixIcon: Icon(Icons.lock_outline))),
              const SizedBox(height: 10),
              TextField(controller: newPass, obscureText: true, decoration: const InputDecoration(labelText: 'Nueva contraseña (vacío = no cambiar)', prefixIcon: Icon(Icons.lock_reset))),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: stockRed, side: const BorderSide(color: stockRed)),
                onPressed: () async {
                  final ok = await confirm(context, 'Reiniciar todo', 'Se borrarán productos, proveedores, ventas y movimientos. Esta acción no se puede deshacer.', action: 'Borrar todo');
                  if (!ok || !c.mounted) return;
                  s.resetData();
                  Navigator.pop(c);
                  toast(c, 'Datos reiniciados en cero');
                },
                icon: const Icon(Icons.delete_forever),
                label: const Text('Reiniciar datos en cero'),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (newPass.text.isNotEmpty) {
                final error = s.changePassword(oldPass.text, newPass.text);
                if (error != null) {
                  toast(context, error, error: true);
                  return;
                }
              }
              s.saveSettings(Settings(
                business: business.text.trim().isEmpty ? 'Bodega Valentino' : business.text.trim(),
                ruc: ruc.text.trim(),
                address: address.text.trim(),
                phone: phone.text.trim(),
                yape: yape.text.trim(),
                yapeHolder: holder.text.trim(),
                yapeLimit: double.tryParse(limit.text.trim()) ?? st.yapeLimit,
              ));
              Navigator.pop(c);
              toast(context, 'Ajustes guardados');
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Widget _userChip(bool wide) {
    final me = s.current!;
    final color = me.isAdmin ? brandGold : const Color(0xff9ad0f5);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 6, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 14, backgroundColor: color, child: Icon(me.isAdmin ? Icons.admin_panel_settings : Icons.local_shipping, size: 16, color: brandDark)),
        if (wide) ...[
          const SizedBox(width: 8),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(me.display, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.1)),
            Text(me.roleLabel, style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 11, height: 1.1)),
          ]),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          // Si la sesión cambió de rol, evita un índice fuera de rango.
          if (index >= tabs.length) index = 0;
          final wide = MediaQuery.sizeOf(context).width >= 850;
          return Scaffold(
            appBar: AppBar(
              foregroundColor: Colors.white,
              iconTheme: const IconThemeData(color: Colors.white),
              actionsIconTheme: const IconThemeData(color: Colors.white),
              titleSpacing: 16,
              titleTextStyle: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
              flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [brandDark, brandRed, Color(0xffd9622b)]))),
              title: Row(children: [const ValentinoMark(size: 36), const SizedBox(width: 10), Flexible(child: Text(s.settings.business, overflow: TextOverflow.ellipsis))]),
              actions: [
                _userChip(wide),
                IconButton(tooltip: s.isAdmin ? 'Ajustes' : 'Mi cuenta', onPressed: s.isAdmin ? _settings : _password, icon: Icon(s.isAdmin ? Icons.settings_outlined : Icons.manage_accounts_outlined)),
                IconButton(tooltip: 'Cerrar sesión', onPressed: s.logout, icon: const Icon(Icons.logout)),
                const SizedBox(width: 4),
              ],
            ),
            body: Row(children: [
              if (wide)
                NavigationRail(
                  backgroundColor: sidebar,
                  selectedIndex: index,
                  onDestinationSelected: (v) => setState(() => index = v),
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: brandRed,
                  minWidth: 86,
                  selectedIconTheme: const IconThemeData(color: Colors.white),
                  unselectedIconTheme: IconThemeData(color: Colors.white.withValues(alpha: .65)),
                  selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                  unselectedLabelTextStyle: TextStyle(color: Colors.white.withValues(alpha: .65), fontSize: 12),
                  destinations: [for (final x in tabs) NavigationRailDestination(icon: Icon(x.icon), selectedIcon: Icon(x.selected), label: Text(x.label))],
                ),
              Expanded(child: AppBackground(child: IndexedStack(index: index, children: [for (final x in tabs) _page(x.id)]))),
            ]),
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: index,
                    labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
                    onDestinationSelected: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => index = v);
                    },
                    destinations: [for (final x in tabs) NavigationDestination(icon: Icon(x.icon), selectedIcon: Icon(x.selected, color: brandRed), label: x.label, tooltip: x.label)],
                  ),
          );
        },
      );
}
