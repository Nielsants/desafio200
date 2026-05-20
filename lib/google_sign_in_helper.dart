import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
bool _googleSignInInicializado = false;

Future<void> _garantirGoogleSignInInicializado() async {
  if (_googleSignInInicializado) return;
  await _googleSignIn.initialize();
  _googleSignInInicializado = true;
}

bool _supportsInteractiveGoogleSignIn() {
  return switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };
}

String _mensagemAmigavelErroGoogleSignIn(Object erro) {
  if (erro is GoogleSignInException) {
    final detalhes = '${erro.code} ${erro.description ?? ''}'.toLowerCase();

    if (erro.code == GoogleSignInExceptionCode.clientConfigurationError ||
        detalhes.contains('apiexception: 10')) {
      return 'Falha de configuração do Google Sign-In no Android. '
          'Verifique se o SHA-1 do debug/release foi cadastrado no Firebase, '
          'se o package name do app corresponde ao cadastro e se o dispositivo '
          'ou emulador tem Google Play Services.';
    }

    if (erro.code == GoogleSignInExceptionCode.canceled) {
      return '';
    }
  }

  if (erro is PlatformException) {
    final detalhes = '${erro.code} ${erro.message ?? ''} ${erro.details ?? ''}'
        .toLowerCase();

    if (erro.code == 'sign_in_failed' ||
        detalhes.contains('apiexception: 10')) {
      return 'Falha de configuração do Google Sign-In no Android. '
          'Verifique se o SHA-1 do debug/release foi cadastrado no Firebase, '
          'se o package name do app corresponde ao cadastro e se o dispositivo '
          'ou emulador tem Google Play Services.';
    }
  }

  return erro.toString();
}

Future<void> signInWithGoogle({
  required FutureOr<void> Function(User) onSuccess,
  required void Function(String) onError,
}) async {
  try {
    if (!_supportsInteractiveGoogleSignIn()) {
      onError(
        'Login com Google não disponível nesta plataforma. '
        'Use Android ou iOS; na web, o fluxo precisa usar o botão do SDK.',
      );
      return;
    }

    await _garantirGoogleSignInInicializado();
    if (!_googleSignIn.supportsAuthenticate()) {
      onError('Google Sign-In não disponível neste dispositivo/plataforma.');
      return;
    }

    final googleUser = await _googleSignIn.authenticate();
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      onError('Não foi possível obter o token de autenticação do Google.');
      return;
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await FirebaseAuth.instance.signInWithCredential(
      credential,
    );
    final user = userCredential.user;
    if (user == null) {
      onError('O login com Google não retornou um usuário válido.');
      return;
    }
    await onSuccess(user);
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return;
    }

    final mensagem = _mensagemAmigavelErroGoogleSignIn(e);
    if (mensagem.isNotEmpty) {
      onError(mensagem);
    }
  } catch (e) {
    final mensagem = _mensagemAmigavelErroGoogleSignIn(e);
    if (mensagem.isNotEmpty) {
      onError(mensagem);
    }
  }
}
