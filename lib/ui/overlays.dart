import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import '../l10n/app_localizations.dart';
import 'widgets.dart';

class RunOverlay extends StatelessWidget {
  const RunOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 14, 0),
          child: IconButton.filled(
            tooltip: AppLocalizations.of(context).pauseGame,
            onPressed: game.pauseRun,
            style: IconButton.styleFrom(
              backgroundColor: GameColors.ink.withValues(alpha: 0.7),
              foregroundColor: Colors.white,
              fixedSize: const Size.square(48),
            ),
            icon: const Icon(Icons.pause_rounded, size: 28),
          ),
        ),
      ),
    );
  }
}

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Panel(
      title: l10n.pause,
      children: [
        BigButton(
          label: l10n.resume,
          icon: Icons.play_arrow_rounded,
          onPressed: game.resumeRun,
        ),
        const SizedBox(height: 10),
        TextButton(onPressed: game.startRun, child: Text(l10n.restart)),
        TextButton(onPressed: game.goToIntro, child: Text(l10n.home)),
      ],
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Panel(
      title: game.newRecord ? l10n.newRecord : l10n.caught,
      children: [
        _StatRow(l10n.coinsCollected, '${game.simulation.coins}'),
        _StatRow(l10n.distance, l10n.meters(game.distanceMeters)),
        const Divider(height: 24),
        _StatRow(l10n.coinsTotal, '${game.store.totalCoins}'),
        _StatRow(l10n.record, l10n.meters(game.store.bestDistance)),
        const SizedBox(height: 20),
        BigButton(
          label: l10n.runAgain,
          icon: Icons.replay_rounded,
          onPressed: game.startRun,
        ),
        const SizedBox(height: 6),
        TextButton(onPressed: game.goToIntro, child: Text(l10n.home)),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.ink.withValues(alpha: 0.45),
      child: Center(
        child: Container(
          width: 310,
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          decoration: BoxDecoration(
            color: GameColors.cream,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: GameColors.teal, width: 4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: const TextStyle(
                    color: GameColors.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: GameColors.ink, fontSize: 17),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: GameColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
