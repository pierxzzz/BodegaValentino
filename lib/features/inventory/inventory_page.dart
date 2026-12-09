import 'package:flutter/material.dart';

import '../../services/barcode_lookup.dart';
import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../../shared/scanner_page.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final s = Store.i;
  final search = TextEditingController();
  String category = 'Todas';

  bool get canEdit => s.isAdmin;

  List<Product> get filtered => s.products
      .where((p) =>
          (category == 'Todas' || p.category == category) &&
          productMatches(p, search.text))
      .toList()
    ..sort((a, b) => normalize(a.name).compareTo(normalize(b.name)));

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) => const ScannerPage(title: 'Escanear producto')));
    if (!mounted || code == null) return;
    final found = s.byCode(code);

    if (found != null) {
      if (!canEdit) {
        _info(found);
        return;
      }
      _foundSheet(found);
      return;
    }

    if (!canEdit) {
      toast(context, 'Código $code no está registrado', error: true);
      return;
    }
    // Producto nuevo: intenta completar datos con Open Food Facts.
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()));
    final hint = await lookupBarcode(code);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (hint == null) {
      toast(context,
          'No está en la base pública. Completa los datos manualmente.');
    }
    showProductForm(context, code: code, hint: hint);
  }

  void _info(Product p) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(p.name),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: ProductThumb(p, size: 90)),
              const SizedBox(height: 14),
              Text('Categoría: ${p.category}'),
              Text('Código: ${p.code}'),
              Text('Precio de venta: ${money(p.price)}'),
              Text('Ubicación: ${p.location}'),
              const SizedBox(height: 8),
              StockBadge(p),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))
        ],
      ),
    );
  }

  void _foundSheet(Product p) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ProductThumb(p, size: 76),
          const SizedBox(height: 12),
          Text(p.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          Text('${money(p.price)} · ${p.stock} en stock',
              style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 6),
          const Text('Este producto ya está registrado.',
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      _addStock(p);
                    },
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Sumar stock'))),
            const SizedBox(width: 10),
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      showProductForm(context, product: p);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'))),
          ]),
        ]),
      ),
    );
  }

  Future<void> _addStock(Product p) async {
    final n = await askNumber(context, title: 'Sumar stock a ${p.name}');
    if (n == null || !mounted) return;
    s.addEntry(
        lines: [EntryLine(p, n, p.cost)],
        supplierId: p.supplierId,
        note: 'Ingreso manual');
    toast(context, '+$n unidades · ${p.name}');
  }

  Future<void> _adjust(Product p) async {
    final n = await askNumber(context,
        title: 'Ajustar stock real',
        label: 'Stock actual contado',
        initial: p.stock,
        allowZero: true);
    if (n == null || !mounted) return;
    s.adjustStock(p, n, 'Conteo físico');
    toast(context, 'Stock ajustado a $n');
  }

  Future<void> _delete(Product p) async {
    if (await confirm(context, 'Eliminar producto',
            '¿Eliminar "${p.name}" del inventario?',
            action: 'Eliminar') &&
        mounted) {
      s.deleteProduct(p);
      toast(context, 'Producto eliminado');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final list = filtered;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Inventario',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                          canEdit
                              ? 'Escanea para registrar productos nuevos o sumar stock.'
                              : 'Consulta precios y stock escaneando el código.',
                          style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 8),
                      _cloudStatus(),
                      const SizedBox(height: 16),
                      Wrap(spacing: 12, runSpacing: 12, children: [
                        MetricCard(
                            width: 200,
                            label: 'Productos en catálogo',
                            value: '${s.products.length}',
                            icon: Icons.inventory_2,
                            color: brandRed),
                        MetricCard(
                            width: 200,
                            label: 'Unidades en stock',
                            value: '${s.totalUnits}',
                            icon: Icons.stacked_bar_chart,
                            color: brandGreen),
                        MetricCard(
                            width: 200,
                            label: 'Con stock bajo',
                            value: '${s.lowStock.length}',
                            icon: Icons.warning_amber_rounded,
                            color: stockOrange),
                        if (canEdit)
                          MetricCard(
                              width: 200,
                              label: 'Valor a precio de venta',
                              value: money(s.inventoryRetail),
                              icon: Icons.sell,
                              color: brandBlue),
                      ]),
                      const SizedBox(height: 16),
                      Panel(
                        title: 'Buscar o escanear',
                        icon: Icons.search,
                        child: Column(children: [
                          Row(children: [
                            Expanded(
                                child: TextField(
                                    controller: search,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                        hintText:
                                            'Nombre, marca, categoría, estante o código',
                                        prefixIcon: const Icon(Icons.search),
                                        suffixIcon: search.text.isEmpty
                                            ? null
                                            : IconButton(
                                                onPressed: () =>
                                                    setState(search.clear),
                                                icon:
                                                    const Icon(Icons.close))))),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                                onPressed: _scan,
                                icon: const Icon(Icons.qr_code_scanner),
                                label: const Text('Escanear')),
                          ]),
                          const SizedBox(height: 14),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(children: [
                              _catChip('Todas', Icons.apps, brandRed,
                                  s.products.length),
                              for (final c in categories)
                                _catChip(
                                    c,
                                    catStyle(c).icon,
                                    catStyle(c).color,
                                    s.products
                                        .where((p) => p.category == c)
                                        .length),
                            ]),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 16),
                      Panel(
                        title: 'Catálogo (${list.length})',
                        icon: Icons.inventory_2_outlined,
                        trailing: canEdit
                            ? FilledButton.icon(
                                onPressed: () => showProductForm(context),
                                icon: const Icon(Icons.add),
                                label: const Text('Nuevo'))
                            : null,
                        child: list.isEmpty
                            ? const EmptyState(
                                icon: Icons.search_off, text: 'Sin resultados')
                            : LayoutBuilder(builder: (context, box) {
                                final columns = box.maxWidth >= 760
                                    ? 3
                                    : (box.maxWidth >= 500 ? 2 : 1);
                                final width =
                                    (box.maxWidth - (columns - 1) * 12) /
                                        columns;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (final p in list)
                                      SizedBox(width: width, child: _tile(p))
                                  ],
                                );
                              }),
                      ),
                    ]),
              ),
            ),
          );
        },
      );

  Widget _cloudStatus() {
    final synced = s.cloudStatus == 'Sincronizado';
    final syncing = s.cloudStatus == 'Sincronizando' ||
        s.cloudStatus == 'Pendiente de sincronizar' ||
        s.cloudStatus == 'Inicializando nube' ||
        s.cloudStatus == 'Conectando';
    final color = synced ? brandGreen : (syncing ? brandBlue : stockOrange);
    final icon = synced
        ? Icons.cloud_done_outlined
        : (syncing ? Icons.cloud_sync_outlined : Icons.cloud_off_outlined);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 17, color: color),
      const SizedBox(width: 6),
      Text('Datos: ${s.cloudStatus}',
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    ]);
  }

  Widget _catChip(String label, IconData icon, Color color, int count) {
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
        labelStyle: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w700),
        onSelected: (_) => setState(() => category = label),
      ),
    );
  }

  Widget _pill(IconData icon, String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: color.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(text,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w700, fontSize: 11.5)),
        ]),
      );

  Widget _tile(Product p) {
    final level = stockLevel(p);
    final marginColor =
        p.margin >= 20 ? stockGreen : (p.margin >= 10 ? stockYellow : stockRed);
    final supplier =
        s.supplierById(p.supplierId)?.name ?? 'Sin proveedor asignado';
    final category = catStyle(p.category);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: level.color.withValues(alpha: .7), width: 1.5),
      ),
      child: InkWell(
        onTap: canEdit
            ? () => showProductForm(context, product: p)
            : () => _info(p),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            Container(
              height: 132,
              width: double.infinity,
              color: category.color.withValues(alpha: .13),
              alignment: Alignment.center,
              child: ProductThumb(p, size: 104),
            ),
            Positioned(left: 10, top: 10, child: CategoryTag(p.category)),
            if (canEdit)
              Positioned(
                right: 4,
                top: 4,
                child: Material(
                  color: Colors.white.withValues(alpha: .94),
                  shape: const CircleBorder(),
                  child: PopupMenuButton<String>(
                    tooltip: 'Acciones del producto',
                    onSelected: (value) {
                      if (value == 'edit') showProductForm(context, product: p);
                      if (value == 'add') _addStock(p);
                      if (value == 'adjust') _adjust(p);
                      if (value == 'delete') _delete(p);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                              leading: Icon(Icons.edit_outlined),
                              title: Text('Editar'))),
                      PopupMenuItem(
                          value: 'add',
                          child: ListTile(
                              leading: Icon(Icons.add_box_outlined),
                              title: Text('Sumar stock'))),
                      PopupMenuItem(
                          value: 'adjust',
                          child: ListTile(
                              leading: Icon(Icons.fact_check_outlined),
                              title: Text('Ajustar (conteo)'))),
                      PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                              leading:
                                  Icon(Icons.delete_outline, color: brandRed),
                              title: Text('Eliminar'))),
                    ],
                  ),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16, height: 1.2)),
              if (p.description.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(p.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.black54, fontSize: 12.5, height: 1.3)),
              ],
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: Text(money(p.price),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: brandRed))),
                StockBadge(p),
              ]),
              if (canEdit) ...[
                const SizedBox(height: 4),
                Text('Costo ${money(p.cost)}',
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 12)),
              ],
              const Divider(height: 18),
              _detail(Icons.local_shipping_outlined, supplier),
              const SizedBox(height: 5),
              _detail(Icons.shelves, 'Ubicación: ${p.location}'),
              const SizedBox(height: 5),
              _detail(Icons.qr_code_2, 'Código: ${p.code}'),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                _pill(Icons.inventory_2_outlined, '${p.stock} unidades',
                    level.color),
                _pill(Icons.warning_amber_outlined, 'Mínimo ${p.minStock}',
                    stockOrange),
                if (canEdit)
                  _pill(Icons.trending_up,
                      'Margen ${p.margin.toStringAsFixed(0)}%', marginColor),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _detail(IconData icon, String text) => Row(children: [
        Icon(icon, size: 15, color: Colors.black54),
        const SizedBox(width: 6),
        Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 12))),
      ]);

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }
}

