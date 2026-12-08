import 'dart:async';

import 'package:flutter/material.dart';

import '../models/conversation_models.dart';
import '../services/agent_service.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/conversation_widgets.dart';
import '../widgets/dashboard_widgets.dart';

/// Réponses rapides en derja (touche = remplit le champ, l'agent peut modifier avant d'envoyer).
const _quickReplies = <String>[
  'Ahla bik ! Kifech najem n3awnek ?',
  'Behi, nchoufelek tawa, 3tini d9i9a 🙏',
  'El commande mte3ek tawa tawsel, bil hna !',
  'Barkallah 3lik, ay khedma o5ra ?',
];

/// Discussion de l'agent avec un client : messages, envoi, prise en charge, fin / reprise de conversation.
/// Les nouveaux messages arrivent par actualisation automatique toutes les 5 secondes.
class AgentChatScreen extends StatefulWidget {
  final int conversationId;
  final ConvItem? initial;

  const AgentChatScreen({super.key, required this.conversationId, this.initial});

  @override
  State<AgentChatScreen> createState() => _AgentChatScreenState();
}

class _AgentChatScreenState extends State<AgentChatScreen> {
  static const _refreshEvery = Duration(seconds: 5);

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _poll;

  ConvItem? _conv;
  List<ConvMessage> _messages = [];
  bool _loading = true;
  String? _error;
  bool _sending = false;
  bool _acting = false;

  int? get _myId => AuthService.currentUser?.id;
  bool get _isAdmin => AuthService.currentUser?.role == 'ADMIN';

  bool get _canWrite {
    final c = _conv;
    if (c == null || c.statut != ConvStatus.transferee) return false;
    return _isAdmin || c.agentId == _myId;
  }

