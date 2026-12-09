import 'package:flutter/material.dart';

import '../database/models.dart';
import '../database/store.dart';
import 'theme.dart';

String money(num v) => 'S/ ${v.toStringAsFixed(2)}';

void toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? brandRed : const Color(0xff1f2937),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
}

class ValentinoMark extends StatelessWidget {
  const ValentinoMark({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [brandRed, brandDark]),
          borderRadius: BorderRadius.circular(size * .28),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 5))
          ],
        ),
        child: Icon(Icons.storefront_rounded,
            color: Colors.white, size: size * .56),
      );
}

/// Fondo con degradado suave y burbujas de color detrás del contenido.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  Widget _blob(double size, Color color) => IgnorePointer(
      child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color)));

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xfffff7f2), Color(0xfff2ebe3)]))),
        ),
        Positioned(
            top: -100,
            right: -80,
            child: _blob(300, brandRed.withValues(alpha: .07))),
        Positioned(
            bottom: -120,
            left: -90,
            child: _blob(340, brandGold.withValues(alpha: .14))),
        Positioned.fill(child: child),
      ]);
}

/// Banner de bienvenida con degradado e icono decorativo.
class HeroBanner extends StatelessWidget {
  const HeroBanner(
      {super.key,
      required this.title,
      required this.subtitle,
      this.icon = Icons.storefront_rounded,
      this.colors = const [brandDark, brandRed, Color(0xffe0703a)],
      this.child});
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
                color: colors[1].withValues(alpha: .35),
                blurRadius: 24,
                offset: const Offset(0, 12))
          ],
        ),
        child: Stack(children: [
          Positioned(
              right: -24,
              bottom: -34,
              child: Icon(icon,
                  size: 200, color: Colors.white.withValues(alpha: .10))),
          Positioned(
              top: -50,
              left: -40,
              child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .07)))),
          Padding(
            padding: const EdgeInsets.all(24),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.15)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .88),
                      fontSize: 14)),
              if (child != null) ...[const SizedBox(height: 18), child!],
            ]),
          ),
        ]),
      );
}

/// Botón blanco translúcido para usar sobre un [HeroBanner].
class HeroButton extends StatelessWidget {
  const HeroButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.filled = false});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => Material(
        color: filled ? Colors.white : Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: Colors.white.withValues(alpha: filled ? 0 : .35))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: filled ? brandRed : Colors.white),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: filled ? brandRed : Colors.white,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      );
}

class Panel extends StatelessWidget {
  const Panel(
      {super.key,
      required this.title,
      required this.child,
      this.trailing,
      this.icon});
  final String title;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (icon != null) ...[
                Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                        color: brandRed.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(11)),
                    child: Icon(icon, color: brandRed, size: 20)),
                const SizedBox(width: 10)
              ],
              Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium)),
              if (trailing != null) trailing!,
            ]),
            const SizedBox(height: 16),
            child,
          ]),
        ),
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      required this.color,
      this.width = 230});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, Color.lerp(color, Colors.black, .28)!]),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: .28),
                blurRadius: 16,
                offset: const Offset(0, 8))
          ],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900))),
              Text(label,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .85),
                      fontSize: 12.5)),
            ]),
          ),
        ]),
      );
}

class ProductThumb extends StatelessWidget {
  const ProductThumb(this.product, {super.key, this.size = 52});
  final Product product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = catStyle(product.category);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: style.color, borderRadius: BorderRadius.circular(size * .28)),
      child: Icon(style.icon, color: Colors.white, size: size * .5),
    );
    final url = product.imageUrl?.trim();
    if (url == null || url.isEmpty) return fallback;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase())) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .28),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Image.network(
          uri.toString(),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Container(
            width: size,
            height: size,
            color: style.color.withValues(alpha: .12),
            child: Icon(Icons.broken_image_outlined,
                color: style.color, size: size * .5),
          ),
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            final expected = progress.expectedTotalBytes;
            return Center(
              child: SizedBox.square(
                dimension: size * .32,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: expected == null
                      ? null
                      : progress.cumulativeBytesLoaded / expected,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Semáforo de stock: verde (ok) · amarillo (bajo) · naranja (crítico) · rojo (agotado).
({Color color, String label, IconData icon}) stockLevel(Product p) {
  if (p.stock <= 0) {
    return (color: stockRed, label: 'Agotado', icon: Icons.cancel);
  }
  if (p.stock <= (p.minStock / 2).ceil()) {
    return (
      color: stockOrange,
      label: 'Crítico · ${p.stock}',
      icon: Icons.error
    );
  }
  if (p.stock <= p.minStock) {
    return (
      color: stockYellow,
      label: 'Bajo · ${p.stock}',
      icon: Icons.warning_amber_rounded
    );
  }
  return (
    color: stockGreen,
    label: 'Disponible · ${p.stock}',
    icon: Icons.check_circle
  );
}

class StockBadge extends StatelessWidget {
  const StockBadge(this.product, {super.key, this.compact = false});
  final Product product;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = stockLevel(product);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 4),
      decoration: BoxDecoration(
          color: l.color.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: l.color.withValues(alpha: .35))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(l.icon, size: 13, color: l.color),
        const SizedBox(width: 5),
        Flexible(
            child: Text(l.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: l.color,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 11 : 12))),
      ]),
    );
  }
}

