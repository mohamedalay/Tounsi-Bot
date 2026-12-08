import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AuthScaffold extends StatelessWidget {
  final String subtitle;
  final List<Widget> children;

  const AuthScaffold({super.key, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.skyBg, Colors.white],
            stops: [0, 0.45],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Image.asset('assets/images/bot_avatar.png', width: 110, height: 110),
                    const SizedBox(height: 8),
                    const BrandText(size: 32),
                    const SizedBox(height: 10),
                    Text(subtitle, style: const TextStyle(fontSize: 16, color: AppColors.navy)),
                    const SizedBox(height: 26),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandText extends StatelessWidget {
  final double size;
  const BrandText({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(children: [
        TextSpan(text: 'Tounsi ', style: TextStyle(color: AppColors.navy)),
        TextSpan(text: 'Bot', style: TextStyle(color: AppColors.red)),
      ]),
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
    );
  }
}

class RedButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const RedButton({super.key, required this.label, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
            : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
