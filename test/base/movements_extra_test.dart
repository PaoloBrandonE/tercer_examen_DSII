import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_form_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import '../support/test_data.dart';

class _ClearFails extends InMemoryWalletRepository {
  _ClearFails() : super(latency: Duration.zero, movements: [foodNovember]);

  int reads = 0;

  @override
  Stream<WalletSummary> watchSummary() {
    reads++;
    return super.watchSummary();
  }

  @override
  Future<void> clearMovements() async {
    throw Exception('Error interno de escritura');
  }
}

void main() {
  late _ClearFails repository;
  setUp(() => repository = _ClearFails());
  tearDown(() => repository.dispose());

  final original = WalletSummary(movements: [foodNovember]);
  final edited = foodNovember.copyWith(amount: 42);

  blocTest<MovementsBloc, MovementsState>(
    'al fallar el vaciado, reintentar recupera el saldo sin duplicar escuchas',
    build: () => MovementsBloc(repository: repository),
    act: (bloc) async {
      bloc.add(const MovementsStarted());
      await bloc.stream.firstWhere((state) => state is MovementsReady);
      bloc.add(const MovementsCleared());
      await bloc.stream.firstWhere((state) => state is MovementsFailure);
      bloc.add(const MovementsStarted());
    },
    expect: () => [
      const MovementsLoading(),
      MovementsReady(original),
      const MovementsFailure(MovementsBloc.clearFailureMessage),
      MovementsReady(original),
    ],
    verify: (_) async {
      expect(repository.reads, 1);
      expect(await repository.watchSummary().first, original);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'una edición inválida no altera el resumen ni impide la siguiente edición',
    build: () => MovementsBloc(repository: repository),
    act: (bloc) async {
      bloc.add(const MovementsStarted());
      final before =
          await bloc.stream.firstWhere((state) => state is MovementsReady)
              as MovementsReady;
      bloc.add(MovementUpdated(edited.copyWith(id: 'ausente')));
      await bloc.stream.firstWhere((state) => state is MovementsFailure);
      bloc.add(MovementUpdated(edited));
      await bloc.stream.firstWhere((state) => state is MovementsReady);
      expect(before.summary, original);
      expect(() => before.summary.movements.clear(), throwsUnsupportedError);
    },
    expect: () => [
      const MovementsLoading(),
      MovementsReady(original),
      const MovementsFailure(MovementsBloc.updateFailureMessage),
      MovementsReady(WalletSummary(movements: [edited])),
    ],
    verify: (bloc) {
      final result = (bloc.state as MovementsReady).summary;
      expect(result.movements.single.id, foodNovember.id);
      expect(result.balance, -42);
      expect(repository.reads, 1);
    },
  );

  testWidgets(
    'editar desde la lista conserva el id y refleja el nuevo título',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: AppRoutes.wallet,
        routes: [
          GoRoute(
            path: AppRoutes.wallet,
            builder: (_, _) => const WalletHomePage(),
          ),
          GoRoute(
            path: AppRoutes.movementPattern,
            builder: (_, state) =>
                MovementFormPage(movementId: state.pathParameters['id']),
          ),
        ],
      );
      addTearDown(router.dispose);
      final bloc = MovementsBloc(repository: repository)
        ..add(const MovementsStarted());

      await tester.pumpWidget(
        BlocProvider<MovementsBloc>(
          create: (_) => bloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(foodNovember.title));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Cena de prueba',
      );
      final save = find.text('Guardar cambios');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(WalletHomePage), findsOneWidget);
      expect(find.text('Cena de prueba'), findsOneWidget);
      expect(find.text(foodNovember.title), findsNothing);
      expect(
        (bloc.state as MovementsReady).summary.movements.single.id,
        foodNovember.id,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      // BlocProvider es dueño del bloc y lo cierra al desmontarse.
      await tester.pumpAndSettle();
      expect(bloc.isClosed, isTrue);
    },
  );
}
