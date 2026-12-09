import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../reports/reports_page.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key, required this.onGo});
  final void Function(String id) onGo;

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final hour = DateTime.now().hour;
        final greeting = hour < 12 ? 'Buenos días' : (hour < 19 ? 'Buenas tardes' : 'Buenas noches');
        final today = s.salesToday;
        final month = s.salesThisMonth;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                HeroBanner(
                  title: '$greeting, ${s.current!.display} 👋',
                  subtitle: '${weekdayNames[DateTime.now().weekday - 1]} ${fmtDate(DateTime.now())} · hoy vendiste ${money(s.sumTotal(today))} en ${today.length} ${today.length == 1 ? 'venta' : 'ventas'}',
                  child: Wrap(spacing: 10, runSpacing: 10, children: [
                    HeroButton(icon: Icons.add_shopping_cart, label: 'Nueva venta', filled: true, onPressed: () => onGo('ventas')),
                    HeroButton(icon: Icons.qr_code_scanner, label: 'Escanear producto', onPressed: () => onGo('inventario')),
                    HeroButton(icon: Icons.move_to_inbox, label: 'Registrar entrada', onPressed: () => onGo('almacen')),
                    HeroButton(icon: Icons.insights, label: 'Ver reportes', onPressed: () => onGo('reportes')),
                  ]),
                ),
                const SizedBox(height: 20),
                Wrap(spacing: 14, runSpacing: 14, children: [
                  MetricCard(label: 'Ventas de hoy (${today.length})', value: money(s.sumTotal(today)), icon: Icons.point_of_sale, color: brandRed),
                  MetricCard(label: 'Ganancia de hoy', value: money(s.sumProfit(today)), icon: Icons.savings, color: brandGreen),
                  MetricCard(label: 'Ventas del mes', value: money(s.sumTotal(month)), icon: Icons.calendar_month, color: brandAmber),
                  MetricCard(label: 'Ganancia del mes', value: money(s.sumProfit(month)), icon: Icons.trending_up, color: const Color(0xff0f766e)),
                  MetricCard(label: 'Productos activos', value: '${s.products.length}', icon: Icons.inventory_2, color: brandBlue),
                  MetricCard(label: 'Unidades en stock', value: '${s.totalUnits}', icon: Icons.stacked_bar_chart, color: const Color(0xff5b3a8c)),
                  MetricCard(label: 'Stock bajo / agotado', value: '${s.lowStock.length}', icon: Icons.warning_amber_rounded, color: stockOrange),
                ]),
                const SizedBox(height: 20),
                LayoutBuilder(builder: (context, c) {
                  final cards = <Widget>[
                    _weekly(context, s),
                    const YapeMeter(),
                    _methods(context, s),
                    _lowStock(context, s),
                    _top(context, s),
                  ];
                  if (c.maxWidth < 800) {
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

  Widget _weekly(BuildContext context, Store s) => Panel(
        title: 'Esta semana · lunes a domingo',
        icon: Icons.bar_chart_rounded,
        trailing: TextButton(onPressed: () => onGo('reportes'), child: const Text('Ver más')),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(money(s.sumTotal(s.salesThisWeek)), style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            Text('ganancia ${money(s.sumProfit(s.salesThisWeek))}', style: const TextStyle(color: stockGreen, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 12),
          SalesBarChart(buckets: s.buckets('semana'), yearly: false),
        ]),
      );

  Widget _lowStock(BuildContext context, Store s) {
    final low = s.lowStock.take(6).toList();
    return Panel(
      title: 'Stock bajo · reponer',
      icon: Icons.warning_amber_rounded,
      child: low.isEmpty
          ? const EmptyState(icon: Icons.check_circle_outline, text: 'Todo el stock está en orden')
          : Column(children: [
              for (final p in low)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: ProductThumb(p, size: 40),
                  title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Mínimo ${p.minStock} · ${p.location}'),
                  trailing: StockBadge(p, compact: true),
                ),
            ]),
    );
  }

  Widget _top(BuildContext context, Store s) {
    final top = s.topProducts(s.salesThisMonth);
    final max = top.isEmpty ? 1 : top.first.qty;
    return Panel(
      title: 'Más vendidos del mes',
      icon: Icons.emoji_events_outlined,
      child: top.isEmpty
          ? const EmptyState(icon: Icons.shopping_bag_outlined, text: 'Aún no hay ventas registradas')
          : Column(children: [
              for (final t in top)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text('${t.qty} u. · ${money(t.revenue)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    ]),
                    const SizedBox(height: 4),
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: t.qty / max, minHeight: 8, color: brandGreen, backgroundColor: const Color(0xffe9f1ec))),
                  ]),
                ),
            ]),
    );
  }

  Widget _methods(BuildContext context, Store s) {
    Widget row(String label, IconData icon, Color color, double today, double month) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            CircleAvatar(backgroundColor: color.withValues(alpha: .14), foregroundColor: color, child: Icon(icon)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('Este mes: ${money(month)}', style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(today), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18)),
              const Text('hoy', style: TextStyle(color: Colors.black45, fontSize: 11.5)),
            ]),
          ]),
        );
    final t = s.salesToday;
    return Panel(
      title: 'Cobros de hoy por método',
      icon: Icons.account_balance_wallet_outlined,
      child: Column(children: [
        row('Efectivo', Icons.payments_rounded, brandGreen, s.sumMethod(t, 'efectivo'), s.cashMonth),
        row('Yape', Icons.qr_code_2_rounded, yapePurple, s.sumMethod(t, 'yape'), s.yapeMonth),
      ]),
    );
  }
}
