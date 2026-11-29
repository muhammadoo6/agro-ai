import 'package:agro_ai/core/localization/app_strings.dart';
import 'package:agro_ai/data/local/farm_store.dart';
import 'package:agro_ai/data/local/local_store.dart';
import 'package:agro_ai/data/repositories/farm_repository.dart';
import 'package:agro_ai/models/harvest.dart';
import 'package:agro_ai/models/plot.dart';
import 'package:agro_ai/models/transaction.dart';
import 'package:agro_ai/services/farm_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('yearly farm report lists plots, harvests and money of that year only', () async {
    final repo = FarmRepository(JsonFarmStore(MemoryStore()));
    await repo.load();
    await repo.savePlot(Plot(id: 'a', name: 'Пахтазор <Вахш>', areaHa: 2.5, createdAt: DateTime(2026)));
    await repo.saveHarvest(Harvest(
        id: 'h1', plotId: 'a', cropName: 'Пахта', date: DateTime(2026, 9, 10),
        quantityKg: 3000, pricePerKg: 6));
    await repo.saveHarvest(Harvest(
        id: 'h0', plotId: 'a', cropName: 'Гандум', date: DateTime(2025, 6, 1), quantityKg: 999));
    await repo.saveTransaction(FarmTransaction(
        id: 't1', type: TransactionType.expense, category: TransactionCategory.fertilizer,
        amount: 1200, date: DateTime(2026, 4, 1)));

    final html = farmReportHtml(repo, L10n('ru'), year: 2026, now: DateTime(2026, 12, 1));
    expect(html, startsWith('<!doctype html>'));
    expect(html, contains('Отчёт хозяйства'));
    expect(html, contains('Пахтазор &lt;Вахш&gt;')); // экранирование
    expect(html, contains('Пахта'));
    expect(html, isNot(contains('Гандум'))); // урожай 2025 не попадает
    expect(html, contains(L10n('ru').t('cat_fertilizer')));
  });
}
