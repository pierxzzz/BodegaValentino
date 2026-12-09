import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';

/// Cobro: comprobante (boleta / factura) + pago en efectivo o Yape.
/// Al confirmar, la venta se registra automáticamente y se devuelve el [Sale].
class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final s = Store.i;
  final received = TextEditingController();
  final customerName = TextEditingController();
  final customerDoc = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String method = 'efectivo';
  String docType = 'boleta';

  double get total => s.cart.total;
  double get receivedValue => double.tryParse(received.text.trim().replaceAll(',', '.')) ?? 0;
  bool get yapeAllowed => s.yapeFits(total);
  bool get cashOk => received.text.trim().isEmpty || receivedValue >= total;
  bool get canConfirm => method == 'yape' ? yapeAllowed : cashOk;

  Color get color => method == 'yape' ? yapePurple : brandGreen;

  void _confirm() {
    if (!formKey.currentState!.validate()) return;
    final paid = method == 'efectivo' && received.text.trim().isNotEmpty ? receivedValue : total;
    final sale = s.checkout(method: method, received: paid, docType: docType, customerName: customerName.text, customerDoc: customerDoc.text);
    if (sale == null) {
      toast(context, method == 'yape' && !yapeAllowed ? 'Superarías el límite mensual de Yape' : 'No se pudo registrar: revisa el stock del carrito', error: true);
      return;
    }
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(sale);
  }

  @override
  Widget build(BuildContext context) {
    if (method == 'yape' && !yapeAllowed) method = 'efectivo';
    final quick = <double>{5, 10, 20, 50, 100, 200}.where((v) => v >= total).take(5).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Cobrar venta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _totalCard(),
                const SizedBox(height: 22),
                _title('1', 'Comprobante'),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _docOption('boleta', 'Boleta', 'Consumidor final', Icons.receipt_long, brandRed)),
                  const SizedBox(width: 12),
                  Expanded(child: _docOption('factura', 'Factura', 'Con RUC de empresa', Icons.business_center, brandBlue)),
                ]),
                const SizedBox(height: 12),
                _customerFields(),
                const SizedBox(height: 22),
                _title('2', 'Método de pago'),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _methodOption('efectivo', 'Efectivo', Icons.payments_rounded, brandGreen, true)),
                  const SizedBox(width: 12),
                  Expanded(child: _methodOption('yape', 'Yape', Icons.qr_code_2_rounded, yapePurple, yapeAllowed)),
                ]),
                if (!yapeAllowed)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: stockOrange.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      const Icon(Icons.shield_outlined, color: stockOrange),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Yape bloqueado: este cobro superaría el límite mensual de ${money(s.settings.yapeLimit)} (llevas ${money(s.yapeMonth)}). Cobra en efectivo o sube el límite en Ajustes.', style: const TextStyle(color: Color(0xff9a4300), fontWeight: FontWeight.w600, fontSize: 12.5))),
                    ]),
                  ),
                const SizedBox(height: 14),
                AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: method == 'efectivo' ? _cash(quick) : _yape()),
                const SizedBox(height: 22),
                _confirmButton(),
                const SizedBox(height: 6),
                Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver al carrito'))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ piezas

  Widget _totalCard() => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, Color.lerp(color, Colors.black, .38)!]),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 12))],
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TOTAL A COBRAR', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 12)),
              const SizedBox(height: 4),
              FittedBox(fit: BoxFit.scaleDown, child: Text(money(total), style: GoogleFonts.poppins(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w800, height: 1.1))),
              const SizedBox(height: 4),
              Text('${s.cart.count} unidades · ${s.cart.qty.length} productos', style: TextStyle(color: Colors.white.withValues(alpha: .85))),
            ]),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), shape: BoxShape.circle),
            child: Icon(method == 'yape' ? Icons.qr_code_2_rounded : Icons.payments_rounded, color: Colors.white, size: 34),
          ),
        ]),
      );

  Widget _title(String n, String text) => Row(children: [
        CircleAvatar(radius: 13, backgroundColor: brandRed, child: Text(n, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))),
        const SizedBox(width: 10),
        Text(text, style: Theme.of(context).textTheme.titleMedium),
      ]);

  Widget _docOption(String value, String title, String subtitle, IconData icon, Color c) {
    final selected = docType == value;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => docType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? c : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c : const Color(0xffe4dbd0), width: 2),
          boxShadow: selected ? [BoxShadow(color: c.withValues(alpha: .3), blurRadius: 14, offset: const Offset(0, 6))] : null,
        ),
        child: Row(children: [
          Icon(icon, color: selected ? Colors.white : c, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: selected ? Colors.white : Colors.black87)),
              Text(subtitle, style: TextStyle(fontSize: 11.5, color: selected ? Colors.white70 : Colors.black54)),
            ]),
          ),
          if (selected) const Icon(Icons.check_circle, color: Colors.white),
        ]),
      ),
    );
  }

  Widget _customerFields() {
    final factura = docType == 'factura';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextFormField(
            controller: customerDoc,
            keyboardType: TextInputType.number,
            maxLength: factura ? 11 : 8,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) {
              final t = (v ?? '').trim();
              if (factura) return t.length == 11 ? null : 'El RUC debe tener 11 dígitos';
              return t.isEmpty || t.length == 8 ? null : 'El DNI debe tener 8 dígitos';
            },
            decoration: InputDecoration(counterText: '', labelText: factura ? 'RUC del cliente (obligatorio)' : 'DNI del cliente (opcional)', prefixIcon: Icon(factura ? Icons.business : Icons.badge_outlined)),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: customerName,
            textCapitalization: TextCapitalization.words,
            validator: (v) => factura && (v ?? '').trim().isEmpty ? 'Escribe la razón social' : null,
            decoration: InputDecoration(labelText: factura ? 'Razón social (obligatorio)' : 'Nombre del cliente (opcional)', prefixIcon: const Icon(Icons.person_outline)),
          ),
          if (factura)
            const Padding(padding: EdgeInsets.only(top: 8), child: Text('La factura detalla Op. gravada e IGV (18%).', style: TextStyle(color: Colors.black54, fontSize: 12))),
        ]),
      ),
    );
  }

  Widget _methodOption(String value, String title, IconData icon, Color c, bool enabled) {
    final selected = method == value;
    return Opacity(
      opacity: enabled ? 1 : .4,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: enabled ? () => setState(() => method = value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: selected ? LinearGradient(colors: [c, Color.lerp(c, Colors.black, .3)!]) : null,
            color: selected ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? c : const Color(0xffe4dbd0), width: 2),
            boxShadow: selected ? [BoxShadow(color: c.withValues(alpha: .35), blurRadius: 16, offset: const Offset(0, 8))] : null,
          ),
          child: Column(children: [
            Icon(icon, size: 34, color: selected ? Colors.white : c),
            const SizedBox(height: 6),
            Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17, color: selected ? Colors.white : Colors.black87)),
          ]),
        ),
      ),
    );
  }

  Widget _cash(List<double> quick) {
    final change = receivedValue - total;
    final has = received.text.trim().isNotEmpty;
    return Card(
      key: const ValueKey('cash'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.payments_rounded, color: brandGreen),
            const SizedBox(width: 8),
            Text('Pago en efectivo', style: Theme.of(context).textTheme.titleMedium),
          ]),
          const SizedBox(height: 14),
          TextField(
            controller: received,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(labelText: 'Monto recibido del cliente', prefixText: 'S/ '),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(avatar: const Icon(Icons.check, size: 16, color: brandGreen), label: const Text('Exacto'), onPressed: () => setState(() => received.text = total.toStringAsFixed(2))),
            for (final v in quick) ActionChip(label: Text('S/ ${v.toStringAsFixed(0)}'), onPressed: () => setState(() => received.text = v.toStringAsFixed(2))),
          ]),
          if (has) ...[
            const SizedBox(height: 16),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: (change >= 0 ? stockGreen : stockRed).withValues(alpha: .1), borderRadius: BorderRadius.circular(18), border: Border.all(color: (change >= 0 ? stockGreen : stockRed).withValues(alpha: .4))),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(change >= 0 ? 'VUELTO' : 'FALTA', style: TextStyle(color: change >= 0 ? stockGreen : stockRed, fontWeight: FontWeight.w800, letterSpacing: 1)),
                Text(money(change.abs()), style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w800, color: change >= 0 ? stockGreen : stockRed)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  void _zoomQr() {
    final st = s.settings;
    showDialog<void>(
      context: context,
      builder: (c) {
        final side = (MediaQuery.sizeOf(c).width - 96).clamp(220.0, 420.0);
        return Dialog(
          backgroundColor: yapePurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/qr/yape_qr.png',
                    width: side,
                    height: side,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => SizedBox.square(dimension: side, child: const Icon(Icons.qr_code_2, size: 100, color: yapePurple)),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
                decoration: BoxDecoration(color: yapeTeal, borderRadius: BorderRadius.circular(30)),
                child: const Text('Paga aquí con Yape', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              const SizedBox(height: 10),
              Text(st.yapeHolder, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              Text(money(total), style: GoogleFonts.poppins(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar', style: TextStyle(color: Colors.white))),
            ]),
          ),
        );
      },
    );
  }

  Widget _yape() {
    final st = s.settings;
    final month = s.yapeMonth;
    final after = month + total;
    final ratio = (after / st.yapeLimit).clamp(0.0, 1.0);
    final meterColor = ratio < .6 ? stockGreen : (ratio < .85 ? stockYellow : stockRed);
    return Container(
      key: const ValueKey('yape'),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [yapePurple, yapeDeep]),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: yapePurple.withValues(alpha: .4), blurRadius: 26, offset: const Offset(0, 14))],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(7), decoration: const BoxDecoration(color: yapeTeal, shape: BoxShape.circle), child: const Text('S/', style: TextStyle(color: yapeDeep, fontWeight: FontWeight.w900, fontSize: 13))),
          const SizedBox(width: 10),
          Text('Cobro con Yape', style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _zoomQr,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/qr/yape_qr.png',
                width: 260,
                height: 260,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => const SizedBox.square(dimension: 250, child: Icon(Icons.qr_code_2, size: 100, color: yapePurple)),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
            decoration: BoxDecoration(color: yapeTeal, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 3))]),
            child: const Text('Paga aquí con Yape', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ),
        Text('QR fijo: ingresa el importe mostrado en Yape', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 11.5)),
        const SizedBox(height: 4),
        Text(st.yapeHolder, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
        if (st.yape.isNotEmpty) ...[
          const SizedBox(height: 8),
          ActionChip(
            backgroundColor: Colors.white.withValues(alpha: .14),
            side: BorderSide.none,
            avatar: const Icon(Icons.phone_android, size: 16, color: Colors.white),
            label: Text('${st.yape}  ·  copiar', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: st.yape));
              toast(context, 'Número de Yape copiado');
            },
          ),
        ],
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(20), border: Border.all(color: yapeTeal.withValues(alpha: .6), width: 1.5)),
          child: Column(children: [
            Text('El cliente debe yapear', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12.5)),
            Text(money(total), style: GoogleFonts.poppins(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, height: 1.15)),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: total.toStringAsFixed(2)));
                toast(context, 'Importe copiado');
              },
              icon: const Icon(Icons.copy, size: 16, color: Colors.white),
              label: const Text('Copiar importe', style: TextStyle(color: Colors.white)),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Text('Yape del mes', style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 12, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('${money(after)} / ${money(st.yapeLimit)}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: ratio, minHeight: 9, color: meterColor, backgroundColor: Colors.white24)),
        const SizedBox(height: 12),
        Text('Verifica en tu app de Yape que el pago llegó antes de confirmar.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 12)),
      ]),
    );
  }

  Widget _confirmButton() {
    final label = method == 'yape' ? 'Ya recibí el Yape · Registrar venta' : 'Confirmar cobro · Registrar venta';
    final enabled = canConfirm;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : .45,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, .35)!]),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withValues(alpha: .4), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: enabled ? _confirm : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.verified_rounded, color: Colors.white, size: 26),
                const SizedBox(width: 12),
                Flexible(child: Text(label, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w700))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    received.dispose();
    customerName.dispose();
    customerDoc.dispose();
    super.dispose();
  }
}
