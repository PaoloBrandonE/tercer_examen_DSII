import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/firebase_options.dart';

/// Inicialización defensiva de Firebase.
///
/// El release candidate debe poder abrirse aunque todavía no exista un
/// proyecto de Firebase. Por eso se separa la detección de credenciales de la
/// inicialización efectiva. El modo demo no llama a esta clase.
abstract final class FirebaseBootstrap {
  /// `true` cuando se proporcionaron las opciones de Android.
  static bool get isConfigured {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      return options.apiKey.isNotEmpty &&
          options.appId.isNotEmpty &&
          options.projectId.isNotEmpty &&
          options.messagingSenderId.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Inicializa Firebase si hay configuración. Lanza [StateError] si se pidió
  /// el modo Firebase sin las opciones locales.
  static Future<void> initialize() async {
    if (!isConfigured) {
      throw StateError(
        'Faltan opciones de Android. Usa --dart-define-from-file con el '
        'archivo local de Firebase o inicia en modo demo.',
      );
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}
