part of '../intro_screen.dart';

class _IntroSlideData {
  const _IntroSlideData({
    required this.badge,
    required this.badgeIcon,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.description,
    required this.showLogo,
    required this.icon,
  });

  final String badge;
  final IconData badgeIcon;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String description;
  final bool showLogo;
  final IconData icon;
}
