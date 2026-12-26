import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/weather_consistency.dart';
import 'package:easyweather_v2/logic/current_weather/current_weather_bloc.dart';
import 'package:easyweather_v2/logic/favorites/favorites_cubit.dart';
import 'package:easyweather_v2/logic/weather_forecast/weather_forecast_bloc.dart';
import 'package:easyweather_v2/presentation/widgets/alert_banner.dart';
import 'package:easyweather_v2/presentation/widgets/background_gradient.dart';
import 'package:easyweather_v2/presentation/widgets/snackbar.dart';
import 'package:easyweather_v2/utils/constants.dart';
import 'package:easyweather_v2/utils/functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextEditingController searchController = TextEditingController();
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: SafeArea(
        child: Stack(
          children: [
            const BackgroundGradient(),
            BlocConsumer<CurrentWeatherBloc, CurrentWeatherState>(
              listener: (context, state) {
                if (state is CurrentWeatherErrorS) {
                  CustomSnackBar().getSnackBar(
                    context: context,
                    message: state.errorString,
                  );
                }
                if (state is CurrentWeatherSuccessS && state.notice != null) {
                  CustomSnackBar().getSnackBar(
                    context: context,
                    message: state.notice!,
                  );
                }
              },
              builder: (context, state) {
                if (state is CurrentWeatherByNameSuccessS) {
                  return _WeatherBody(
                    weather: state.weather,
                    hourly: state.hourly,
                    week: state.week,
                    place: state.place,
                    isRefreshing: state.isRefreshing,
                    searchController: searchController,
                  );
                }
                if (state is CurrentWeatherSuccessS) {
                  return _WeatherBody(
                    weather: state.weather,
                    hourly: state.hourly,
                    week: state.week,
                    place: state.place,
                    isRefreshing: state.isRefreshing,
                    searchController: searchController,
                  );
                }
                if (state is CurrentWeatherErrorS) {
                  return SizedBox(
                    height: kheight(context) - 100,
                    width: kwidth(context),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.errorString,
                              textAlign: TextAlign.center, style: kTextStyle),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () {
                              context
                                  .read<CurrentWeatherBloc>()
                                  .add(GetCurrentWeatherE());
                            },
                            child: const Text(
                              'Tentar novamente',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return const LoadingWidget();
              },
            )
          ],
        ),
      ),
    );
  }
}

class _WeatherBody extends StatelessWidget {
  const _WeatherBody({
    required this.weather,
    required this.hourly,
    required this.week,
    required this.place,
    required this.isRefreshing,
    required this.searchController,
  });

  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> week;
  final Place place;
  final bool isRefreshing;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: Colors.deepPurple,
      onRefresh: () async {
        context.read<CurrentWeatherBloc>().add(RefreshWeatherE());
        await context.read<CurrentWeatherBloc>().stream.firstWhere((state) {
          if (state is CurrentWeatherSuccessS) return !state.isRefreshing;
          if (state is CurrentWeatherByNameSuccessS) return !state.isRefreshing;
          return state is CurrentWeatherErrorS;
        });
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          child: HomeScreenWidget(
            searchController: searchController,
            weather: weather,
            hourly: hourly,
            week: week,
            place: place,
            isRefreshing: isRefreshing,
          ),
        ),
      ),
    );
  }
}

class LoadingWidget extends StatelessWidget {
  const LoadingWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: kheight(context) - 100,
      width: kwidth(context),
      child: Center(
        child: Lottie.asset('assets/loading.json', height: 120, width: 120),
      ),
    );
  }
}

class HomeScreenWidget extends StatelessWidget {
  const HomeScreenWidget({
    super.key,
    required this.searchController,
    required this.weather,
    this.hourly = const [],
    this.week = const [],
    this.place,
    this.isRefreshing = false,
  });

