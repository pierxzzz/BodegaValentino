import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../database/models.dart';
import '../../database/store.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../sales/receipt.dart';

/// Reportes: ventas y ganancias por semana (lun-dom), mes (día a día) y año,
/// cobros por método, más vendidos e historial día por día.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final s = Store.i;
  String period = 'semana';

  String get periodLabel => switch (period) { 'anio' => 'del año', 'mes' => 'del mes', _ => 'de la semana' };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final list = s.salesForPeriod(period);
          final total = s.sumTotal(list);
          final profit = s.sumProfit(list);
          final cash = s.sumMethod(list, 'efectivo');
          final yape = s.sumMethod(list, 'yape');
          final facturas = list.where((e) => e.isFactura).length;
          final avg = list.isEmpty ? 0.0 : total / list.length;
          final groups = s.groupByDay(list);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Reportes de ventas', style: Theme.of(context).textTheme.headlineSmall),
                  const Text('Lo que vendes y lo que ganas, día a día.', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), selectedBackgroundColor: brandRed, selectedForegroundColor: Colors.white),
                      segments: const [
                        ButtonSegment(value: 'semana', icon: Icon(Icons.view_week), label: Text('Semana')),
                        ButtonSegment(value: 'mes', icon: Icon(Icons.calendar_month), label: Text('Mes')),
                        ButtonSegment(value: 'anio', icon: Icon(Icons.event_note), label: Text('Año')),
                      ],
                      selected: {period},
                      onSelectionChanged: (v) => setState(() => period = v.first),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(spacing: 14, runSpacing: 14, children: [
                    MetricCard(label: 'Ventas $periodLabel', value: money(total), icon: Icons.trending_up, color: brandRed),
                    MetricCard(label: 'Ganancia $periodLabel', value: money(profit), icon: Icons.savings, color: brandGreen),
                    MetricCard(label: 'Comprobantes ($facturas fact.)', value: '${list.length}', icon: Icons.receipt_long, color: brandBlue),
                    MetricCard(label: 'Ticket promedio', value: money(avg), icon: Icons.local_offer, color: brandAmber),
                  ]),
                  const SizedBox(height: 18),
                  Panel(
                    title: switch (period) { 'anio' => 'Ventas y ganancia por mes', 'mes' => 'Ventas y ganancia día a día', _ => 'Ventas y ganancia de lunes a domingo' },
                    icon: Icons.bar_chart_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Wrap(spacing: 16, children: [_legend(brandRed, 'Ventas'), _legend(brandGreen, 'Ganancia')]),
                      const SizedBox(height: 14),
                      SalesBarChart(buckets: s.buckets(period), yearly: period == 'anio'),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(builder: (context, c) {
                    final cards = [_methods(cash, yape), const YapeMeter(), _top(list)];
                    if (c.maxWidth < 800) return Column(children: [for (final w in cards) Padding(padding: const EdgeInsets.only(bottom: 16), child: w)]);
                    return Wrap(spacing: 16, runSpacing: 16, children: [for (final w in cards) SizedBox(width: (c.maxWidth - 16) / 2, child: w)]);
                  }),
                  const SizedBox(height: 4),
                  Panel(
                    title: 'Historial día por día (${list.length} ventas)',
                    icon: Icons.history,
                    child: groups.isEmpty
                        ? const EmptyState(icon: Icons.receipt_long_outlined, text: 'Todavía no hay ventas en este periodo.\nCuando registres una venta aparecerá aquí.')
                        : Column(children: [for (final g in groups) _dayGroup(context, g.day, g.sales)]),
                  ),
                ]),
              ),
            ),
          );
        },
      );

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
      ]);

  Widget _methods(double cash, double yape) {
    final total = cash + yape;
    Widget row(String label, IconData icon, Color color, double v) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(children: [
            Row(children: [
              CircleAvatar(radius: 19, backgroundColor: color.withValues(alpha: .14), foregroundColor: color, child: Icon(icon, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
              Text(money(v), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: total == 0 ? 0 : v / total, minHeight: 8, color: color, backgroundColor: color.withValues(alpha: .12))),
          ]),
        );
    return Panel(
      title: 'Cobros $periodLabel por método',
      icon: Icons.account_balance_wallet_outlined,
      child: Column(children: [
        row('Efectivo', Icons.payments_rounded, brandGreen, cash),
        row('Yape', Icons.qr_code_2_rounded, yapePurple, yape),
      ]),
    );
  }

  Widget _top(List<Sale> list) {
    final top = s.topProducts(list);
    final max = top.isEmpty ? 1 : top.first.qty;
    return Panel(
      title: 'Más vendidos $periodLabel',
      icon: Icons.emoji_events_outlined,
      child: top.isEmpty
          ? const EmptyState(icon: Icons.shopping_bag_outlined, text: 'Sin ventas en este periodo')
          : Column(children: [
              for (var i = 0; i < top.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      CircleAvatar(radius: 12, backgroundColor: [brandAmber, Colors.blueGrey, const Color(0xff8d5a3b), brandRed, brandRed, brandRed][i], child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
                      const SizedBox(width: 8),
                      Expanded(child: Text(top[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text('${top[i].qty} u. · ${money(top[i].revenue)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    ]),
                    const SizedBox(height: 5),
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: top[i].qty / max, minHeight: 8, color: brandGreen, backgroundColor: const Color(0xffe6f1ea))),
                  ]),
                ),
            ]),
    );
  }

  Widget _dayGroup(BuildContext context, DateTime day, List<Sale> sales) {
    final total = s.sumTotal(sales);
    final profit = s.sumProfit(sales);
    final isToday = Store.sameDay(day, DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: const Color(0xfffbf8f4), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xffece5dc))),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isToday,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: isToday ? brandRed : brandDark.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(weekdayShort[day.weekday - 1].toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isToday ? Colors.white70 : Colors.black54)),
              Text('${day.day}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: isToday ? Colors.white : brandDark)),
            ]),
          ),
          title: Text(isToday ? 'Hoy · ${fmtDayLong(day)}' : fmtDayLong(day), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          subtitle: Text('${sales.length} ventas · Efectivo ${money(s.sumMethod(sales, 'efectivo'))} · Yape ${money(s.sumMethod(sales, 'yape'))}', style: const TextStyle(fontSize: 12)),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(total), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('+${money(profit)}', style: const TextStyle(color: stockGreen, fontWeight: FontWeight.w800, fontSize: 12)),
          ]),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          children: [for (final sale in sales) _saleRow(context, sale)],
        ),
      ),
    );
  }

  Widget _saleRow(BuildContext context, Sale sale) {
    final accent = sale.isFactura ? brandBlue : brandRed;
    final yape = sale.method == 'yape';
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => showReceipt(context, sale, success: false),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(sale.isFactura ? Icons.business_center : Icons.receipt_long, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${sale.number} · ${fmtTime(sale.date)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${sale.units} unidades · ${sale.customerName.isEmpty ? 'Clientes varios' : sale.customerName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: (yape ? yapePurple : brandGreen).withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(yape ? Icons.qr_code_2 : Icons.payments, size: 14, color: yape ? yapePurple : brandGreen),
              const SizedBox(width: 4),
              Text(methodLabel(sale.method), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: yape ? yapePurple : brandGreen)),
            ]),
          ),
          const SizedBox(width: 10),
          Text(money(sale.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const Icon(Icons.chevron_right, color: Colors.black26),
        ]),
      ),
    );
  }
}

