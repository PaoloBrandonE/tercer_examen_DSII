import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Pruebas propias del Hito 3 — persistencia, transformación y aislamiento.
///
/// Complementan las pruebas de aceptación sin duplicarlas: verifican que el id
/// no se guarda dentro del documento, que el mapper tolera documentos con datos
/// inválidos y que las escrituras de un usuario no afectan a otro.
void main() {
  late FakeFirebaseFirestore firestore;

  Movement movement({
    String id = '',
    String title = 'Almuerzo',
    String category = 'Alimentación',
    double amount = 25,
    MovementType type = MovementType.expense,
    DateTime? date,
  }) {
    return Movement(
      id: id,
      title: title,
      category: category,
      amount: amount,
      type: type,
      date: date ?? DateTime(2026, 11, 10),
    );
  }

  FirestoreWalletRepository repositoryFor(String uid) =>
      FirestoreWalletRepository(
        firestore: firestore,
        uidProvider: () => uid,
      );

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  group('H3 · persistencia y transformación', () {
    test('addMovement no guarda el id dentro del documento', () async {
      final repository = repositoryFor('user-1');
      await repository.addMovement(
        movement(
          title: 'Sueldo',
          category: 'Trabajo',
          amount: 1500,
          type: MovementType.income,
        ),
      );

      final raw = await firestore
          .collection('users')
          .doc('user-1')
          .collection('transactions')
          .get();

      expect(raw.docs, hasLength(1));
      // El id es el id del documento, no un campo del mapa.
      expect(raw.docs.single.data().containsKey('id'), isFalse);
      expect(raw.docs.single.data()['type'], 'income');
      expect(raw.docs.single.data()['amount'], 1500);
    });

    test('watchSummary tolera un documento con type inválido', () async {
      // Escribe directamente un documento con un tipo que el dominio desconoce.
      await firestore
          .collection('users')
          .doc('user-1')
          .collection('transactions')
          .doc('tx-x')
          .set({
            'title': 'Raro',
            'category': 'Otros',
            'amount': 10,
            'type': 'desconocido',
            'date': Timestamp.fromDate(DateTime(2026, 11, 10)),
          });

      final summary = await repositoryFor('user-1').watchSummary().first;

      expect(summary.movements, hasLength(1));
      // El mapper cae al valor seguro en lugar de lanzar.
      expect(summary.movements.single.type, MovementType.expense);
    });

    test('MovementMapper conserva fecha con hora y tipo income', () {
      final date = DateTime(2026, 11, 10, 14, 30);
      final source = movement(
        id: 'tx-1',
        title: 'Beca',
        category: 'Beca',
        amount: 450,
        type: MovementType.income,
        date: date,
      );

      final restored = MovementMapper.fromFirestore(
        source.id,
        MovementMapper.toFirestore(source),
      );

      expect(restored.type, MovementType.income);
      expect(restored.amount, 450);
      expect(restored.date, date);
    });
  });

  group('H3 · aislamiento entre usuarios', () {
    test('clearMovements de user-1 no borra los documentos de user-2', () async {
      final user1 = repositoryFor('user-1');
      final user2 = repositoryFor('user-2');

      await user1.addMovement(movement(title: 'A'));
      await user2.addMovement(movement(title: 'B'));

      await user1.clearMovements();

      final summary1 = await user1.watchSummary().first;
      final summary2 = await user2.watchSummary().first;

      expect(summary1.isEmpty, isTrue);
      expect(summary2.movements, hasLength(1));
      expect(summary2.movements.single.title, 'B');
    });

    test('removeMovement de un id inexistente es idempotente', () async {
      final repository = repositoryFor('user-1');
      await repository.addMovement(movement(id: 'tx-keep', title: 'Conservar'));

      await repository.removeMovement('tx-inexistente'); // no debe lanzar

      final summary = await repository.watchSummary().first;
      expect(summary.movements, hasLength(1));
      expect(summary.movements.single.id, 'tx-keep');
    });
  });
}
