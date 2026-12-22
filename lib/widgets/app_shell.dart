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
    final items = [
      (
        NavSection.dashboard,
        Icons.home_rounded,
        'Accueil',
        AppRoutes.dashboard
      ),
      (
        NavSection.missions,
        Icons.assignment_rounded,
        'Missions',
        AppRoutes.missions
      ),
      (
        NavSection.planning,
        Icons.calendar_month_rounded,
        'Planning',
        AppRoutes.planning
      ),
      (
        NavSection.finances,
        Icons.account_balance_wallet_rounded,
        'Finances',
        AppRoutes.finances
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        border: const Border(top: BorderSide(color: AppColors.outlineSubtle)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: items.map((item) {
            final isSelected = item.$1 == activeSection ||
                (activeSection == NavSection.marketplace &&
                    item.$1 == NavSection.missions);
            return Expanded(
              child: InkWell(
                onTap: () => Navigator.pushReplacementNamed(context, item.$4),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.aquaLight.withValues(alpha: 0.7)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.$2,
                        size: 22,
                        color: isSelected
                            ? AppColors.primaryNavy
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isSelected
                                  ? AppColors.primaryNavy
                                  : AppColors.textSecondary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
