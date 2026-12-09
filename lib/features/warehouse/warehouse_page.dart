import 'package:flutter/material.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../../shared/scanner_page.dart';

class WarehousePage extends StatelessWidget {
  const WarehousePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final byCat = <String, int>{};
        for (final p in s.products) {
          byCat[p.category] = (byCat[p.category] ?? 0) + p.stock;
        }
        final maxCat = byCat.values.fold<int>(1, (m, v) => v > m ? v : m);
        final moves = s.movements.take(25).toList();
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Almacén', style: Theme.of(context).textTheme.headlineSmall),
                const Text('Controla lo que entra, lo que sale y lo que falta reponer.', style: TextStyle(color: Colors.black54)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [brandBlue, Color(0xff1b3a6b)]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: brandBlue.withValues(alpha: .3), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: Row(children: [
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.move_to_inbox, color: Colors.white, size: 30)),
                    const SizedBox(width: 14),
                    const Expanded(child: Text('¿Llegó mercadería?\nEscanea cada producto y actualiza el stock al instante.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, height: 1.35))),
                    const SizedBox(width: 10),
                    FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: brandBlue), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EntryPage())), icon: const Icon(Icons.qr_code_scanner), label: const Text('Registrar entrada')),
                  ]),
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 14, runSpacing: 14, children: [
                  MetricCard(label: 'Unidades en almacén', value: '${s.totalUnits}', icon: Icons.warehouse_outlined, color: brandBlue),
                  MetricCard(label: 'Valor a costo', value: money(s.inventoryCost), icon: Icons.savings_outlined, color: brandGreen),
                  MetricCard(label: 'Valor a precio venta', value: money(s.inventoryRetail), icon: Icons.sell_outlined, color: brandAmber),
                  MetricCard(label: 'Ganancia potencial', value: money(s.inventoryRetail - s.inventoryCost), icon: Icons.trending_up, color: const Color(0xff5b3a8c)),
                  MetricCard(label: 'Agotados', value: '${s.products.where((p) => p.stock == 0).length}', icon: Icons.remove_shopping_cart, color: stockRed),
                ]),
                const SizedBox(height: 18),
                Panel(
                  title: 'Stock por categoría',
                  icon: Icons.donut_small_outlined,
                  child: byCat.isEmpty
                      ? const EmptyState(icon: Icons.inventory_2_outlined, text: 'Sin productos')
                      : Column(children: [
                          for (final e in byCat.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(children: [
                                CircleAvatar(radius: 18, backgroundColor: catStyle(e.key).color, child: Icon(catStyle(e.key).icon, color: Colors.white, size: 18)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: e.value / maxCat, minHeight: 8, color: catStyle(e.key).color, backgroundColor: const Color(0xfff0ebe4))),
                                  ]),
                                ),
                                const SizedBox(width: 12),
                                Text('${e.value} u.', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ]),
                            ),
                        ]),
                ),
                const SizedBox(height: 16),
                Panel(
                  title: 'Alertas de reposición (${s.lowStock.length})',
                  icon: Icons.warning_amber_rounded,
                  child: s.lowStock.isEmpty
                      ? const EmptyState(icon: Icons.check_circle_outline, text: 'Nada por reponer')
                      : Column(children: [
                          for (final p in s.lowStock)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: ProductThumb(p, size: 44),
                              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text('${p.location} · mínimo ${p.minStock}${s.supplierById(p.supplierId) == null ? '' : ' · ${s.supplierById(p.supplierId)!.name}'}'),
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                StockBadge(p),
                                IconButton(tooltip: 'Reponer', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntryPage(initial: p))), icon: const Icon(Icons.add_circle, color: brandRed)),
                              ]),
                            ),
                        ]),
                ),
                const SizedBox(height: 16),
                Panel(
                  title: 'Movimientos recientes',
                  icon: Icons.swap_vert,
                  child: moves.isEmpty
                      ? const EmptyState(icon: Icons.history, text: 'Aún no hay movimientos')
                      : Column(children: [for (final m in moves) _move(m)]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _move(Movement m) {
    final (color, icon, label) = switch (m.type) {
      'entrada' => (brandGreen, Icons.south_west, 'Entrada'),
      'venta' => (brandRed, Icons.north_east, 'Venta'),
      _ => (brandAmber, Icons.tune, 'Ajuste'),
    };
    final d = m.date;
    final when = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(radius: 18, backgroundColor: color.withValues(alpha: .14), foregroundColor: color, child: Icon(icon, size: 18)),
      title: Text(m.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('$label · $when${m.note.isEmpty ? '' : ' · ${m.note}'}'),
      trailing: Text(m.qty > 0 ? '+${m.qty}' : '${m.qty}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
    );
  }
}

/// Registro de una entrada de mercadería (factura del proveedor) con varias líneas.
class EntryPage extends StatefulWidget {
  const EntryPage({super.key, this.initial, this.initialSupplierId});
  final Product? initial;
  final String? initialSupplierId;

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  final s = Store.i;
  final lines = <EntryLine>[];
  final note = TextEditingController();
  String? supplierId;

  @override
  void initState() {
    super.initState();
    supplierId = widget.initialSupplierId;
    final p = widget.initial;
    if (p != null) {
      lines.add(EntryLine(p, (p.minStock * 2 - p.stock).clamp(1, 9999), p.cost));
      supplierId ??= p.supplierId;
    }
  }

  double get totalCost => lines.fold(0.0, (sum, l) => sum + l.qty * l.unitCost);

  void _addProduct(Product p) {
    final existing = lines.where((l) => l.product.id == p.id).firstOrNull;
    setState(() {
      if (existing != null) {
        existing.qty++;
      } else {
        lines.add(EntryLine(p, 1, p.cost));
      }
    });
  }

  Future<void> _scan() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ScannerPage(
        title: 'Escaneando entrada',
        doneLabel: 'Terminar',
        summary: () => '${lines.fold<int>(0, (a, l) => a + l.qty)} unidades',
        onCode: (code) {
          final p = s.byCode(code);
          if (p == null) return (false, 'Código $code no registrado. Regístralo primero en Inventario.');
          _addProduct(p);
          final l = lines.firstWhere((l) => l.product.id == p.id);
          return (true, '✔ ${p.name}  (x${l.qty})');
        },
      ),
    ));
  }

  Future<void> _pick() async {
    final p = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: ListView(children: [
          for (final p in [...s.products]..sort((a, b) => a.name.compareTo(b.name)))
            ListTile(leading: ProductThumb(p, size: 40), title: Text(p.name), subtitle: Text('${p.stock} en stock · costo ${money(p.cost)}'), onTap: () => Navigator.pop(c, p)),
        ]),
      ),
    );
    if (p != null) _addProduct(p);
  }

  void _save() {
    if (lines.isEmpty) {
      toast(context, 'Agrega al menos un producto', error: true);
      return;
    }
    s.addEntry(lines: lines, supplierId: supplierId, note: note.text.trim().isEmpty ? 'Entrada de mercadería' : note.text.trim());
    Navigator.pop(context);
    toast(context, 'Entrada registrada: stock actualizado');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Registrar entrada')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Panel(
                  title: 'Datos de la entrada',
                  icon: Icons.receipt_long_outlined,
                  child: Column(children: [
                    DropdownButtonFormField<String?>(
                      initialValue: supplierId,
                      decoration: const InputDecoration(labelText: 'Proveedor', prefixIcon: Icon(Icons.local_shipping_outlined)),
                      items: [const DropdownMenuItem<String?>(value: null, child: Text('Sin proveedor')), for (final sp in s.suppliers) DropdownMenuItem<String?>(value: sp.id, child: Text(sp.name))],
                      onChanged: (v) => setState(() => supplierId = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: note, decoration: const InputDecoration(labelText: 'Nota / N° de guía o factura', prefixIcon: Icon(Icons.notes))),
                  ]),
                ),
                const SizedBox(height: 16),
                Panel(
                  title: 'Productos recibidos (${lines.length})',
                  icon: Icons.inventory_2_outlined,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Escanear productos')),
                      OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.list_alt), label: const Text('Elegir de la lista')),
                    ]),
                    const SizedBox(height: 14),
                    if (lines.isEmpty)
                      const EmptyState(icon: Icons.qr_code_scanner, text: 'Escanea cada producto: sumará 1 unidad por lectura.')
                    else
                      for (final l in lines) _line(l),
                    if (lines.isNotEmpty) ...[
                      const Divider(height: 28),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Total de la compra', style: TextStyle(fontWeight: FontWeight.w800)),
                        Text(money(totalCost), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
                      ]),
                    ],
                  ]),
                ),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: brandGreen, padding: const EdgeInsets.symmetric(vertical: 18)), onPressed: _save, icon: const Icon(Icons.save_alt), label: const Text('Guardar entrada y actualizar stock'))),
              ]),
            ),
          ),
        ),
      );

  Widget _line(EntryLine l) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          ProductThumb(l.product, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Row(children: [
                const Text('Costo: S/ ', style: TextStyle(color: Colors.black54, fontSize: 13)),
                SizedBox(
                  width: 70,
                  height: 34,
                  child: TextFormField(
                    initialValue: l.unitCost.toStringAsFixed(2),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(fontSize: 14),
                    decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                    onChanged: (v) => setState(() => l.unitCost = double.tryParse(v.replaceAll(',', '.')) ?? l.unitCost),
                  ),
                ),
              ]),
            ]),
          ),
          QtyStepper(qty: l.qty, onChanged: (n) => setState(() => n <= 0 ? lines.remove(l) : l.qty = n)),
        ]),
      );

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }
}
