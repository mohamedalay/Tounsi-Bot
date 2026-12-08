import 'dart:async';

import 'package:flutter/material.dart';

import '../navigation/app_modules.dart';
import '../services/agent_service.dart';
import '../services/auth_service.dart';
import '../services/parametres_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';
import 'agent_screen.dart';
import 'chat_screen.dart';
import 'dashboard_home.dart';
import 'historique_screen.dart';
import 'intentions_screen.dart';
import 'parametres_screen.dart';
import 'produits_screen.dart';
import 'profil_screen.dart';
import 'welcome_screen.dart';

/// Écran principal après connexion : menu de navigation + contenu du module.
/// - Écran large (>= 900 px) : menu latéral permanent.
/// - Mobile / étroit : AppBar + tiroir (Drawer) contenant le même menu.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _wideBreakpoint = 900.0;
  static const _sidebarWidth = 264.0;

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  AppModule _selected = AppModule.startFor(AuthService.currentUser?.role);

  // Pastille « conversations en attente » sur Espace agent (si les notifications sont activées).
  Timer? _badgeTimer;
  int _agentBadge = 0;

  @override
  void initState() {
    super.initState();
    final role = AuthService.currentUser?.role;
    if (role == 'ADMIN' || role == 'AGENT') {
      _refreshBadge();
      _badgeTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshBadge());
    }
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshBadge() async {
    try {
      final p = await ParametresService.get();
      final n = p.notifications ? (await AgentService.stats()).enAttente : 0;
      if (mounted && n != _agentBadge) setState(() => _agentBadge = n);
    } catch (_) {
      // Pastille facultative : on ignore les erreurs réseau.
    }
  }

  void _select(AppModule module) {
    _scaffoldKey.currentState?.closeDrawer();

    // Le chatbot est un écran existant : on l'ouvre tel quel, sans le modifier.
    if (module == AppModule.chatbot) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatScreen()));
      return;
    }
    if (module != _selected) setState(() => _selected = module);
  }

  Future<void> _openProfile() async {
    _scaffoldKey.currentState?.closeDrawer();
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ProfilScreen()));
    if (mounted) setState(() {}); // le nom a pu changer
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  Widget _buildContent() {
    if (_selected == AppModule.dashboard) {
      return DashboardHome(key: const ValueKey('home'), onNavigate: _select);
    }
    if (_selected == AppModule.intentions) {
      return const IntentionsScreen(key: ValueKey('intentions'));
    }
    if (_selected == AppModule.produits) {
      return const ProduitsScreen(key: ValueKey('produits'));
    }
    if (_selected == AppModule.historique) {
      return const HistoriqueScreen(key: ValueKey('historique'));
    }
    if (_selected == AppModule.agent) {
      return const AgentScreen(key: ValueKey('agent'));
    }
    if (_selected == AppModule.parametres) {
      return ParametresScreen(key: const ValueKey('parametres'), onSaved: _refreshBadge);
    }
    return ModulePlaceholder(
      key: ValueKey(_selected),
      module: _selected,
      onBackToDashboard: () => _select(AppModule.dashboard),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    final sidebar = AppSidebar(
      selected: _selected,
      onSelect: _select,
      onProfile: _openProfile,
      onLogout: _logout,
      agentBadge: _agentBadge,
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: kPageBackground,
      appBar: wide
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 1,
              iconTheme: const IconThemeData(color: AppColors.navy),
              title: Row(
                children: [
                  ClipOval(
                    child: Image.asset('assets/images/bot_avatar.png', width: 32, height: 32),
                  ),
                  const SizedBox(width: 10),
                  const BrandText(size: 18),
                ],
              ),
            ),
      drawer: wide ? null : Drawer(backgroundColor: AppColors.navy, child: sidebar),
      body: wide
          ? Row(
              children: [
                SizedBox(width: _sidebarWidth, child: sidebar),
                Expanded(child: _buildContent()),
              ],
            )
          : _buildContent(),
    );
  }
}
