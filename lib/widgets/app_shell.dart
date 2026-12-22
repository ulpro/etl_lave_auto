import 'package:flutter/material.dart';
import '../routes.dart';
import '../services/api_client.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';

enum NavSection {
  dashboard,
  missions,
  marketplace,
  planning,
  finances,
  notifications,
  profile,
}

/// Bouton retour uniforme qui revient à l'écran précédent ou vers une route
/// de repli si la pile de navigation est vide.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.fallbackRoute = AppRoutes.dashboard,
  });

  final String fallbackRoute;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Retour',
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, fallbackRoute);
        }
      },
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceCard,
        side: const BorderSide(color: AppColors.outlineSubtle),
      ),
      icon: const Icon(
        Icons.arrow_back_rounded,
        color: AppColors.primaryNavy,
      ),
    );
  }
}

/// Responsive application shell:
/// - Desktop (>= 1024px): persistent left sidebar in primaryNavy
/// - Mobile / Tablet (< 1024px): optional bottom navigation bar
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.activeSection,
    required this.child,
    this.showBottomNav = true,
    this.bottomFooter,
  });

  final NavSection activeSection;
  final Widget child;
  final bool showBottomNav;
  final Widget? bottomFooter;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.surfaceBg,
        body: Row(
          children: [
            _DesktopSidebar(activeSection: activeSection),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: child),
                  if (bottomFooter != null) bottomFooter!,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: SafeArea(
        bottom: !showBottomNav && bottomFooter == null,
        child: Column(
          children: [
            Expanded(child: child),
            if (bottomFooter != null) bottomFooter!,
          ],
        ),
      ),
      bottomNavigationBar:
          showBottomNav ? _MobileBottomNav(activeSection: activeSection) : null,
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({required this.activeSection});

  final NavSection activeSection;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      color: AppColors.primaryNavy,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.dashboard),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryNavy,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: const Icon(
                    Icons.directions_car_rounded,
                    color: AppColors.aquaAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ELT LAVE-AUTO',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      'Technicien',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.aquaAccent,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _SidebarItem(
            icon: Icons.home_rounded,
            label: 'Accueil',
            selected: activeSection == NavSection.dashboard,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.dashboard),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.assignment_rounded,
            label: 'Mes missions',
            selected: activeSection == NavSection.missions,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.missions),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.explore_rounded,
            label: 'Bourse aux missions',
            selected: activeSection == NavSection.marketplace,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.marketplace),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.calendar_month_rounded,
            label: 'Mon planning',
            selected: activeSection == NavSection.planning,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.planning),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Mes finances',
            selected: activeSection == NavSection.finances,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.finances),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.notifications_rounded,
            label: 'Notifications',
            selected: activeSection == NavSection.notifications,
            onTap: () => Navigator.pushReplacementNamed(
                context, AppRoutes.notifications),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.person_outline_rounded,
            label: 'Mon profil',
            selected: activeSection == NavSection.profile,
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.profile),
          ),
          const Spacer(),
          const Divider(color: Colors.white12, height: 24),
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.secondaryNavy,
                child: Text(
                  'J',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jean',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Montréal, QC',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white60,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Déconnexion',
                onPressed: () => _signOut(context),
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.white70, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await RealtimeService.instance.disconnect();
      await ApiClient.instance.signOut();
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Déconnexion du serveur impossible : $error')),
        );
      }
    }
    if (context.mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.aquaAccent : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        hoverColor: selected ? null : AppColors.secondaryNavy,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? AppColors.onAquaAccent
                    : Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected
                            ? AppColors.onAquaAccent
                            : Colors.white.withValues(alpha: 0.85),
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileBottomNav extends StatelessWidget {
  const _MobileBottomNav({required this.activeSection});

  final NavSection activeSection;

  @override
  Widget build(BuildContext context) {
    final centerSelected = activeSection == NavSection.missions ||
        activeSection == NavSection.marketplace;
    final items = [
      (
        NavSection.dashboard,
        Icons.home_outlined,
        'Accueil',
        AppRoutes.dashboard
      ),
      (
        NavSection.finances,
        Icons.show_chart_rounded,
        'Revenus',
        AppRoutes.finances
      ),
      (
        NavSection.planning,
        Icons.calendar_month_outlined,
        'Planning',
        AppRoutes.planning
      ),
      (
        NavSection.profile,
        Icons.person_outline_rounded,
        'Profil',
        AppRoutes.profile
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        border: const Border(top: BorderSide(color: AppColors.outlineSubtle)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Stack(
            children: [
              Row(
                children: [
                  for (final item in items.take(2))
                    Expanded(
                      child: _MobileNavItem(
                        icon: item.$2,
                        label: item.$3,
                        selected: activeSection == item.$1,
                        onTap: () => Navigator.pushNamedAndRemoveUntil(
                          context,
                          item.$4,
                          (route) => false,
                        ),
                      ),
                    ),
                  const Expanded(child: SizedBox()),
                  for (final item in items.skip(2))
                    Expanded(
                      child: _MobileNavItem(
                        icon: item.$2,
                        label: item.$3,
                        selected: activeSection == item.$1,
                        onTap: () => Navigator.pushNamedAndRemoveUntil(
                          context,
                          item.$4,
                          (route) => false,
                        ),
                      ),
                    ),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Tooltip(
                    message: 'Mes missions',
                    child: Material(
                      color: AppColors.primaryNavy,
                      shape: const CircleBorder(),
                      elevation: centerSelected ? 8 : 5,
                      shadowColor:
                          AppColors.primaryNavy.withValues(alpha: 0.28),
                      child: InkWell(
                        onTap: () => Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.missions,
                          (route) => false,
                        ),
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Center(
                            child: CustomPaint(
                              size: const Size(25, 25),
                              painter: _SteeringWheelPainter(
                                color: centerSelected
                                    ? AppColors.aquaAccent
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.aquaInk : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(icon, size: 21, color: color),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontSize: 10,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SteeringWheelPainter extends CustomPainter {
  const _SteeringWheelPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.42;
    canvas.drawCircle(center, radius, stroke);
    canvas.drawCircle(center, radius * 0.2, stroke);
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.8),
      Offset(center.dx, center.dy - radius * 0.18),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx - radius * 0.75, center.dy + radius * 0.35),
      Offset(center.dx - radius * 0.16, center.dy + radius * 0.05),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx + radius * 0.75, center.dy + radius * 0.35),
      Offset(center.dx + radius * 0.16, center.dy + radius * 0.05),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SteeringWheelPainter oldDelegate) =>
      color != oldDelegate.color;
}