  @override
  void initState() {
    super.initState();
    _conv = widget.initial;
    _load();
    _poll = Timer.periodic(_refreshEvery, (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (_acting || _sending) return; // évite d'écraser l'écran pendant une action
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await AgentService.detail(widget.conversationId);
      if (!mounted) return;
      final hadNew = d.messages.length != _messages.length ||
          (d.messages.isNotEmpty && _messages.isNotEmpty && d.messages.last.id != _messages.last.id);
      final nearBottom = !_scrollCtrl.hasClients ||
          _scrollCtrl.position.maxScrollExtent - _scrollCtrl.position.pixels < 120;
      setState(() {
        _conv = d.conversation;
        _messages = d.messages;
        _error = null;
      });
      if (hadNew && (nearBottom || !silent)) _scrollToBottom();
    } on ApiException catch (e) {
      if (mounted && (!silent || _messages.isEmpty)) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && (!silent || _messages.isEmpty)) {
        setState(() => _error = 'Impossible de charger la conversation.');
      }
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _send() async {
    final texte = _inputCtrl.text.trim();
    if (texte.isEmpty || _sending || !_canWrite) return;
    setState(() => _sending = true);
    try {
      final m = await AgentService.send(widget.conversationId, texte);
      if (!mounted) return;
      _inputCtrl.clear();
      setState(() => _messages = [..._messages, m]);
      _scrollToBottom();
    } on ApiException catch (e) {
      _snack(e.message);
      if (e.status == 409 || e.status == 403) {
        if (mounted) setState(() => _sending = false);
        await _load(silent: true); // le statut a changé (conversation terminée, reprise par un autre agent…)
      }
    } catch (_) {
      _snack('Message non envoyé. Réessayez.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<bool> _confirm(String title, String message, String confirmLabel, {Color? color}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color ?? AppColors.blue),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<ConvItem> Function() call, String successMessage) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      final c = await call();
      if (!mounted) return;
      setState(() => _conv = c);
      _snack(successMessage);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _acting = false);
    }
    await _load(silent: true);
  }

  Future<void> _prendre() => _run(() => AgentService.prendre(widget.conversationId),
      'Conversation prise en charge ✅ Le chatbot ne répondra plus au client.');

  Future<void> _terminer() async {
    final ok = await _confirm(
      'Terminer la conversation ?',
      'Le client sera informé que la discussion est terminée. S\u2019il réécrit, le chatbot reprendra la main.',
      'Terminer',
      color: const Color(0xFF2E9B5B),
    );
    if (ok) await _run(() => AgentService.terminer(widget.conversationId), 'Conversation terminée ✅');
  }

  Future<void> _liberer() async {
    final ok = await _confirm(
      'Remettre en attente ?',
      'Vous n\u2019êtes plus assigné à cette conversation : un autre agent pourra la prendre en charge.',
      'Remettre en attente',
      color: const Color(0xFFD98A00),
    );
    if (ok) await _run(() => AgentService.liberer(widget.conversationId), 'Conversation remise en attente.');
  }

  Future<void> _reprendre() async {
    final ok = await _confirm(
      'Reprendre la conversation ?',
      'Elle repassera « Transférée à un agent » et vous y serez assigné.',
      'Reprendre',
    );
    if (ok) await _run(() => AgentService.reprendre(widget.conversationId), 'Conversation reprise ✅');
  }

  void _showClientInfo() {
    final c = _conv;
    if (c == null) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.skyBg,
                    child: Text(c.clientNom.isEmpty ? '?' : c.clientNom.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                            color: AppColors.blue, fontWeight: FontWeight.w800, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(c.clientNom,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _infoRow('Client n°', '${c.clientId}'),
              if ((c.clientEmail ?? '').isNotEmpty) _infoRow('Email', c.clientEmail!),
              _infoRow('Conversation n°', '${c.id}'),
              _infoRow('Sujet', c.titre),
              _infoRow('Statut', c.statut.label),
              if ((c.agentNom ?? '').isNotEmpty) _infoRow('Agent', c.agentNom!),
              _infoRow('Messages', '${c.nbMessages}'),
              _infoRow('Non compris par le chatbot', '${c.nbNonCompris}'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.navy)),
            ),
          ],
        ),
      );

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final c = _conv;
    return Scaffold(
      backgroundColor: kPageBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        iconTheme: const IconThemeData(color: AppColors.navy),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c?.clientNom ?? 'Conversation',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            if (c != null)
              Row(
                children: [
                  Icon(c.statut.icon, size: 12, color: c.statut.color),
                  const SizedBox(width: 4),
                  Text(c.statut.label,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.statut.color)),
                ],
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Informations client',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: c == null ? null : _showClientInfo,
          ),
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : () => _load(),
          ),
          if (c != null && c.statut == ConvStatus.transferee && _canWrite)
            PopupMenuButton<String>(
              tooltip: 'Actions',
              onSelected: (v) {
                if (v == 'liberer') _liberer();
                if (v == 'terminer') _terminer();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'liberer', child: Text('Remettre en attente')),
                PopupMenuItem(value: 'terminer', child: Text('Terminer la conversation')),
              ],
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              if (c != null) _statusBanner(c),
              Expanded(child: _messagesArea()),
              _inputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBanner(ConvItem c) {
    final busy = _acting;
    switch (c.statut) {
      case ConvStatus.enAttente:
        return _banner(
          color: const Color(0xFFD98A00),
          icon: Icons.hourglass_top_rounded,
          text: 'Ce client attend un agent. Prenez la conversation en charge pour lui répondre.',
          button: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: busy ? null : _prendre,
            icon: const Icon(Icons.back_hand_outlined, size: 18),
            label: const Text('Prendre en charge'),
          ),
        );
      case ConvStatus.transferee:
        if (_canWrite) {
          return _banner(
            color: const Color(0xFF7B4DD6),
            icon: Icons.support_agent_rounded,
            text: 'Vous êtes en discussion avec le client. Le chatbot est en pause.',
            button: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2E9B5B),
                side: const BorderSide(color: Color(0xFF2E9B5B)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: busy ? null : _terminer,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Terminer'),
            ),
          );
        }
        return _banner(
          color: const Color(0xFF7B4DD6),
          icon: Icons.lock_outline_rounded,
          text: 'Prise en charge par ${(c.agentNom ?? '').isEmpty ? 'un autre agent' : c.agentNom}. '
              'Vous pouvez lire la conversation mais pas y répondre.',
        );
      case ConvStatus.terminee:
        return _banner(
          color: const Color(0xFF2E9B5B),
          icon: Icons.check_circle_outline_rounded,
          text: 'Cette conversation est terminée.',
          button: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.blue,
              side: const BorderSide(color: AppColors.blue),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: busy ? null : _reprendre,
            icon: const Icon(Icons.replay_rounded, size: 18),
            label: const Text('Reprendre'),
          ),
        );
      case ConvStatus.enCours:
        return _banner(
          color: AppColors.blue,
          icon: Icons.smart_toy_outlined,
          text: 'Cette conversation est gérée par le chatbot.',
        );
    }
  }

  Widget _banner({required Color color, required IconData icon, required String text, Widget? button}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      color: color.withValues(alpha: 0.10),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, height: 1.3, color: AppColors.navy)),
          ),
          if (button != null) ...[const SizedBox(width: 10), button],
        ],
      ),
    );
  }

  Widget _messagesArea() {
    if (_loading && _messages.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_error != null && _messages.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topCenter,
          child: ErrorBanner(message: _error!, onRetry: _load),
        ),
      );
    }
    if (_messages.isEmpty) {
      return const EmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Aucun message',
        subtitle: 'Cette conversation ne contient pas encore de message.',
      );
    }
    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      children: buildMessageWidgets(_messages),
    );
  }

  Widget _inputArea() {
    final enabled = _canWrite;
    return SafeArea(
      top: false,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (enabled)
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickReplies.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ActionChip(
                    label: Text(_quickReplies[i], style: const TextStyle(fontSize: 12.5)),
                    backgroundColor: AppColors.skyBg,
                    side: BorderSide.none,
                    onPressed: () {
                      _inputCtrl.text = _quickReplies[i];
                      _inputCtrl.selection = TextSelection.collapsed(offset: _inputCtrl.text.length);
                    },
                  ),
                ),
              ),
            if (enabled) const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: enabled
                          ? 'Ekteb jawebek lel client…'
                          : 'Prenez la conversation en charge pour répondre',
                      hintStyle: const TextStyle(color: AppColors.muted),
                      filled: true,
                      fillColor: AppColors.field,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: _inputBorder(AppColors.border),
                      enabledBorder: _inputBorder(AppColors.border),
                      disabledBorder: _inputBorder(AppColors.border),
                      focusedBorder: _inputBorder(AppColors.blue),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: enabled ? AppColors.blue : AppColors.border,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: (enabled && !_sending) ? _send : null,
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: _sending
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: c),
      );
}
