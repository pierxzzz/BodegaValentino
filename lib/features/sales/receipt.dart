import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';

String methodLabel(String m) => m == 'yape' ? 'Yape' : 'Efectivo';
String docTitle(Sale s) => s.isFactura ? 'FACTURA ELECTRÓNICA' : 'BOLETA DE VENTA ELECTRÓNICA';

String ticketText(Sale s) {
  final st = Store.i.settings;
  final b = StringBuffer()
    ..writeln(st.business.toUpperCase())
    ..writeln(st.ruc.isEmpty ? '' : 'RUC: ${st.ruc}')
    ..writeln(docTitle(s))
    ..writeln(s.number)
    ..writeln('Fecha: ${fmtDate(s.date)}  Hora: ${fmtTime(s.date)}');
  if (s.customerName.isNotEmpty) b.writeln('Cliente: ${s.customerName}');
  if (s.customerDoc.isNotEmpty) b.writeln('${s.isFactura ? 'RUC' : 'DNI'}: ${s.customerDoc}');
  b.writeln('------------------------------');
  for (final i in s.items) {
    b.writeln('${i.qty} x ${i.name}  ${money(i.subtotal)}');
  }
  b
    ..writeln('------------------------------')
    ..writeln('TOTAL: ${money(s.total)}')
    ..writeln('Pago: ${methodLabel(s.method)}');
  if (s.method == 'efectivo') b.writeln('Recibido: ${money(s.received)}  Vuelto: ${money(s.change)}');
  b.writeln('¡Gracias por su compra!');
  return b.toString();
}

/// Comprobante (boleta o factura) con todos los datos de la venta.
void showReceipt(BuildContext context, Sale sale, {bool success = true}) {
  showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: SingleChildScrollView(child: _Receipt(sale: sale, success: success))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: brandDark),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: ticketText(sale)));
                  toast(context, 'Comprobante copiado: pégalo en WhatsApp');
                },
                icon: const Icon(Icons.copy_all),
                label: const Text('Copiar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: brandGreen), onPressed: () => Navigator.pop(c), icon: const Icon(Icons.add_shopping_cart), label: Text(success ? 'Nueva venta' : 'Cerrar'))),
          ]),
        ]),
      ),
    ),
  );
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.sale, required this.success});
  final Sale sale;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final st = Store.i.settings;
    final mono = GoogleFonts.robotoMono;
    final accent = sale.isFactura ? brandBlue : brandRed;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        color: Colors.white,
        child: Column(children: [
          // Cabecera de éxito
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xff1f9d55), Color(0xff0e6b3a)])),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                child: const CircleAvatar(radius: 26, backgroundColor: Colors.white, child: Icon(Icons.check_rounded, color: stockGreen, size: 36)),
              ),
              const SizedBox(height: 12),
              Text(success ? '¡VENTA EXITOSA!' : 'DETALLE DE VENTA', style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: .5)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(sale.method == 'yape' ? Icons.qr_code_2 : Icons.payments_outlined, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text('Pago recibido · ${methodLabel(sale.method)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
            child: Column(children: [
              Text(st.business.toUpperCase(), textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800, color: brandDark)),
              if (st.ruc.isNotEmpty) Text('RUC: ${st.ruc}', style: mono(fontSize: 13, fontWeight: FontWeight.w600)),
              if (st.address.isNotEmpty) Text(st.address, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
              if (st.phone.isNotEmpty) Text('Tel: ${st.phone}', style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: accent.withValues(alpha: .08), borderRadius: BorderRadius.circular(16), border: Border.all(color: accent.withValues(alpha: .35), width: 1.5)),
                child: Column(children: [
                  Text(docTitle(sale), style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 12.5, letterSpacing: .6)),
                  const SizedBox(height: 2),
                  Text(sale.number, style: mono(fontSize: 22, fontWeight: FontWeight.w800, color: accent)),
                ]),
              ),
              const SizedBox(height: 14),
              _kv('Fecha', fmtDate(sale.date), mono),
              _kv('Hora', fmtTime(sale.date), mono),
              _kv('Atendido por', sale.user.isEmpty ? '-' : sale.user, mono),
              _kv(sale.isFactura ? 'Razón social' : 'Cliente', sale.customerName.isEmpty ? 'CLIENTES VARIOS' : sale.customerName, mono),
              if (sale.customerDoc.isNotEmpty) _kv(sale.isFactura ? 'RUC cliente' : 'DNI', sale.customerDoc, mono),
              const SizedBox(height: 10),
              _dashed(),
              const SizedBox(height: 8),
              Row(children: [
                SizedBox(width: 34, child: Text('CANT', style: _th)),
                Expanded(child: Text('DESCRIPCIÓN', style: _th)),
                SizedBox(width: 62, child: Text('P.UNIT', textAlign: TextAlign.right, style: _th)),
                SizedBox(width: 70, child: Text('IMPORTE', textAlign: TextAlign.right, style: _th)),
              ]),
              const SizedBox(height: 6),
              for (final i in sale.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 34, child: Text('${i.qty}', style: mono(fontWeight: FontWeight.w700))),
                    Expanded(child: Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
                    SizedBox(width: 62, child: Text(i.price.toStringAsFixed(2), textAlign: TextAlign.right, style: mono(fontSize: 12.5))),
                    SizedBox(width: 70, child: Text(i.subtotal.toStringAsFixed(2), textAlign: TextAlign.right, style: mono(fontSize: 13, fontWeight: FontWeight.w700))),
                  ]),
                ),
              const SizedBox(height: 8),
              _dashed(),
              const SizedBox(height: 10),
              _kv('Productos / unidades', '${sale.items.length} / ${sale.units}', mono),
              if (sale.isFactura) ...[
                _kv('Op. gravada', money(sale.base), mono),
                _kv('IGV (18%)', money(sale.igv), mono),
              ],
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: const Color(0xff10331f), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('TOTAL A PAGAR', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: .8, fontSize: 12.5)),
                  Text(money(sale.total), style: GoogleFonts.poppins(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(height: 10),
              _kv('Tipo de pago', methodLabel(sale.method), mono),
              if (sale.method == 'efectivo') ...[
                _kv('Monto recibido', money(sale.received), mono),
                _kv('Vuelto', money(sale.change), mono, bold: true, color: stockGreen),
              ] else
                _kv('Titular Yape', st.yapeHolder, mono),
              const SizedBox(height: 14),
              const Text('¡Gracias por su compra! Vuelva pronto 💜', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Comprobante de control interno de la bodega. No reemplaza la emisión electrónica autorizada por SUNAT.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black38, fontSize: 10.5)),
              const SizedBox(height: 12),
            ]),
          ),
        ]),
      ),
    );
  }

  TextStyle get _th => const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.black45, letterSpacing: .6);

  Widget _kv(String k, String v, TextStyle Function({double? fontSize, FontWeight? fontWeight, Color? color}) mono, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: const TextStyle(color: Colors.black54, fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: mono(fontSize: 13, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color))),
        ]),
      );

  Widget _dashed() => LayoutBuilder(
        builder: (context, c) => Row(children: [
          for (var i = 0; i < (c.maxWidth / 8).floor(); i++) Expanded(child: Container(height: 1.4, margin: const EdgeInsets.symmetric(horizontal: 1.5), color: Colors.black26)),
        ]),
      );
}