  final TextEditingController searchController;
  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> week;
  final Place? place;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final currentPlace = place ?? weather.place;
    return Column(
      children: [
        Align(
          alignment: const AlignmentDirectional(-0.89, 0),
          child: Text(
            getGreetings(),
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: Colors.white, fontSize: 24),
          ),
        ),
        if (isRefreshing) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(
            minHeight: 2,
            color: Colors.white70,
            backgroundColor: Colors.white24,
          ),
          const SizedBox(height: 4),
          Text(
            'Atualizando...',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Column(
          children: [
            Image.asset(
              'assets/images/weather_icons/${weather.icon}.png',
              height: 250,
              width: 270,
              fit: BoxFit.fitWidth,
            ),
            Text(
              '${weather.temperature.toStringAsFixed(1)}°C',
              style: const TextStyle(
                  fontSize: 100,
                  height: 0.98,
                  color: Colors.white,
                  fontWeight: FontWeight.bold),
            ),
            Text(
              weather.description.isNotEmpty
                  ? weather.description
                  : weather.condition,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 25,
                  letterSpacing: 1.5,
                  height: 1,
                  color: Colors.white,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const FaIcon(
                  FontAwesomeIcons.locationDot,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    weather.cityName,
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        height: 0.95,
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 20),
                  ),
                ),
                const SizedBox(width: 8),
                _FavoriteButton(place: currentPlace),
              ],
            ),
            if (weather.sources.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Fontes: ${weather.sources.join(' · ')}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: 12,
                ),
              ),
            ],
            if (weather.stationLabel != null) ...[
              const SizedBox(height: 4),
              Text(
                weather.stationLabel!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        AlertBanner(alerts: weather.alerts),
        const _FavoritesStrip(),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Container(
                height: 45,
                width: MediaQuery.sizeOf(context).width * 0.5,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.white30)),
                child: TextFormField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (value) {
                    BlocProvider.of<CurrentWeatherBloc>(context)
                        .add(GetCurrentWeatherByNameE(cityName: value));
                  },
                  style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                      fontWeight: FontWeight.w400),
                  decoration: InputDecoration(
                      suffixIcon: InkWell(
                          onTap: () {
                            BlocProvider.of<CurrentWeatherBloc>(context).add(
                                GetCurrentWeatherByNameE(
                                    cityName: searchController.text));
                          },
                          child: const Icon(Icons.search)),
                      suffixIconColor: Colors.white60,
                      hintText: 'Cidade, UF',
                      hintStyle: const TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400),
                      contentPadding: const EdgeInsets.symmetric(vertical: 6)
                          .copyWith(left: 16),
                      border: InputBorder.none,
                      constraints: const BoxConstraints(minWidth: 60)),
                )),
            InkWell(
              onTap: () {
                context.read<CurrentWeatherBloc>().add(GetCurrentWeatherE());
              },
              child: Container(
                height: 45,
                width: 45,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white30),
                ),
                child: const Icon(Icons.my_location_outlined,
                    color: Colors.white70),
              ),
            ),
            InkWell(
              onTap: () {
                context.read<WeatherForecastBloc>().add(
                      GetWeatherForecastE(
                        cityName: weather.cityName,
                        latitude: weather.latitude,
                        longitude: weather.longitude,
                        uf: weather.uf,
                        ibgeCode: weather.ibgeCode,
                        utcOffsetSeconds: weather.utcOffsetSeconds,
                      ),
                    );
                context.pushNamed('details-screen');
              },
              child: Container(
                height: 45,
                width: 88,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.white30)),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Mais',
                            style: TextStyle(
                                fontSize: 16,
                                color: Colors.white70,
                                fontWeight: FontWeight.w400)),
                        Icon(
                          Icons.chevron_right_outlined,
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            mainAxisSize: MainAxisSize.max,
            children: [
              IconWidget(
                  iconName: 'sunrise.png',
                  value: formatTime(
                    weather.sunrise,
                    utcOffsetSeconds: weather.utcOffsetSeconds,
                  ),
                  label: 'Nascer do sol'),
              IconWidget(
                iconName: 'feels_like.png',
                value: '${weather.feelsLike.toStringAsFixed(1)}°C',
                label: 'Sensação',
                height: 50,
              ),
              IconWidget(
                  iconName: 'sunset.png',
                  value: formatTime(
                    weather.sunset,
                    utcOffsetSeconds: weather.utcOffsetSeconds,
                  ),
                  label: 'Pôr do sol'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            mainAxisSize: MainAxisSize.max,
            children: [
              IconWidget(
                  iconName: 'wind.png',
                  value: formatWindKmh(weather.wind),
                  label: 'Vento'),
              IconWidget(
                iconName: 'min_max.png',
                value:
                    '${weather.tempMax.toStringAsFixed(0)} / ${weather.tempMin.toStringAsFixed(0)}°C',
                label: 'Máx / Mín',
                width: 62,
              ),
              IconWidget(
                  iconName: 'humidity.png',
                  value: '${weather.humidity.toString()}%',
                  label: 'Umidade'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _ExtraMetrics(weather: weather),
        if (hourly.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Hoje, hora a hora',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 148,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: hourly.length,
              itemBuilder: (context, index) {
                return HourlyForecastCard(forecast: hourly[index]);
              },
            ),
          ),
        ],
        if (week.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Próximos 7 dias',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          ...week.map((forecast) => DailyForecastTile(forecast: forecast)),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    FavoritesCubit? cubit;
    try {
      cubit = context.watch<FavoritesCubit>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final favorite = cubit.isFavorite(place);
    return IconButton(
      tooltip: favorite ? 'Remover dos favoritos' : 'Salvar cidade favorita',
      onPressed: () => cubit!.toggle(place),
      icon: Icon(
        favorite ? Icons.star : Icons.star_border,
        color: favorite ? Colors.amber : Colors.white70,
      ),
    );
  }
}

class _FavoritesStrip extends StatelessWidget {
  const _FavoritesStrip();

  @override
  Widget build(BuildContext context) {
    FavoritesCubit? cubit;
    try {
      cubit = context.watch<FavoritesCubit>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final favorites = cubit.state;
    if (favorites.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Cidades favoritas',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: favorites.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final place = favorites[index];
              return InputChip(
                label: Text(place.displayName),
                labelStyle: const TextStyle(color: Colors.white),
                backgroundColor: Colors.white.withOpacity(0.12),
                side: const BorderSide(color: Colors.white30),
                deleteIconColor: Colors.white70,
                onDeleted: () => cubit!.remove(place),
                onPressed: () {
                  context
                      .read<CurrentWeatherBloc>()
                      .add(GetWeatherForPlaceE(place: place));
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ExtraMetrics extends StatelessWidget {
  const _ExtraMetrics({required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final rainProb = weather.precipitationProbability;
    final rainMm = weather.precipitationMm;
    final uv = weather.uvIndex;
    final aqi = weather.airQualityIndex;
    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _MetricChip(
            icon: Icons.umbrella,
            value: rainProb == null ? '—' : '$rainProb%',
            label: rainMm == null
                ? 'Chuva'
                : 'Chuva · ${rainMm.toStringAsFixed(1)} mm',
          ),
          _MetricChip(
            icon: Icons.wb_sunny_outlined,
            value: uv == null ? '—' : uv.toStringAsFixed(1),
            label: uv == null ? 'Índice UV' : 'UV · ${uvRiskLabel(uv)}',
          ),
          _MetricChip(
            icon: Icons.air,
            value: aqi == null ? '—' : '$aqi',
            label: weather.airQualityLabel == null
                ? 'Qualidade do ar'
                : weather.airQualityLabel!,
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width * 0.28,
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 16, color: Colors.white, fontWeight: FontWeight.w400),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

class HourlyForecastCard extends StatelessWidget {
  const HourlyForecastCard({super.key, required this.forecast});

  final Forecast forecast;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      width: 86,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            formatTime(
              forecast.dateTime,
              utcOffsetSeconds: forecast.utcOffsetSeconds,
            ),
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Image.asset(
            'assets/images/weather_icons/${forecast.icon}.png',
            width: 42,
          ),
          const SizedBox(height: 6),
          Text(
            '${forecast.temperature.toStringAsFixed(0)}°',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            forecast.precipitationProbability == null
                ? '—%'
                : '${forecast.precipitationProbability}%',
            style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class DailyForecastTile extends StatelessWidget {
  const DailyForecastTile({super.key, required this.forecast});

  final Forecast forecast;

  @override
  Widget build(BuildContext context) {
    final tempLabel = forecast.tempMin != null && forecast.tempMax != null
        ? '${forecast.tempMax!.toStringAsFixed(0)}° / ${forecast.tempMin!.toStringAsFixed(0)}°'
        : '${forecast.temperature.toStringAsFixed(0)}°';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  formatDay(
                    forecast.dateTime,
                    utcOffsetSeconds: forecast.utcOffsetSeconds,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Image.asset(
                'assets/images/weather_icons/${forecast.icon}.png',
                height: 32,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  forecast.precipitationProbability == null
                      ? forecast.condition
                      : '${forecast.condition} · ${forecast.precipitationProbability}%',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ),
              Text(
                tempLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.white24, thickness: 0.4),
      ],
    );
  }
}

class IconWidget extends StatelessWidget {
  const IconWidget({
    super.key,
    required this.iconName,
    required this.value,
    required this.label,
    this.height = 45,
    this.width = 45,
  });

  final String iconName;
  final String value;
  final String label;
  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/$iconName',
          height: height,
          width: width,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 16, color: Colors.white, fontWeight: FontWeight.w400),
        ),
        Text(
          label,
          style: const TextStyle(
              fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}
