import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/conversation_models.dart';
import '../services/agent_service.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/conversation_widgets.dart';
import '../widgets/dashboard_widgets.dart';
import 'agent_chat_screen.dart';

enum _AgentFilter {
  aTraiter('A_TRAITER', 'À traiter', Icons.inbox_outlined, AppColors.blue),
  enAttente('EN_ATTENTE', 'En attente', Icons.hourglass_top_rounded, Color(0xFFD98A00)),
  transferee('TRANSFEREE', 'Transférée à un agent', Icons.support_agent_rounded, Color(0xFF7B4DD6)),
  terminee('TERMINEE', 'Terminées', Icons.check_circle_outline_rounded, Color(0xFF2E9B5B));

  const _AgentFilter(this.code, this.label, this.icon, this.color);
  final String code;
  final String label;
  final IconData icon;
  final Color color;
}

/// Espace agent : statistiques + liste des conversations à traiter (recherche, filtres, actualisation).
/// L'actualisation est automatique toutes les 8 secondes (simple polling, pas de WebSocket dans l'architecture).
class AgentScreen extends StatefulWidget {
  const AgentScreen({super.key});

  @override
  State<AgentScreen> createState() => _AgentScreenState();
}

class _AgentScreenState extends State<AgentScreen> {
  static const _refreshEvery = Duration(seconds: 8);

  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  Timer? _poll;
  int _seq = 0;

  List<ConvItem> _items = [];
  AgentStats? _stats;
  bool _loading = true;
  String? _error;

  _AgentFilter _filter = _AgentFilter.aTraiter;
  bool _miennes = false;

  bool get _allowed {
    final r = AuthService.currentUser?.role;
    return r == 'AGENT' || r == 'ADMIN';
  }

