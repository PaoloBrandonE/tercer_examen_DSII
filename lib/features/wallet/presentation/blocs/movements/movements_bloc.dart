import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
///
/// El flujo es reactivo: `MovementsStarted` se suscribe a
/// `repository.watchSummary()`; las escrituras (`MovementAdded`,
/// `MovementUpdated`, `MovementRemoved`, `MovementsCleared`) llaman al
/// repositorio y el stream emite el nuevo resumen. El bloc no debe volver a
/// emitir `MovementsReady` por su cuenta después de una escritura.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required WalletRepository repository})
    : _repository = repository,
      super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository _repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  // Una escucha activa ya recibe cada cambio. Tras un fallo de escritura
  // podemos volver al último resumen confirmado sin abrir otra escucha.
  bool _watching = false;
  MovementsReady? _confirmed;

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (_watching) {
      final confirmed = _confirmed;
      if (confirmed != null) emit(confirmed);
      return;
    }

    _watching = true;
    emit(const MovementsLoading());
    try {
      // Sin onError, forEach cancela la escucha al primer fallo.
      await emit.forEach<WalletSummary>(
        _repository.watchSummary(),
        onData: (summary) => _confirmed = MovementsReady(summary),
      );
    } catch (_) {
      if (!emit.isDone) emit(const MovementsFailure(loadFailureMessage));
    } finally {
      _watching = false;
      _confirmed = null;
    }
  }

  // Solo la lectura confirma cambios. Una escritura fallida no altera datos.
  Future<void> _write(
    Emitter<MovementsState> emit,
    Future<void> Function() operation,
    String failureMessage,
  ) async {
    try {
      await operation();
    } catch (_) {
      if (!emit.isDone) emit(MovementsFailure(failureMessage));
    }
  }

  Future<void> _onAdded(MovementAdded event, Emitter<MovementsState> emit) =>
      _write(
        emit,
        () => _repository.addMovement(event.movement),
        addFailureMessage,
      );

  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) => _write(
    emit,
    () => _repository.updateMovement(event.movement),
    updateFailureMessage,
  );

  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) => _write(
    emit,
    () => _repository.removeMovement(event.movementId),
    removeFailureMessage,
  );

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) => _write(emit, _repository.clearMovements, clearFailureMessage);
}
