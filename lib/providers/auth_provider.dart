import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../api/authentification.dart';
import '../routes/app_routes.dart';
import '../utils/utils.dart';

class AuthProvider extends GetxController {
  AuthProvider({AuthenticationApi? api})
      : _api = api ?? const AuthenticationApi();

  final AuthenticationApi _api;
  final username = TextEditingController();
  final password = TextEditingController();
  final isLoading = false.obs;
  final usernameHasFocus = false.obs;
  final passwordHasFocus = false.obs;
  final hidePassword = true.obs;

  Future<void> login() async {
    final login = username.text.trim();
    if (login.isEmpty) {
      _showWarning('Saisissez votre username ou votre email.');
      return;
    }
    if (password.text.length < 6) {
      _showWarning('Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }

    isLoading.value = true;
    try {
      final user = await _api.login(username: login, password: password.text);
      Get.offAllNamed(AppRoutes.dashboardFor(user));
    } on AuthenticationException catch (error) {
      Utils.showErrorSnackBar('Connexion impossible', error.message);
    } catch (_) {
      Utils.showErrorSnackBar(
        'Connexion impossible',
        'Vérifiez votre connexion Internet et l’adresse de l’API.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _showWarning(String message) {
    Utils.showSnackBar(
      'Attention',
      message,
      const FaIcon(
        FontAwesomeIcons.triangleExclamation,
        color: Colors.pink,
      ),
    );
  }

  @override
  void onClose() {
    username.dispose();
    password.dispose();
    super.onClose();
  }
}
