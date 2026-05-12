import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';

/// ============================================================================
/// AUTH SERVICE
/// ============================================================================
/// Gerencia autenticaçÀo de usuários com Firebase Auth

class AuthService {
  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Instncia do Firebase Auth
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ============================= ESTADO DO USUÁRIO =============================

  /// Stream do estado de autenticaçÀo
  /// Retorna User quando logado, null quando nÀo logado
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Usuário atual
  User? get currentUser => _auth.currentUser;

  /// Verifica se está logado
  bool get isLoggedIn => currentUser != null;

  /// ID do usuário atual
  String? get userId => currentUser?.uid;

  /// Email do usuário atual
  String? get userEmail => currentUser?.email;

  /// Nome de exibiçÀo do usuário
  String? get displayName => currentUser?.displayName;

  // ============================= REGISTRO =============================

  /// Registra novo usuário com email e senha
  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      // Validações
      if (!AppConstants.emailRegex.hasMatch(email)) {
        return AuthResult.error('Email inválido');
      }

      if (password.length < AppConstants.minPasswordLength) {
        return AuthResult.error(
          'Senha deve ter no mínimo ${AppConstants.minPasswordLength} caracteres',
        );
      }

      // Cria usuário
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Atualiza nome de exibiçÀo se fornecido
      if (displayName != null && displayName.isNotEmpty) {
        await credential.user?.updateDisplayName(displayName);
      }

      // Envia email de verificaçÀo
      await credential.user?.sendEmailVerification();

      // ignore: avoid_print
      print('✅ Usuário registrado: ${credential.user?.email}');
      
