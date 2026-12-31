import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import '../l10n/app_localizations.dart';
import 'names.dart';
import 'widgets.dart';

/// Intro oyna: ekranning istalgan joyi bosilsa o'yin boshlanadi.
class IntroOverlay extends StatelessWidget {
  const IntroOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.startGame,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: game.startRun,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                _Title(city: l10n.city(game.store.city).title),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Pill(child: CoinCount(game.store.totalCoins)),
                    const SizedBox(width: 10),
                    Pill(
                      child: Text(
                        '${l10n.record} '
                        '${l10n.meters(game.store.bestDistance)}',
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                const FittedBox(fit: BoxFit.scaleDown, child: _TapHint()),
                const SizedBox(height: 14),
                const FittedBox(fit: BoxFit.scaleDown, child: _Controls()),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RoundButton(
                      tooltip: l10n.chooseCharacter,
                      icon: Icons.pets_rounded,
                      onPressed: game.openCharacters,
                    ),
                    const SizedBox(width: 20),
                    _RoundButton(
                      tooltip: l10n.chooseCity,
                      icon: Icons.location_city_rounded,
                      onPressed: game.openCities,
                    ),
                    const SizedBox(width: 20),
                    _RoundButton(
                      tooltip: l10n.settings,
                      icon: Icons.settings_rounded,
                      onPressed: game.openSettings,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'CHAQQON',
          style: TextStyle(
            color: GameColors.cream,
            fontSize: 54,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            shadows: [
              Shadow(
                color: GameColors.ink,
                offset: Offset(0, 4),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Pill(child: Text(city)),
      ],
    );
  }
}

/// Sekin kattalashib-kichrayib turadigan chaqiriq.
class _TapHint extends StatefulWidget {
  const _TapHint();

  @override
  State<_TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<_TapHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 0.95,
        end: 1.05,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Text(
        AppLocalizations.of(context).tapToStart,
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: GameColors.ink, blurRadius: 10)],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Pill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.swap_horiz, color: GameColors.gold, size: 20),
          Text(' ${l10n.controlLane}   '),
          const Icon(Icons.arrow_upward, color: GameColors.gold, size: 20),
          Text(' ${l10n.controlJump}   '),
          const Icon(Icons.arrow_downward, color: GameColors.gold, size: 20),
          Text(' ${l10n.controlSlide}'),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: GameColors.gold,
        foregroundColor: GameColors.ink,
        fixedSize: const Size.square(68),
        side: const BorderSide(color: GameColors.cream, width: 4),
      ),
      icon: Icon(icon, size: 34),
    );
  }
}
