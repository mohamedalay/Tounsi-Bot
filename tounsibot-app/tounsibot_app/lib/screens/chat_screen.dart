import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import 'dashboard_screen.dart';
import 'profil_screen.dart';
import 'welcome_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<ChatMessage> _messages = [];
  List<ConversationSummary> _history = [];
  int? _conversationId;
  bool _sending = false;

  // Transfert à un agent humain : statut de la conversation + actualisation automatique.
  String _statut = 'EN_COURS';
  String? _agentNom;
  ChatMessage? _greeting; // message d'accueil local (non enregistré en base)
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _startNew(notify: false);
    _loadHistory();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _startNew({bool notify = true}) {
    void reset() {
      _poll?.cancel();
      _conversationId = null;
      _statut = 'EN_COURS';
      _agentNom = null;
      final greeting = ChatMessage(
        fromBot: true,
        texte: 'Ahla ${AuthService.currentUser?.nom ?? ''} ! Ena Tounsi Bot 🇹🇳 '
            'Kifech najem n3awnek ?',
        time: DateTime.now(),
      );
      _greeting = greeting;
      _messages
        ..clear()
        ..add(greeting);
    }

    if (notify) {
      setState(reset);
    } else {
      reset();
    }
  }

  Future<void> _loadHistory() async {
    try {
      final list = await ChatService.conversations();
      if (mounted) setState(() => _history = list);
    } catch (_) {
      // l'historique est optionnel : on ignore l'erreur
    }
  }

  Future<void> _openConversation(ConversationSummary c) async {
    Navigator.of(context).pop(); // ferme le tiroir
    try {
      final msgs = await ChatService.messages(c.id);
      if (!mounted) return;
      setState(() {
        _conversationId = c.id;
        _statut = c.statut;
        _agentNom = c.agentNom;
        _greeting = null;
        _messages
          ..clear()
          ..addAll(msgs);
      });
      _syncPolling();
      _scrollToBottom();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _send() async {
    final texte = _inputCtrl.text.trim();
    if (texte.isEmpty || _sending) return;
    final isNewConversation = _conversationId == null;

    setState(() {
      _messages.add(ChatMessage(fromBot: false, texte: texte, time: DateTime.now()));
      _sending = true;
    });
    _inputCtrl.clear();
    _scrollToBottom();

    try {
      final reply = await ChatService.send(texte, _conversationId);
      if (!mounted) return;
      setState(() {
        _conversationId = reply.conversationId;
        if (reply.message != null) _messages.add(reply.message!);
        _statut = reply.statut;
        if (reply.statut != 'TRANSFEREE') _agentNom = null;
      });
      _syncPolling();
      if (isNewConversation) _loadHistory();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  bool get _humanInvolved => _statut == 'EN_ATTENTE' || _statut == 'TRANSFEREE';

  /// Tant qu'un humain est impliqué, on actualise la discussion toutes les 5 s pour afficher ses réponses.
  void _syncPolling() {
    _poll?.cancel();
    if (_conversationId != null && _humanInvolved) {
      _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refreshFromServer());
    }
  }

  Future<void> _refreshFromServer() async {
    final id = _conversationId;
    if (id == null || _sending) return;
    try {
      final conv = await ChatService.conversation(id);
      final msgs = await ChatService.messages(id);
      if (!mounted || _conversationId != id || _sending) return;
      final localCount = _messages.length - (_greeting != null ? 1 : 0);
      final changed = msgs.length != localCount;
      setState(() {
        _statut = conv.statut;
        _agentNom = conv.agentNom;
        if (changed) {
          _messages
            ..clear()
            ..addAll([if (_greeting != null) _greeting!, ...msgs]);
        }
      });
      if (changed) _scrollToBottom();
      if (!_humanInvolved) _syncPolling(); // plus d'humain (conversation terminée) : on arrête
    } catch (_) {
      // actualisation silencieuse : on réessaiera au prochain tour
    }
  }

  Widget _statusBanner() {
    final Color color;
    final IconData icon;
    final String text;
    switch (_statut) {
      case 'EN_ATTENTE':
        color = const Color(0xFFD98A00);
        icon = Icons.hourglass_top_rounded;
        text = 'Un conseiller va vous répondre. Tu peux écrire ton message, il le verra 🙏';
        break;
      case 'TRANSFEREE':
        color = const Color(0xFF7B4DD6);
        icon = Icons.support_agent_rounded;
        text = (_agentNom ?? '').isEmpty
            ? 'Vous discutez avec un conseiller.'
            : 'Vous discutez avec $_agentNom, conseiller.';
        break;
      case 'TERMINEE':
        color = const Color(0xFF2E9B5B);
        icon = Icons.check_circle_outline_rounded;
        text = 'Conversation terminée. Écrivez un message pour reprendre avec Tounsi Bot.';
        break;
      default:
        return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: color.withValues(alpha: 0.10),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, height: 1.3, color: AppColors.navy)),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _goDashboard() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
      (_) => false,
    );
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        iconTheme: const IconThemeData(color: AppColors.navy),
        title: Row(
          children: [
            ClipOval(child: Image.asset('assets/images/bot_avatar.png', width: 34, height: 34)),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandText(size: 18),
                Row(children: [
                  Icon(Icons.circle, size: 8, color: Colors.green),
                  SizedBox(width: 4),
                  Text('En ligne', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                ]),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Tableau de bord',
            icon: const Icon(Icons.space_dashboard_outlined),
            onPressed: _goDashboard,
          ),
          IconButton(
            tooltip: 'Nouvelle conversation',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _startNew,
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          _statusBanner(),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              itemCount: _messages.length + (_sending ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _messages.length) {
                  return const _Bubble(
                      fromBot: true, texte: '...', time: null);
                }
                final m = _messages[i];
                return _Bubble(
                  fromBot: m.fromBot || m.fromAgent,
                  fromAgent: m.fromAgent,
                  agentNom: m.agentNom,
                  texte: m.texte,
                  time: m.time,
                );
              },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputCtrl,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Ekteb message mte3ek...',
                  hintStyle: const TextStyle(color: AppColors.muted),
                  filled: true,
                  fillColor: AppColors.field,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.blue),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.blue,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _sending ? null : _send,
                child: const Padding(
                  padding: EdgeInsets.all(13),
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    final user = AuthService.currentUser;
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.navy,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipOval(child: Image.asset('assets/images/bot_avatar.png', width: 56, height: 56)),
                  const SizedBox(height: 12),
                  Text(user?.nom ?? '',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(user?.email ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.space_dashboard_outlined),
              title: const Text('Tableau de bord'),
              onTap: _goDashboard,
            ),
            ListTile(
              leading: const Icon(Icons.add_comment_outlined),
              title: const Text('Nouvelle conversation'),
              onTap: () {
                Navigator.of(context).pop();
                _startNew();
              },
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Historique',
                    style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
              ),
            ),
            Expanded(
              child: _history.isEmpty
                  ? const Center(
                      child: Text('Aucune conversation',
                          style: TextStyle(color: AppColors.muted)))
                  : ListView.builder(
                      itemCount: _history.length,
                      itemBuilder: (_, i) {
                        final c = _history[i];
                        return ListTile(
                          leading: const Icon(Icons.chat_bubble_outline, size: 20),
                          title: Text(c.titre, maxLines: 1, overflow: TextOverflow.ellipsis),
                          selected: c.id == _conversationId,
                          onTap: () => _openConversation(c),
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Mon profil'),
              onTap: () async {
                Navigator.of(context).pop();
                await Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const ProfilScreen()));
                if (mounted) setState(() {}); // le nom a pu changer
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.red),
              title: const Text('Déconnexion', style: TextStyle(color: AppColors.red)),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool fromBot;
  final bool fromAgent;
  final String? agentNom;
  final String texte;
  final DateTime? time;

  const _Bubble({
    required this.fromBot,
    required this.texte,
    required this.time,
    this.fromAgent = false,
    this.agentNom,
  });

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: fromAgent ? const Color(0xFFEFE9FB) : (fromBot ? Colors.white : AppColors.bubbleUser),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(fromBot ? 4 : 18),
          bottomRight: Radius.circular(fromBot ? 18 : 4),
        ),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (fromAgent)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  (agentNom ?? '').isEmpty ? 'Conseiller' : 'Conseiller · $agentNom',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF7B4DD6)),
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(texte,
                style: const TextStyle(fontSize: 15, height: 1.3, color: AppColors.navy)),
          ),
          if (time != null) ...[
            const SizedBox(height: 4),
            Text(_fmt(time!), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: fromBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (fromBot) ...[
            if (fromAgent)
              const CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.navy,
                child: Icon(Icons.support_agent_rounded, size: 17, color: Colors.white),
              )
            else
              ClipOval(child: Image.asset('assets/images/bot_avatar.png', width: 30, height: 30)),
            const SizedBox(width: 8),
          ],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}
