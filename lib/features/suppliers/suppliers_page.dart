import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../warehouse/warehouse_page.dart';

class SuppliersPage extends StatelessWidget {
  const SuppliersPage({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, 'No se pudo abrir la aplicación', error: true);
  }

  String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

  void _form(BuildContext context, {Supplier? supplier}) {
    final s = Store.i;
    final name = TextEditingController(text: supplier?.name ?? '');
    final phone = TextEditingController(text: supplier?.phone ?? '');
    final ruc = TextEditingController(text: supplier?.ruc ?? '');
    final email = TextEditingController(text: supplier?.email ?? '');
    final contact = TextEditingController(text: supplier?.contact ?? '');
    final address = TextEditingController(text: supplier?.address ?? '');
    String category = supplier?.category ?? 'Otros';
    showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(supplier == null ? 'Nuevo proveedor' : 'Editar proveedor'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Empresa', prefixIcon: Icon(Icons.business))),
                const SizedBox(height: 10),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp (con código, ej. +51999...)', prefixIcon: Icon(Icons.phone))),
                const SizedBox(height: 10),
                TextField(controller: contact, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Persona de contacto / vendedor', prefixIcon: Icon(Icons.person_outline))),
                const SizedBox(height: 10),
                TextField(controller: ruc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'RUC', prefixIcon: Icon(Icons.badge_outlined))),
                const SizedBox(height: 10),
                TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined))),
                const SizedBox(height: 10),
                TextField(controller: address, decoration: const InputDecoration(labelText: 'Dirección', prefixIcon: Icon(Icons.place_outlined))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Rubro', prefixIcon: Icon(Icons.category_outlined)),
                  items: [for (final x in categories) DropdownMenuItem(value: x, child: Text(x))],
                  onChanged: (v) => setLocal(() => category = v ?? category),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty) return;
                s.upsertSupplier(Supplier(id: supplier?.id ?? s.newId(), name: name.text.trim(), phone: phone.text.trim(), ruc: ruc.text.trim(), email: email.text.trim(), category: category, contact: contact.text.trim(), address: address.text.trim()));
                Navigator.pop(c);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Proveedores', style: Theme.of(context).textTheme.headlineSmall),
                    const Text('Contacto directo (llamada y WhatsApp), productos y precios de costo.', style: TextStyle(color: Colors.black54)),
                  ]),
                ),
                FilledButton.icon(onPressed: () => _form(context), icon: const Icon(Icons.add), label: const Text('Nuevo')),
              ]),
              const SizedBox(height: 18),
              if (s.suppliers.isEmpty) const EmptyState(icon: Icons.local_shipping_outlined, text: 'Aún no tienes proveedores'),
              for (final sp in s.suppliers) Padding(padding: const EdgeInsets.only(bottom: 14), child: _card(context, s, sp)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Store s, Supplier sp) {
    final items = s.products.where((p) => p.supplierId == sp.id).toList();
    final cat = catStyle(sp.category);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: CircleAvatar(radius: 24, backgroundColor: cat.color, child: Icon(cat.icon, color: Colors.white)),
        title: Text(sp.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        subtitle: Text('${sp.category} · ${items.length} productos · Compras ${money(s.purchasesFrom(sp.id))}'),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (sp.contact.isNotEmpty) Text('Contacto: ${sp.contact}'),
              if (sp.ruc.isNotEmpty) Text('RUC: ${sp.ruc}'),
              if (sp.address.isNotEmpty) Text('Dirección: ${sp.address}'),
              if (sp.phone.isNotEmpty) Text('Teléfono: ${sp.phone}'),
              if (sp.email.isNotEmpty) Text('Correo: ${sp.email}'),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (sp.phone.isNotEmpty) OutlinedButton.icon(onPressed: () => _open(context, 'tel:${sp.phone}'), icon: const Icon(Icons.call, size: 18), label: const Text('Llamar')),
                if (sp.phone.isNotEmpty) OutlinedButton.icon(onPressed: () => _open(context, 'https://wa.me/${_digits(sp.phone)}?text=${Uri.encodeComponent('Hola ${sp.name}, necesito reponer mercadería.')}'), icon: const Icon(Icons.chat, size: 18, color: brandGreen), label: const Text('WhatsApp')),
                FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: brandGreen, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntryPage(initialSupplierId: sp.id))), icon: const Icon(Icons.move_to_inbox, size: 18), label: const Text('Registrar entrada')),
                OutlinedButton.icon(onPressed: () => _form(context, supplier: sp), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Editar')),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: brandRed),
                  onPressed: () async {
                    if (await confirm(context, 'Eliminar proveedor', '¿Eliminar a "${sp.name}"? Sus productos quedarán sin proveedor.', action: 'Eliminar') && context.mounted) s.deleteSupplier(sp);
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Eliminar'),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Text('Sin productos asignados. Asigna el proveedor al editar un producto.', style: TextStyle(color: Colors.black54))
          else
            Table(
              columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(1.2), 2: FlexColumnWidth(1.2), 3: FlexColumnWidth(1)},
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                const TableRow(children: [_H('Producto'), _H('Costo'), _H('Venta'), _H('Margen')]),
                for (final p in items)
                  TableRow(children: [
                    Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [ProductThumb(p, size: 30), const SizedBox(width: 8), Expanded(child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis))])),
                    Text(money(p.cost)),
                    Text(money(p.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${p.margin.toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.w800, color: p.margin < 10 ? brandRed : brandGreen)),
                  ]),
              ],
            ),
        ],
      ),
    );
  }
}

class _H extends StatelessWidget {
  const _H(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(text, style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.w700, fontSize: 12)));
}