/// Formulario de producto (nuevo o edición) en una hoja inferior.
Future<void> showProductForm(BuildContext context,
    {Product? product, String? code, LookupResult? hint}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => ProductForm(product: product, code: code, hint: hint),
  );
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, this.product, this.code, this.hint});
  final Product? product;
  final String? code;
  final LookupResult? hint;

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final s = Store.i;
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(
      text: widget.product?.name ?? widget.hint?.name ?? '');
  late final code =
      TextEditingController(text: widget.product?.code ?? widget.code ?? '');
  late final price = TextEditingController(
      text: widget.product == null
          ? ''
          : widget.product!.price.toStringAsFixed(2));
  late final cost = TextEditingController(
      text: widget.product == null
          ? ''
          : widget.product!.cost.toStringAsFixed(2));
  late final stock =
      TextEditingController(text: '${widget.product?.stock ?? 0}');
  late final minStock =
      TextEditingController(text: '${widget.product?.minStock ?? 10}');
  late final location =
      TextEditingController(text: widget.product?.location ?? 'Estante A1');
  late final image = TextEditingController(
      text: widget.product?.imageUrl ?? widget.hint?.imageUrl ?? '');
  late final description =
      TextEditingController(text: widget.product?.description ?? '');
  late String category = widget.product?.category ?? 'Otros';
  late String? supplierId = widget.product?.supplierId;
  bool looking = false;

  bool get editing => widget.product != null;

  Product get preview => Product(
      id: 'x',
      name: name.text,
      category: category,
      code: code.text,
      stock: 0,
      price: 0,
      cost: 0,
      imageUrl: image.text.trim());

  Future<void> _scanCode() async {
    final c = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const ScannerPage()));
    if (c != null) setState(() => code.text = c);
  }

  Future<void> _lookup() async {
    if (code.text.trim().isEmpty) return;
    setState(() => looking = true);
    final r = await lookupBarcode(code.text);
    if (!mounted) return;
    setState(() {
      looking = false;
      if (r != null) {
        if (r.name != null) name.text = r.name!;
        if (r.imageUrl != null) image.text = r.imageUrl!;
      }
    });
    toast(
        context,
        r == null
            ? 'No se encontró en Open Food Facts'
            : 'Datos completados desde Open Food Facts');
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;
    final p = widget.product ??
        Product(
            id: s.newId(),
            name: '',
            category: category,
            code: '',
            stock: 0,
            price: 0,
            cost: 0);
    final newStock = int.parse(stock.text.trim());
    p
      ..name = name.text.trim()
      ..description = description.text.trim()
      ..category = category
      ..code = code.text.trim()
      ..price = double.parse(price.text.trim().replaceAll(',', '.'))
      ..cost = double.tryParse(cost.text.trim().replaceAll(',', '.')) ?? 0
      ..minStock = int.tryParse(minStock.text.trim()) ?? 10
      ..location =
          location.text.trim().isEmpty ? 'Almacén' : location.text.trim()
      ..imageUrl = image.text.trim().isEmpty ? null : image.text.trim()
      ..supplierId = supplierId;
    if (editing && newStock != p.stock) {
      s.adjustStock(p, newStock, 'Edición de producto');
    } else if (!editing) {
      p.stock = newStock;
    }
    s.upsertProduct(p);
    Navigator.pop(context);
    toast(
        context,
        editing
            ? 'Producto actualizado'
            : 'Producto registrado en el inventario');
  }

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;
  String? _num(String? v) =>
      double.tryParse((v ?? '').trim().replaceAll(',', '.')) == null
          ? 'Número inválido'
          : null;
  String? _int(String? v) =>
      int.tryParse((v ?? '').trim()) == null ? 'Entero' : null;
  String? _imageUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase())) {
      return 'Ingresa una URL directa que empiece por https://';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final margin = () {
      final pr = double.tryParse(price.text.replaceAll(',', '.')) ?? 0;
      final co = double.tryParse(cost.text.replaceAll(',', '.')) ?? 0;
      return pr <= 0 ? null : (pr - co) / pr * 100;
    }();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  ProductThumb(preview, size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(
                          editing ? 'Editar producto' : 'Nuevo producto',
                          style: Theme.of(context).textTheme.titleLarge)),
                ]),
                const SizedBox(height: 18),
                TextFormField(
                    controller: name,
                    validator: _req,
                    onChanged: (_) => setState(() {}),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        labelText: 'Nombre del producto',
                        prefixIcon: Icon(Icons.label_outline))),
                const SizedBox(height: 12),
                TextFormField(
                    controller: description,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        labelText: 'Descripción (marca, presentación, sabor…)',
                        prefixIcon: Icon(Icons.notes))),
                const SizedBox(height: 12),
                TextFormField(
                  controller: code,
                  validator: (v) {
                    if (_req(v) != null) return 'Obligatorio';
                    if (s.codeTaken(v!, exceptId: widget.product?.id)) {
                      return 'Ya existe un producto con este código';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Código de barras / QR',
                    prefixIcon: const Icon(Icons.qr_code),
                    suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          tooltip: 'Escanear',
                          onPressed: _scanCode,
                          icon: const Icon(Icons.qr_code_scanner)),
                      IconButton(
                          tooltip: 'Autocompletar (Open Food Facts)',
                          onPressed: looking ? null : _lookup,
                          icon: looking
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.cloud_download_outlined)),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                      labelText: 'Categoría',
                      prefixIcon: Icon(Icons.category_outlined)),
                  items: [
                    for (final c in categories)
                      DropdownMenuItem(
                          value: c,
                          child: Row(children: [
                            Icon(catStyle(c).icon,
                                size: 18, color: catStyle(c).color),
                            const SizedBox(width: 10),
                            Text(c)
                          ]))
                  ],
                  onChanged: (v) => setState(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: price,
                          validator: _num,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Precio venta', prefixText: 'S/ '))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                          controller: cost,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Costo proveedor',
                              prefixText: 'S/ '))),
                ]),
                if (margin != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Text('Margen: ${margin.toStringAsFixed(1)}%',
                        style: TextStyle(
                            color: margin < 10 ? brandRed : brandGreen,
                            fontWeight: FontWeight.w700)),
                  ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: stock,
                          validator: _int,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Stock actual'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                          controller: minStock,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Stock mínimo'))),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                    controller: location,
                    decoration: const InputDecoration(
                        labelText: 'Ubicación en almacén',
                        prefixIcon: Icon(Icons.place_outlined))),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: supplierId,
                  decoration: const InputDecoration(
                      labelText: 'Proveedor',
                      prefixIcon: Icon(Icons.local_shipping_outlined)),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Sin proveedor')),
                    for (final sp in s.suppliers)
                      DropdownMenuItem<String?>(
                          value: sp.id, child: Text(sp.name))
                  ],
                  onChanged: (v) => setState(() => supplierId = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: image,
                  validator: _imageUrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'URL directa de imagen (opcional)',
                    hintText: 'https://sitio.com/imagen.jpg',
                    helperText:
                        'La vista previa se actualiza al pegar o escribir el enlace.',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                ),
                const SizedBox(height: 22),
                Row(children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancelar'))),
                  const SizedBox(width: 12),
                  Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(editing
                              ? 'Guardar cambios'
                              : 'Registrar producto'))),
                ]),
              ]),
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final c in [
      name,
      description,
      code,
      price,
      cost,
      stock,
      minStock,
      location,
      image
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}
