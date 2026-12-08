import 'package:flutter/material.dart';

import '../models/conversation_models.dart';
import '../services/api_client.dart';
import '../services/historique_service.dart';
import '../theme/app_theme.dart';
import '../widgets/conversation_widgets.dart';
import '../widgets/dashboard_widgets.dart';

/// Détail d'une conversation (lecture seule) : client, chatbot et agent distingués visuellement.
class ConversationDetailScreen extends StatefulWidget {
  final int conversationId;
  final ConvItem? initial;

  const ConversationDetailScreen({super.key, required this.conversationId, this.initial});

  @override
  State<ConversationDetailScreen> createState() => _ConversationDetailScreenState();
}

class _ConversationDetailScreenState extends State<ConversationDetailScreen> {
  ConvDetail? _detail;
  bool _loading = true;
  String? _error;
  bool _onlyUnrecognized = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await HistoriqueService.detail(widget.conversationId);
      if (mounted) setState(() => _detail = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de charger la conversation.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conv = _detail?.conversation ?? widget.initial;
    return Scaffold(
      backgroundColor: kPageBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        iconTheme: const IconThemeData(color: AppColors.navy),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(conv?.clientNom ?? 'Conversation',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            Text('Conversation #${widget.conversationId}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _body(conv),
    );
  }

  Widget _body(ConvItem? conv) {
    if (_loading && _detail == null) return const Center(child: CircularProgressIndicator());
    if (_error != null && _detail == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topCenter,
          child: ErrorBanner(message: _error!, onRetry: _load),
        ),
      );
    }
    final detail = _detail!;
    final all = detail.messages;
    final shown = _onlyUnrecognized ? all.where((m) => m.unrecognized).toList() : all;

    return RefreshIndicator(
      onRefresh: _load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              _infoCard(detail.conversation),
              const SizedBox(height: 12),
              if (detail.conversation.nbNonCompris > 0) _unrecognizedBar(detail.conversation.nbNonCompris),
              if (shown.isEmpty)
                const EmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Aucun message',
                  subtitle: 'Cette conversation ne contient aucun message à afficher.',
                )
              else
                ...buildMessageWidgets(shown),
              const SizedBox(height: 12),
              const Center(
                child: Text('Historique en lecture seule',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(ConvItem c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: c.statut.color.withValues(alpha: 0.14),
                child: Text(c.clientNom.isEmpty ? '?' : c.clientNom.substring(0, 1).toUpperCase(),
                    style: TextStyle(color: c.statut.color, fontWeight: FontWeight.w800, fontSize: 17)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.clientNom,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    if ((c.clientEmail ?? '').isNotEmpty)
                      Text(c.clientEmail!,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    Text('Client n° ${c.clientId}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(c.statut),
              if (c.necessiteAgent) const StatusPill(text: 'Agent requis', color: AppColors.red),
              StatusPill(text: '${c.nbMessages} messages', color: AppColors.blue),
              if ((c.agentNom ?? '').isNotEmpty)
                StatusPill(text: 'Agent : ${c.agentNom}', color: const Color(0xFF7B4DD6)),
            ],
          ),
          if (c.titre.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Sujet : ${c.titre}',
                style: const TextStyle(fontSize: 13, height: 1.3, color: AppColors.muted)),
          ],
        ],
      ),
    );
  }

  Widget _unrecognizedBar(int n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: kAmber.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kAmber.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.help_outline_rounded, color: kAmber, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                n == 1
                    ? '1 message non compris par le chatbot'
                    : '$n messages non compris par le chatbot',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navy),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _onlyUnrecognized = !_onlyUnrecognized),
              child: Text(_onlyUnrecognized ? 'Tout afficher' : 'Les isoler'),
            ),
          ],
        ),
      ),
    );
  }
}
