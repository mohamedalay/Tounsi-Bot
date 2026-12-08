import 'package:flutter/material.dart';

import '../models/intention.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/intention_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_widgets.dart';
import 'intention_form_screen.dart';

/// Module « Gestion des intentions et réponses » (liste, recherche, ajout, modification, suppression).
class IntentionsScreen extends StatefulWidget {
  const IntentionsScreen({super.key});

  @override
  State<IntentionsScreen> createState() => _IntentionsScreenState();
}

class _IntentionsScreenState extends State<IntentionsScreen> {
  final _searchCtrl = TextEditingController();
  List<Intention> _items = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int? _busyId; // intention en cours de suppression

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
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await IntentionService.list();
      if (!mounted) return;
      setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de charger les intentions.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(ApiException e) =>
      e.status == 403 ? 'Accès réservé aux administrateurs.' : e.message;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openForm([Intention? existing]) async {
    final saved = await Navigator.of(context).push<Intention>(
      MaterialPageRoute(builder: (_) => IntentionFormScreen(intention: existing)),
    );
    if (saved == null || !mounted) return;
    setState(() {
      final idx = _items.indexWhere((i) => i.id == saved.id);
      if (idx >= 0) {
        _items[idx] = saved;
      } else {
        _items.add(saved);
      }
    });
    _snack(existing == null ? 'Intention ajoutée ✅' : 'Intention modifiée ✅');
  }

  Future<void> _confirmDelete(Intention i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette intention ?'),
        content: Text(
          '« ${i.nom} » et ses ${i.motsCles.length} phrase(s) exemple(s) / '
          '${i.reponses.length} réponse(s) seront supprimées définitivement. '
          'Le chatbot ne reconnaîtra plus cette intention.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busyId = i.id);
    try {
      await IntentionService.delete(i.id);
      if (!mounted) return;
      setState(() => _items.removeWhere((x) => x.id == i.id));
      _snack('Intention supprimée');
    } on ApiException catch (e) {
      _snack(_friendly(e));
    } catch (_) {
      _snack('Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  List<Intention> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    bool has(String s) => s.toLowerCase().contains(q);
    return _items
        .where((i) =>
            has(i.nom) ||
            has(i.description ?? '') ||
            i.motsCles.any(has) ||
            i.reponses.any(has))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) return _restricted();

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, box) {
          final pad = box.maxWidth < 600 ? 16.0 : 28.0;
          final wide = box.maxWidth >= 640;
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(pad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Intentions & réponses',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    const SizedBox(height: 4),
                    const Text(
                      'Configurez ce que le chatbot comprend et les réponses qu\u2019il donne.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    if (wide)
                      Row(children: [
                        Expanded(child: _searchField()),
                        const SizedBox(width: 12),
                        _addButton(),
                      ])
                    else ...[
                      _searchField(),
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity, child: _addButton()),
                    ],
                    const SizedBox(height: 16),
                    ..._body(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _searchField() => TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _query = v),
        textInputAction: TextInputAction.search,
        decoration: appInput(
          'Rechercher une intention, une phrase, une réponse…',
          Icons.search_rounded,
          suffix: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                ),
        ),
      );

  Widget _addButton() => ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _loading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Ajouter une intention',
            style: TextStyle(fontWeight: FontWeight.w600)),
      );

