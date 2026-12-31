import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'widgets.dart';

/// Pastdan chiqadigan oyna. Tepasida 3D sahna ko'rinib turadi.
class BottomPanel extends StatelessWidget {
  const BottomPanel({
    required this.title,
    required this.children,
    required this.doneLabel,
    required this.onDone,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final String doneLabel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: GameColors.cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: GameColors.teal, width: 5)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: GameColors.ink,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                ...children,
                BigButton(
                  label: doneLabel,
                  icon: Icons.check_rounded,
                  onPressed: onDone,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartalardan birini tanlash oynasi: personaj yoki shahar.
class ChoiceSheet extends StatelessWidget {
  const ChoiceSheet({
    required this.title,
    required this.about,
    required this.cards,
    required this.onDone,
    super.key,
  });

  final String title;
  final String about;
  final List<ChoiceCard> cards;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BottomPanel(
      title: title,
      doneLabel: AppLocalizations.of(context).choose,
      onDone: onDone,
      children: [
        // Bir qatorga sig'dirish: til almashsa ham oyna balandligi o'zgarmaydi.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            about,
            style: const TextStyle(color: GameColors.ink, fontSize: 16),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [for (final card in cards) Expanded(child: card)]),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// Bosiladigan katak: tanlangani yashil va oltin hoshiyali.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    required this.selected,
    required this.onTap,
    required this.child,
    super.key,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 7),
          decoration: BoxDecoration(
            color: selected ? GameColors.teal : GameColors.sand,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? GameColors.gold : Colors.transparent,
              width: 3,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Tanlanadigan karta: rasm, nom va izoh.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    required this.picture,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Widget picture;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : GameColors.ink;
    return ChoiceTile(
      selected: selected,
      onTap: onTap,
      child: Column(
        children: [
          picture,
          const SizedBox(height: 6),
          // Uzun nom kartaga sig'ishi uchun biroz kichrayadi.
          SizedBox(
            height: 22,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  color: foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Text(subtitle, style: TextStyle(color: foreground, fontSize: 13)),
        ],
      ),
    );
  }
}
