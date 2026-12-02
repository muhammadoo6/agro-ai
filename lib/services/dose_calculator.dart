/// Расчёт препарата или удобрения для опрыскивания.
///
/// Фермеры в Таджикистане чаще считают землю в сотках (1 сотка = 0,01 га)
/// и опрыскивают ранцевым опрыскивателем на 16 л.
enum AreaUnit { sotix, hectare }

class DoseResult {
  const DoseResult({
    required this.hectares,
    required this.product,
    required this.water,
    required this.tanks,
    required this.productPerTank,
  });

  /// Площадь, га.
  final double hectares;

  /// Всего препарата (в единицах нормы: л или кг).
  final double product;

  /// Всего рабочего раствора (воды), л.
  final double water;

  /// Сколько баков нужно (округлено вверх).
  final int tanks;

  /// Препарата на один полный бак (в единицах нормы).
  final double productPerTank;
}

/// Возвращает `null`, если данные неполные или неверные.
DoseResult? computeDose({
  required double area,
  required AreaUnit unit,
  required double normPerHa,
  required double waterPerHa,
  required double tankLiters,
}) {
  if (area <= 0 || normPerHa <= 0 || waterPerHa <= 0 || tankLiters <= 0) return null;
  final ha = unit == AreaUnit.sotix ? area / 100 : area;
  final water = waterPerHa * ha;
  return DoseResult(
    hectares: ha,
    product: normPerHa * ha,
    water: water,
    tanks: (water / tankLiters - 1e-9).ceil().clamp(1, 1 << 30),
    productPerTank: normPerHa * tankLiters / waterPerHa,
  );
}

/// Разбор числа, введённого с запятой или точкой.
double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));
