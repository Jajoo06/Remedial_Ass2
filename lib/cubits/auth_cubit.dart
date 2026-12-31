import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import 'auth_state.dart';


class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  AuthCubit(this.api) : super(const AuthState(isChecking: true));

  Future<void> checkLogin() async {
    final token = await api.getToken();
    if (token == null) {
      emit(const AuthState());
      return;
    }

    final savedUser = await api.db.getSessionUser();
    if (savedUser != null) {
      emit(AuthState(user: savedUser));
    }

    try {
      final user = await api.me();
      await api.db.updateSessionUser(user);
      emit(AuthState(user: user));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await api.removeToken();
        emit(AuthState(message: e.message, isError: true));
      } else if (savedUser == null) {
        emit(AuthState(message: e.message, isError: true));
      }
    }
  }

  Future<bool> login(String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      final res = await api.login(email: email, password: password);
      final user = res['user'] as User;
      emit(AuthState(user: user, message: 'Login berhasil. Halo, ${user.name}!'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> register(
    String name,
    String email,
    String password,
    String passwordConfirmation,
  ) async {
    emit(const AuthState(isLoading: true));
    try {
      await api.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      emit(const AuthState(message: 'Registrasi berhasil, silakan login'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<void> logout() async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      await api.logout();
    } on ApiException {
    }
    emit(const AuthState(message: 'Logout berhasil. Sampai jumpa'));
  }
}
