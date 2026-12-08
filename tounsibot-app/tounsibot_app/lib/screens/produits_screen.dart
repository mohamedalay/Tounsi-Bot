import 'package:flutter/material.dart';

import '../models/produit.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/produit_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_widgets.dart';
import 'produit_form_screen.dart';

const _kOk = Color(0xFF2E9B5B);
const _kLow = Color(0xFFD98A00);
const _kOut = AppColors.red;

Color _statusColor(StockStatus s) => switch (s) {
      StockStatus.enStock => _kOk,
      StockStatus.stockFaible => _kLow,
      StockStatus.rupture => _kOut,
    };

/// Module « Gestion des produits et des prix » : catalogue, stock, recherche, filtres, CRUD.
class ProduitsScreen extends StatefulWidget {
  const ProduitsScreen({super.key});

  @override
  State<ProduitsScreen> createState() => _ProduitsScreenState();
}

class _ProduitsScreenState extends State<ProduitsScreen> {
  final _searchCtrl = TextEditingController();
  List<Produit> _items = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  String? _category; // null = toutes
  StockStatus? _status; // null = tous
  int? _busyId;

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
      final list = await ProduitService.list();
      if (!mounted) return;
      setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de charger les produits.');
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

  /// Catégories distinctes (sans tenir compte de la casse), triées.
  List<String> get _categories {
    final map = <String, String>{};
    for (final p in _items) {
      final c = p.categorie;
      if (c != null) map.putIfAbsent(c.toLowerCase(), () => c);
    }
    final list = map.values.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  int _count(StockStatus s) => _items.where((p) => p.statut == s).length;

  List<Produit> get _filtered {
    final q = _query.trim().toLowerCase();
    final cat = _category?.toLowerCase();
    return _items.where((p) {
      if (cat != null && p.categorie?.toLowerCase() != cat) return false;
      if (_status != null && p.statut != _status) return false;
      if (q.isEmpty) return true;
      return p.nom.toLowerCase().contains(q) ||
          (p.description ?? '').toLowerCase().contains(q) ||
          (p.categorie ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openForm([Produit? existing]) async {
    final saved = await Navigator.of(context).push<Produit>(
      MaterialPageRoute(
        builder: (_) => ProduitFormScreen(produit: existing, categories: _categories),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() {
      final idx = _items.indexWhere((p) => p.id == saved.id);
      if (idx >= 0) {
        _items[idx] = saved;
      } else {
        _items.insert(0, saved);
      }
    });
    _snack(existing == null ? 'Produit ajouté ✅' : 'Produit modifié ✅');
  }

  Future<void> _confirmDelete(Produit p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce produit ?'),
        content: Text(
          '« ${p.nom} » sera supprimé définitivement du catalogue. '
          'Le chatbot ne pourra plus l\u2019indiquer aux clients.',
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

    setState(() => _busyId = p.id);
    try {
      await ProduitService.delete(p.id);
      if (!mounted) return;
      setState(() => _items.removeWhere((x) => x.id == p.id));
      _snack('Produit supprimé');
    } on ApiException catch (e) {
      _snack(_friendly(e));
    } catch (_) {
      _snack('Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) return _restricted();

    // Si la catégorie filtrée a disparu (produit supprimé / renommé), on revient à « toutes ».
    final categories = _categories;
    if (_category != null && !categories.any((c) => c.toLowerCase() == _category!.toLowerCase())) {
      _category = null;
    }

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
                    const Text('Produits & prix',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    const SizedBox(height: 4),
                    const Text(
                      'Le chatbot utilise ce catalogue pour répondre aux questions des clients '
                      'sur les prix et la disponibilité.',
                      style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.muted),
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
                    if (_items.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _stockTiles(),
                      if (categories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _categoryChips(categories),
                      ],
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
          'Rechercher un produit…',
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
        label: const Text('Ajouter un produit', style: TextStyle(fontWeight: FontWeight.w600)),
      );

  /// Trois tuiles : en stock / stock faible / rupture. Un appui filtre la liste (re-appui : annule).
  Widget _stockTiles() {
    Widget tile(StockStatus s, IconData icon, String label) => Expanded(
          child: _StatusTile(
            icon: icon,
            color: _statusColor(s),
            label: label,
            count: _count(s),
            selected: _status == s,
            onTap: () => setState(() => _status = _status == s ? null : s),
          ),
        );
    return Row(
      children: [
        tile(StockStatus.enStock, Icons.check_circle_outline_rounded, 'En stock'),
        const SizedBox(width: 10),
        tile(StockStatus.stockFaible, Icons.warning_amber_rounded, 'Stock faible'),
        const SizedBox(width: 10),
        tile(StockStatus.rupture, Icons.remove_shopping_cart_outlined, 'Rupture'),
      ],
    );
  }

  Widget _categoryChips(List<String> categories) {
    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onTap(),
            selectedColor: AppColors.blue,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.border),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.navy,
            ),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('Toutes', _category == null, () => setState(() => _category = null)),
          for (final c in categories)
            chip(c, _category?.toLowerCase() == c.toLowerCase(),
                () => setState(() => _category = _category?.toLowerCase() == c.toLowerCase() ? null : c)),
        ],
      ),
    );
  }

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
          icon: Icons.inventory_2_outlined,
          title: 'Aucun produit',
          text: 'Ajoutez votre premier produit : le chatbot pourra alors indiquer son prix '
              'et sa disponibilité à vos clients.',
        ));
      }
      return widgets;
    }

    final list = _filtered;
    final filtering = _query.trim().isNotEmpty || _category != null || _status != null;
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        filtering
            ? '${list.length} résultat${list.length > 1 ? 's' : ''} sur ${_items.length}'
            : '${_items.length} produit${_items.length > 1 ? 's' : ''}',
        style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
      ),
    ));

    if (list.isEmpty) {
      widgets.add(_infoCard(
        icon: Icons.search_off_rounded,
        title: 'Aucun résultat',
        text: 'Aucun produit ne correspond à votre recherche ou à vos filtres.',
      ));
      return widgets;
    }

    for (final p in list) {
      widgets
        ..add(_ProduitCard(
          key: ValueKey(p.id),
          produit: p,
          busy: _busyId == p.id,
          onEdit: () => _openForm(p),
          onDelete: () => _confirmDelete(p),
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
            text: 'La gestion des produits et des prix est réservée au compte '
                'administrateur (commerçant).',
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tuile de statut de stock (compteur + filtre)
// ---------------------------------------------------------------------------

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _StatusTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.08) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 8),
              Text('$count',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte produit
// ---------------------------------------------------------------------------

class _ProduitCard extends StatelessWidget {
  final Produit produit;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProduitCard({
    super.key,
    required this.produit,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = produit;
    final color = _statusColor(p.statut);
    final stockText = switch (p.statut) {
      StockStatus.enStock => '${p.stock} en stock',
      StockStatus.stockFaible => 'Stock faible : ${p.stock}',
      StockStatus.rupture => 'Rupture de stock',
    };
    final icon = switch (p.statut) {
      StockStatus.enStock => Icons.check_circle_rounded,
      StockStatus.stockFaible => Icons.warning_amber_rounded,
      StockStatus.rupture => Icons.cancel_rounded,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProduitImage(url: p.imageUrl, size: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.navy)),
                if (p.categorie != null) ...[
                  const SizedBox(height: 2),
                  Text(p.categorie!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
                const SizedBox(height: 4),
                Text(formatDt(p.prix),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.blue)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(stockText,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
            )
          else
            Column(
              children: [
                IconButton(
                  tooltip: 'Modifier',
                  icon: const Icon(Icons.edit_outlined, color: AppColors.blue),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                  onPressed: onDelete,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Image réseau d'un produit, avec une icône de remplacement (absente, en chargement ou en erreur).
class ProduitImage extends StatelessWidget {
  final String? url;
  final double size;
  const ProduitImage({super.key, required this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    Widget placeholder([Widget? child]) => Container(
          width: size,
          height: size,
          color: AppColors.skyBg,
          alignment: Alignment.center,
          child: child ??
              Icon(Icons.inventory_2_outlined, size: size * 0.4, color: AppColors.blue),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url == null
          ? placeholder()
          : Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder(),
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : placeholder(const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))),
            ),
    );
  }
}
