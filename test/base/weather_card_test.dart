import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import '../support/test_data.dart';

/// Pruebas propias del Hito 5 — widget de la tarjeta del clima.
void main() {
  Widget wrap(WeatherBloc bloc) {
    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<WeatherBloc>.value(
          value: bloc,
          child: const WeatherCard(),
        ),
      ),
    );
  }

  group('WeatherCard (widget)', () {
    testWidgets('muestra el estado de carga', (tester) async {
      final bloc = WeatherBloc(repository: _PendingRepository());
      bloc.add(const WeatherLoadRequested());

      await tester.pumpWidget(wrap(bloc));
      await tester.pump();

      expect(find.text('Consultando el clima de Cusco…'), findsOneWidget);
    });

    testWidgets('muestra la lectura cuando el repositorio responde',
        (tester) async {
      final bloc = WeatherBloc(repository: _SuccessRepository());
      bloc.add(const WeatherLoadRequested());

      await tester.pumpWidget(wrap(bloc));
      await tester.pumpAndSettle();

      expect(find.textContaining('17.4 °C'), findsOneWidget);
      expect(find.textContaining('Parcialmente nublado'), findsOneWidget);
    });

    testWidgets('muestra el error y permite reintentar', (tester) async {
      final bloc = WeatherBloc(repository: _FailThenSucceedRepository());
      bloc.add(const WeatherLoadRequested());

      await tester.pumpWidget(wrap(bloc));
      await tester.pumpAndSettle();

      expect(find.text('Clima no disponible'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('17.4 °C'), findsOneWidget);
    });
  });
}

class _SuccessRepository implements WeatherRepository {
  @override
  Future<WeatherSnapshot> fetchCurrent() async => sampleWeather;
}

class _FailThenSucceedRepository implements WeatherRepository {
  int _calls = 0;

  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    _calls += 1;
    if (_calls == 1) {
      throw const WeatherNetworkException();
    }
    return sampleWeather;
  }
}

class _PendingRepository implements WeatherRepository {
  @override
  Future<WeatherSnapshot> fetchCurrent() =>
      Completer<WeatherSnapshot>().future;
}
