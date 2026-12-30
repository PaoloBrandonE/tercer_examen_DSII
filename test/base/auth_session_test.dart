import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/router/auth_redirect.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/errors/auth_exception.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/demo_weather_repository.dart';

class _ControlledAuth extends DemoAuthRepository {
  final changes = StreamController<AppUser?>();
  final pending = Completer<AppUser>();
  int reads = 0;
  int calls = 0;

  @override
  Stream<AppUser?> authStateChanges() {
    reads++;
    return changes.stream;
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    calls++;
    return pending.future;
  }
}

void main() {
  const user = AppUser(uid: 'a', email: '');
  test(
    'una sola escucha recupera la sesión tras error y detecta revocación',
    () async {
      final repo = _ControlledAuth();
      final bloc = AuthBloc(repository: repo);
      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const AuthLoading(),
          const AuthFailure(AuthErrorMessages.network),
          const AuthAuthenticated(user),
          const AuthUnauthenticated(),
        ]),
      );
      bloc
        ..add(const AuthStarted())
        ..add(const AuthStarted());
      repo.changes
        ..addError(const AuthException('network-request-failed'))
        ..add(user)
        ..add(null);
      await states;
      expect(repo.reads, 1);
      await bloc.close();
      expect(repo.changes.hasListener, isFalse);
      await repo.changes.close();
      await repo.dispose();
    },
  );

  test(
    'dos envíos hacen una petición y una revocación vence al resultado tardío',
    () async {
      final repo = _ControlledAuth();
      final bloc = AuthBloc(repository: repo)..add(const AuthStarted());
      repo.changes.add(null);
      await bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
      const request = AuthSignInRequested(email: '', password: '');
      bloc
        ..add(request)
        ..add(request);
      await bloc.stream.firstWhere((s) => s is AuthLoading);
      repo.changes.add(null);
      await bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
      repo.pending.complete(user);
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, 1);
      expect(bloc.state, const AuthUnauthenticated());
      await bloc.close();
      await repo.changes.close();
      await repo.dispose();
    },
  );

  test(
    'cada ruta privada bloquea la restauración y el destino no genera ciclos',
    () {
      for (final path in [
        AppRoutes.wallet,
        AppRoutes.dashboard,
        AppRoutes.profile,
        AppRoutes.movementNew,
        AppRoutes.movement('a'),
      ]) {
        for (final state in [
          const AuthInitial(),
          const AuthLoading(),
          const AuthFailure('error'),
          const AuthUnauthenticated(),
        ]) {
          expect(authRedirect(state: state, location: path), AppRoutes.login);
          expect(authRedirect(state: state, location: AppRoutes.login), isNull);
        }
      }
      for (final path in AppRoutes.publicRoutes) {
        expect(
          authRedirect(state: const AuthAuthenticated(user), location: path),
          AppRoutes.wallet,
        );
      }
      expect(
        authRedirect(
          state: const AuthAuthenticated(user),
          location: AppRoutes.wallet,
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'restaurar, cerrar desde Perfil y volver atrás mantiene el login',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = DemoAuthRepository(latency: Duration.zero);
      await repo.signIn(
        email: DemoAuthRepository.demoEmail,
        password: DemoAuthRepository.demoPassword,
      );
      await tester.pumpWidget(
        WalletApp(
          dependencies: AppDependencies.demo(
            authRepository: repo,
            walletRepository: InMemoryWalletRepository(latency: Duration.zero),
            weatherRepository: const DemoWeatherRepository(
              latency: Duration.zero,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saldo disponible'), findsOneWidget);
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sign-out')));
      await tester.pumpAndSettle();
      expect(repo.currentUser, isNull);
      expect(find.text('Inicia sesión'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text('Saldo disponible', skipOffstage: false), findsNothing);
    },
  );
}
