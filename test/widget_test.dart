import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:desafio200/main.dart';

void main() {
  testWidgets('cria um novo desafio e abre a tela do desafio', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
    );

    await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .doc('desafio_padrao_200')
        .set({
          'nome': 'Desafio principal',
          'quantidadeDepositos': 200,
          'listaDepositos': List.generate(200, (_) => false),
          'total': 0,
          'isPadrao': true,
          'createdAt': Timestamp.now(),
        });

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          auth: auth,
          firestore: firestore,
          enableInactivityTimeout: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Criar novo desafio'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField).at(0), 'Desafio Viagem');
    await tester.enterText(find.byType(TextField).at(1), '50');
    await tester.tap(find.widgetWithText(TextButton, 'Criar'));
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Confirmar para criar'));
    await tester.pump(const Duration(seconds: 2));

    expect(find.textContaining('Desafio Viagem'), findsWidgets);

    final snapshot = await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .where('nome', isEqualTo: 'Desafio Viagem')
        .get();

    expect(snapshot.docs.length, 1);
    expect(snapshot.docs.first.data()['quantidadeDepositos'], 50);
  });

  testWidgets('abre desafio existente pela lista', (WidgetTester tester) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
    );

    await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .doc('desafio_reforma')
        .set({
          'nome': 'Desafio Reforma',
          'quantidadeDepositos': 100,
          'listaDepositos': List.generate(100, (_) => false),
          'total': 0,
          'isPadrao': false,
          'createdAt': Timestamp.now(),
        });

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          auth: auth,
          firestore: firestore,
          enableInactivityTimeout: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.widgetWithText(ListTile, 'Desafio Reforma'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Desafio Reforma'), findsWidgets);

    await tester.tap(find.text('Progresso'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('0 / 100 depósitos'), findsOneWidget);
  });

  testWidgets(
    'mantém depósitos salvos ao reabrir o desafio principal',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
      );

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
            'nome': 'Desafio principal',
            'quantidadeDepositos': 200,
            'listaDepositos': [true, true, ...List.generate(198, (_) => false)],
            'total': 2,
            'isPadrao': true,
            'desafioCompartilhado': false,
            'ownerUid': 'uid_teste',
            'senhaSaque': '1234',
            'createdAt': Timestamp.now(),
          });

      await tester.pumpWidget(
        MaterialApp(
          home: ChallengePage(
            desafioId: 'desafio_padrao_200',
            nomeInicial: 'Desafio principal',
            quantidadeDepositosInicial: 200,
            auth: auth,
            firestore: firestore,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      await tester.tap(find.text('Progresso'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('2 / 200 depósitos'), findsOneWidget);
    },
  );

  testWidgets(
    'incrementa o contador do perfil ao confirmar deposito no desafio principal',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
      );

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 1',
        'email': 'perfil1fixo@teste.local',
        'depositosMarcados': 0,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
        'nome': 'Desafio principal',
        'quantidadeDepositos': 200,
        'listaDepositos': List.generate(200, (_) => false),
        'total': 0,
        'isPadrao': true,
        'desafioCompartilhado': false,
        'ownerUid': 'uid_teste',
        'senhaSaque': '1234',
        'createdAt': Timestamp.now(),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ChallengePage(
            desafioId: 'desafio_padrao_200',
            nomeInicial: 'Desafio principal',
            quantidadeDepositosInicial: 200,
            auth: auth,
            firestore: firestore,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      await tester.tap(find.text('1').first);
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Sim'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      final usuarioSnap = await firestore.collection('usuarios').doc('uid_teste').get();
      expect(usuarioSnap.data()?['depositosMarcados'], 1);
      expect(usuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
      await tester.tap(find.text('Progresso'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('1 / 200 depósitos'), findsOneWidget);
    },
  );

  testWidgets(
    'atualiza o contador do perfil ao voltar do desafio principal para a home',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
      );

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 1',
        'email': 'perfil1fixo@teste.local',
        'depositosMarcados': 0,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
        'nome': 'Desafio principal',
        'quantidadeDepositos': 200,
        'listaDepositos': List.generate(200, (_) => false),
        'total': 0,
        'isPadrao': true,
        'createdAt': Timestamp.now(),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            auth: auth,
            firestore: firestore,
            enableInactivityTimeout: false,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 1',
        'email': 'perfil1fixo@teste.local',
        'depositosMarcados': 1,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      }, SetOptions(merge: true));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      final usuarioSnap = await firestore.collection('usuarios').doc('uid_teste').get();
      expect(usuarioSnap.data()?['depositosMarcados'], 1);
      expect(find.textContaining('1 depósitos'), findsWidgets);
    },
  );

  testWidgets('recria desafio compartilhado ausente na home', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid_teste', email: 'teste@exemplo.com'),
    );

    await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .doc('desafio_padrao_200')
        .set({
          'nome': 'Desafio principal',
          'quantidadeDepositos': 200,
          'listaDepositos': List.generate(200, (_) => false),
          'total': 0,
          'isPadrao': true,
          'createdAt': Timestamp.now(),
        });

    await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .doc('desafio_compartilhado_1')
        .set({
          'nome': 'Desafio principal',
          'quantidadeDepositos': 200,
          'listaDepositos': List.generate(200, (_) => false),
          'total': 0,
          'isPadrao': true,
          'createdAt': Timestamp.now(),
        });

    await firestore.collection('desafios_compartilhados').doc('ABC123').set({
      'ownerUid': 'uid_criador',
      'desafioOrigemUid': 'uid_criador',
      'desafioOrigemId': 'desafio_origem',
      'nome': 'Comp',
      'quantidadeDepositos': 20,
      'listaDepositos': List.generate(20, (_) => false),
      'total': 0,
      'senhaSaque': '',
    });

    await firestore
        .collection('desafios_compartilhados')
        .doc('ABC123')
        .collection('participantes')
        .doc('uid_teste')
        .set({
          'uid': 'uid_teste',
          'participanteUid': 'uid_teste',
          'nome': 'Perfil 2',
          'email': 'teste@exemplo.com',
          'status': 'accepted',
        });

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          auth: auth,
          firestore: firestore,
          enableInactivityTimeout: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Comp'), findsOneWidget);
  });

  testWidgets(
    'mostra desafio compartilhado do perfil 1 usando perfil salvo no Firestore',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid_teste', email: '', displayName: ''),
      );

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': '1',
        'email': 'perfil1fixo@teste.local',
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
            'nome': 'Desafio principal',
            'quantidadeDepositos': 200,
            'listaDepositos': List.generate(200, (_) => false),
            'total': 0,
            'isPadrao': true,
            'createdAt': Timestamp.now(),
          });

      await firestore.collection('desafios_compartilhados').doc('ABC124').set({
        'ownerUid': 'uid_criador',
        'desafioOrigemUid': 'uid_criador',
        'desafioOrigemId': 'desafio_origem',
        'nome': 'Comp Perfil 1 Firestore',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'senhaSaque': '',
      });

      await firestore
          .collection('desafios_compartilhados')
          .doc('ABC124')
          .collection('participantes')
          .doc('legacy_profile')
          .set({
            'nome': '1',
            'email': 'perfil1fixo@teste.local',
            'status': 'accepted',
          });

      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            auth: auth,
            firestore: firestore,
            enableInactivityTimeout: false,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.text('Comp Perfil 1 Firestore'), findsOneWidget);
    },
  );

  testWidgets('mostra desafio compartilhado do perfil 2 sem copia local', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid_teste', email: 'perfil2@teste.local'),
    );

    await firestore
        .collection('usuarios')
        .doc('uid_teste')
        .collection('desafios')
        .doc('desafio_padrao_200')
        .set({
          'nome': 'Desafio principal',
          'quantidadeDepositos': 200,
          'listaDepositos': List.generate(200, (_) => false),
          'total': 0,
          'isPadrao': true,
          'createdAt': Timestamp.now(),
        });

    await firestore.collection('desafios_compartilhados').doc('ABC123').set({
      'ownerUid': 'uid_criador',
      'desafioOrigemUid': 'uid_criador',
      'desafioOrigemId': 'desafio_origem',
      'nome': 'Comp',
      'quantidadeDepositos': 20,
      'listaDepositos': List.generate(20, (_) => false),
      'total': 0,
      'senhaSaque': '',
    });

    await firestore
        .collection('desafios_compartilhados')
        .doc('ABC123')
        .collection('participantes')
        .doc('uid_teste')
        .set({
          'uid': 'uid_teste',
          'participanteUid': 'uid_teste',
          'nome': '2',
          'email': 'perfil2@teste.local',
          'status': 'accepted',
        });

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          auth: auth,
          firestore: firestore,
          enableInactivityTimeout: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Comp'), findsOneWidget);
  });

  test(
    'recalcula o total do perfil sem contar historico compartilhado sem autor',
    () async {
      final firestore = FakeFirebaseFirestore();

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'depositosMarcados': 99,
        'nivelMedalha': 5,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
            'nome': 'Desafio principal',
            'quantidadeDepositos': 200,
            'listaDepositos': List.generate(200, (_) => false),
            'total': 0,
            'isPadrao': true,
            'createdAt': Timestamp.now(),
          });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .set({
            'nome': 'Desafio Local',
            'quantidadeDepositos': 20,
            'listaDepositos': List.generate(20, (_) => false),
            'total': 2,
            'isPadrao': false,
            'createdAt': Timestamp.now(),
          });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .set({
            'nome': 'Desafio Compartilhado',
            'quantidadeDepositos': 20,
            'listaDepositos': List.generate(20, (_) => false),
            'total': 0,
            'isPadrao': false,
            'desafioCompartilhado': true,
            'codigoCompartilhado': 'ABC123',
            'desafioOrigemId': 'desafio_origem',
            'desafioOrigemUid': 'uid_criador',
            'ownerUid': 'uid_criador',
            'statusParticipante': 'accepted',
            'createdAt': Timestamp.now(),
          });

      await firestore.collection('desafios_compartilhados').doc('ABC123').set({
        'ownerUid': 'uid_criador',
        'desafioOrigemUid': 'uid_criador',
        'desafioOrigemId': 'desafio_origem',
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'senhaSaque': '',
      });

      await firestore
          .collection('desafios_compartilhados')
          .doc('ABC123')
          .collection('participantes')
          .doc('uid_teste')
          .set({
            'uid': 'uid_teste',
            'participanteUid': 'uid_teste',
            'nome': 'Perfil 2',
            'email': 'perfil2@teste.local',
            'status': 'accepted',
          });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .collection('historico_depositos')
          .doc('local_1')
          .set({
            'quantidadeDepositosMarcados': 2,
            'tipo': 'manual',
            'marcouIndice': true,
            'descricao': 'Deposito local',
            'uid': 'uid_teste',
            'autorUid': 'uid_teste',
            'createdAt': Timestamp.now(),
          });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .collection('historico_depositos')
          .doc('shared_own')
          .set({
            'quantidadeDepositosMarcados': 3,
            'tipo': 'manual',
            'marcouIndice': true,
            'descricao': 'Deposito compartilhado proprio',
            'uid': 'uid_teste',
            'autorUid': 'uid_teste',
            'createdAt': Timestamp.now(),
          });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .collection('historico_depositos')
          .doc('shared_other')
          .set({
            'quantidadeDepositosMarcados': 7,
            'tipo': 'manual',
            'marcouIndice': true,
            'descricao': 'Deposito compartilhado alheio',
            'createdAt': Timestamp.now(),
          });

      await sincronizarResumoPerfilDoUsuario(
        firestore: firestore,
        uid: 'uid_teste',
      );

      final usuarioSnap = await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .get();
      expect(usuarioSnap.data()?['depositosMarcados'], 5);
      expect(usuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
    },
  );

  test(
    'recalcula o total do perfil quando ainda nao existe contador direto',
    () async {
      final firestore = FakeFirebaseFirestore();

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'depositosMarcados': 99,
        'nivelMedalha': 5,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_padrao_200')
          .set({
        'nome': 'Desafio principal',
        'quantidadeDepositos': 200,
        'listaDepositos': List.generate(200, (_) => false),
        'total': 0,
        'isPadrao': true,
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .set({
        'nome': 'Desafio Local',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 2,
        'isPadrao': false,
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .set({
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'isPadrao': false,
        'desafioCompartilhado': true,
        'codigoCompartilhado': 'ABC123',
        'desafioOrigemId': 'desafio_origem',
        'desafioOrigemUid': 'uid_criador',
        'ownerUid': 'uid_criador',
        'statusParticipante': 'accepted',
        'createdAt': Timestamp.now(),
      });

      await firestore.collection('desafios_compartilhados').doc('ABC123').set({
        'ownerUid': 'uid_criador',
        'desafioOrigemUid': 'uid_criador',
        'desafioOrigemId': 'desafio_origem',
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'senhaSaque': '',
      });

      await firestore
          .collection('desafios_compartilhados')
          .doc('ABC123')
          .collection('participantes')
          .doc('uid_teste')
          .set({
        'uid': 'uid_teste',
        'participanteUid': 'uid_teste',
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'status': 'accepted',
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .collection('historico_depositos')
          .doc('local_1')
          .set({
        'quantidadeDepositosMarcados': 2,
        'tipo': 'manual',
        'marcouIndice': true,
        'descricao': 'Deposito local',
        'uid': 'uid_teste',
        'autorUid': 'uid_teste',
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .collection('historico_depositos')
          .doc('shared_own')
          .set({
        'quantidadeDepositosMarcados': 3,
        'tipo': 'manual',
        'marcouIndice': true,
        'descricao': 'Deposito compartilhado proprio',
        'uid': 'uid_teste',
        'autorUid': 'uid_teste',
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .collection('historico_depositos')
          .doc('shared_other')
          .set({
        'quantidadeDepositosMarcados': 7,
        'tipo': 'manual',
        'marcouIndice': true,
        'descricao': 'Deposito compartilhado alheio',
        'createdAt': Timestamp.now(),
      });

      await sincronizarResumoPerfilDoUsuario(
        firestore: firestore,
        uid: 'uid_teste',
      );

      final usuarioSnap = await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .get();
      expect(usuarioSnap.data()?['depositosMarcados'], 5);
      expect(usuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
    },
  );

  testWidgets(
    'incrementa o contador do perfil em desafio compartilhado ao confirmar deposito',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'uid_teste', email: 'perfil2@teste.local'),
      );

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'depositosMarcados': 0,
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .set({
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'isPadrao': false,
        'desafioCompartilhado': true,
        'codigoCompartilhado': 'ABC123',
        'desafioOrigemId': 'desafio_origem',
        'desafioOrigemUid': 'uid_criador',
        'ownerUid': 'uid_criador',
        'statusParticipante': 'accepted',
        'createdAt': Timestamp.now(),
      });

      await firestore.collection('desafios_compartilhados').doc('ABC123').set({
        'ownerUid': 'uid_criador',
        'desafioOrigemUid': 'uid_criador',
        'desafioOrigemId': 'desafio_origem',
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'senhaSaque': '',
      });

      await firestore
          .collection('desafios_compartilhados')
          .doc('ABC123')
          .collection('participantes')
          .doc('uid_teste')
          .set({
        'uid': 'uid_teste',
        'participanteUid': 'uid_teste',
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'status': 'accepted',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ChallengePage(
            desafioId: 'desafio_compartilhado_1',
            nomeInicial: 'Desafio Compartilhado',
            quantidadeDepositosInicial: 20,
            auth: auth,
            firestore: firestore,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      await tester.tap(find.text('1').first);
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Sim'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

        await tester.tap(find.text('Progresso'));
        await tester.pump(const Duration(milliseconds: 300));

      final usuarioSnap = await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .get();
      expect(usuarioSnap.data()?['depositosMarcados'], 1);

        expect(find.textContaining('1 / 20 depósitos'), findsOneWidget);

      final desafioSnap = await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .get();
      expect(desafioSnap.data()?['total'], 1);
      expect(desafioSnap.data()?['listaDepositos']?[0], true);
    },
  );

  testWidgets(
    'preserva o contador direto do perfil ao sincronizar dados legados',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'depositosMarcados': 2,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .set({
        'nome': 'Desafio Pessoal',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 1,
        'isPadrao': false,
        'desafioCompartilhado': false,
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .collection('historico_depositos')
          .add({
        'valorCentavos': 100,
        'tipo': 'indice_manual',
        'marcouIndice': true,
        'quantidadeDepositosMarcados': 1,
        'descricao': 'Depósito manual no índice 1',
        'uid': 'uid_teste',
        'autorUid': 'uid_teste',
        'createdAt': Timestamp.now(),
      });

      await sincronizarResumoPerfilDoUsuario(
        firestore: firestore,
        uid: 'uid_teste',
      );

      final usuarioSnap = await firestore.collection('usuarios').doc('uid_teste').get();
      expect(usuarioSnap.data()?['depositosMarcados'], 2);
      expect(usuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
    },
  );

  testWidgets(
    'reconcilia o contador direto quando o historico legado estiver maior',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();

      await firestore.collection('usuarios').doc('uid_teste').set({
        'nome': 'Perfil 2',
        'email': 'perfil2@teste.local',
        'depositosMarcados': 2,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .set({
        'nome': 'Desafio Local',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 5,
        'isPadrao': false,
        'createdAt': Timestamp.now(),
      });

      await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .collection('desafios')
          .doc('desafio_local_1')
          .collection('historico_depositos')
          .add({
        'quantidadeDepositosMarcados': 5,
        'tipo': 'indice_manual',
        'marcouIndice': true,
        'descricao': 'Cinco depósitos manuais',
        'uid': 'uid_teste',
        'autorUid': 'uid_teste',
        'createdAt': Timestamp.now(),
      });

      await sincronizarResumoPerfilDoUsuario(
        firestore: firestore,
        uid: 'uid_teste',
      );

      final usuarioSnap = await firestore
          .collection('usuarios')
          .doc('uid_teste')
          .get();
      expect(usuarioSnap.data()?['depositosMarcados'], 5);
      expect(usuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
    },
  );

  test(
    'mescla backup do usuario sem reduzir contador direto atual',
    () {
      final resultado = mesclarDadosUsuarioBackupParaRestore(
        dadosBackup: {
          'nome': 'Perfil 1',
          'depositosMarcados': 14,
          'depositosMarcadosFonte': 'contador_direto',
          'nivelMedalha': 1,
        },
        dadosAtuais: {
          'depositosMarcados': 18,
          'depositosMarcadosFonte': 'contador_direto',
          'nivelMedalha': 2,
        },
      );

      expect(resultado['depositosMarcados'], 18);
      expect(resultado['depositosMarcadosFonte'], 'contador_direto');
      expect(resultado['nivelMedalha'], 1);
    },
  );

  testWidgets(
    'salva backup do perfil teste anonimo com o contador atual',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        kAnonDeviceSessionIdKey: 'sessao_teste',
        kPerfilTesteAtivoKey: true,
      });

      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'anon_uid', isAnonymous: true),
      );

      await firestore.collection('usuarios').doc('anon_uid').set({
        'nome': 'Perfil 1',
        'email': 'perfil1@teste.local',
        'depositosMarcados': 18,
        'depositosMarcadosFonte': 'contador_direto',
        'nivelMedalha': 1,
      });

      await firestore
          .collection('usuarios')
          .doc('anon_uid')
          .collection('desafios')
          .doc('desafio_local_1')
          .set({
        'nome': 'Desafio Local',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 4,
        'isPadrao': false,
        'createdAt': Timestamp.now(),
      });

      await sincronizarBackupPerfilTesteAnonimo(
        auth: auth,
        firestore: firestore,
      );

      final backupUsuarioSnap = await firestore
          .collection('anon_device_sessions')
          .doc('sessao_teste')
          .collection('payload')
          .doc('usuario')
          .get();

      expect(backupUsuarioSnap.exists, isTrue);
      expect(backupUsuarioSnap.data()?['depositosMarcados'], 18);
      expect(backupUsuarioSnap.data()?['depositosMarcadosFonte'], 'contador_direto');
    },
  );

  testWidgets(
    'mantém acesso aceito mesmo com pedido mais recente nas notificações',
    (WidgetTester tester) async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'uid_participante',
          email: 'participante@exemplo.com',
        ),
      );

      await firestore
          .collection('usuarios')
          .doc('uid_participante')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .set({
            'nome': 'Desafio Compartilhado',
            'quantidadeDepositos': 20,
            'listaDepositos': List.generate(20, (_) => false),
            'total': 0,
            'isPadrao': false,
            'desafioCompartilhado': true,
            'codigoCompartilhado': 'ABC123',
            'desafioOrigemId': 'desafio_origem',
            'desafioOrigemUid': 'uid_criador',
            'ownerUid': 'uid_criador',
            'statusParticipante': 'pending',
            'createdAt': Timestamp.now(),
          });

      await firestore.collection('desafios_compartilhados').doc('ABC123').set({
        'ownerUid': 'uid_criador',
        'desafioOrigemUid': 'uid_criador',
        'desafioOrigemId': 'desafio_origem',
        'nome': 'Desafio Compartilhado',
        'quantidadeDepositos': 20,
        'listaDepositos': List.generate(20, (_) => false),
        'total': 0,
        'senhaSaque': '',
      });

      await firestore
          .collection('usuarios')
          .doc('uid_participante')
          .collection('notificacoes')
          .add({
            'tipo': 'solicitacao_aprovada',
            'codigoCompartilhado': 'ABC123',
            'createdAt': Timestamp.fromDate(DateTime(2026, 4, 1, 12, 0)),
          });

      await firestore
          .collection('usuarios')
          .doc('uid_participante')
          .collection('notificacoes')
          .add({
            'tipo': 'solicitacao_enviada',
            'codigoCompartilhado': 'ABC123',
            'createdAt': Timestamp.fromDate(DateTime(2026, 4, 1, 12, 5)),
          });

      await tester.pumpWidget(
        MaterialApp(
          home: ChallengePage(
            desafioId: 'desafio_compartilhado_1',
            nomeInicial: 'Desafio Compartilhado',
            quantidadeDepositosInicial: 20,
            auth: auth,
            firestore: firestore,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));

      final desafioDoc = await firestore
          .collection('usuarios')
          .doc('uid_participante')
          .collection('desafios')
          .doc('desafio_compartilhado_1')
          .get();

      expect(desafioDoc.data()?['statusParticipante'], 'accepted');
      expect(
        find.text(
          'Sua solicitação ainda está aguardando aprovação do criador.',
        ),
        findsNothing,
      );
    },
  );
}
