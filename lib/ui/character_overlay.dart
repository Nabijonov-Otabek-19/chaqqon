import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import '../game/character.dart';
import '../l10n/app_localizations.dart';
import 'character_avatar.dart';
import 'choice_sheet.dart';
import 'names.dart';

/// Personaj tanlash: karta bosilsa, sahnadagi 3D qahramon darrov almashadi.
class CharacterOverlay extends StatefulWidget {
  const CharacterOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  State<CharacterOverlay> createState() => _CharacterOverlayState();
}

class _CharacterOverlayState extends State<CharacterOverlay> {
  late CharacterKind _selected = widget.game.store.character;

  void _select(CharacterKind kind) {
    if (kind == _selected) return;
    widget.game.selectCharacter(kind);
    setState(() => _selected = kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = l10n.character(_selected);
    return ChoiceSheet(
      title: selected.title,
      about: selected.about,
      onDone: widget.game.closeCharacters,
      cards: [
        for (final kind in CharacterKind.values)
          ChoiceCard(
            picture: CharacterAvatar(kind: kind, size: 68),
            title: l10n.character(kind).title,
            subtitle: l10n.character(kind).species,
            selected: kind == _selected,
            onTap: () => _select(kind),
          ),
      ],
    );
  }
}
