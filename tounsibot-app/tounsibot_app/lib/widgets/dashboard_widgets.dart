import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../navigation/app_modules.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

const kPageBackground = Color(0xFFF4F8FD);
const _kGreen = Color(0xFF2E9B5B);
const _kAmber = Color(0xFFD98A00);

/// Formate 1234 -> "1 234" (espace insécable), sans dépendance externe.
String formatInt(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u00A0');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

BoxDecoration cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(color: Color(0x0F0E2A5C), blurRadius: 12, offset: Offset(0, 4)),
      ],
    );

// ---------------------------------------------------------------------------
// Petits composants
// ---------------------------------------------------------------------------

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const StatusPill({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// Grille responsive à hauteur égale par ligne (sans aspect-ratio fixe => pas d'overflow).
class CardGrid extends StatelessWidget {
  final int columns;
  final double spacing;
  final List<Widget> children;

  const CardGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final slice = children.sublist(i, math.min(i + columns, children.length));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) SizedBox(width: spacing),
                Expanded(child: j < slice.length ? slice[j] : const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var k = 0; k < rows.length; k++) ...[
          if (k > 0) SizedBox(height: spacing),
          rows[k],
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Carte statistique
// ---------------------------------------------------------------------------

class StatCard extends StatelessWidget {
  final String label;
  final String caption;
  final IconData icon;
  final Color color;

  /// null => donnée non fournie par le backend ("—" + badge "À connecter").
  final int? value;
  final bool loading;

  const StatCard({
    super.key,
    required this.label,
    required this.caption,
    required this.icon,
    required this.color,
    required this.value,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget valueWidget;
    if (loading) {
      valueWidget = Container(
        height: 30,
        width: 70,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(8),
        ),
      );
    } else {
      valueWidget = Text(
        value == null ? '—' : formatInt(value!),
        style: TextStyle(
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
          color: value == null ? AppColors.muted : AppColors.navy,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          valueWidget,
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 2),
          Text(caption,
              style: const TextStyle(fontSize: 12, height: 1.3, color: AppColors.muted)),
          if (!loading) ...[
            const SizedBox(height: 10),
            value == null
                ? const StatusPill(text: 'À connecter', color: _kAmber)
                : const StatusPill(text: 'Données réelles', color: _kGreen),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte d'accès rapide à un module
// ---------------------------------------------------------------------------

class ModuleCard extends StatelessWidget {
  final AppModule module;
  final VoidCallback onTap;
  const ModuleCard({super.key, required this.module, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.skyBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(module.icon, color: AppColors.blue, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(module.label,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy)),
                          if (!module.available)
                            const StatusPill(text: 'Bientôt', color: AppColors.muted),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(module.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, height: 1.35, color: AppColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Écran « module en cours de développement » (aucune fausse fonctionnalité)
// ---------------------------------------------------------------------------

class ModulePlaceholder extends StatelessWidget {
  final AppModule module;
  final VoidCallback onBackToDashboard;

  const ModulePlaceholder({
    super.key,
    required this.module,
    required this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: cardDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.skyBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(module.icon, size: 34, color: AppColors.blue),
                ),
                const SizedBox(height: 18),
                Text(module.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 10),
                const StatusPill(text: 'En cours de développement', color: _kAmber),
                const SizedBox(height: 16),
                Text(module.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 14, height: 1.45, color: AppColors.muted)),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: onBackToDashboard,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Retour au tableau de bord'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bandeau d'erreur
// ---------------------------------------------------------------------------

class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorBanner({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 13, color: AppColors.navy)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menu latéral (permanent sur grand écran, tiroir sur mobile)
// ---------------------------------------------------------------------------

class AppSidebar extends StatelessWidget {
  final AppModule selected;
  final ValueChanged<AppModule> onSelect;
  final VoidCallback onProfile;
  final VoidCallback onLogout;

  /// Nombre de conversations en attente d'un agent (0 = pas de pastille).
  final int agentBadge;

  const AppSidebar({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onProfile,
    required this.onLogout,
    this.agentBadge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final name = user?.nom ?? '';
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';
    final role = switch (user?.role) {
      'ADMIN' => 'Administrateur',
      'AGENT' => 'Agent de support',
      _ => 'Utilisateur',
    };

    return Container(
      color: AppColors.navy,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Row(
                children: [
                  ClipOval(
                    child: Image.asset('assets/images/bot_avatar.png', width: 38, height: 38),
                  ),
                  const SizedBox(width: 10),
                  const Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Tounsi ', style: TextStyle(color: Colors.white)),
                      TextSpan(text: 'Bot', style: TextStyle(color: AppColors.red)),
                    ]),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final m in AppModule.forRole(user?.role))
                    _SidebarItem(
                      module: m,
                      selected: m == selected,
                      badge: m == AppModule.agent ? agentBadge : 0,
                      onTap: () => onSelect(m),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white24),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onProfile,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppColors.blue,
                              child: Text(initial,
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600)),
                                  Text(role,
                                      style: const TextStyle(
                                          color: Colors.white60, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Déconnexion',
                    icon: const Icon(Icons.logout_rounded, color: Colors.white70),
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final AppModule module;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.module,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? AppColors.red : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(module.icon,
                    size: 20, color: selected ? Colors.white : Colors.white70),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    module.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                  ),
                ),
                if (badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : AppColors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('$badge',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected ? AppColors.red : Colors.white)),
                  ),
                if (!module.available)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Bientôt',
                        style: TextStyle(fontSize: 10, color: Colors.white70)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
