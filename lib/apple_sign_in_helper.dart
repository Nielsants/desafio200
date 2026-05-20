import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

String _generateNonce([int length = 32]) {
  const charset =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
  final random = Random.secure();
  return List.generate(
    length,
    (_) => charset[random.nextInt(charset.length)],
  ).join();
}

String _sha256OfString(String input) {
  final bytes = utf8.encode(input);
  return sha256.convert(bytes).toString();
}

Future<void> signInWithApple({
  required FutureOr<void> Function(User) onSuccess,
  required void Function(String) onError,
}) async {
  if (!(defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS)) {
    onError('Login com Apple disponível apenas em dispositivos Apple.');
    return;
  }

  try {
    final rawNonce = _generateNonce();
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: _sha256OfString(rawNonce),
    );

    final idToken = appleCredential.identityToken;
    if (idToken == null) {
      onError('Não foi possível obter o token da Apple.');
      return;
    }

    final oauthCredential = OAuthProvider(
      'apple.com',
    ).credential(idToken: idToken, rawNonce: rawNonce);

    final userCredential = await FirebaseAuth.instance.signInWithCredential(
      oauthCredential,
    );
    final user = userCredential.user;
    if (user == null) {
      onError('O login com Apple não retornou um usuário válido.');
      return;
    }

    await onSuccess(user);
  } catch (e) {
    onError(e.toString());
  }
}
