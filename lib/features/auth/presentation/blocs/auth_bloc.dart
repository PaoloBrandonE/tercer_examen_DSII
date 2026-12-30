import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Bloc que gobierna la sesión del usuario.
///
/// Responsabilidades:
/// - restaurar la sesión al arrancar (`AuthStarted`);
/// - iniciar sesión, registrarse y cerrar sesión;
/// - traducir errores del repositorio a mensajes de [AuthErrorMapper];
/// - mantener la sesión sincronizada con `authStateChanges`.
///
/// No conoce `BuildContext`, widgets ni GoRouter. El guardián de rutas lee su
/// estado y reacciona a sus emisiones.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository repository})
    : _repository = repository,
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AuthRepository _repository;
  bool _listening = false;
  bool _busy = false;
  int _revision = 0;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    if (_listening) return;
    _listening = true;
    emit(const AuthLoading());
    try {
      await emit.forEach<AppUser?>(
        _repository.authStateChanges(),
        onData: (user) {
          _revision++;
          return _session(user);
        },
        onError: (error, _) {
          _revision++;
          return AuthFailure(AuthErrorMapper.messageFor(error));
        },
      );
    } catch (error) {
      if (!emit.isDone) emit(AuthFailure(AuthErrorMapper.messageFor(error)));
    } finally {
      _listening = false;
    }
  }

  AuthState _session(AppUser? user) => user == null || user.uid.trim().isEmpty
      ? const AuthUnauthenticated()
      : AuthAuthenticated(user);

  // Una notificación posterior del proveedor prevalece sobre un Future tardío.
  Future<void> _request(
    Emitter<AuthState> emit,
    Future<AppUser?> Function() call,
  ) async {
    if (_busy || state is AuthLoading) return;
    _busy = true;
    final revision = _revision;
    emit(const AuthLoading());
    try {
      final user = await call();
      if (!emit.isDone && revision == _revision) emit(_session(user));
    } catch (error) {
      if (!emit.isDone && revision == _revision) {
        emit(AuthFailure(AuthErrorMapper.messageFor(error)));
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _onSignIn(AuthSignInRequested event, Emitter<AuthState> emit) =>
      _request(
        emit,
        () => _repository.signIn(email: event.email, password: event.password),
      );

  Future<void> _onSignUp(AuthSignUpRequested event, Emitter<AuthState> emit) =>
      _request(
        emit,
        () => _repository.signUp(email: event.email, password: event.password),
      );

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) => _request(emit, () async {
    await _repository.signOut();
    return null;
  });
}
