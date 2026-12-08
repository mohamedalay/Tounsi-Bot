import 'package:flutter/material.dart';

import '../models/dashboard_stats.dart';
import '../navigation/app_modules.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_widgets.dart';

/// Contenu de la page « Tableau de bord » (sans menu : le menu est dans DashboardScreen).
class DashboardHome extends StatefulWidget {
  final ValueChanged<AppModule> onNavigate;
  const DashboardHome({super.key, required this.onNavigate});

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  DashboardStats _stats = DashboardStats.empty;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final s = await DashboardService.fetchStats();
      if (!mounted) return;
      setState(() => _stats = s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de charger les statistiques.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetch,
      child: LayoutBuilder(
        builder: (context, outer) {
          final pad = outer.maxWidth < 600 ? 16.0 : 28.0;
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(pad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: LayoutBuilder(builder: (context, c) => _content(c.maxWidth)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _content(double w) {
    final statColumns = w >= 860 ? 4 : (w >= 300 ? 2 : 1);
    final moduleColumns = w >= 860 ? 3 : (w >= 640 ? 2 : 1);
    final hasPlaceholderStat = !_loading &&
        (_stats.totalConversations == null ||
            _stats.totalMessages == null ||
            _stats.unknownQuestions == null ||
            _stats.humanAgentConversations == null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _welcomeCard(compact: w < 560),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(child: _SectionTitle('Statistiques')),
            IconButton(
              tooltip: 'Actualiser',
              onPressed: _loading ? null : _fetch,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.navy),
            ),
          ],
        ),
        if (_error != null) ...[
          ErrorBanner(message: _error!, onRetry: _fetch),
          const SizedBox(height: 14),
        ],
        CardGrid(
          columns: statColumns,
          children: [
            StatCard(
              label: 'Conversations',
              caption: 'Nombre total de conversations',
              icon: Icons.forum_outlined,
              color: AppColors.blue,
              value: _stats.totalConversations,
              loading: _loading,
            ),
            StatCard(
              label: 'Messages',
              caption: 'Nombre total de messages',
              icon: Icons.chat_outlined,
              color: const Color(0xFF2E9B5B),
              value: _stats.totalMessages,
              loading: _loading,
            ),
            StatCard(
              label: 'Questions non comprises',
              caption: 'Questions que le chatbot n\u2019a pas comprises',
              icon: Icons.help_outline_rounded,
              color: const Color(0xFFD98A00),
              value: _stats.unknownQuestions,
              loading: _loading,
            ),
            StatCard(
              label: 'Agent humain requis',
              caption: 'Conversations nécessitant un agent humain',
              icon: Icons.support_agent_rounded,
              color: AppColors.red,
              value: _stats.humanAgentConversations,
              loading: _loading,
            ),
          ],
        ),
        if (hasPlaceholderStat) ...[
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppColors.muted),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Les statistiques « À connecter » ne sont pas encore fournies par le '
                  'backend : aucune valeur fictive n\u2019est affichée.',
                  style: TextStyle(fontSize: 12, height: 1.35, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 28),
        const _SectionTitle('Modules'),
        const SizedBox(height: 12),
        CardGrid(
          columns: moduleColumns,
          children: [
            for (final m in AppModule.forRole(AuthService.currentUser?.role))
              if (m != AppModule.dashboard)
                ModuleCard(module: m, onTap: () => widget.onNavigate(m)),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _welcomeCard({required bool compact}) {
    final nom = AuthService.currentUser?.nom ?? '';
    return Container(
      padding: EdgeInsets.all(compact ? 20 : 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, Color(0xFF1B4DA0)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom.isEmpty ? 'Ahla 👋' : 'Ahla $nom 👋',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 22 : 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Bienvenue sur votre tableau de bord Tounsi Bot',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Tounsi Bot est un assistant conversationnel qui comprend et répond '
                  'en dialecte tunisien (derja). Suivez ici l\u2019activité du chatbot et '
                  'accédez à chacun des modules de l\u2019application.',
                  style: TextStyle(color: Colors.white, fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => widget.onNavigate(AppModule.chatbot),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Ouvrir le chatbot',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 24),
            ClipOval(
              child: Image.asset('assets/images/bot_avatar.png', width: 120, height: 120),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.navy,
      ),
    );
  }
}
