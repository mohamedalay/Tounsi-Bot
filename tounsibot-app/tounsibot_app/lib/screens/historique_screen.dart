import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/conversation_models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/historique_service.dart';
import '../theme/app_theme.dart';
import '../widgets/conversation_widgets.dart';
import '../widgets/dashboard_widgets.dart';
import 'conversation_detail_screen.dart';

enum _Period { all, today, week, month }

/// Module « Historique des conversations » (administrateur) : liste, recherche, filtres, accès au détail.
class HistoriqueScreen extends StatefulWidget {
  const HistoriqueScreen({super.key});

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _seq = 0; // ignore les réponses obsolètes quand l'utilisateur change vite de filtre

  List<ConvItem> _items = [];
  bool _loading = true;
  String? _error;

  ConvStatus? _status; // null = toutes
  _Period _period = _Period.all;
  bool _nonCompris = false;

  bool get _isAdmin => AuthService.currentUser?.role == 'ADMIN';

  @override
  void initState() {
    super.initState();
    if (_isAdmin) {
      _load();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  DateTime? get _du {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case _Period.today:
        return today;
      case _Period.week:
        return today.subtract(const Duration(days: 6));
      case _Period.month:
        return today.subtract(const Duration(days: 29));
      case _Period.all:
        return null;
    }
  }

  Future<void> _load() async {
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await HistoriqueService.list(
        q: _searchCtrl.text,
        statut: _status,
        du: _du,
        nonCompris: _nonCompris,
      );
      if (!mounted || seq != _seq) return;
      setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted && seq == _seq) {
        setState(() => _error = e.status == 403 ? 'Accès réservé aux administrateurs.' : e.message);
      }
    } catch (_) {
      if (mounted && seq == _seq) setState(() => _error = 'Impossible de charger les conversations.');
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {}); // met à jour le bouton « effacer »
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _open(ConvItem c) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ConversationDetailScreen(conversationId: c.id, initial: c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      return const EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Accès réservé',
        subtitle: 'L\u2019historique des conversations est réservé aux administrateurs.',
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
                sliver: SliverToBoxAdapter(child: _header()),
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
                        child: ConvCard(item: _items[i], showClientEmail: true, onTap: () => _open(_items[i])),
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

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Historique des conversations',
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
          'Consultez les échanges entre vos clients, le chatbot et vos agents.',
          style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchCtrl,
          onChanged: _onSearchChanged,
          onSubmitted: (_) => _load(),
          textInputAction: TextInputAction.search,
          decoration: appInput(
            'Rechercher : nom, « 9adech », « livraison »…',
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
              filterChip(label: 'Toutes', selected: _status == null, onTap: () {
                setState(() => _status = null);
                _load();
              }),
              for (final s in ConvStatus.values)
                filterChip(
                  label: s.label,
                  icon: s.icon,
                  color: s.color,
                  selected: _status == s,
                  onTap: () {
                    setState(() => _status = _status == s ? null : s);
                    _load();
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _periodChip('Toutes les dates', _Period.all),
              _periodChip('Aujourd\u2019hui', _Period.today),
              _periodChip('7 jours', _Period.week),
              _periodChip('30 jours', _Period.month),
              filterChip(
                label: 'Non compris',
                icon: Icons.help_outline_rounded,
                color: kAmber,
                selected: _nonCompris,
                onTap: () {
                  setState(() => _nonCompris = !_nonCompris);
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
        ] else if (!_loading || _items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _items.length <= 1 ? '${_items.length} conversation' : '${_items.length} conversations',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
            ),
          ),
      ],
    );
  }

  Widget _periodChip(String label, _Period p) => filterChip(
        label: label,
        icon: p == _Period.all ? Icons.calendar_month_outlined : null,
        selected: _period == p,
        onTap: () {
          setState(() => _period = p);
          _load();
        },
      );

  Widget _empty() {
    final filtered = _searchCtrl.text.trim().isNotEmpty || _status != null || _period != _Period.all || _nonCompris;
    return EmptyState(
      icon: filtered ? Icons.search_off_rounded : Icons.forum_outlined,
      title: filtered ? 'Aucune conversation trouvée' : 'Aucune conversation pour le moment',
      subtitle: filtered
          ? 'Essayez un autre mot (ex. « ch7al », « livraison ») ou retirez un filtre.'
          : 'Les échanges apparaîtront ici dès qu\u2019un client écrit au chatbot, '
              'par exemple « Ahla, 9adech el prix ? ».',
      action: filtered
          ? OutlinedButton.icon(
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _status = null;
                  _period = _Period.all;
                  _nonCompris = false;
                });
                _load();
              },
              icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Réinitialiser les filtres'),
            )
          : null,
    );
  }
}
