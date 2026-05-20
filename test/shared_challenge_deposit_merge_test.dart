import 'package:flutter_test/flutter_test.dart';

import 'package:desafio200/models.dart';

void main() {
  group('mergeSharedChallengeDeposits', () {
    test('preserva marcacoes locais e remotas', () {
      final result = mergeSharedChallengeDeposits(
        quantidadeLocal: 5,
        listaLocal: const [true, false, false, false, false],
        quantidadeRemota: 5,
        listaRemotaRaw: const [false, true, false, false, false],
      );

      expect(result.quantidadeDepositos, 5);
      expect(result.listaDepositos, const [true, true, false, false, false]);
      expect(result.total, 2);
    });

    test('usa a maior quantidade entre local e remoto', () {
      final result = mergeSharedChallengeDeposits(
        quantidadeLocal: 3,
        listaLocal: const [true, false, false],
        quantidadeRemota: 6,
        listaRemotaRaw: const [false, false, false, false, false, true],
      );

      expect(result.quantidadeDepositos, 6);
      expect(result.listaDepositos, const [
        true,
        false,
        false,
        false,
        false,
        true,
      ]);
      expect(result.total, 2);
    });

    test('expande quantidade quando lista remota legada e maior', () {
      final result = mergeSharedChallengeDeposits(
        quantidadeLocal: 2,
        listaLocal: const [false, false],
        quantidadeRemota: 2,
        listaRemotaRaw: const [false, false, true],
      );

      expect(result.quantidadeDepositos, 3);
      expect(result.listaDepositos, const [false, false, true]);
      expect(result.total, 1);
    });

    test('preserva remocao explicita ao mesclar saque compartilhado', () {
      final result = mergeSharedChallengeDeposits(
        quantidadeLocal: 5,
        listaLocal: const [false, false, false, false, false],
        quantidadeRemota: 5,
        listaRemotaRaw: const [true, true, false, false, false],
        listaBaseAntesDaMutacao: const [true, false, false, false, false],
      );

      expect(result.quantidadeDepositos, 5);
      expect(result.listaDepositos, const [false, true, false, false, false]);
      expect(result.total, 1);
    });

    test('prioriza o estado remoto ao reidratar copia local desatualizada', () {
      final result = mergeSharedChallengeDeposits(
        quantidadeLocal: 5,
        listaLocal: const [true, true, false, false, false],
        quantidadeRemota: 5,
        listaRemotaRaw: const [false, true, false, false, false],
        priorizarRemoto: true,
      );

      expect(result.quantidadeDepositos, 5);
      expect(result.listaDepositos, const [false, true, false, false, false]);
      expect(result.total, 1);
    });
  });
}
