import 'package:flutter/material.dart';

import '../models/parametres.dart';
import '../services/api_client.dart';
import '../services/parametres_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';

/// Module « Paramètres » (ADMIN) : mode de réponse, notifications, sécurité.
class ParametresScreen extends StatefulWidget {
  /// Appelé après un enregistrement réussi (le menu rafraîchit son badge).
  final VoidCallback? onSaved;
  const ParametresScreen({super.key, this.onSaved});

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen> {
  Parametres? _p;
  bool _loading = true;
  bool _saving = false;
  String? _error;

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
      final p = await ParametresService.get();
      if (mounted) setState(() => _p = p);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de charger les paramètres.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Enregistre tout de suite ; en cas d'erreur, on revient à la valeur précédente.
  Future<void> _save(Parametres next) async {
    final old = _p;
    setState(() {
      _p = next;
      _saving = true;
    });
    try {
      final saved = await ParametresService.update(next);
      if (!mounted) return;
      setState(() => _p = saved);
      widget.onSaved?.call();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Paramètres enregistrés ✅')));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _p = old);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return LayoutBuilder(builder: (context, c) {
      final pad = c.maxWidth < 600 ? 16.0 : 28.0;
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Paramètres du système',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 16),
                if (_error != null) ErrorBanner(message: _error!, onRetry: _load),
                if (_loading && p == null)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (p != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Section('Mode de réponse'),
                        _ModeTile(
                          label: 'Automatique',
                          caption: 'Le chatbot répond seul aux clients.',
                          selected: p.modeReponse == Parametres.modeAutomatique,
                          onTap: _saving
                              ? null
                              : () => _save(p.copyWith(modeReponse: Parametres.modeAutomatique)),
                        ),
                        _ModeTile(
                          label: 'Avec agent humain',
                          caption:
                              'Chaque nouvelle conversation est confiée à un agent (Espace agent).',
                          selected: p.modeReponse == Parametres.modeAgentHumain,
                          onTap: _saving
                              ? null
                              : () => _save(p.copyWith(modeReponse: Parametres.modeAgentHumain)),
                        ),
                        const Divider(height: 32),
                        const _Section('Notifications'),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Activer les notifications',
                                style: TextStyle(fontSize: 15, color: AppColors.navy),
                              ),
                            ),
                            Switch(
                              value: p.notifications,
                              activeTrackColor: AppColors.blue,
                              onChanged:
                                  _saving ? null : (v) => _save(p.copyWith(notifications: v)),
                            ),
                          ],
                        ),
                        const Text(
                          'Affiche le nombre de conversations en attente sur « Espace agent » dans le menu.',
                          style: TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        const Divider(height: 32),
                        const _Section('Sécurité'),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.navy,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => showChangePasswordDialog(context),
                          icon: const Icon(Icons.lock_outline_rounded, size: 18),
                          label: const Text('Changer mot de passe'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
      );
}

class _ModeTile extends StatelessWidget {
  final String label;
  final String caption;
  final bool selected;
  final VoidCallback? onTap;
  const _ModeTile({
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppColors.blue : AppColors.muted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.navy)),
                  Text(caption, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Boîte de dialogue « Changer mot de passe » (utilisée aussi depuis « Mon profil »).
Future<void> showChangePasswordDialog(BuildContext context) {
  return showDialog<void>(context: context, builder: (_) => const _ChangePasswordDialog());
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _ancien = TextEditingController();
  final _nouveau = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _ancien.dispose();
    _nouveau.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ParametresService.changerMotDePasse(_ancien.text, _nouveau.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Mot de passe modifié ✅')));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: AppColors.muted),
      onPressed: () => setState(() => _hide = !_hide),
    );
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Changer mot de passe',
          style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 380,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _ancien,
                  obscureText: _hide,
                  decoration: appInput('Mot de passe actuel', Icons.lock_outline, suffix: eye),
                  validator: (v) => (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nouveau,
                  obscureText: _hide,
                  decoration: appInput('Nouveau mot de passe', Icons.lock_reset_rounded),
                  validator: (v) =>
                      (v == null || v.length < 6) ? '6 caractères minimum' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirm,
                  obscureText: _hide,
                  decoration: appInput('Confirmer le mot de passe', Icons.lock_reset_rounded),
                  validator: (v) =>
                      v != _nouveau.text ? 'Les mots de passe ne correspondent pas' : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        SizedBox(
          width: 150,
          child: RedButton(label: 'Enregistrer', loading: _busy, onPressed: _submit),
        ),
      ],
    );
  }
}
