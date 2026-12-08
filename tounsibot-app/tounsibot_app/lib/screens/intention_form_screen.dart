import 'package:flutter/material.dart';

import '../models/intention.dart';
import '../services/api_client.dart';
import '../services/intention_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';

/// Formulaire d'ajout (intention == null) ou de modification d'une intention.
/// Se ferme avec l'intention enregistrée (Navigator.pop(intention)) ou null si annulé.
class IntentionFormScreen extends StatefulWidget {
  final Intention? intention;
  const IntentionFormScreen({super.key, this.intention});

  @override
  State<IntentionFormScreen> createState() => _IntentionFormScreenState();
}

class _IntentionFormScreenState extends State<IntentionFormScreen> {
  // Limites identiques à celles du backend (AdminServiceImpl).
  static const _maxNom = 80;
  static const _maxDescription = 500;
  static const _maxPhrase = 100;
  static const _maxReponse = 1000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomCtrl;
  late final TextEditingController _descCtrl;
  final _phraseCtrl = TextEditingController();
  final _phraseFocus = FocusNode();

  final List<String> _phrases = [];
  final List<TextEditingController> _responseCtrls = [];
  bool _active = true;
  bool _saving = false;

  String? _phraseError; // erreur sous le champ de saisie d'une phrase
  String? _phrasesError; // « Ajoutez au moins une phrase exemple. »
  String? _responsesError;
  String? _formError; // erreur renvoyée par le serveur

  bool get _editing => widget.intention != null;
  bool get _isFallback => widget.intention?.isFallback ?? false;

