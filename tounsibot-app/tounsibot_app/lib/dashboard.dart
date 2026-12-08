
import 'package:flutter/material.dart';

import 'services/auth_service.dart';
import 'screens/chat_screen.dart';
import 'screens/profil_screen.dart';
import 'screens/welcome_screen.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;

  final List<String> _titles = [
    'Dashboard',
    'Chatbot',
    'Gestion des intentions',
    'Gestion des produits',
    'Historique',
    'Espace Agent',
  ];

  final List<IconData> _icons = [
    Icons.dashboard_rounded,
    Icons.chat_rounded,
    Icons.psychology_rounded,
    Icons.inventory_2_rounded,
    Icons.history_rounded,
    Icons.support_agent_rounded,
  ];

  Future<void> _openChat() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatScreen()),
    );
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilScreen()),
    );

    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    await AuthService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  void _selectModule(int index) {
    if (index == 1) {
      _openChat();
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(),

          Expanded(
            child: Column(
              children: [
                _buildTopBar(isDesktop),
                Expanded(
                  child: _selectedIndex == 0
                      ? _buildDashboard()
                      : _buildModulePage(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: !isDesktop
          ? NavigationBar(
              selectedIndex: _selectedIndex == 0
                  ? 0
                  : _selectedIndex == 1
                      ? 1
                      : 2,
              onDestinationSelected: (index) {
                if (index == 0) {
                  setState(() => _selectedIndex = 0);
                } else if (index == 1) {
                  _openChat();
                } else {
                  _showModulesMenu();
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_rounded),
                  label: 'Accueil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_rounded),
                  label: 'Chat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.apps_rounded),
                  label: 'Modules',
                ),
              ],
            )
          : null,
    );
  }

  // SIDEBAR DESKTOP

  Widget _buildSidebar() {
    return Container(
      width: 250,
      color: const Color(0xFF0E2A5C),
      child: Column(
        children: [
          const SizedBox(height: 30),

          const Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(
                  Icons.smart_toy_rounded,
                  color: Colors.white,
                  size: 35,
                ),
                SizedBox(width: 12),
                Text(
                  'TounsiBot',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Expanded(
            child: ListView.builder(
              itemCount: _titles.length,
              itemBuilder: (context, index) {
                final selected = _selectedIndex == index;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    selected: selected,
                    selectedTileColor: const Color(0xFF1E6FE8),
                    leading: Icon(
                      _icons[index],
                      color: Colors.white,
                    ),
                    title: Text(
                      _titles[index],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    onTap: () => _selectModule(index),
                  ),
                );
              },
            ),
          ),

          ListTile(
            leading: const Icon(Icons.person, color: Colors.white),
            title: const Text(
              'Mon profil',
              style: TextStyle(color: Colors.white),
            ),
            onTap: _openProfile,
          ),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.white),
            ),
            onTap: _logout,
          ),

          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'TounsiBot © 2026',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  // TOP BAR

  Widget _buildTopBar(bool isDesktop) {
    return Container(
      height: 75,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: Colors.white,
      child: Row(
        children: [
          if (!isDesktop)
            PopupMenuButton<int>(
              icon: const Icon(Icons.menu),
              onSelected: _selectModule,
              itemBuilder: (context) {
                return List.generate(
                  _titles.length,
                  (index) => PopupMenuItem(
                    value: index,
                    child: Text(_titles[index]),
                  ),
                );
              },
            ),

          Expanded(
            child: Text(
              _titles[_selectedIndex],
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E2A5C),
              ),
            ),
          ),

          IconButton(
            tooltip: 'Mon profil',
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline),
          ),

          if (isDesktop)
            Text(
              AuthService.currentUser?.nom ?? 'Utilisateur',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }

  // DASHBOARD PRINCIPAL

  Widget _buildDashboard() {
    final user = AuthService.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bienvenue ${user?.nom ?? ''} 👋',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2A5C),
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Gérez votre chatbot et vos interactions clients.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 25),

          _buildStatistics(),

          const SizedBox(height: 30),

          const Text(
            'Accès rapide',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2A5C),
            ),
          ),

          const SizedBox(height: 18),

          _buildQuickAccess(),

          const SizedBox(height: 25),

          _buildWelcomeCard(),
        ],
      ),
    );
  }

  // STATISTIQUES TEMPORAIRES

  Widget _buildStatistics() {
    final stats = [
      _statCard(
        'Conversations',
        '0',
        Icons.chat_bubble_outline,
        const Color(0xFF1E6FE8),
      ),
      _statCard(
        'Messages',
        '0',
        Icons.message_outlined,
        const Color(0xFF16A34A),
      ),
      _statCard(
        'Questions non comprises',
        '0',
        Icons.help_outline,
        const Color(0xFFF59E0B),
      ),
      _statCard(
        'Demandes Agent',
        '0',
        Icons.support_agent,
        const Color(0xFF9333EA),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 600
                ? 2
                : 1;

        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: constraints.maxWidth < 400 ? 2.1 : 1.8,
          children: stats,
        );
      },
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
              ),
              Icon(icon, color: color, size: 26),
            ],
          ),

          Text(
            value,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ACCES RAPIDE

  Widget _buildQuickAccess() {
    final modules = [
      _quickCard(
        'Chatbot',
        'Discuter avec TounsiBot',
        Icons.chat_rounded,
        const Color(0xFF1E6FE8),
        1,
      ),
      _quickCard(
        'Intentions',
        'Gérer les intentions',
        Icons.psychology_rounded,
        const Color(0xFF9333EA),
        2,
      ),
      _quickCard(
        'Produits',
        'Gérer les produits',
        Icons.inventory_2_rounded,
        const Color(0xFF16A34A),
        3,
      ),
      _quickCard(
        'Historique',
        'Consulter les conversations',
        Icons.history_rounded,
        const Color(0xFFF59E0B),
        4,
      ),
      _quickCard(
        'Espace Agent',
        'Support client',
        Icons.support_agent_rounded,
        const Color(0xFFEC4899),
        5,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 500
                ? 2
                : 1;

        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          children: modules,
        );
      },
    );
  }

  Widget _quickCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    int index,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _selectModule(index),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 35, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CARTE DE PRESENTATION

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0E2A5C),
            Color(0xFF1E6FE8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.smart_toy_rounded,
            color: Colors.white,
            size: 40,
          ),
          SizedBox(height: 15),
          Text(
            'Votre assistant intelligent tunisien 🇹🇳',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'TounsiBot vous aide à gérer les demandes '
            'de vos clients et à améliorer votre service.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // MODULES TEMPORAIRES

  Widget _buildModulePage() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icons[_selectedIndex],
                size: 60,
                color: const Color(0xFF1E6FE8),
              ),

              const SizedBox(height: 20),

              Text(
                _titles[_selectedIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Ce module sera développé dans une prochaine étape.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () {
                  setState(() => _selectedIndex = 0);
                },
                icon: const Icon(Icons.home),
                label: const Text('Retour au Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // MENU MOBILE

  void _showModulesMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Modules TounsiBot',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              for (int i = 2; i < _titles.length; i++)
                ListTile(
                  leading: Icon(_icons[i]),
                  title: Text(_titles[i]),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = i);
                  },
                ),

              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Mon profil'),
                onTap: () {
                  Navigator.pop(context);
                  _openProfile();
                },
              ),

              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Déconnexion',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _logout();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
