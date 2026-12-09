import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool registering = false;
  String role = 'admin'; // rol elegido al registrarse: admin | proveedor
  bool hidden = true;
  String message = '';

  final user = TextEditingController();
  final password = TextEditingController();
  final fullName = TextEditingController();
  final confirm = TextEditingController();
  final adminAuth = TextEditingController();
  final company = TextEditingController();
  final phone = TextEditingController();
  final ruc = TextEditingController();

  bool get _needsInitialAdmin => !Store.i.hasAdmin;

  @override
  void initState() {
    super.initState();
    registering = _needsInitialAdmin;
  }

  void _switch(bool register) {
    setState(() {
      registering = register;
      message = '';
      password.clear();
      confirm.clear();
      adminAuth.clear();
      user.clear();
    });
  }

  void _login() {
    final error = Store.i.login(user.text, password.text);
    if (error != null) setState(() => message = error);
  }

  void _register() {
    if (password.text != confirm.text) {
      setState(() => message = 'Las contraseñas no coinciden');
      return;
    }
    final error = Store.i.register(
      role: role,
      name: fullName.text,
      username: user.text,
      password: password.text,
      adminPassword: adminAuth.text,
      company: company.text,
      phone: phone.text,
      ruc: ruc.text,
    );
    if (error != null) setState(() => message = error);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = _card(context);
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        // Imagen local siempre disponible + foto en línea encima (si carga).
        Image.asset('assets/img/login_bg.jpg', fit: BoxFit.cover),
        Image.network(loginImageUrl, fit: BoxFit.cover, loadingBuilder: (_, child, p) => p == null ? child : const SizedBox.shrink(), errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [brandDark.withValues(alpha: .93), brandRed.withValues(alpha: .80), brandGold.withValues(alpha: .55)]),
          ),
        ),
        SafeArea(
          child: wide
              ? Row(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(48), child: _hero(context))),
                  SizedBox(width: 540, child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: form))),
                ])
              : Center(child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: form)),
        ),
      ]),
    );
  }

  Widget _hero(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const ValentinoMark(size: 78),
        const SizedBox(height: 24),
        Text('Valentino', style: GoogleFonts.poppins(fontSize: 56, fontWeight: FontWeight.w900, color: Colors.white, height: 1)),
        const SizedBox(height: 8),
        Text('Tu bodega, bajo control.', style: GoogleFonts.poppins(fontSize: 22, color: Colors.white.withValues(alpha: .92))),
        const SizedBox(height: 34),
        const Wrap(spacing: 12, runSpacing: 12, children: [
          _Feature(Icons.qr_code_scanner, 'Escáner de códigos'),
          _Feature(Icons.inventory_2, 'Inventario y almacén'),
          _Feature(Icons.point_of_sale, 'Ventas al instante'),
          _Feature(Icons.qr_code_2, 'Cobro con Yape'),
          _Feature(Icons.insights, 'Reportes y ganancias'),
          _Feature(Icons.local_shipping, 'Proveedores y precios'),
        ]),
      ]);

  Widget _card(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Card(
          elevation: 14,
          shadowColor: Colors.black87,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const ValentinoMark(size: 64),
              const SizedBox(height: 12),
              Text(registering ? (_needsInitialAdmin ? 'Crear administrador' : 'Crear cuenta') : 'Bienvenido', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: brandRed)),
              Text(
                registering
                    ? (_needsInitialAdmin
                        ? 'Crea la cuenta de administrador para empezar.'
                        : 'Elige cómo vas a usar Valentino')
                    : 'Ingresa a tu panel',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              if (!_needsInitialAdmin) ...[
                _toggle(),
                const SizedBox(height: 18),
              ],
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: registering ? _registerFields() : _loginFields(),
              ),
              if (message.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: brandRed.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.error_outline, color: brandRed, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(message, style: const TextStyle(color: brandRed, fontWeight: FontWeight.w600, fontSize: 13))),
                  ]),
                ),
            ]),
          ),
        ),
      );

  Widget _toggle() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xfff3ede5), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(child: _toggleButton('Ingresar', Icons.login, !registering, () => _switch(false))),
          Expanded(child: _toggleButton('Registrarme', Icons.person_add_alt_1, registering, () => _switch(true))),
        ]),
      );

  Widget _toggleButton(String label, IconData icon, bool selected, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? brandRed : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected ? [BoxShadow(color: brandRed.withValues(alpha: .3), blurRadius: 10, offset: const Offset(0, 4))] : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? Colors.white : Colors.black54),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : Colors.black54)),
          ]),
        ),
      );

  InputDecoration _dec(String label, IconData icon, {Widget? suffix, String? helper}) => InputDecoration(labelText: label, prefixIcon: Icon(icon), suffixIcon: suffix, helperText: helper, helperMaxLines: 2);

  Widget _passwordField(TextEditingController c, String label, {VoidCallback? onSubmit, bool showToggle = true}) => TextField(
        controller: c,
        obscureText: hidden,
        onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        decoration: _dec(label, Icons.lock_outline, suffix: showToggle ? IconButton(onPressed: () => setState(() => hidden = !hidden), icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined)) : null),
      );

  Widget _loginFields() => Column(key: const ValueKey('login'), children: [
        TextField(controller: user, textInputAction: TextInputAction.next, decoration: _dec('Usuario', Icons.person_outline)),
        const SizedBox(height: 12),
        _passwordField(password, 'Contraseña', onSubmit: _login),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _login, icon: const Icon(Icons.login), label: const Text('Ingresar'))),
        const SizedBox(height: 10),
        TextButton(onPressed: () => _switch(true), child: const Text('¿Eres proveedor o nuevo administrador? Regístrate')),
      ]);

  Widget _registerFields() {
    final firstAdmin = _needsInitialAdmin;
    final supplier = !firstAdmin && role == 'proveedor';
    return Column(key: const ValueKey('register'), children: [
      if (!firstAdmin) ...[
        Row(children: [
          Expanded(child: _roleCard('admin', 'Administrador', 'Acceso total', Icons.admin_panel_settings, brandRed)),
          const SizedBox(width: 10),
          Expanded(child: _roleCard('proveedor', 'Proveedor', 'Ve tus productos', Icons.local_shipping, brandBlue)),
        ]),
        const SizedBox(height: 14),
      ],
      TextField(controller: fullName, textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next, decoration: _dec('Nombre completo', Icons.badge_outlined)),
      const SizedBox(height: 10),
      if (supplier) ...[
        TextField(controller: company, textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next, decoration: _dec('Empresa / marca que provees', Icons.business_outlined)),
        const SizedBox(height: 10),
        TextField(controller: phone, keyboardType: TextInputType.phone, textInputAction: TextInputAction.next, decoration: _dec('Teléfono / WhatsApp (+51...)', Icons.phone_outlined)),
        const SizedBox(height: 10),
        TextField(controller: ruc, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], maxLength: 11, textInputAction: TextInputAction.next, decoration: _dec('RUC (opcional)', Icons.numbers).copyWith(counterText: '')),
        const SizedBox(height: 10),
      ],
      TextField(controller: user, textInputAction: TextInputAction.next, decoration: _dec('Usuario', Icons.alternate_email)),
      const SizedBox(height: 10),
      _passwordField(password, 'Contraseña (mínimo 6)'),
      const SizedBox(height: 10),
      _passwordField(confirm, 'Repite la contraseña', showToggle: false, onSubmit: supplier ? _register : null),
      if (!supplier && !firstAdmin) ...[
        const SizedBox(height: 10),
        TextField(
          controller: adminAuth,
          obscureText: true,
          onSubmitted: (_) => _register(),
          decoration: _dec('Contraseña de un administrador', Icons.verified_user_outlined, helper: 'Para crear otro administrador, un administrador actual debe autorizarlo.'),
        ),
      ] else if (supplier)
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text('Como proveedor verás solo tus productos, su stock y qué reponer. Tu ficha se crea automáticamente en la bodega.', style: TextStyle(color: Colors.black54, fontSize: 12.5)),
        ),
      const SizedBox(height: 18),
      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _register, icon: const Icon(Icons.check_circle_outline), label: Text(supplier ? 'Crear cuenta de proveedor' : (firstAdmin ? 'Crear administrador y empezar' : 'Crear cuenta de administrador')))),
    ]);
  }

  Widget _roleCard(String value, String title, String subtitle, IconData icon, Color c) {
    final selected = role == value;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() {
        role = value;
        message = '';
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? c.withValues(alpha: .1) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? c : const Color(0xffe4dbd0), width: 2),
        ),
        child: Column(children: [
          Icon(icon, size: 30, color: selected ? c : Colors.black38),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? c : Colors.black87)),
          Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    for (final c in [user, password, fullName, confirm, adminAuth, company, phone, ruc]) {
      c.dispose();
    }
    super.dispose();
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white24)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ]),
      );
}