  @override
  void initState() {
    super.initState();
    if (_allowed) {
      _load();
      _startPolling();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _poll?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(_refreshEvery, (_) => _load(silent: true));
  }

  Future<void> _load({bool silent = false}) async {
    final seq = ++_seq;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<Object>([
        AgentService.list(statut: _filter.code, q: _searchCtrl.text, miennes: _miennes),
        AgentService.stats(),
      ]);
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = results[0] as List<ConvItem>;
        _stats = results[1] as AgentStats;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted && seq == _seq && (!silent || _items.isEmpty)) {
        setState(() => _error = e.status == 403 ? 'Accès réservé aux agents.' : e.message);
      }
    } catch (_) {
      if (mounted && seq == _seq && (!silent || _items.isEmpty)) {
        setState(() => _error = 'Impossible de charger les conversations.');
      }
    } finally {
      if (mounted && seq == _seq && _loading) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _setFilter(_AgentFilter f, {bool miennes = false}) {
    setState(() {
      _filter = f;
      _miennes = miennes;
    });
    _load();
  }

  Future<void> _open(ConvItem c) async {
    _poll?.cancel(); // la discussion a sa propre actualisation
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AgentChatScreen(conversationId: c.id, initial: c)),
    );
    if (!mounted) return;
    _load(silent: true);
    _startPolling();
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Accès réservé',
        subtitle: 'L\u2019espace agent est réservé aux agents de support.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, box) {
          final pad = box.maxWidth < 600 ? 16.0 : 28.0;
          final side = math.max(pad, (box.maxWidth - 900) / 2);
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, pad, side, 0),
                sliver: SliverToBoxAdapter(child: _header(box.maxWidth - 2 * side)),
              ),
              if (_loading && _items.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_items.isEmpty && _error == null)
                SliverToBoxAdapter(child: _empty())
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 0, side, pad),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ConvCard(item: _items[i], onTap: () => _open(_items[i])),
                      ),
                      childCount: _items.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(double width) {
    final s = _stats;
    final cols = width >= 700 ? 4 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Espace agent',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
            ),
            IconButton(
              tooltip: 'Actualiser',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.navy),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Prenez en charge les clients que le chatbot ne peut pas aider '
          '(ex. « n7eb nekalem conseiller », « kalmni »).',
          style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        CardGrid(
          columns: cols,
          spacing: 12,
          children: [
            _StatTile(
              icon: Icons.hourglass_top_rounded,
              color: const Color(0xFFD98A00),
              label: 'En attente',
              value: s?.enAttente,
              selected: _filter == _AgentFilter.enAttente && !_miennes,
              onTap: () => _setFilter(_AgentFilter.enAttente),
            ),
            _StatTile(
              icon: Icons.support_agent_rounded,
              color: const Color(0xFF7B4DD6),
              label: 'En cours',
              value: s?.enCours,
              selected: _filter == _AgentFilter.transferee && !_miennes,
              onTap: () => _setFilter(_AgentFilter.transferee),
            ),
            _StatTile(
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF2E9B5B),
              label: 'Terminées',
              value: s?.terminees,
              selected: _filter == _AgentFilter.terminee,
              onTap: () => _setFilter(_AgentFilter.terminee),
            ),
            _StatTile(
              icon: Icons.person_pin_outlined,
              color: AppColors.blue,
              label: 'Attribuées à moi',
              value: s?.mesConversations,
              selected: _filter == _AgentFilter.transferee && _miennes,
              onTap: () => _setFilter(_AgentFilter.transferee, miennes: true),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchCtrl,
          onChanged: _onSearchChanged,
          onSubmitted: (_) => _load(),
          textInputAction: TextInputAction.search,
          decoration: appInput(
            'Rechercher un client ou un message…',
            Icons.search_rounded,
            suffix: _searchCtrl.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer',
                    icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                    onPressed: () {
                      _searchCtrl.clear();
                      _load();
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _AgentFilter.values)
                filterChip(
                  label: f.label,
                  icon: f.icon,
                  color: f.color,
                  selected: _filter == f && !_miennes,
                  onTap: () => _setFilter(f),
                ),
              filterChip(
                label: 'Mes conversations',
                icon: Icons.person_outline_rounded,
                selected: _miennes,
                onTap: () {
                  setState(() {
                    _miennes = !_miennes;
                    if (_miennes && _filter == _AgentFilter.aTraiter) _filter = _AgentFilter.transferee;
                  });
                  _load();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null) ...[
          ErrorBanner(message: _error!, onRetry: _load),
          const SizedBox(height: 12),
        ] else if (s != null && s.nonLues > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.mark_chat_unread_outlined, size: 16, color: AppColors.red),
                const SizedBox(width: 6),
                Text(
                  s.nonLues == 1 ? '1 conversation avec un nouveau message' : '${s.nonLues} conversations avec un nouveau message',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.red),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _empty() {
    final searching = _searchCtrl.text.trim().isNotEmpty;
    final String title;
    final String subtitle;
    if (searching) {
      title = 'Aucun résultat';
      subtitle = 'Aucune conversation ne correspond à cette recherche.';
    } else if (_miennes) {
      title = 'Aucune conversation attribuée';
      subtitle = 'Prenez en charge une conversation en attente pour la retrouver ici.';
    } else if (_filter == _AgentFilter.terminee) {
      title = 'Aucune conversation terminée';
      subtitle = 'Les conversations que vous clôturez apparaîtront ici.';
    } else {
      title = 'Rien à traiter pour le moment 🎉';
      subtitle = 'Quand un client demandera un conseiller (« kalmni », « n7eb agent ») ou que le chatbot '
          'ne comprendra pas deux fois de suite, la conversation apparaîtra ici.';
    }
    return EmptyState(icon: Icons.support_agent_rounded, title: title, subtitle: subtitle);
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final int? value;
  final bool selected;
  final VoidCallback onTap;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration().copyWith(
        border: Border.all(color: selected ? color : AppColors.border, width: selected ? 1.8 : 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value == null ? '—' : formatInt(value!),
                          style: const TextStyle(
                              fontSize: 22, height: 1.1, fontWeight: FontWeight.w800, color: AppColors.navy)),
                      Text(label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1.2, color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
