import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de producción sobre Cloud Firestore.
///
/// Modelo de datos:
/// ```text
/// users/{uid}/transactions/{txId}
///   title:    string
///   category: string
///   amount:   number (positivo)
///   type:     "income" | "expense"
///   date:     Timestamp
/// ```
///
/// El `uid` se obtiene de [uidProvider], que en la aplicación lee el usuario
/// autenticado. El repositorio nunca acepta un `uid` desde la interfaz: la
/// ruta se deriva de la sesión. Las reglas de `firestore.rules` deben exigir
/// que `request.auth.uid == uid`.
///
/// Implementación reactiva del Hito 3. La lectura se suscribe a `snapshots()`
/// ordenados por `date` descendente y mapea cada documento con
/// [MovementMapper]. Las escrituras derivan la ruta `users/{uid}/transactions`
/// de la sesión (nunca de la interfaz) y usan el id del documento como fuente
/// de verdad. La app en modo demo no usa esta clase.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    required FirebaseFirestore firestore,
    required String Function() uidProvider,
  }) : _firestore = firestore,
       _uidProvider = uidProvider;

  final FirebaseFirestore _firestore;
  final String Function() _uidProvider;

  String get _uid {
    final uid = _uidProvider().trim();
    if (uid.isEmpty) {
      throw const WalletDataException(
        'No hay una sesión activa para leer la billetera.',
      );
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('users').doc(_uid).collection('transactions');

  @override
  Stream<WalletSummary> watchSummary() {
    // La suscripción permanece activa: cada cambio en Firestore vuelve a
    // emitir el resumen completo, que es la fuente de verdad para
    // MovementsBloc. También emite al suscribirse, aunque la colección esté
    // vacía, para que la interfaz distinga «vacío» de «sin cargar aún».
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
          final movements = snapshot.docs
              .map((doc) => MovementMapper.fromFirestore(doc.id, doc.data()))
              .toList(growable: false);
          return WalletSummary(movements: movements);
        });
  }

  @override
  Future<void> addMovement(Movement movement) async {
    // El id del documento es la fuente de verdad. Si llega vacío, Firestore
    // genera uno estable con `doc()`. El id no se guarda dentro del mapa.
    final collection = _collection;
    final id = movement.id.isEmpty ? collection.doc().id : movement.id;
    await collection.doc(id).set(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> updateMovement(Movement movement) async {
    // Actualiza el documento existente. Si el id falta, no hay documento que
    // actualizar: se lanza un error de dominio en lugar de escribir en una
    // ruta inválida. Si el documento no existe, `update` falla y el error se
    // propaga para que el bloc muestre el estado de fallo.
    final id = movement.id;
    if (id.isEmpty) {
      throw const WalletDataException(
        'El movimiento que intentas actualizar no existe.',
      );
    }
    await _collection.doc(id).update(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> removeMovement(String movementId) async {
    // `delete` es idempotente: borrar un documento inexistente no lanza error.
    await _collection.doc(movementId).delete();
  }

  @override
  Future<void> clearMovements() async {
    // Borra todos los documentos del usuario en un único lote atómico. Si no
    // hay documentos, no se hace un commit vacío.
    final snapshot = await _collection.get();
    if (snapshot.docs.isEmpty) {
      return;
    }
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
