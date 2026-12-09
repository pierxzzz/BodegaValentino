import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';

/// Cantidad sugerida para volver a llenar el stock (el doble del mínimo).
int suggestedRestock(Product p) {
  final n = p.minStock * 2 - p.stock;
  return n < 1 ? 1 : n;
}

String _digits(String v) => v.replaceAll(RegExp(r'[^0-9]'), '');

/// Inicio del proveedor: solo ve lo suyo (sus productos, stock y reposición).
class SupplierHomePage extends StatelessWidget {
  const SupplierHomePage({super.key, required this.onGo});
  final void Function(String id) onGo;

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, 'No se pudo abrir el enlace', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final me = s.current!;
        final mine = s.myProducts;
        final low = mine.where((p) => p.low).toList()..sort((a, b) => a.stock.compareTo(b.stock));
        final out = mine.where((p) => p.stock <= 0).length;
        final units = mine.fold<int>(0, (sum, p) => sum + p.stock);
        final entries = s.myEntries.take(6).toList();
        final st = s.settings;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                HeroBanner(
                  title: 'Hola, ${me.display} 👋',
                  subtitle: '${s.mySupplier?.name ?? 'Proveedor'} · abastece a ${st.business}',
                  icon: Icons.local_shipping_rounded,
                  colors: const [Color(0xff14305f), brandBlue, Color(0xff3fa3d9)],
                  child: Wrap(spacing: 10, runSpacing: 10, children: [
                    HeroButton(icon: Icons.inventory_2, label: 'Ver mis productos', filled: true, onPressed: () => onGo('productos')),
                    if (st.phone.isNotEmpty) HeroButton(icon: Icons.chat, label: 'WhatsApp a la bodega', onPressed: () => _open(context, 'https://wa.me/${_digits(st.phone)}?text=${Uri.encodeComponent('Hola, soy ${me.display} de ${s.mySupplier?.name ?? 'su proveedor'}.')}')),
                  ]),
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 14, runSpacing: 14, children: [
                  MetricCard(label: 'Mis productos', value: '${mine.length}', icon: Icons.inventory_2, color: brandBlue),
                  MetricCard(label: 'Unidades en la bodega', value: '$units', icon: Icons.stacked_bar_chart, color: const Color(0xff5b3a8c)),
                  MetricCard(label: 'Por reponer', value: '${low.length}', icon: Icons.warning_amber_rounded, color: stockOrange),
                  MetricCard(label: 'Agotados', value: '$out', icon: Icons.cancel, color: stockRed),
                ]),
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, c) {
                  final cards = <Widget>[
                    Panel(
                      title: 'Necesitan reposición',
                      icon: Icons.notifications_active_outlined,
                      child: low.isEmpty
                          ? const EmptyState(icon: Icons.check_circle_outline, text: 'Todo tu stock está en orden')
                          : Column(children: [
                              for (final p in low.take(8))
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: ProductThumb(p, size: 42),
                                  title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('Sugerido: llevar ${suggestedRestock(p)} u.'),
                                  trailing: StockBadge(p, compact: true),
                                ),
                            ]),
                    ),
                    Panel(
                      title: 'Mis últimas entregas',
                      icon: Icons.move_to_inbox_outlined,
                      child: entries.isEmpty
                          ? const EmptyState(icon: Icons.local_shipping_outlined, text: 'Aún no hay entregas registradas')
                          : Column(children: [
                              for (final m in entries)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const CircleAvatar(backgroundColor: Color(0xffe6f4ec), foregroundColor: stockGreen, child: Icon(Icons.add)),
                                  title: Text(m.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('${fmtDate(m.date)} · ${fmtTime(m.date)}'),
                                  trailing: Text('+${m.qty} u.', style: const TextStyle(color: stockGreen, fontWeight: FontWeight.w900)),
                                ),
                            ]),
                    ),
                    Panel(
                      title: 'Contacto de la bodega',
                      icon: Icons.storefront_outlined,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(st.business, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        if (st.address.isNotEmpty) Text(st.address, style: const TextStyle(color: Colors.black54)),
                        if (st.phone.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(spacing: 10, runSpacing: 10, children: [
                            OutlinedButton.icon(onPressed: () => _open(context, 'tel:${st.phone}'), icon: const Icon(Icons.call, size: 18), label: Text(st.phone)),
                            OutlinedButton.icon(onPressed: () => _open(context, 'https://wa.me/${_digits(st.phone)}'), icon: const Icon(Icons.chat, size: 18, color: brandGreen), label: const Text('WhatsApp')),
                          ]),
                        ] else
                          const Padding(padding: EdgeInsets.only(top: 8), child: Text('La bodega aún no registró un teléfono.', style: TextStyle(color: Colors.black45))),
                      ]),
                    ),
                  ];
                  if (c.maxWidth < 760) {
                    return Column(children: [for (final w in cards) Padding(padding: const EdgeInsets.only(bottom: 16), child: SizedBox(width: double.infinity, child: w))]);
                  }
                  return Wrap(spacing: 16, runSpacing: 16, children: [for (final w in cards) SizedBox(width: (c.maxWidth - 16) / 2, child: w)]);
                }),
              ]),
            ),
          ),
        );
      },
    );
  }
}

/// Lista de solo lectura con los productos del proveedor (sin precios de venta ni márgenes).
class SupplierProductsPage extends StatefulWidget {
  const SupplierProductsPage({super.key});

  @override
  State<SupplierProductsPage> createState() => _SupplierProductsPageState();
}

class _SupplierProductsPageState extends State<SupplierProductsPage> {
  final search = TextEditingController();
  bool onlyLow = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Store.i,
        builder: (context, _) {
          final list = Store.i.myProducts.where((p) => productMatches(p, search.text) && (!onlyLow || p.low)).toList()..sort((a, b) => a.stock.compareTo(b.stock));
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        controller: search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(hintText: 'Buscar por nombre, código o categoría', prefixIcon: Icon(Icons.search)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilterChip(label: const Text('Solo por reponer'), avatar: const Icon(Icons.warning_amber_rounded, size: 18, color: stockOrange), selected: onlyLow, onSelected: (v) => setState(() => onlyLow = v)),
                  ]),
                ),
                Expanded(
                  child: list.isEmpty
                      ? const EmptyState(icon: Icons.inventory_2_outlined, text: 'No hay productos vinculados a tu cuenta todavía.\nLa bodega los asignará cuando registre tus entregas.')
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final p = list[i];
                            final level = stockLevel(p);
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(children: [
                                  ProductThumb(p, size: 60),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                      const SizedBox(height: 4),
                                      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                                        CategoryTag(p.category),
                                        Text('Cód. ${p.code}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
                                      ]),
                                      const SizedBox(height: 6),
                                      Text('Mínimo ${p.minStock} u.${p.low ? ' · sugerido llevar ${suggestedRestock(p)} u.' : ''}', style: TextStyle(color: p.low ? level.color : Colors.black54, fontSize: 12.5, fontWeight: p.low ? FontWeight.w700 : FontWeight.w400)),
                                    ]),
                                  ),
                                  const SizedBox(width: 10),
                                  StockBadge(p),
                                ]),
                              ),
                            );
                          },
                        ),
                ),
              ]),
            ),
          );
        },
      );

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }
}
