import 'package:easyweather_v2/data/cache/favorites_store.dart';
import 'package:easyweather_v2/data/cache/key_value_store.dart';
import 'package:easyweather_v2/data/cache/weather_cache.dart';
import 'package:easyweather_v2/data/weather_repository.dart';
import 'package:easyweather_v2/logic/current_weather/current_weather_bloc.dart';
import 'package:easyweather_v2/logic/favorites/favorites_cubit.dart';
import 'package:easyweather_v2/logic/weather_forecast/weather_forecast_bloc.dart';
import 'package:easyweather_v2/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  final store = await SharedPreferencesStore.create();
  final repository = WeatherRepository(cache: WeatherCache(store));
  final favoritesCubit = FavoritesCubit(FavoritesStore(store));
  await favoritesCubit.load();
  runApp(MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) =>
            CurrentWeatherBloc(weatherRepository: repository)
              ..add(GetCurrentWeatherE()),
      ),
      BlocProvider(
        create: (context) => WeatherForecastBloc(repository),
      ),
      BlocProvider.value(value: favoritesCubit),
    ],
    child: const MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      title: 'EasyWeather',
      theme: ThemeData(
        fontFamily: 'Nunito',
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
    );
  }
}