class CategoryTag extends StatelessWidget {
  const CategoryTag(this.category, {super.key});
  final String category;

  @override
  Widget build(BuildContext context) {
    final st = catStyle(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: st.color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(st.icon, size: 12, color: st.color),
        const SizedBox(width: 4),
        Flexible(
            child: Text(category,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: Color.lerp(st.color, Colors.black, .25),
                    fontSize: 11,
                    fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

// ---------------------------------------------------------------- búsqueda y fechas

String normalize(String input) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñÁÀÄÂÃÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑ';
  const to = 'aaaaaeeeeiiiiooooouuuunAAAAAEEEEIIIIOOOOOUUUUN';
  final b = StringBuffer();
  for (final r in input.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i == -1 ? ch : to[i]);
  }
  return b.toString().toLowerCase();
}

/// Búsqueda por palabras, sin tildes, en nombre, descripción, categoría, código, estante y proveedor.
bool productMatches(Product p, String query) {
  final q = normalize(query).trim();
  if (q.isEmpty) return true;
  final supplier = Store.i.supplierById(p.supplierId)?.name ?? '';
  final hay = normalize(
      '${p.name} ${p.description} ${p.category} ${p.code} ${p.location} $supplier');
  return q.split(RegExp(r'\s+')).every(hay.contains);
}

String two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';
String fmtTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
String fmtDayLong(DateTime d) =>
    '${weekdayNames[d.weekday - 1]} ${two(d.day)}/${two(d.month)}/${d.year}';

class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.qty, required this.onChanged});
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: const Color(0xfff3ede5),
            borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(qty - 1),
              icon: const Icon(Icons.remove, size: 18)),
          SizedBox(
              width: 26,
              child: Text('$qty',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800))),
          IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(qty + 1),
              icon: const Icon(Icons.add, size: 18)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Column(children: [
            Icon(icon, size: 44, color: Colors.black26),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black45)),
          ]),
        ),
      );
}

Future<bool> confirm(BuildContext context, String title, String message,
    {String action = 'Confirmar'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: Text(action)),
      ],
    ),
  );
  return result ?? false;
}

Future<int?> askNumber(BuildContext context,
    {required String title,
    String label = 'Cantidad',
    int initial = 1,
    bool allowZero = false}) {
  final controller = TextEditingController(text: '$initial');
  return showDialog<int>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: label)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(controller.text.trim());
            if (n == null || n < 0 || (n == 0 && !allowZero)) return;
            Navigator.pop(c, n);
          },
          child: const Text('Aceptar'),
        ),
      ],
    ),
  );
}

/// Barra de límite mensual de Yape (semáforo verde / amarillo / rojo).
class YapeMeter extends StatelessWidget {
  const YapeMeter({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    final used = s.yapeMonth;
    final limit = s.settings.yapeLimit;
    final ratio = limit <= 0 ? 1.0 : (used / limit).clamp(0.0, 1.0);
    final color = ratio < .6
        ? const Color(0xff4be08a)
        : (ratio < .85 ? const Color(0xffffc233) : const Color(0xffff6b6b));
    final left = (limit - used).clamp(0, double.infinity);
    final note = ratio >= 1
        ? 'Límite alcanzado: cobra en efectivo hasta el próximo mes.'
        : (ratio >= .85
            ? '¡Cuidado! Estás cerca del tope mensual de Yape.'
            : 'Te quedan ${money(left)} para llegar al tope.');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [yapePurple, yapeDeep]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: yapePurple.withValues(alpha: .3),
              blurRadius: 18,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(6),
              decoration:
                  const BoxDecoration(color: yapeTeal, shape: BoxShape.circle),
              child: const Text('S/',
                  style: TextStyle(
                      color: yapeDeep,
                      fontWeight: FontWeight.w900,
                      fontSize: 12))),
          const SizedBox(width: 10),
          const Expanded(
              child: Text('Yape del mes · límite mensual',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700))),
          Text('${(ratio * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w900, fontSize: 18)),
        ]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(used),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('de ${money(limit)}',
                  style: const TextStyle(color: Colors.white70))),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
                value: ratio,
                minHeight: 12,
                color: color,
                backgroundColor: Colors.white24)),
        const SizedBox(height: 10),
        Text(note,
            style: TextStyle(
                color: Colors.white.withValues(alpha: .85), fontSize: 12.5)),
      ]),
    );
  }
}
