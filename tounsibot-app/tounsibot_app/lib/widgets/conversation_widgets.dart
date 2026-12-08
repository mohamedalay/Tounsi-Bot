import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/conversation_models.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'dashboard_widgets.dart';

const kAmber = Color(0xFFD98A00);

// ---------------------------------------------------------------------------
// Badge de statut
// ---------------------------------------------------------------------------

class StatusBadge extends StatelessWidget {
  final ConvStatus status;
  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 13, color: status.color),
          const SizedBox(width: 4),
          Text(status.label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: status.color)),
        ],
      ),
    );
  }
}

/// Puce de filtre (même style que les filtres de la page Produits).
Widget filterChip({
  required String label,
  required bool selected,
  required VoidCallback onTap,
  IconData? icon,
  Color? color,
}) {
  final c = color ?? AppColors.blue;
  return Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      avatar: icon == null ? null : Icon(icon, size: 16, color: selected ? Colors.white : c),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: c,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.navy,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Carte de conversation (liste)
// ---------------------------------------------------------------------------

class ConvCard extends StatelessWidget {
  final ConvItem item;
  final VoidCallback onTap;
  final bool showClientEmail;

  const ConvCard({super.key, required this.item, required this.onTap, this.showClientEmail = false});

  String get _preview {
    final t = item.dernierMessage;
    if (t == null || t.trim().isEmpty) return item.titre;
    switch (item.dernierEmetteur) {
      case Sender.bot:
        return 'Chatbot : $t';
      case Sender.agent:
        return 'Agent : $t';
      default:
        return t;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = item.statut;
    final initial = item.clientNom.isNotEmpty ? item.clientNom.substring(0, 1).toUpperCase() : '?';
    return Container(
      decoration: cardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: s.color.withValues(alpha: 0.14),
                      child: Text(initial,
                          style: TextStyle(color: s.color, fontWeight: FontWeight.w800, fontSize: 17)),
                    ),
                    if (item.nonLu)
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: AppColors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.clientNom,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: item.nonLu ? FontWeight.w800 : FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatShort(item.dateDernierMessage),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: item.nonLu ? FontWeight.w700 : FontWeight.w400,
                                color: item.nonLu ? AppColors.red : AppColors.muted,
                              )),
                        ],
                      ),
                      if (showClientEmail && (item.clientEmail ?? '').isNotEmpty)
                        Text(item.clientEmail!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(
                        _preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: item.nonLu ? AppColors.navy : AppColors.muted,
                          fontWeight: item.nonLu ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(s),
                          if (item.necessiteAgent)
                            const StatusPill(text: 'Agent requis', color: AppColors.red),
                          if (item.nbNonCompris > 0)
                            StatusPill(
                                text: '${item.nbNonCompris} non compris', color: kAmber),
                          Text('${item.nbMessages} msg',
                              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                          if ((item.agentNom ?? '').isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.support_agent_rounded,
                                    size: 13, color: AppColors.muted),
                                const SizedBox(width: 3),
                                Text(item.agentNom!,
                                    style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, top: 10),
                  child: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bulles de discussion : client / chatbot / agent
// ---------------------------------------------------------------------------

class ChatBubble extends StatelessWidget {
  final ConvMessage m;
  const ChatBubble({super.key, required this.m});

  @override
  Widget build(BuildContext context) {
    final client = m.sender == Sender.client;
    final agent = m.sender == Sender.agent;
    final warn = m.unrecognized;

    final bg = client ? Colors.white : (agent ? AppColors.blue : AppColors.bubbleUser);
    final fg = agent ? Colors.white : AppColors.navy;
    final labelColor = agent ? Colors.white70 : (client ? AppColors.muted : AppColors.blue);
    final who = client
        ? 'Client'
        : (agent
            ? ((m.agentNom ?? '').isNotEmpty ? 'Agent · ${m.agentNom}' : 'Agent')
            : 'Chatbot');
    final maxW = math.min(MediaQuery.sizeOf(context).width * 0.74, 460.0);

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxW),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(client ? 4 : 16),
          bottomRight: Radius.circular(client ? 16 : 4),
        ),
        border: Border.all(
          color: warn ? kAmber : (client ? AppColors.border : Colors.transparent),
          width: warn ? 1.6 : 1,
        ),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(who, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: labelColor)),
          const SizedBox(height: 3),
          Text(m.texte, style: TextStyle(fontSize: 14.5, height: 1.35, color: fg)),
          if (warn) ...[
            const SizedBox(height: 6),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.help_outline_rounded, size: 14, color: kAmber),
                SizedBox(width: 4),
                Flexible(
                  child: Text('Non compris par le chatbot',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kAmber)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 3),
          Align(
            alignment: Alignment.centerRight,
            child: Text(formatHour(m.time),
                style: TextStyle(fontSize: 10.5, color: agent ? Colors.white70 : AppColors.muted)),
          ),
        ],
      ),
    );

    final avatar = switch (m.sender) {
      Sender.client => const CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.skyBg,
          child: Icon(Icons.person_outline_rounded, size: 17, color: AppColors.blue),
        ),
      Sender.bot => ClipOval(
          child: Image.asset('assets/images/bot_avatar.png', width: 28, height: 28),
        ),
      Sender.agent => const CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.navy,
          child: Icon(Icons.support_agent_rounded, size: 16, color: Colors.white),
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: client ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: client
            ? [avatar, const SizedBox(width: 8), Flexible(child: bubble)]
            : [Flexible(child: bubble), const SizedBox(width: 8), avatar],
      ),
    );
  }
}

class DaySeparator extends StatelessWidget {
  final DateTime date;
  const DaySeparator(this.date, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(formatDay(date),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted)),
        ),
      ),
    );
  }
}

/// Bulles + séparateurs de jour, prêts à être placés dans une ListView.
List<Widget> buildMessageWidgets(List<ConvMessage> messages) {
  final out = <Widget>[];
  for (var i = 0; i < messages.length; i++) {
    final m = messages[i];
    if (i == 0 || !sameDay(messages[i - 1].time, m.time)) out.add(DaySeparator(m.time));
    out.add(ChatBubble(m: m));
  }
  return out;
}

// ---------------------------------------------------------------------------
// État vide
// ---------------------------------------------------------------------------

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(color: AppColors.skyBg, shape: BoxShape.circle),
                child: Icon(icon, size: 32, color: AppColors.blue),
              ),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 6),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted)),
              if (action != null) ...[const SizedBox(height: 16), action!],
            ],
          ),
        ),
      ),
    );
  }
}
