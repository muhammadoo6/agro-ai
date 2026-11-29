import 'package:agro_ai/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';

DayForecast d(double tMax, double tMin, {double rain = 0, double hum = 50}) => DayForecast(
      date: DateTime(2026, 5, 1),
      tMax: tMax,
      tMin: tMin,
      rainMm: rain,
      et0Mm: 3,
      code: 0,
      humidity: hum,
    );

void main() {
  test('cool and wet days → late blight and rust risk', () {
    final r = diseaseRisks([d(20, 12, rain: 6), d(22, 13, hum: 90), d(24, 14)]);
    expect(r, contains(DiseaseRisk.lateBlight));
    expect(r, contains(DiseaseRisk.rust));
    expect(r, isNot(contains(DiseaseRisk.spiderMite)));
  });

  test('hot and dry three days → spider mite only', () {
    final r = diseaseRisks([d(36, 22), d(38, 24), d(35, 21)]);
    expect(r, [DiseaseRisk.spiderMite]);
  });

  test('warm, half-humid, no rain → powdery mildew', () {
    final r = diseaseRisks([d(27, 16, hum: 70), d(28, 17, hum: 75), d(31, 18, hum: 40)]);
    expect(r, [DiseaseRisk.mildew]);
  });

  test('ordinary weather → no alerts', () {
    expect(diseaseRisks([d(30, 15), d(31, 16), d(29, 15)]), isEmpty);
    expect(diseaseRisks(const []), isEmpty);
  });

  test('parse reads daily humidity when present', () {
    final w = WeatherService.parse('Душанбе', {
      'current': {'temperature_2m': 20, 'relative_humidity_2m': 60, 'weather_code': 1, 'wind_speed_10m': 5},
      'daily': {
        'time': ['2026-05-01'],
        'temperature_2m_max': [24],
        'temperature_2m_min': [12],
        'precipitation_sum': [3],
        'et0_fao_evapotranspiration': [2],
        'weather_code': [61],
        'relative_humidity_2m_mean': [88],
      },
    });
    expect(w.days.single.humidity, 88);
  });
}
