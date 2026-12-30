import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/http_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_state.dart';

/// Pruebas propias del Hito 4a — resiliencia de la integración REST.
///
/// Complementan las de aceptación con casos no cubiertos: un código 401, un
/// JSON que no es mapa y un reintento que vuelve a fallar.
void main() {
  test(
    'rechaza texto numérico y códigos meteorológicos fraccionarios',
    () async {
      for (final fields in [
        '"temperature_2m":"15","weather_code":0',
        '"temperature_2m":15,"weather_code":1.5',
      ]) {
        final repository = HttpWeatherRepository(
          client: MockClient(
            (_) async =>
                http.Response('{"current":{"wind_speed_10m":5,$fields}}', 200),
          ),
        );
        addTearDown(repository.close);
        await expectLater(
          repository.fetchCurrent(),
          throwsA(isA<WeatherFormatException>()),
        );
      }
    },
  );

  group('H4 · resiliencia REST (propias)', () {
    test('un código 401 lanza WeatherHttpException con statusCode 401', () async {
      final repository = HttpWeatherRepository(
        client: MockClient(
          (request) async => http.Response('no autorizado', 401),
        ),
        timeout: const Duration(milliseconds: 100),
      );

      await expectLater(
        repository.fetchCurrent(),
        throwsA(
          isA<WeatherHttpException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
      repository.close();
    });

    test('un JSON que no es un mapa lanza WeatherFormatException', () async {
      final repository = HttpWeatherRepository(
        client: MockClient(
          (request) async => http.Response('[1, 2, 3]', 200),
        ),
        timeout: const Duration(milliseconds: 100),
      );

      await expectLater(
        repository.fetchCurrent(),
        throwsA(isA<WeatherFormatException>()),
      );
      repository.close();
    });

    blocTest<WeatherBloc, WeatherState>(
      'reintentar tras un fallo persistente vuelve a emitir fallo',
      build: () => WeatherBloc(repository: _AlwaysFailRepository()),
      act: (bloc) async {
        bloc.add(const WeatherLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const WeatherRetryRequested());
      },
      wait: const Duration(milliseconds: 80),
      expect: () => [
        const WeatherLoading(),
        WeatherFailure(const WeatherNetworkException().message),
        const WeatherLoading(),
        WeatherFailure(const WeatherNetworkException().message),
      ],
    );
  });
}

class _AlwaysFailRepository implements WeatherRepository {
  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    throw const WeatherNetworkException();
  }
}
