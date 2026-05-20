import 'package:flutter_test/flutter_test.dart';

import 'package:desafio200/main.dart';

void main() {
  test('lista de bancos tem mais de uma opcao', () {
    expect(kBankOptions.length, greaterThan(1));

    final ids = kBankOptions.map((banco) => banco.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids, contains('inter'));
  });
}
