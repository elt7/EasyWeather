import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/presentation/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  testWidgets('home weather card shows pt-BR labels', (tester) async {
    const weather = Weather(
      id: 80,
      condition: 'Chuva',
      cityName: 'Manaus, AM',
      description: 'Pancadas de chuva',
      icon: '09d',
      temperature: 26.4,
      feelsLike: 31.2,
      wind: 1.1,
      tempMin: 24,
      tempMax: 32,
      humidity: 90,
      sunrise: 1798271460,
      sunset: 1798315740,
      sources: ['Open-Meteo', 'INMET'],
    );

    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeScreenWidget(
              searchController: TextEditingController(),
              weather: weather,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Manaus, AM'), findsOneWidget);
    expect(find.text('Pancadas de chuva'), findsOneWidget);
    expect(find.text('Cidade, UF'), findsOneWidget);
    expect(find.text('Mais'), findsOneWidget);
    expect(find.text('Umidade'), findsOneWidget);
    expect(find.textContaining('Fontes: Open-Meteo'), findsOneWidget);
    expect(find.text('4 km/h'), findsOneWidget);
    expect(find.text('Índice UV'), findsOneWidget);
    expect(find.text('Qualidade do ar'), findsOneWidget);
  });
}