      return AuthResult.success(
        user: credential.user,
        message: 'Conta criada com sucesso! Verifique seu email.',
      );
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao registrar: ${e.code}');
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao registrar: $e');
      return AuthResult.error('Erro ao criar conta. Tente novamente.');
    }
  }

  // ============================= LOGIN =============================

  /// Login com email e senha
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      // Validações
      if (email.isEmpty || password.isEmpty) {
        return AuthResult.error('Preencha todos os campos');
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // ignore: avoid_print
      print('✅ Login realizado: ${credential.user?.email}');
      
      return AuthResult.success(
        user: credential.user,
        message: 'Login realizado com sucesso!',
      );
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao fazer login: ${e.code}');
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao fazer login: $e');
      return AuthResult.error('Erro ao fazer login. Tente novamente.');
    }
  }

  /// Login anônimo (opcional - para modo demo)
  Future<AuthResult> signInAnonymously() async {
    try {
      final credential = await _auth.signInAnonymously();

      // ignore: avoid_print
      print('✅ Login anônimo realizado');
      
      return AuthResult.success(
        user: credential.user,
        message: 'Acesso temporário concedido',
      );
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao fazer login anônimo: ${e.code}');
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao fazer login anônimo: $e');
      return AuthResult.error('Erro ao acessar. Tente novamente.');
    }
  }

  // ============================= LOGOUT =============================

  /// Faz logout do usuário
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      // ignore: avoid_print
      print('✅ Logout realizado');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao fazer logout: $e');
      rethrow;
    }
  }

  // ============================= RECUPERAÇÀO DE SENHA =============================

  /// Envia email para recuperaçÀo de senha
  Future<AuthResult> resetPassword({required String email}) async {
    try {
      if (!AppConstants.emailRegex.hasMatch(email)) {
        return AuthResult.error('Email inválido');
      }

      await _auth.sendPasswordResetEmail(email: email);

      // ignore: avoid_print
      print('✅ Email de recuperaçÀo enviado para: $email');
      
      return AuthResult.success(
        message: 'Email de recuperaçÀo enviado! Verifique sua caixa de entrada.',
      );
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao enviar email de recuperaçÀo: ${e.code}');
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao recuperar senha: $e');
      return AuthResult.error('Erro ao enviar email. Tente novamente.');
    }
  }

  // ============================= VERIFICAÇÀO DE EMAIL =============================

  /// Envia email de verificaçÀo
  Future<AuthResult> sendEmailVerification() async {
    try {
      final user = currentUser;
      
      if (user == null) {
        return AuthResult.error('Usuário nÀo está logado');
      }

      if (user.emailVerified) {
        return AuthResult.error('Email já está verificado');
      }

      await user.sendEmailVerification();

      // ignore: avoid_print
      print('✅ Email de verificaçÀo enviado');
      
      return AuthResult.success(
        message: 'Email de verificaçÀo enviado!',
      );
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao enviar email de verificaçÀo: ${e.code}');
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado: $e');
      return AuthResult.error('Erro ao enviar email. Tente novamente.');
    }
  }

  /// Recarrega informações do usuário (para verificar se email foi verificado)
  Future<void> reloadUser() async {
    try {
      await currentUser?.reload();
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao recarregar usuário: $e');
    }
  }

  /// Verifica se email está verificado
  bool get isEmailVerified => currentUser?.emailVerified ?? false;

  // ============================= ATUALIZAÇÀO DE PERFIL =============================

  /// Atualiza nome de exibiçÀo
  Future<AuthResult> updateDisplayName(String name) async {
    try {
      final user = currentUser;
      
      if (user == null) {
        return AuthResult.error('Usuário nÀo está logado');
      }

      await user.updateDisplayName(name);
      await user.reload();

      // ignore: avoid_print
      print('✅ Nome atualizado: $name');
      
      return AuthResult.success(message: 'Nome atualizado com sucesso!');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao atualizar nome: $e');
      return AuthResult.error('Erro ao atualizar nome. Tente novamente.');
    }
  }

  /// Atualiza senha
  Future<AuthResult> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = currentUser;
      
      if (user == null || user.email == null) {
        return AuthResult.error('Usuário nÀo está logado');
      }

      if (newPassword.length < AppConstants.minPasswordLength) {
        return AuthResult.error(
          'Senha deve ter no mínimo ${AppConstants.minPasswordLength} caracteres',
        );
      }

      // Reautentica usuário antes de alterar senha
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      // ignore: avoid_print
      print('✅ Senha atualizada');
      
      return AuthResult.success(message: 'Senha atualizada com sucesso!');
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao atualizar senha: ${e.code}');
      
      if (e.code == 'wrong-password') {
        return AuthResult.error('Senha atual incorreta');
      }
      
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao atualizar senha: $e');
      return AuthResult.error('Erro ao atualizar senha. Tente novamente.');
    }
  }

  // ============================= EXCLUSÀO DE CONTA =============================

  /// Deleta conta do usuário
  Future<AuthResult> deleteAccount({required String password}) async {
    try {
      final user = currentUser;
      
      if (user == null || user.email == null) {
        return AuthResult.error('Usuário nÀo está logado');
      }

      // Reautentica usuário antes de deletar
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );

      await user.reauthenticateWithCredential(credential);
      await user.delete();

      // ignore: avoid_print
      print('✅ Conta deletada');
      
      return AuthResult.success(message: 'Conta deletada com sucesso');
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao deletar conta: ${e.code}');
      
      if (e.code == 'wrong-password') {
        return AuthResult.error('Senha incorreta');
      }
      
      return AuthResult.error(_getErrorMessage(e.code));
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro inesperado ao deletar conta: $e');
      return AuthResult.error('Erro ao deletar conta. Tente novamente.');
    }
  }

  // ============================= MENSAGENS DE ERRO =============================

  /// Traduz códigos de erro do Firebase para mensagens amigáveis
  String _getErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Senha muito fraca. Use uma senha mais forte.';
      case 'email-already-in-use':
        return 'Este email já está em uso por outra conta.';
      case 'invalid-email':
        return 'Email inválido.';
      case 'user-not-found':
        return 'Usuário nÀo encontrado.';
      case 'wrong-password':
        return 'Senha incorreta.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'too-many-requests':
        return 'Muitas tentativas. Tente novamente mais tarde.';
      case 'operation-not-allowed':
        return 'OperaçÀo nÀo permitida.';
      case 'network-request-failed':
        return 'Erro de conexÀo. Verifique sua internet.';
      case 'invalid-credential':
        return 'Credenciais inválidas.';
      case 'requires-recent-login':
        return 'Por segurança, faça login novamente.';
      default:
        return 'Erro: $code';
    }
  }
}

/// ============================================================================
/// AUTH RESULT
/// ============================================================================
/// Classe para padronizar retorno das operações de autenticaçÀo

class AuthResult {
  final bool success;
  final String message;
  final User? user;

  AuthResult({
    required this.success,
    required this.message,
    this.user,
  });

  factory AuthResult.success({User? user, String? message}) {
    return AuthResult(
      success: true,
      message: message ?? 'OperaçÀo realizada com sucesso',
      user: user,
    );
  }

  factory AuthResult.error(String message) {
    return AuthResult(
      success: false,
      message: message,
      user: null,
    );
  }
}


