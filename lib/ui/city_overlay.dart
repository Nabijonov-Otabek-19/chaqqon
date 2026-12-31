import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import '../game/city.dart';
import '../l10n/app_localizations.dart';
import 'choice_sheet.dart';
import 'city_picture.dart';
import 'names.dart';

/// Shahar tanlash: karta bosilsa, orqadagi 3D ko'cha darrov almashadi.
class CityOverlay extends StatefulWidget {
  const CityOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  State<CityOverlay> createState() => _CityOverlayState();
}

class _CityOverlayState extends State<CityOverlay> {
  late CityKind _selected = widget.game.store.city;

  void _select(CityKind kind) {
    if (kind == _selected) return;
    widget.game.selectCity(kind);
    setState(() => _selected = kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = l10n.city(_selected);
    return ChoiceSheet(
      title: selected.title,
      about: selected.about,
      onDone: widget.game.closeCities,
      cards: [
        for (final kind in CityKind.values)
          ChoiceCard(
            picture: CityPicture(kind: kind, size: 68),
            title: l10n.city(kind).title,
            subtitle: l10n.city(kind).season,
            selected: kind == _selected,
            onTap: () => _select(kind),
          ),
      ],
    );
  }
}
