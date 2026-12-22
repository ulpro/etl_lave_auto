import 'package:flutter/material.dart';

import '../routes.dart';
import '../services/api_client.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class ProfileScreen extends StatefulWidget {
  ProfileScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.apiClient.getJson('/api/v1/auth/me/');
      final profile = _asProfile(response);
      if (profile == null) {
        throw const FormatException(
          'Le serveur n’a pas renvoyé les informations du profil.',
        );
      }
      if (mounted) setState(() => _profile = profile);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic>? _asProfile(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    for (final key in ['user', 'profile', 'data']) {
      final nested = value[key];
      if (nested is Map<String, dynamic>) return nested;
    }
    return value;
  }

  String? _readText(List<String> keys) {
    final profile = _profile;
    if (profile == null) return null;
    for (final key in keys) {
      final value = profile[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  String get _displayName {
    final fullName = _readText(['fullname', 'fullName', 'full_name', 'name']);
    if (fullName != null) return fullName;
    final firstName = _readText(['firstName', 'first_name']);
    final lastName = _readText(['lastName', 'last_name']);
    final name = [firstName, lastName].whereType<String>().join(' ');
    return name.isEmpty ? 'Technicien' : name;
  }

  String get _initials {
    final words = _displayName
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);
    return words.map((word) => word.characters.first.toUpperCase()).join();
  }

  String get _roleLabel {
    final raw = (_readText(['role']) ?? 'TECHNICIAN').toUpperCase();
    return switch (raw) {
      'ADMIN' => 'Administrateur',
      'DISPATCHER' => 'Répartiteur',
      'MANAGER' => 'Gestionnaire',
      _ => 'Technicien',
    };
  }

  Future<void> _openEditProfileSheet() async {
    final firstCtrl = TextEditingController(
      text: _readText(['firstName', 'first_name']) ?? '',
    );
    final lastCtrl = TextEditingController(
      text: _readText(['lastName', 'last_name']) ?? '',
    );
    final phoneCtrl = TextEditingController(
      text: _readText(['phone', 'phone_number', 'telephone', 'mobile']) ?? '',
    );

    final shouldSave = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Modifier mes informations',
                      style: Theme.of(sheetContext).textTheme.titleMedium,
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: firstCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Prénom',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: lastCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('Enregistrer'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldSave == true && mounted) {
      setState(() => _isSaving = true);
      try {
        final updated = await widget.apiClient.patchJson(
          '/api/v1/auth/me/',
          body: {
            'firstName': firstCtrl.text.trim(),
            'lastName': lastCtrl.text.trim(),
            'phone': phoneCtrl.text.trim(),
          },
        );
        final parsed = _asProfile(updated);
        if (mounted) {
          if (parsed != null) setState(() => _profile = parsed);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profil mis à jour avec succès.')),
          );
        }
      } on ApiException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Mise à jour impossible : ${error.message}')),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }

    firstCtrl.dispose();
    lastCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Vous devrez saisir votre courriel et votre mot de passe pour vous reconnecter.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await RealtimeService.instance.disconnect();
    await widget.apiClient.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AppShell(
      activeSection: NavSection.profile,
      child: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: width >= 960 ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mon profil',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Compte et raccourcis ELT LAVE-AUTO',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (!_isLoading && _errorMessage == null)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            onPressed: _isSaving ? null : _openEditProfileSheet,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Modifier'),
                          ),
                      ],
                    ),
                    if (_isSaving) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        color: AppColors.aquaAccent,
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      _ProfileError(
                        message: _errorMessage!,
                        onRetry: _loadProfile,
                      )
                    else
                      _buildProfileContent(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context) {
    final email = _readText(['email', 'courriel']);
    final phone = _readText(['phone', 'phone_number', 'telephone', 'mobile']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Carte d'identité bleu marine
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
            ),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryNavy.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.aquaAccent,
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.aquaLight,
                  child: Text(
                    _initials,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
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
                            '$_roleLabel ELT LAVE-AUTO',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.aquaAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            'Compte actif',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Coordonnées
        const _SectionHeader('Coordonnées'),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _ProfileInfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Adresse courriel',
                  value: email ?? 'Non renseignée',
                ),
                const Divider(height: 1),
                _ProfileInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: phone ?? 'Non renseigné',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Raccourcis espace professionnel
        const _SectionHeader('Mon espace professionnel'),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              _ProfileActionTile(
                icon: Icons.folder_shared_outlined,
                title: 'Mes documents',
                subtitle: 'Permis de conduire, assurance et pièces justificatives',
                onTap: () => Navigator.pushNamed(context, AppRoutes.documents),
              ),
              const Divider(height: 1, indent: 64),
              _ProfileActionTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Mes finances & retraits',
                subtitle: 'Gains, pourboires et demandes de paiement',
                onTap: () => Navigator.pushNamed(context, AppRoutes.finances),
              ),
              const Divider(height: 1, indent: 64),
              _ProfileActionTile(
                icon: Icons.calendar_month_outlined,
                title: 'Mon planning',
                subtitle: 'Disponibilités et créneaux de la semaine',
                onTap: () => Navigator.pushNamed(context, AppRoutes.planning),
              ),
              const Divider(height: 1, indent: 64),
              _ProfileActionTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Alertes missions et validations administratives',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.notifications),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Déconnexion
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.35)),
            backgroundColor: AppColors.errorLight.withValues(alpha: 0.35),
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed: _confirmSignOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Se déconnecter'),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.aquaLight,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: 20, color: AppColors.aquaInk),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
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

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Icon(icon, size: 20, color: AppColors.primaryNavy),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
