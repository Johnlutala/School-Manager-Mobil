import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui' as ui;

import '../api/authentification.dart';
import '../routes/app_routes.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authenticationApi = const AuthenticationApi();
  late final AnimationController _backgroundAnimation;
  bool _hidePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _backgroundAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _backgroundAnimation.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authenticationApi.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) Get.offAllNamed(AppRoutes.dashboardFor(user));
    } on AuthenticationException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Connexion impossible. Vérifiez votre connexion Internet.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          // PHOTO EN ARRIÈRE-PLAN
          Positioned.fill(
            child: Opacity(
              opacity: 0.8, // ← change cette valeur
              child: Image.asset(
                'assets/images/d4.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),

          // FOND ANIMÉ
          AnimatedBuilder(
            animation: _backgroundAnimation,
            builder: (context, child) => CustomPaint(
              painter: _EducationBackgroundPainter(
                _backgroundAnimation.value,
              ),
              child: child,
            ),
            child: const SizedBox.expand(),
          ),

          // FORMULAIRE
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 460,
                  ),
                  child: _LoginCard(
                    formKey: _formKey,
                    usernameController: _usernameController,
                    passwordController: _passwordController,
                    hidePassword: _hidePassword,
                    isLoading: _isLoading,
                    errorMessage: _errorMessage,
                    onTogglePassword: () => setState(
                      () => _hidePassword = !_hidePassword,
                    ),
                    onLogin: _login,
                    theme: theme,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
    required this.hidePassword,
    required this.isLoading,
    required this.errorMessage,
    required this.onTogglePassword,
    required this.onLogin,
    required this.theme,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool hidePassword;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22052E49),
            blurRadius: 36,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 30, 28, 26),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _BrandMark(),
              const SizedBox(height: 28),
              const _FieldLabel(label: "Nom d'utilisation"),
              const SizedBox(height: 8),
              TextFormField(
                controller: usernameController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  hint: 'Votre numéro matricule',
                  icon: Icons.badge_outlined,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Saisissez votre identifiant.'
                    : null,
              ),
              const SizedBox(height: 18),
              const _FieldLabel(label: 'Mot de passe'),
              const SizedBox(height: 8),
              TextFormField(
                controller: passwordController,
                obscureText: hidePassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => onLogin(),
                decoration: _inputDecoration(
                  hint: 'Votre mot de passe',
                  icon: Icons.lock_outline_rounded,
                  suffix: IconButton(
                    tooltip: hidePassword ? 'Afficher' : 'Masquer',
                    onPressed: onTogglePassword,
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.length < 6
                    ? 'Le mot de passe doit contenir au moins 6 caractères.'
                    : null,
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 16),
                _ErrorMessage(message: errorMessage!),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: isLoading ? null : onLogin,
                  icon: isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.arrow_forward_rounded),
                  label: Text(isLoading ? 'Connexion...' : 'Se Connecter'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 29, 41, 143),
                    disabledBackgroundColor: const Color(0xff8EB8BF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 16, color: Color(0xff0B7285)),
                  SizedBox(width: 7),
                  Text(
                    'Accès sécurisé par votre établissement',
                    style: TextStyle(color: Color(0xff637789), fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color: const Color(0xff6E8796),
      ),
      suffixIcon: suffix,

      filled: true,
      fillColor: const Color(0xffF2F7F8),

      hintStyle: const TextStyle(
        color: Color(0xff91A4AF),
        fontSize: 14,
      ),

      // Bordure normale
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),

      // Bordure quand le champ est sélectionné
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Color(0xff0B7285),
          width: 1.5,
        ),
      ),

      // 🔴 Bordure en cas d'erreur
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.5,
        ),
      ),

      // 🔴 Bordure en cas d'erreur + champ sélectionné
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 2,
        ),
      ),

      contentPadding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 16,
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(-30, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 2, 42, 129),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 13),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scool Manager',
                style: TextStyle(
                  color: Color.fromARGB(255, 212, 121, 36),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontSize: 15,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Portail académique',
                style: TextStyle(
                  color: Color(0xff0B7285),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xff12344D),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xfffff0f0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffffc5c5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xffC44536), size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xffA83228), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _EducationBackgroundPainter extends CustomPainter {
  const _EducationBackgroundPainter(
    this.progress, {
    this.backgroundImage,
  });

  final double progress;
  final ui.Image? backgroundImage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // =========================================================
    // 1. PHOTO EN ARRIÈRE-PLAN
    // =========================================================

    if (backgroundImage != null) {
      final imageSize = Size(
        backgroundImage!.width.toDouble(),
        backgroundImage!.height.toDouble(),
      );

      final scaleX = size.width / imageSize.width;
      final scaleY = size.height / imageSize.height;

      // Équivalent à BoxFit.cover
      final scale = scaleX > scaleY ? scaleX : scaleY;

      final width = imageSize.width * scale;
      final height = imageSize.height * scale;

      final left = (size.width - width) / 2;
      final top = (size.height - height) / 2;

      canvas.drawImageRect(
        backgroundImage!,
        Rect.fromLTWH(
          0,
          0,
          imageSize.width,
          imageSize.height,
        ),
        Rect.fromLTWH(
          left,
          top,
          width,
          height,
        ),
        Paint(),
      );
    }

    // =========================================================
    // 2. DÉGRADÉ PAR-DESSUS LA PHOTO
    // =========================================================

    final background = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color.fromARGB(204, 63, 129, 216),
          Color.fromARGB(132, 138, 107, 107),
          Color.fromARGB(167, 79, 46, 121),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(
        Offset.zero & size,
      );

    canvas.drawRect(
      Offset.zero & size,
      background,
    );

    // =========================================================
    // 3. VAGUE
    // =========================================================

    final wavePaint = Paint()..color = Colors.white.withValues(alpha: .06);

    final wave = Path()
      ..moveTo(
        0,
        size.height * .78,
      );

    for (var x = 0.0; x <= size.width; x += 16) {
      final y = size.height * .78 +
          22 * (x / size.width) * (1 - x / size.width) * (progress * 2 - 1);

      wave.lineTo(x, y);
    }

    wave
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wave,
      wavePaint,
    );

    // =========================================================
    // 4. PETITS POINTS
    // =========================================================

    final dots = Paint()..color = Colors.white.withValues(alpha: .16);

    for (var index = 0; index < 22; index++) {
      final x = (index * 83.0 + progress * 28) % (size.width + 50) - 25;

      final y = (index * 57.0) % (size.height * .72) + 24;

      canvas.drawCircle(
        Offset(x, y),
        index % 3 == 0 ? 2.5 : 1.3,
        dots,
      );
    }
  }

  @override
  bool shouldRepaint(
    _EducationBackgroundPainter oldDelegate,
  ) {
    return oldDelegate.progress != progress ||
        oldDelegate.backgroundImage != backgroundImage;
  }
}
