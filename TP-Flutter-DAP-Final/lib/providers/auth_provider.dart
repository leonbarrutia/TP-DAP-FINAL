import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../entities/user.dart';

class AuthState {
  final User? currentUser;
  final String? errorMessage;
  final bool isLoading;

  AuthState({
    this.currentUser,
    this.errorMessage,
    this.isLoading = false,
  });

  bool get isAuthenticated => currentUser != null;

  AuthState copyWith({
    User? currentUser,
    bool clearCurrentUser = false,
    String? errorMessage,
    bool clearError = false,
    bool? isLoading,
  }) {
    return AuthState(
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  final _auth = fb_auth.FirebaseAuth.instance;

  @override
  AuthState build() {
    final subscription = _auth.authStateChanges().listen((fbUser) {
      if (fbUser != null) {
        state = state.copyWith(
          currentUser: _mapFirebaseUser(fbUser),
          clearError: true,
        );
      } else {
        state = state.copyWith(
          clearCurrentUser: true,
        );
      }
    });

    ref.onDispose(subscription.cancel);

    final initialUser = _auth.currentUser;
    return AuthState(
      currentUser: initialUser != null ? _mapFirebaseUser(initialUser) : null,
    );
  }

  User _mapFirebaseUser(fb_auth.User fbUser) {
    return User(
      id: fbUser.uid,
      name: (fbUser.displayName != null && fbUser.displayName!.isNotEmpty)
          ? fbUser.displayName!
          : (fbUser.email?.split('@').first ?? 'Usuario'),
      email: fbUser.email ?? '',
      password: '',
      profilePictureUrl: fbUser.photoURL,
    );
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (credential.user != null) {
        state = state.copyWith(
          currentUser: _mapFirebaseUser(credential.user!),
          isLoading: false,
          clearError: true,
        );
        return true;
      }
      state = state.copyWith(isLoading: false);
      return false;
    } on fb_auth.FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _translateAuthError(e.code),
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error inesperado al iniciar sesión',
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final fbUser = credential.user;
      if (fbUser != null) {
        await fbUser.updateDisplayName(name.trim());
        await fbUser.reload();
        final refreshedUser = _auth.currentUser ?? fbUser;

        state = state.copyWith(
          currentUser: _mapFirebaseUser(refreshedUser),
          isLoading: false,
          clearError: true,
        );
        return true;
      }
      state = state.copyWith(isLoading: false);
      return false;
    } on fb_auth.FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _translateAuthError(e.code),
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error inesperado al registrar el usuario',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    state = state.copyWith(
      clearCurrentUser: true,
      clearError: true,
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> updateProfile({String? name, String? profilePictureUrl}) async {
    final fbUser = _auth.currentUser;
    if (fbUser != null) {
      if (name != null && name.trim().isNotEmpty) {
        await fbUser.updateDisplayName(name.trim());
      }
      if (profilePictureUrl != null) {
        await fbUser.updatePhotoURL(profilePictureUrl);
      }
      await fbUser.reload();
      final updated = _auth.currentUser;
      if (updated != null) {
        state = state.copyWith(currentUser: _mapFirebaseUser(updated));
      }
    }
  }

  Future<void> updatePassword(String newPassword) async {
    final fbUser = _auth.currentUser;
    if (fbUser != null) {
      await fbUser.updatePassword(newPassword);
    }
  }

  String _translateAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'El formato del correo electrónico no es válido';
      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos';
      case 'email-already-in-use':
        return 'El correo electrónico ya se encuentra registrado';
      case 'weak-password':
        return 'La contraseña es muy débil (debe tener al menos 6 caracteres)';
      case 'too-many-requests':
        return 'Demasiados intentos fallidos. Intentá más tarde';
      default:
        return 'Error de autenticación ($code)';
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});