  List<Widget> _body() {
    if (_loading && _items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    final widgets = <Widget>[];
    if (_error != null) {
      widgets
        ..add(ErrorBanner(message: _error!, onRetry: _load))
        ..add(const SizedBox(height: 14));
    }
    if (_items.isEmpty) {
      if (_error == null) {
        widgets.add(_infoCard(
          icon: Icons.psychology_alt_outlined,
          title: 'Aucune intention',
          text: 'Ajoutez votre première intention pour apprendre au chatbot à reconnaître '
              'les questions de vos clients.',
        ));
      }
      return widgets;
    }

    final list = _filtered;
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        _query.trim().isEmpty
            ? '${_items.length} intention${_items.length > 1 ? 's' : ''}'
            : '${list.length} résultat${list.length > 1 ? 's' : ''} sur ${_items.length}',
        style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
      ),
    ));

    if (list.isEmpty) {
      widgets.add(_infoCard(
        icon: Icons.search_off_rounded,
        title: 'Aucun résultat',
        text: 'Aucune intention ne correspond à « ${_query.trim()} ».',
      ));
      return widgets;
    }

    for (final i in list) {
      widgets
        ..add(_IntentionCard(
          key: ValueKey(i.id),
          intention: i,
          busy: _busyId == i.id,
          onEdit: () => _openForm(i),
          onDelete: () => _confirmDelete(i),
        ))
        ..add(const SizedBox(height: 12));
    }
    return widgets;
  }

  Widget _infoCard({required IconData icon, required String title, required String text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.blue),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 6),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _restricted() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: _infoCard(
            icon: Icons.lock_outline_rounded,
            title: 'Accès réservé aux administrateurs',
            text: 'La gestion des intentions et des réponses est réservée au compte '
                'administrateur (commerçant).',
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte d'une intention
// ---------------------------------------------------------------------------

class _IntentionCard extends StatefulWidget {
  final Intention intention;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _IntentionCard({
    super.key,
    required this.intention,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_IntentionCard> createState() => _IntentionCardState();
}

class _IntentionCardState extends State<_IntentionCard> {
  static const _collapsedChips = 4;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final i = widget.intention;
    final hasMore = i.motsCles.length > _collapsedChips ||
        i.reponses.length > 1 ||
        (i.reponses.isNotEmpty && i.reponses.first.length > 90);

    final shownChips = _expanded ? i.motsCles : i.motsCles.take(_collapsedChips).toList();
    final hiddenChips = i.motsCles.length - shownChips.length;
    final shownReponses = _expanded ? i.reponses : i.reponses.take(1).toList();
    final hiddenReponses = i.reponses.length - shownReponses.length;

    return Opacity(
      opacity: i.active ? 1 : 0.7,
      child: Container(
        decoration: cardDecoration(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: hasMore ? () => setState(() => _expanded = !_expanded) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(i.nom,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy)),
                                  if (!i.active)
                                    const StatusPill(text: 'Désactivée', color: AppColors.muted),
                                  if (i.isFallback)
                                    const StatusPill(
                                        text: 'Réponse par défaut', color: AppColors.blue),
                                ],
                              ),
                              if (i.description != null) ...[
                                const SizedBox(height: 4),
                                Text(i.description!,
                                    style: const TextStyle(
                                        fontSize: 13, height: 1.35, color: AppColors.muted)),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (widget.busy)
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.5)),
                        )
                      else ...[
                        IconButton(
                          tooltip: 'Modifier',
                          icon: const Icon(Icons.edit_outlined, color: AppColors.blue),
                          onPressed: widget.onEdit,
                        ),
                        if (!i.isFallback)
                          IconButton(
                            tooltip: 'Supprimer',
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                            onPressed: widget.onDelete,
                          ),
                      ],
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        if (i.motsCles.isNotEmpty) ...[
                          const _Label('Phrases exemples'),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final m in shownChips) _PhraseChip(m),
                              if (hiddenChips > 0) _PhraseChip('+$hiddenChips', muted: true),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ] else if (i.isFallback) ...[
                          const Text(
                            'Utilisée quand le chatbot ne comprend pas le message du client.',
                            style: TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _Label('Réponse${i.reponses.length > 1 ? 's' : ''} '
                            '(${i.reponses.length})'),
                        const SizedBox(height: 6),
                        for (final r in shownReponses) _ResponseBox(r, expanded: _expanded),
                        if (hiddenReponses > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '+ $hiddenReponses autre${hiddenReponses > 1 ? 's' : ''} réponse'
                              '${hiddenReponses > 1 ? 's' : ''}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ),
                        if (hasMore)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_expanded ? 'Voir moins' : 'Voir tout',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.blue)),
                                  Icon(
                                    _expanded
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                    size: 18,
                                    color: AppColors.blue,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: AppColors.muted),
      );
}

class _PhraseChip extends StatelessWidget {
  final String text;
  final bool muted;
  const _PhraseChip(this.text, {this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: muted ? AppColors.field : AppColors.skyBg,
        borderRadius: BorderRadius.circular(20),
        border: muted ? Border.all(color: AppColors.border) : null,
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12.5,
              color: muted ? AppColors.muted : AppColors.navy,
              fontWeight: muted ? FontWeight.w700 : FontWeight.w500)),
    );
  }
}

class _ResponseBox extends StatelessWidget {
  final String text;
  final bool expanded;
  const _ResponseBox(this.text, {required this.expanded});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.smart_toy_outlined, size: 16, color: AppColors.muted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: expanded ? null : 2,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.navy),
            ),
          ),
        ],
      ),
    );
  }
}
