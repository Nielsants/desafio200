import 'package:firebase_auth/firebase_auth.dart';

// Stub para plataformas não suportadas (desktop)
class GoogleSignIn {
  Future<dynamic> signIn() async => null;
  Future<dynamic> get authentication async => null;
}

// Função stub para login Google multiplataforma
Future<void> signInWithGoogle({
  required void Function(User) onSuccess,
  required void Function(String) onError,
}) async {
  onError('Google Sign-In não suportado nesta plataforma.');
}
