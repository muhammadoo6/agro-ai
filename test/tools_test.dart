import 'package:agro_ai/core/app_scope.dart';
import 'package:agro_ai/data/local/local_store.dart';
import 'package:agro_ai/features/tools/dose_calculator_screen.dart';
import 'package:agro_ai/main.dart';
import 'package:agro_ai/services/dose_calculator.dart';
import 'package:agro_ai/services/notification_service.dart';
import 'package:agro_ai/services/update_service.dart';
import 'package:agro_ai/services/weather_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Weather w({double wind = 5, double tMax = 24, double rain = 0}) => Weather(
      city: 'Душанбе',
      temp: tMax - 4,
      humidity: 50,
      wind: wind,
      code: 0,
      days: [
        DayForecast(
            date: DateTime(2026, 5, 1), tMax: tMax, tMin: 10, rainMm: rain, et0Mm: 4, code: 0),
      ],
      fetchedAt: DateTime(2026, 5, 1),
    );

void main() {
  group('spray advice', () {
    test('calm, dry, mild → ok', () => expect(sprayAdvice(w()), SprayAdvice.ok));
    test('wind first', () => expect(sprayAdvice(w(wind: 20, rain: 10)), SprayAdvice.wind));
    test('rain today', () => expect(sprayAdvice(w(rain: 3)), SprayAdvice.rain));
    test('cold', () => expect(sprayAdvice(w(tMax: 8)), SprayAdvice.cold));
    test('heat → morning/evening', () => expect(sprayAdvice(w(tMax: 34)), SprayAdvice.coolHours));
  });

  group('dose calculator', () {
    test('10 sotix, 2 l/ha, 300 l/ha, 16 l tank', () {
      final r = computeDose(
          area: 10, unit: AreaUnit.sotix, normPerHa: 2, waterPerHa: 300, tankLiters: 16)!;
      expect(r.hectares, closeTo(0.1, 1e-9));
      expect(r.product, closeTo(0.2, 1e-9)); // 200 мл
      expect(r.water, closeTo(30, 1e-9));
      expect(r.tanks, 2);
      expect(r.productPerTank, closeTo(0.10667, 1e-4)); // ≈107 мл на бак
    });

    test('hectares and exact tanks', () {
      final r = computeDose(
          area: 1, unit: AreaUnit.hectare, normPerHa: 0.5, waterPerHa: 320, tankLiters: 16)!;
      expect(r.tanks, 20);
    });

    test('invalid input → null', () {
      expect(computeDose(area: 0, unit: AreaUnit.sotix, normPerHa: 1, waterPerHa: 300, tankLiters: 16),
          isNull);
      expect(computeDose(area: 5, unit: AreaUnit.sotix, normPerHa: 1, waterPerHa: 0, tankLiters: 16),
          isNull);
    });

    test('comma decimals', () {
      expect(parseNum('2,5'), 2.5);
      expect(parseNum(' 3.0 '), 3.0);
      expect(parseNum('abc'), isNull);
    });
  });

  group('update check', () {
    test('version compare', () {
      expect(isNewerVersion('v2.7.0', '2.6.0'), isTrue);
      expect(isNewerVersion('2.10.0', '2.9.3'), isTrue);
      expect(isNewerVersion('v2.6.0', '2.6.0'), isFalse);
      expect(isNewerVersion('2.5.9', '2.6.0'), isFalse);
    });

    test('picks the online APK', () {
      final info = UpdateService.parse({
        'tag_name': 'v2.8.0',
        'html_url': 'https://github.com/x/y/releases/tag/v2.8.0',
        'assets': [
          {'name': 'AgroAI-Offline-2.8.0.apk', 'browser_download_url': 'https://a/off.apk'},
          {'name': 'AgroAI-Online-2.8.0.apk', 'browser_download_url': 'https://a/on.apk'},
        ],
      }, '2.7.0')!;
      expect(info.version, '2.8.0');
      expect(info.url, 'https://a/on.apk');
    });

    test('same version or model tag → no update', () {
      expect(UpdateService.parse({'tag_name': 'v2.7.0', 'assets': []}, '2.7.0'), isNull);
      expect(UpdateService.parse({'tag_name': 'model-run20', 'assets': []}, '2.7.0'), isNull);
    });
  });

  testWidgets('dose screen shows amount per tank', (tester) async {
    final services = await tester.runAsync(() => bootstrap(
          store: MemoryStore(),
          notifications: NoopNotificationService(),
          loadModel: false,
        ));
    await tester.pumpWidget(AppScope(
      services: services!,
      child: const MaterialApp(home: DoseCalculatorScreen()),
    ));
    expect(find.byKey(const Key('dose_result')), findsNothing);
    await tester.enterText(find.byKey(const Key('dose_norm')), '2');
    await tester.pump();
    expect(find.byKey(const Key('dose_result')), findsOneWidget);
    // 10 соток, 2 л/га, 300 л/га, бак 16 л → ≈107 мл на бак.
    expect(find.text('107 мл'), findsOneWidget);
    expect(find.text('200 мл'), findsOneWidget);
  });
}
