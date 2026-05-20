import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:desafio200/models.dart';

Future<void> _persistirEstadoCompartilhadoMesclado({
  required FirebaseFirestore firestore,
  required String codigoCompartilhado,
  required int quantidadeLocal,
  required List<bool> listaLocal,
}) async {
  final compartilhadoRef = firestore
      .collection('desafios_compartilhados')
      .doc(codigoCompartilhado);

  await firestore.runTransaction((transaction) async {
    final snapshot = await transaction.get(compartilhadoRef);
    final dataRemota = snapshot.data() ?? <String, dynamic>{};

    final mergeResult = mergeSharedChallengeDeposits(
      quantidadeLocal: quantidadeLocal,
      listaLocal: listaLocal,
      quantidadeRemota: (dataRemota['quantidadeDepositos'] as num?)?.toInt(),
      listaRemotaRaw: List.of(dataRemota['listaDepositos'] ?? const <bool>[]),
    );

    transaction.set(compartilhadoRef, {
      'quantidadeDepositos': mergeResult.quantidadeDepositos,
      'listaDepositos': mergeResult.listaDepositos,
      'total': mergeResult.total,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  });
}

void main() {
  group('concorrencia em desafio compartilhado', () {
    test(
        'nao perde marcacoes quando duas contas marcam indices diferentes em escritas consecutivas',
        () async {
      final firestore = FakeFirebaseFirestore();
      const codigo = 'SYNC123';

      await firestore.collection('desafios_compartilhados').doc(codigo).set({
        'quantidadeDepositos': 5,
        'listaDepositos': List.generate(5, (_) => false),
        'total': 0,
      });

      final listaContaA = <bool>[true, false, false, false, false];
      final listaContaB = <bool>[false, true, false, false, false];

      await _persistirEstadoCompartilhadoMesclado(
        firestore: firestore,
        codigoCompartilhado: codigo,
        quantidadeLocal: 5,
        listaLocal: listaContaA,
      );

      await _persistirEstadoCompartilhadoMesclado(
        firestore: firestore,
        codigoCompartilhado: codigo,
        quantidadeLocal: 5,
        listaLocal: listaContaB,
      );

      final finalSnap = await firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .get();
      final finalData = finalSnap.data() ?? <String, dynamic>{};
      final listaFinal = List<bool>.from(finalData['listaDepositos'] ?? const []);

      expect(listaFinal, <bool>[true, true, false, false, false]);
      expect(finalData['total'], 2);
    });

    test(
      'preserva remoto mesmo quando cliente A estava com cache desatualizado',
        () async {
      final firestore = FakeFirebaseFirestore();
      const codigo = 'SYNC456';

      await firestore.collection('desafios_compartilhados').doc(codigo).set({
        'quantidadeDepositos': 5,
        'listaDepositos': List.generate(5, (_) => false),
        'total': 0,
      });

      final listaContaADesatualizada = <bool>[
        true,
        false,
        false,
        false,
        false,
      ];
      final listaContaB = <bool>[false, true, false, false, false];

      await _persistirEstadoCompartilhadoMesclado(
        firestore: firestore,
        codigoCompartilhado: codigo,
        quantidadeLocal: 5,
        listaLocal: listaContaB,
      );

      await _persistirEstadoCompartilhadoMesclado(
        firestore: firestore,
        codigoCompartilhado: codigo,
        quantidadeLocal: 5,
        listaLocal: listaContaADesatualizada,
      );

      final finalSnap = await firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .get();
      final finalData = finalSnap.data() ?? <String, dynamic>{};
      final listaFinal = List<bool>.from(finalData['listaDepositos'] ?? const []);

      expect(listaFinal, <bool>[true, true, false, false, false]);
      expect(finalData['total'], 2);
    });
  });
}