class SalesBarChart extends StatelessWidget {
  const SalesBarChart({super.key, required this.buckets, required this.yearly});
  final List<Bucket> buckets;
  final bool yearly;

  @override
  Widget build(BuildContext context) {
    final max = buckets.fold<double>(0, (m, b) => b.total > m ? b.total : m);
    final now = DateTime.now();
    const chartH = 130.0;
    return LayoutBuilder(builder: (context, c) {
      final minW = buckets.length > 12 ? 38.0 : 0.0;
      final itemW = (c.maxWidth / buckets.length) < minW ? minW : c.maxWidth / buckets.length;
      final content = SizedBox(
        width: itemW * buckets.length,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final b in buckets)
            SizedBox(
              width: itemW,
              child: Builder(builder: (context) {
                final isNow = yearly ? (b.start.month == now.month) : Store.sameDay(b.start, now);
                double h(double v) => max == 0 ? 3 : (3 + (chartH - 3) * v / max);
                return Tooltip(
                  message: '${b.label}: ${money(b.total)} · ganancia ${money(b.profit)} · ${b.count} ventas',
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(color: isNow ? brandRed.withValues(alpha: .07) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      SizedBox(height: 14, child: b.total > 0 ? FittedBox(child: Text(b.total.toStringAsFixed(0), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800))) : null),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: chartH,
                        child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                          AnimatedContainer(duration: const Duration(milliseconds: 500), width: itemW > 50 ? 16 : 9, height: h(b.total), decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [brandRed, brandGold]), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(width: 3),
                          AnimatedContainer(duration: const Duration(milliseconds: 500), width: itemW > 50 ? 16 : 9, height: h(b.profit), decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [brandGreen, Color(0xff6fcf97)]), borderRadius: BorderRadius.circular(6))),
                        ]),
                      ),
                      const SizedBox(height: 6),
                      Text(b.label, style: TextStyle(fontSize: 11.5, fontWeight: isNow ? FontWeight.w900 : FontWeight.w600, color: isNow ? brandRed : Colors.black54)),
                    ]),
                  ),
                );
              }),
            ),
        ]),
      );
      return itemW * buckets.length > c.maxWidth ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: content) : content;
    });
  }
}
