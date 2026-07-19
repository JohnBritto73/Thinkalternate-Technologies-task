import 'package:flutter_riverpod/flutter_riverpod.dart';

class UserProfile {
  final String username;
  final String email;

  UserProfile({required this.username, required this.email});
}

class AuthNotifier extends StateNotifier<UserProfile?> {
  AuthNotifier() : super(null);

  void login(String username, String email) {
    state = UserProfile(
      username: username.isEmpty ? 'Guest Member' : username,
      email: email.isEmpty ? 'guest@notesapp.io' : email,
    );
  }

  void logout() {
    state = null;
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, UserProfile?>((ref) {
  return AuthNotifier();
});
