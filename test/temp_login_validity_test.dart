import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:desafio200/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('isTempLoginValid', () {
    test('retorna false quando a leitura do servidor e negada', () async {
      final expiresAt = DateTime.now()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch;

      SharedPreferences.setMockInitialValues({kTempLoginExpiresAt: expiresAt});

      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'anon_uid', isAnonymous: true),
      );

      final firestore = FakeFirebaseFirestore();

      final result = await isTempLoginValid(
        auth: auth,
        firestore: firestore,
        loadSessionDocument: (_, _) async {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          );
        },
      );

      expect(result, isFalse);
    });

    test('retorna true quando a sessao anonima continua valida', () async {
      final expiresAt = DateTime.now().add(const Duration(hours: 1));

      SharedPreferences.setMockInitialValues({
        kTempLoginExpiresAt: expiresAt.millisecondsSinceEpoch,
      });

      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'anon_uid', isAnonymous: true),
      );

      final firestore = FakeFirebaseFirestore();
      await firestore.collection('temp_login_sessions').doc('anon_uid').set({
        'expiresAt': Timestamp.fromDate(expiresAt),
      });

      final result = await isTempLoginValid(
        auth: auth,
        firestore: firestore,
        loadSessionDocument: (firestoreInstance, uid) {
          return firestoreInstance
              .collection('temp_login_sessions')
              .doc(uid)
              .get();
        },
      );

      expect(result, isTrue);
    });
  });
}
