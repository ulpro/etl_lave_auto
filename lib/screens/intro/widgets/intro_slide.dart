part of '../intro_screen.dart';

class _IntroSlide extends StatelessWidget {
  const _IntroSlide({required this.data});

  static const double _verticalPadding = 16.0;
  final _IntroSlideData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = (constraints.maxHeight - _verticalPadding * 2)
            .clamp(0.0, double.infinity);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: _verticalPadding,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (data.showLogo)
                  Semantics(
                    label: 'Logo ELT LAVE-AUTO',
                    image: true,
                    child: SizedBox(
                      width: 240,
                      child: AspectRatio(
                        aspectRatio: 3 / 2,
                        child: Hero(
                          tag: kEltLogoHeroTag,
                          child: Image.asset(
                            kEltLogoAsset,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                              child: Text(
                                'ELT LAVE-AUTO',
                                style: textTheme.headlineMedium?.copyWith(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryNavy,
                          AppColors.secondaryNavy,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryNavy.withValues(alpha: 0.22),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Icon(
                      data.icon,
                      size: 52,
                      color: AppColors.aquaAccent,
                    ),
                  ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: data.badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: AppColors.outlineSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(data.badgeIcon, size: 14, color: data.badgeFg),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          data.badge,
                          style: textTheme.labelSmall?.copyWith(
                            color: data.badgeFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  data.description,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