  @override
  void initState() {
    super.initState();
    final i = widget.intention;
    _nomCtrl = TextEditingController(text: i?.nom ?? '');
    _descCtrl = TextEditingController(text: i?.description ?? '');
    _active = i?.active ?? true;
    _phrases.addAll(i?.motsCles ?? const []);
    for (final r in i?.reponses ?? const <String>[]) {
      _responseCtrls.add(TextEditingController(text: r));
    }
    if (_responseCtrls.isEmpty) _responseCtrls.add(TextEditingController());
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _descCtrl.dispose();
    _phraseCtrl.dispose();
    _phraseFocus.dispose();
    for (final c in _responseCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  // ----- phrases exemples -----

  bool _addPhrase({bool refocus = true}) {
    final t = _phraseCtrl.text.trim();
    if (t.isEmpty) return true;
    if (t.length > _maxPhrase) {
      setState(() => _phraseError = 'Maximum $_maxPhrase caractères.');
      return false;
    }
    final exists = _phrases.any((p) => p.toLowerCase() == t.toLowerCase());
    setState(() {
      if (!exists) _phrases.add(t);
      _phraseError = null;
      _phrasesError = null;
    });
    _phraseCtrl.clear();
    if (refocus) _phraseFocus.requestFocus();
    return true;
  }

  // ----- réponses -----

  void _addResponse() {
    setState(() {
      _responseCtrls.add(TextEditingController());
      _responsesError = null;
    });
  }

  void _removeResponse(TextEditingController c) {
    setState(() => _responseCtrls.remove(c));
    // On libère le contrôleur après la reconstruction (le TextField l'écoute encore pendant ce frame).
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
  }

  // ----- enregistrement -----

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_addPhrase(refocus: false)) return; // ajoute la phrase en cours de saisie, s'il y en a une

    final formOk = _formKey.currentState!.validate();
    final reponses = <String>{
      for (final c in _responseCtrls)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    }.toList();

    final phrasesErr = (!_isFallback && _phrases.isEmpty)
        ? 'Ajoutez au moins une phrase exemple.'
        : null;
    final responsesErr = reponses.isEmpty ? 'Ajoutez au moins une réponse.' : null;
    setState(() {
      _phrasesError = phrasesErr;
      _responsesError = responsesErr;
      _formError = null;
    });
    if (!formOk || phrasesErr != null || responsesErr != null) return;

    setState(() => _saving = true);
    try {
      final input = IntentionInput(
        nom: _nomCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        active: _active,
        motsCles: List.of(_phrases),
        reponses: reponses,
      );
      final saved = _editing
          ? await IntentionService.update(widget.intention!.id, input)
          : await IntentionService.create(input);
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

  // ----- interface -----

  InputDecoration _deco(String hint, {String? error}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted),
      errorText: error,
      filled: true,
      fillColor: AppColors.field,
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
        title: Text(_editing ? 'Modifier l\u2019intention' : 'Nouvelle intention'),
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
                    _section(
                      title: 'Informations',
                      children: [
                        TextFormField(
                          controller: _nomCtrl,
                          maxLength: _maxNom,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: _deco('Nom de l\u2019intention (ex : Prix)')
                              .copyWith(counterText: ''),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Entrez le nom de l\u2019intention'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descCtrl,
                          maxLength: _maxDescription,
                          minLines: 2,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _deco('Description (facultatif)'),
                        ),
                        if (!_isFallback)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            activeThumbColor: AppColors.blue,
                            title: const Text('Intention active',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, color: AppColors.navy)),
                            subtitle: const Text(
                                'Si elle est désactivée, le chatbot ne la reconnaît plus.',
                                style: TextStyle(fontSize: 12, color: AppColors.muted)),
                            value: _active,
                            onChanged: (v) => setState(() => _active = v),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_isFallback)
                      _section(
                        title: 'Réponse par défaut',
                        subtitle:
                            'Cette intention est utilisée quand le chatbot ne comprend pas le '
                            'message du client. Elle n\u2019a pas besoin de phrases exemples '
                            'et ne peut pas être supprimée.',
                        children: const [],
                      )
                    else
                      _phrasesSection(),
                    const SizedBox(height: 14),
                    _responsesSection(),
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
                      label: _editing ? 'Enregistrer les modifications' : 'Ajouter l\u2019intention',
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

  Widget _phrasesSection() {
    return _section(
      title: 'Phrases exemples',
      subtitle: 'Ce que le client peut écrire, en derja, arabizi ou français '
          '(ex : « Aslema », « 9adech soumha », « Fama stock »). Le chatbot reconnaît '
          'l\u2019intention quand le message contient l\u2019une de ces phrases.',
      children: [
        TextField(
          controller: _phraseCtrl,
          focusNode: _phraseFocus,
          maxLength: _maxPhrase,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _addPhrase(),
          onChanged: (_) {
            if (_phraseError != null) setState(() => _phraseError = null);
          },
          decoration: _deco('Écrire une phrase puis appuyer sur +', error: _phraseError)
              .copyWith(
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Ajouter la phrase',
              icon: const Icon(Icons.add_circle_rounded, color: AppColors.blue),
              onPressed: _addPhrase,
            ),
          ),
        ),
        if (_phrases.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final p in _phrases)
                Chip(
                  label: Text(p),
                  labelStyle: const TextStyle(fontSize: 13, color: AppColors.navy),
                  backgroundColor: AppColors.skyBg,
                  side: BorderSide.none,
                  deleteIconColor: AppColors.navy,
                  onDeleted: () => setState(() => _phrases.remove(p)),
                ),
            ],
          ),
        ],
        if (_phrasesError != null) _errorText(_phrasesError!),
      ],
    );
  }

  Widget _responsesSection() {
    return _section(
      title: 'Réponses',
      subtitle: 'Ce que le chatbot répond. Avec plusieurs réponses, il en choisit une au hasard.',
      children: [
        for (var n = 0; n < _responseCtrls.length; n++)
          Padding(
            key: ObjectKey(_responseCtrls[n]),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _responseCtrls[n],
                    maxLength: _maxReponse,
                    minLines: 2,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_responsesError != null) setState(() => _responsesError = null);
                    },
                    decoration: _deco('Réponse ${n + 1}'),
                  ),
                ),
                if (_responseCtrls.length > 1)
                  IconButton(
                    tooltip: 'Supprimer cette réponse',
                    icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.red),
                    onPressed: () => _removeResponse(_responseCtrls[n]),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addResponse,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Ajouter une réponse'),
          ),
        ),
        if (_responsesError != null) _errorText(_responsesError!),
      ],
    );
  }

  Widget _errorText(String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.red)),
      );

  Widget _section({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted)),
          ],
          if (children.isNotEmpty) const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
