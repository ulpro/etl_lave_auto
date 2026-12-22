import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes.dart';
import '../services/api_client.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (_formKey.currentState?.validate() != true) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ApiClient.instance.signIn(email: email, password: password);
      await RealtimeService.instance.connect();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Impossible de protéger la session sur cet appareil : ${error.message ?? error.code}';
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _requestPasswordReset() async {
    final controller =
        TextEditingController(text: _emailController.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mot de passe oublié ?'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Adresse courriel'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Envoyer le lien'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty || !mounted) return;

    try {
      await ApiClient.instance.requestPasswordReset(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Si cette adresse est associée à un compte, un lien de réinitialisation sera envoyé.',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Impossible de demander la réinitialisation : $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 1024;
          return Row(
            children: [
              if (isDesktop) const Expanded(child: _BrandPanel()),
              Expanded(
                child: _LoginColumn(
                  isDesktop: isDesktop,
                  footer: _buildFooter(context),
                  child: _buildLoginContent(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoginContent(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          children: [
            const _LoginBrand(),
            const SizedBox(height: 16),
            Column(
              children: [
                Text(
                  'Bon retour',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Connectez-vous pour retrouver vos missions.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.outlineSubtle),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryNavy.withValues(alpha: 0.08),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel('Courriel'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) return 'Courriel requis.';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Saisis une adresse courriel valide.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        hintText: 'technicien@rlauto.ca',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Mot de passe'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      validator: (value) =>
                          (value ?? '').isEmpty ? 'Mot de passe requis.' : null,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Votre mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Afficher le mot de passe'
                              : 'Masquer le mot de passe',
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _requestPasswordReset,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Mot de passe oublié ?',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: AppColors.aquaInk),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.aquaAccent,
                              ),
                            )
                          : const Text('Se connecter'),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.error, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppColors.aquaInk,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Connexion sécurisée à votre espace professionnel',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.aquaAccent.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Votre espace professionnel ELT LAVE-AUTO',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _LoginColumn extends StatelessWidget {
  const _LoginColumn({
    required this.isDesktop,
    required this.child,
    required this.footer,
  });

  final bool isDesktop;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!isDesktop)
          Positioned(
            top: -96,
            right: -96,
            child: IgnorePointer(
              child: Container(
                width: 256,
                height: 256,
                decoration: BoxDecoration(
                  color: AppColors.aquaLight.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, safeConstraints) {
              final minHeight = safeConstraints.maxHeight.isFinite
                  ? (safeConstraints.maxHeight - 72)
                      .clamp(0.0, double.infinity)
                      .toDouble()
                  : 0.0;
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 440,
                      minHeight: minHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        child,
                        const SizedBox(height: 24),
                        footer,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.primaryNavy,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryNavy.withValues(alpha: 0.32),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Center(
            child: CustomPaint(
              size: Size(36, 36),
              painter: _RlAutoLogoPainter(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            Text(
              'ELT LAVE-AUTO',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.aquaLight,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                'Technicien',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.onAquaLight,
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          Container(color: AppColors.primaryNavy),
          Positioned(
            top: -96,
            right: -96,
            child: _AmbientCircle(
              size: 320,
              color: AppColors.aquaAccent.withValues(alpha: 0.15),
            ),
          ),
          Positioned(
            bottom: -112,
            left: -80,
            child: _AmbientCircle(
              size: 288,
              color: AppColors.aquaAccent.withValues(alpha: 0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryNavy,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: const Center(
                        child: CustomPaint(
                          size: Size(28, 28),
                          painter: _RlAutoLogoPainter(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'ELT LAVE-AUTO',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.aquaAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        'Technicien',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.aquaAccent,
                            ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Gérez vos interventions d'esthétique automobile en toute simplicité.",
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  color: Colors.white,
                                  fontSize: 34,
                                  height: 42 / 34,
                                ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Accédez à vos missions du jour, effectuez vos inspections terrain et suivez vos revenus en temps réel depuis votre poste ou votre mobile.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                      ),
                      const SizedBox(height: 24),
                      const _BrandBullet(
                        text: 'Bourse aux missions et planning synchronisé',
                      ),
                      const SizedBox(height: 8),
                      const _BrandBullet(
                        text:
                            'Inspection véhicule, photos terrain et contrôle qualité',
                      ),
                      const SizedBox(height: 8),
                      const _BrandBullet(
                        text:
                            'Suivi des gains, pourboires et demandes de retrait',
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '© 2026 ELT LAVE-AUTO — Espace Technicien',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientCircle extends StatelessWidget {
  const _AmbientCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Text(label, style: Theme.of(context).textTheme.labelMedium);
}

class _BrandBullet extends StatelessWidget {
  const _BrandBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.aquaAccent,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
          ),
        ),
      ],
    );
  }
}

class _RlAutoLogoPainter extends CustomPainter {
  const _RlAutoLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 36;
    canvas.save();
    canvas.scale(scale);

    final whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final aquaStroke = Paint()
      ..color = AppColors.aquaAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final wheelPaint = Paint()
      ..color = AppColors.aquaAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final body = Path()
      ..moveTo(6, 20.5)
      ..cubicTo(6, 16.5, 9.5, 12, 18, 12)
      ..cubicTo(26.5, 12, 30, 16.5, 30, 20.5)
      ..cubicTo(30, 21.6, 29.2, 22.5, 28, 22.5)
      ..lineTo(8, 22.5)
      ..cubicTo(6.8, 22.5, 6, 21.6, 6, 20.5)
      ..close();
    canvas.drawPath(body, whiteStroke);

    final roof = Path()
      ..moveTo(10.5, 16.5)
      ..lineTo(13.2, 10.5)
      ..cubicTo(13.7, 9.4, 14.8, 8.75, 16, 8.75)
      ..lineTo(20, 8.75)
      ..cubicTo(21.2, 8.75, 22.3, 9.4, 22.8, 10.5)
      ..lineTo(25.5, 16.5);
    canvas.drawPath(roof, aquaStroke);
    canvas.drawCircle(const Offset(11.5, 22.5), 2.25, wheelPaint);
    canvas.drawCircle(const Offset(24.5, 22.5), 2.25, wheelPaint);
    canvas.drawLine(const Offset(14, 27.5), const Offset(22, 27.5), aquaStroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RlAutoLogoPainter oldDelegate) => false;
}
