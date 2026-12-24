import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../app_shell.dart';

class MissionScreenHeading extends StatelessWidget {
  const MissionScreenHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.fallbackRoute = AppRoutes.missions,
  });

  final String title;
  final String subtitle;
  final String fallbackRoute;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppBackButton(fallbackRoute: fallbackRoute),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pied de page d'action : pleine largeur sur mobile (< 600 px),
/// aligné à droite (max 320 px) sur tablette et bureau.
class MissionActionFooter extends StatelessWidget {
  const MissionActionFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.helperText,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 600;
    final button = SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        child: Text(label, textAlign: TextAlign.center),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outlineSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              isDesktop ? CrossAxisAlignment.end : CrossAxisAlignment.stretch,
          children: [
            if (helperText != null) ...[
              Text(
                helperText!,
                textAlign: isDesktop ? TextAlign.right : TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
            ],
            if (isDesktop)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: button,
              )
            else
              button,
          ],
        ),
      ),
    );
  }
}

class MissionInfoLine extends StatelessWidget {
  const MissionInfoLine(
    this.icon,
    this.text, {
    super.key,
    this.light = false,
  });

  final IconData icon;
  final String text;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: light ? AppColors.aquaAccent : AppColors.aquaInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: light
                    ? AppColors.onPrimaryNavy.withValues(alpha: 0.78)
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
