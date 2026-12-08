import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/produit.dart';
import '../services/api_client.dart';
import '../services/produit_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';
import 'produits_screen.dart' show ProduitImage;

/// Formulaire d'ajout (produit == null) ou de modification d'un produit.
/// Se ferme avec le produit enregistré (Navigator.pop(produit)) ou null si annulé.
class ProduitFormScreen extends StatefulWidget {
  final Produit? produit;

  /// Catégories déjà utilisées : proposées en un appui pour éviter les variantes (« Mode » / « mode »).
  final List<String> categories;

  const ProduitFormScreen({super.key, this.produit, this.categories = const []});

  @override
  State<ProduitFormScreen> createState() => _ProduitFormScreenState();
}

class _ProduitFormScreenState extends State<ProduitFormScreen> {
  // Limites identiques à celles du backend (ProduitServiceImpl).
  static const _maxNom = 120;
  static const _maxDescription = 1000;
  static const _maxCategorie = 60;
  static const _maxImageUrl = 500;
  static const _maxPrix = 1000000.0;
  static const _maxStock = 1000000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _prixCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _catCtrl;
  late final TextEditingController _imageCtrl;

  Timer? _previewTimer;
  String? _previewUrl; // URL valide affichée en aperçu (mise à jour après une courte pause de saisie)
  bool _saving = false;
  String? _formError;

  bool get _editing => widget.produit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produit;
    _nomCtrl = TextEditingController(text: p?.nom ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _prixCtrl = TextEditingController(text: p == null ? '' : _plain(p.prix));
    _stockCtrl = TextEditingController(text: p == null ? '' : '${p.stock}');
    _catCtrl = TextEditingController(text: p?.categorie ?? '');
    _imageCtrl = TextEditingController(text: p?.imageUrl ?? '');
    _previewUrl = _validUrl(_imageCtrl.text);
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _nomCtrl.dispose();
    _descCtrl.dispose();
    _prixCtrl.dispose();
    _stockCtrl.dispose();
    _catCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  /// 35.0 -> "35" ; 12.5 -> "12,5" (valeur de départ du champ prix).
  static String _plain(double v) =>
      v.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '').replaceAll('.', ',');

  static double? _parsePrix(String s) => double.tryParse(s.trim().replaceAll(',', '.').replaceAll(' ', ''));

  static String? _validUrl(String s) {
    final t = s.trim();
    final uri = Uri.tryParse(t);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return null;
    }
    return t;
  }

  void _onImageChanged(String _) {
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _previewUrl = _validUrl(_imageCtrl.text));
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final input = ProduitInput(
        nom: _nomCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        prix: _parsePrix(_prixCtrl.text)!,
        stock: int.parse(_stockCtrl.text.trim()),
        categorie: _catCtrl.text.trim(),
        imageUrl: _imageCtrl.text.trim(),
      );
      final saved = _editing
          ? await ProduitService.update(widget.produit!.id, input)
          : await ProduitService.create(input);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _formError =
            e.status == 403 ? 'Accès réservé aux administrateurs.' : e.message);
      }
    } catch (_) {
      if (mounted) setState(() => _formError = 'Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _deco(String label, {String? hint, String? suffixText}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffixText,
      hintStyle: const TextStyle(color: AppColors.muted),
      filled: true,
      fillColor: AppColors.field,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.blue),
      errorBorder: border(AppColors.red),
      focusedErrorBorder: border(AppColors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPageBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        iconTheme: const IconThemeData(color: AppColors.navy),
        title: Text(_editing ? 'Modifier le produit' : 'Nouveau produit'),
        titleTextStyle: const TextStyle(
            color: AppColors.navy, fontSize: 18, fontWeight: FontWeight.w700),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _section('Informations', [
                      TextFormField(
                        controller: _nomCtrl,
                        maxLength: _maxNom,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: _deco('Nom du produit *', hint: 'ex : T-shirt coton'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Entrez le nom du produit' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descCtrl,
                        maxLength: _maxDescription,
                        minLines: 2,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _deco('Description', hint: 'Facultatif'),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    _section('Prix et stock', [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _prixCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                              ],
                              textInputAction: TextInputAction.next,
                              decoration: _deco('Prix *', suffixText: 'DT'),
                              validator: (v) {
                                final n = _parsePrix(v ?? '');
                                if (n == null) return 'Prix invalide';
                                if (n <= 0) return 'Doit être > 0';
                                if (n > _maxPrix) return 'Prix trop élevé';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stockCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              maxLength: 7,
                              decoration: _deco('Quantité *', suffixText: 'en stock'),
                              validator: (v) {
                                final n = int.tryParse((v ?? '').trim());
                                if (n == null) return 'Quantité invalide';
                                if (n > _maxStock) return 'Trop élevée';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Une quantité de 0 = rupture de stock (le chatbot indiquera que le produit '
                        'est indisponible). Jusqu\u2019à ${Produit.seuilStockFaible} : stock faible.',
                        style: TextStyle(fontSize: 12, height: 1.35, color: AppColors.muted),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    _section('Catégorie', [
                      TextFormField(
                        controller: _catCtrl,
                        maxLength: _maxCategorie,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _deco('Catégorie', hint: 'ex : Mode (facultatif)'),
                      ),
                      if (widget.categories.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final c in widget.categories)
                              ActionChip(
                                label: Text(c),
                                backgroundColor: AppColors.skyBg,
                                side: BorderSide.none,
                                labelStyle:
                                    const TextStyle(fontSize: 13, color: AppColors.navy),
                                onPressed: () => setState(() => _catCtrl.text = c),
                              ),
                          ],
                        ),
                      ],
                    ]),
                    const SizedBox(height: 14),
                    _section('Image', [
                      TextFormField(
                        controller: _imageCtrl,
                        maxLength: _maxImageUrl,
                        keyboardType: TextInputType.url,
                        onChanged: _onImageChanged,
                        decoration: _deco('Adresse de l\u2019image (URL)',
                            hint: 'https://…  (facultatif)'),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isEmpty) return null;
                          return _validUrl(t) == null
                              ? 'L\u2019adresse doit commencer par http:// ou https://'
                              : null;
                        },
                      ),
                      if (_previewUrl != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ProduitImage(url: _previewUrl, size: 88),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Aperçu. Si l\u2019image ne s\u2019affiche pas, vérifiez que le lien '
                                'ouvre bien une image dans le navigateur.',
                                style: TextStyle(
                                    fontSize: 12, height: 1.35, color: AppColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ]),
                    const SizedBox(height: 18),
                    if (_formError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.red.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppColors.red, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(_formError!,
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.navy)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    RedButton(
                      label: _editing ? 'Enregistrer les modifications' : 'Ajouter le produit',
                      loading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
