import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import 'payment_page.dart';
import 'receipt.dart';
import '../../shared/scanner_page.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final s = Store.i;
  final search = TextEditingController();
  String category = 'Todas';

  Cart get cart => s.cart;

  List<Product> get filtered {
    final list = s.products.where((p) => (category == 'Todas' || p.category == category) && productMatches(p, search.text)).toList();
    list.sort((a, b) {
      // disponibles primero, luego por nombre
      final ao = a.stock > 0 ? 0 : 1;
      final bo = b.stock > 0 ? 0 : 1;
      return ao != bo ? ao.compareTo(bo) : a.name.compareTo(b.name);
    });
    return list;
  }

  void _add(Product p) {
    if (p.stock == 0) {
      toast(context, '${p.name} está agotado', error: true);
    } else if (!cart.add(p)) {
      toast(context, 'Solo hay ${p.stock} unidades de ${p.name}', error: true);
    }
  }

  /// Lector USB / teclado: si el texto es un código exacto, lo agrega directo.
  void _submitSearch(String value) {
    final p = s.byCode(value);
    if (p != null) {
      _add(p);
      setState(search.clear);
    }
  }

  Future<void> _scan() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ScannerPage(
        title: 'Escaneando ventas',
        doneLabel: 'Ver carrito',
        summary: () => '${cart.count} ítems · ${money(cart.total)}',
        onCode: (code) {
          final p = s.byCode(code);
          if (p == null) return (false, 'Código $code no registrado en el inventario');
          if (p.stock == 0) return (false, '${p.name}: agotado');
          if (!cart.add(p)) return (false, 'Stock insuficiente de ${p.name} (${p.stock})');
          return (true, '✔ ${p.name} · ${money(p.price)}  (x${cart.qty[p.id]})');
        },
      ),
    ));
  }

  Future<void> _pay() async {
    if (cart.isEmpty) return;
    final sale = await Navigator.of(context).push<Sale>(MaterialPageRoute(builder: (_) => const PaymentPage()));
    if (sale != null && mounted) showReceipt(context, sale);
  }

  void _openCartSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: ListenableBuilder(
          listenable: cart,
          builder: (_, __) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _cartPanel(onPay: () {
              Navigator.pop(c);
              _pay();
            }),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([s, cart]),
        builder: (context, _) => LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 900;
          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _catalog(c.maxWidth - 420)),
              SizedBox(width: 400, child: Padding(padding: const EdgeInsets.fromLTRB(0, 20, 20, 20), child: _cartPanel(onPay: _pay))),
            ]);
          }
          return Column(children: [
            Expanded(child: _catalog(c.maxWidth)),
            if (!cart.isEmpty) _bottomBar(),
          ]);
        }),
      );

  Widget _bottomBar() => Container(
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, -4))]),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  onTap: _openCartSheet,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.shopping_cart, size: 16, color: brandRed),
                      const SizedBox(width: 6),
                      Text('${cart.count} ítems · toca para ver', style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
                    ]),
                    Text(money(cart.total), style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w800, color: brandDark)),
                  ]),
                ),
              ),
              FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: brandGreen, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16)), onPressed: _pay, icon: const Icon(Icons.payments_rounded), label: const Text('Cobrar')),
            ]),
          ),
        ),
      );

  Widget _catalog(double width) {
    final list = filtered;
    final cols = (width / 200).floor().clamp(2, 6);
    final present = categories.where((c) => s.products.any((p) => p.category == c)).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ventas', style: Theme.of(context).textTheme.headlineSmall),
        const Text('Toca un producto, escanéalo o usa un lector de código de barras.', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Buscar: nombre, categoría, marca o código',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: search.text.isEmpty ? null : IconButton(onPressed: () => setState(search.clear), icon: const Icon(Icons.close)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Escanear')),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip('Todas', Icons.apps, brandRed, s.products.length),
            for (final cat in present) _chip(cat, catStyle(cat).icon, catStyle(cat).color, s.products.where((p) => p.category == cat).length),
          ]),
        ),
        const SizedBox(height: 16),
        if (s.products.isEmpty)
          const EmptyState(icon: Icons.inventory_2_outlined, text: 'Aún no hay productos.\nRegístralos en Inventario escaneando su código de barras.')
        else if (list.isEmpty)
          const EmptyState(icon: Icons.search_off, text: 'No encontramos productos con esa búsqueda')
        else
          LayoutBuilder(builder: (context, box) {
            final w = (box.maxWidth - (cols - 1) * 12) / cols;
            return Wrap(spacing: 12, runSpacing: 12, children: [for (final p in list) SizedBox(width: w, child: _productCard(p))]);
          }),
      ]),
    );
  }

  Widget _chip(String label, IconData icon, Color color, int count) {
    final selected = category == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(icon, size: 16, color: selected ? Colors.white : color),
        label: Text('$label · $count'),
        selected: selected,
        selectedColor: color,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? color : const Color(0xffe4dbd0)),
        showCheckmark: false,
        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87, fontWeight: FontWeight.w700),
        onSelected: (_) => setState(() => category = label),
      ),
    );
  }

  Widget _productCard(Product p) {
    final inCart = cart.qty[p.id] ?? 0;
    final level = stockLevel(p);
    final cat = catStyle(p.category);
    final soldOut = p.stock == 0;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: inCart > 0 ? brandRed : const Color(0xffece5dc), width: inCart > 0 ? 2.2 : 1)),
      child: InkWell(
        onTap: () => _add(p),
        child: Opacity(
          opacity: soldOut ? .6 : 1,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Container(
                height: 118,
                width: double.infinity,
                color: cat.color.withValues(alpha: .13),
                alignment: Alignment.center,
                child: ProductThumb(p, size: 92),
              ),
              Positioned(left: 8, top: 8, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: level.color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
              if (inCart > 0)
                Positioned(right: 8, top: 8, child: CircleAvatar(radius: 14, backgroundColor: brandRed, child: Text('$inCart', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)))),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CategoryTag(p.category),
                const SizedBox(height: 6),
                Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.2)),
                if (p.description.isNotEmpty) Text(p.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(money(p.price), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 19, color: brandRed))),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: soldOut ? Colors.black26 : brandRed, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 18),
                  ),
                ]),
                const SizedBox(height: 8),
                StockBadge(p, compact: true),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _cartPanel({required VoidCallback onPay}) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: brandRed.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.shopping_cart_rounded, color: brandRed)),
              const SizedBox(width: 10),
              Expanded(child: Text('Pedido del cliente (${cart.count})', style: Theme.of(context).textTheme.titleMedium)),
              if (!cart.isEmpty) TextButton.icon(onPressed: cart.clear, icon: const Icon(Icons.delete_sweep_outlined), label: const Text('Vaciar')),
            ]),
            const Divider(height: 24),
            Expanded(
              child: cart.isEmpty
                  ? const EmptyState(icon: Icons.add_shopping_cart, text: 'Agrega productos tocándolos\no escaneando su código')
                  : ListView(children: [
                      for (final e in cart.qty.entries)
                        if (s.byId(e.key) != null) _line(s.byId(e.key)!, e.value),
                    ]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xff1f9d55), Color(0xff0e6b3a)]), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('TOTAL', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                Text(money(cart.total), style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
              ]),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: brandRed, padding: const EdgeInsets.symmetric(vertical: 18)),
                onPressed: cart.isEmpty ? null : onPay,
                icon: const Icon(Icons.payments_rounded),
                label: const Text('Cobrar · Efectivo o Yape'),
              ),
            ),
          ]),
        ),
      );

  Widget _line(Product p, int qty) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          ProductThumb(p, size: 46),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${money(p.price)} c/u', style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
            ]),
          ),
          QtyStepper(qty: qty, onChanged: (n) => cart.setQty(p, n)),
          SizedBox(width: 72, child: Text(money(p.price * qty), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
      );

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }
}
