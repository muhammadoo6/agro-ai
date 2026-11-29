import 'dart:convert';

import '../core/localization/app_strings.dart';
import '../core/localization/labels.dart';
import '../core/utils/formatters.dart';
import '../data/repositories/farm_repository.dart';
import '../models/transaction.dart';

/// Отчёт хозяйства за год (HTML): для банка, микрокредита или кооператива.
///
/// HTML открывается в любом браузере и печатается в PDF, понимает таджикские
/// буквы без встроенных шрифтов. Отправляется только по желанию фермера.
String farmReportHtml(FarmRepository farm, L10n l, {required int year, DateTime? now}) {
  final esc = const HtmlEscape();
  String e(Object? v) => esc.convert('${v ?? ''}');
  final from = DateTime(year);
  final to = DateTime(year, 12, 31, 23, 59, 59);
  final sum = farm.summary(from: from, to: to);
  final plots = farm.plots;
  final area = plots.fold<double>(0, (a, p) => a + p.areaHa);
  final plotName = {for (final p in plots) p.id: p.name};
  final harvests = farm.harvestsSorted
      .where((h) => !h.date.isBefore(from) && !h.date.isAfter(to))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final incomeByCat = <TransactionCategory, double>{};
  for (final t in farm.transactions) {
    if (t.type == TransactionType.income && !t.date.isBefore(from) && !t.date.isAfter(to)) {
      incomeByCat[t.category] = (incomeByCat[t.category] ?? 0) + t.amount;
    }
  }
  String crops(String plotId) => farm.cycles
      .where((c) => c.plotId == plotId && c.plantingDate.year <= year)
      .map((c) => c.cropName)
      .toSet()
      .join(', ');

  final b = StringBuffer()
    ..writeln('<!doctype html><html lang="${e(l.lang)}"><head><meta charset="utf-8">')
    ..writeln('<meta name="viewport" content="width=device-width, initial-scale=1">')
    ..writeln('<title>Agro AI — ${e(l.t('report_title'))} $year</title><style>')
    ..writeln('body{font-family:Arial,sans-serif;color:#1b2a1f;max-width:820px;margin:24px auto;padding:0 16px}'
        'h1{color:#1b5e20;margin:0}h2{color:#2e7d32;border-bottom:2px solid #c8e6c9;padding-bottom:4px;margin-top:28px}'
        'table{border-collapse:collapse;width:100%}th,td{border:1px solid #d7e3d4;padding:6px 8px;text-align:left}'
        'th{background:#e8f5e9}td.n{text-align:right}.kpi{display:flex;gap:12px;flex-wrap:wrap}'
        '.kpi div{flex:1;min-width:150px;background:#f1f8e9;border-radius:10px;padding:10px}'
        '.kpi b{display:block;font-size:20px}.muted{color:#5f6f61;font-size:13px}</style></head><body>')
    ..writeln('<h1>🌱 ${e(l.t('report_title'))} — $year</h1>')
    ..writeln('<p class="muted">Agro AI · ${e(l.t('report_made'))} ${e(formatDate(now ?? DateTime.now()))}</p>')
    ..writeln('<div class="kpi">'
        '<div>${e(l.t('plots'))}<b>${plots.length} · ${e(formatNumber(area))} га</b></div>'
        '<div>${e(l.t('income'))}<b>${e(formatMoney(sum.income))}</b></div>'
        '<div>${e(l.t('expense'))}<b>${e(formatMoney(sum.expense))}</b></div>'
        '<div>${e(l.t('balance'))}<b>${e(formatMoney(sum.balance))}</b></div></div>');

  b.writeln('<h2>${e(l.t('plots'))}</h2><table><tr><th>${e(l.t('r_name'))}</th>'
      '<th>${e(l.t('r_area'))}</th><th>${e(l.t('soil'))}</th><th>${e(l.t('r_crops'))}</th></tr>');
  for (final p in plots) {
    b.writeln('<tr><td>${e(p.name)}</td><td class="n">${e(formatNumber(p.areaHa))} га</td>'
        '<td>${e(l.soil(p.soilType))}</td><td>${e(crops(p.id))}</td></tr>');
  }
  b.writeln('</table>');

  b.writeln('<h2>${e(l.t('r_harvests'))}</h2>');
  if (harvests.isEmpty) {
    b.writeln('<p class="muted">—</p>');
  } else {
    b.writeln('<table><tr><th>${e(l.t('date'))}</th><th>${e(l.t('r_crop'))}</th>'
        '<th>${e(l.t('plot'))}</th><th>кг</th><th>${e(l.t('income'))}</th></tr>');
    for (final h in harvests) {
      final money = h.pricePerKg == null ? '' : formatMoney(h.quantityKg * h.pricePerKg!);
      b.writeln('<tr><td>${e(formatDate(h.date))}</td><td>${e(h.cropName)}</td>'
          '<td>${e(plotName[h.plotId])}</td><td class="n">${e(formatNumber(h.quantityKg))}</td>'
          '<td class="n">${e(money)}</td></tr>');
    }
    b.writeln('</table>');
  }

  void catTable(String title, Map<TransactionCategory, double> m) {
    b.writeln('<h2>${e(title)}</h2>');
    if (m.isEmpty) {
      b.writeln('<p class="muted">—</p>');
      return;
    }
    final rows = m.entries.toList()..sort((a, c) => c.value.compareTo(a.value));
    b.writeln('<table>');
    for (final r in rows) {
      b.writeln('<tr><td>${e(l.category(r.key))}</td><td class="n">${e(formatMoney(r.value))}</td></tr>');
    }
    b.writeln('</table>');
  }

  catTable(l.t('income'), incomeByCat);
  catTable(l.t('expense'), sum.expenseByCategory);
  b.writeln('<p class="muted">${e(l.t('report_note'))}</p></body></html>');
  return b.toString();
}
