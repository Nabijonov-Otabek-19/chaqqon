import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import '../game/app_language.dart';
import '../l10n/app_localizations.dart';
import 'choice_sheet.dart';
import 'widgets.dart';

/// Sozlamalar: ovoz va til. O'zgarish darrov kuchga kiradi va eslab qolinadi.
class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomPanel(
      title: l10n.settings,
      doneLabel: l10n.done,
      onDone: game.closeSettings,
      children: [
        const SizedBox(height: 14),
        ValueListenableBuilder(
          valueListenable: game.audio.soundOn,
          builder: (_, on, _) => _SoundRow(
            label: l10n.sound,
            on: on,
            onChanged: (_) => game.toggleSound(),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: _SectionLabel(Icons.language_rounded, l10n.language),
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder(
          valueListenable: game.language,
          builder: (_, selected, _) => Row(
            children: [
              for (final language in AppLanguage.values)
                Expanded(
                  child: _LanguageButton(
                    language: language,
                    selected: language == selected,
                    onTap: () => game.selectLanguage(language),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: GameColors.teal, size: 28),
        const SizedBox(width: 12),
        Text(
          text,
          style: const TextStyle(
            color: GameColors.ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Butun qator bosiladi, faqat kichik tugmacha emas.
class _SoundRow extends StatelessWidget {
  const _SoundRow({
    required this.label,
    required this.on,
    required this.onChanged,
  });

  final String label;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Material(
        color: GameColors.sand,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: MergeSemantics(
          child: InkWell(
            onTap: () => onChanged(!on),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _SectionLabel(
                      on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                      label,
                    ),
                  ),
                  Switch(
                    value: on,
                    onChanged: onChanged,
                    activeThumbColor: Colors.white,
                    activeTrackColor: GameColors.teal,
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

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceTile(
      selected: selected,
      onTap: onTap,
      child: SizedBox(
        height: 34,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              language.title,
              style: TextStyle(
                color: selected ? Colors.white : GameColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
