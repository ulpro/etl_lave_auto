import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/assets.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';

part 'models/intro_slide_data.dart';
part 'widgets/intro_slide.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pageController = PageController();
  final _currentPage = ValueNotifier<int>(0);
  bool _isAnimating = false;

  static const _slides = <_IntroSlideData>[
    _IntroSlideData(
      badge: 'Espace Technicien',
      badgeIcon: Icons.verified_outlined,
      badgeBg: AppColors.aquaLight,
      badgeFg: AppColors.onAquaLight,
      title: 'Bienvenue chez ELT LAVE-AUTO',
      description:
          'Recevez vos propositions de missions en temps réel et gérez toute votre journée depuis votre mobile.',
      showLogo: true,
      icon: Icons.bolt_rounded,
    ),
    _IntroSlideData(
      badge: 'Suivi terrain',
      badgeIcon: Icons.fact_check_outlined,
      badgeBg: AppColors.surfaceBg,
      badgeFg: AppColors.primaryNavy,
      title: 'Interventions guidées étape par étape',
      description:
          'Confirmez votre arrivée, prenez vos photos avant/après et validez le contrôle qualité en quelques secondes.',
      showLogo: false,
      icon: Icons.photo_camera_outlined,
    ),
    _IntroSlideData(
      badge: 'Revenus & documents',
      badgeIcon: Icons.trending_up_rounded,
      badgeBg: AppColors.successLight,
      badgeFg: AppColors.onSuccess,
      title: 'Suivez vos gains en toute transparence',
      description:
          'Consultez vos revenus, vos pourboires en CAD et déposez vos documents officiels directement dans l’application.',
      showLogo: false,
      icon: Icons.account_balance_wallet_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _currentPage.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  Future<void> _handleNext() async {
    if (_isAnimating) return;
    if (_currentPage.value < _slides.length - 1) {
      if (!_pageController.hasClients) return;
      _isAnimating = true;
      try {
        await _pageController.nextPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      } finally {
        _isAnimating = false;
      }
    } else {
      _goToLogin();
    }
  }

  Future<void> _handlePrevious() async {
    if (_isAnimating || _currentPage.value == 0 || !_pageController.hasClients) {
      return;
    }
    _isAnimating = true;
    try {
      await _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isAnimating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.surfaceCard,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Halos radiaux avec parallaxe douce liée au défilement
            AnimatedBuilder(
              animation: _pageController,
              builder: (context, _) {
                final page = _pageController.hasClients
                    ? (_pageController.page ?? _currentPage.value.toDouble())
                    : _currentPage.value.toDouble();
                final shift = page * 28.0;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: -120,
                      right: -100 + shift * 0.35,
                      child: IgnorePointer(
                        child: Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.aquaAccent.withValues(alpha: 0.16),
                                AppColors.aquaAccent.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -140,
                      left: -120 - shift * 0.4,
                      child: IgnorePointer(
                        child: Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.primaryNavy.withValues(alpha: 0.06),
                                AppColors.primaryNavy.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      // En-tête : compteur réactif + bouton Passer accessible
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ValueListenableBuilder<int>(
                              valueListenable: _currentPage,
                              builder: (context, pageIndex, _) => Text(
                                '${pageIndex + 1} / ${_slides.length}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Passer l’introduction',
                              child: TextButton(
                                onPressed: _goToLogin,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                                child: Text(
                                  'Passer',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.aquaInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // PageView isolé (ne se reconstruit pas sur onPageChanged)
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _slides.length,
                          onPageChanged: (index) => _currentPage.value = index,
                          itemBuilder: (context, index) =>
                              _IntroSlide(data: _slides[index]),
                        ),
                      ),

                      // Barre inférieure réactive : indicateurs + Précédent / Suivant
                      ValueListenableBuilder<int>(
                        valueListenable: _currentPage,
                        builder: (context, pageIndex, _) {
                          final isLast = pageIndex == _slides.length - 1;
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (var i = 0; i < _slides.length; i++)
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        height: 8,
                                        width: i == pageIndex ? 26 : 8,
                                        decoration: BoxDecoration(
                                          color: i == pageIndex
                                              ? AppColors.primaryNavy
                                              : AppColors.outline,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.full,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    if (pageIndex > 0) ...[
                                      Tooltip(
                                        message: 'Étape précédente',
                                        child: SizedBox(
                                          height: 54,
                                          width: 54,
                                          child: OutlinedButton(
                                            onPressed: _handlePrevious,
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(54, 54),
                                              padding: EdgeInsets.zero,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  AppRadius.md,
                                                ),
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.arrow_back_rounded,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: SizedBox(
                                        height: 54,
                                        child: ElevatedButton(
                                          onPressed: _handleNext,
                                          style: ElevatedButton.styleFrom(
                                            minimumSize:
                                                const Size(double.infinity, 54),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppRadius.md,
                                              ),
                                            ),
                                          ),
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            child: Row(
                                              key: ValueKey<bool>(isLast),
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    isLast
                                                        ? 'Commencer'
                                                        : 'Suivant',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 20,
                                                  color: AppColors.aquaAccent,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
