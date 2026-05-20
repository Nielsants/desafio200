import 'package:firebase_auth/firebase_auth.dart';

Future<void> signInWithApple({
  required void Function(User) onSuccess,
  required void Function(String) onError,
}) async {
  onError('Login com Apple não suportado nesta plataforma.');
}