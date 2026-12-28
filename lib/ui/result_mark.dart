import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';

/// Stored match result values in history entries.
enum MatchResult {
  win,
  loss,
  draw,
  abandoned;

  static MatchResult parse(Object? value) => switch (value) {
        'Win' => MatchResult.win,
        'Loss' => MatchResult.loss,
        'Abandoned' => MatchResult.abandoned,
        _ => MatchResult.draw,
      };

  String headline(AppLocalizations l10n, String opponent) => switch (this) {
        MatchResult.win => l10n.resultWonAgainst(opponent),
        MatchResult.loss => l10n.resultLostAgainst(opponent),
        MatchResult.draw => l10n.resultDrawWith(opponent),
        MatchResult.abandoned => l10n.resultAbandonedWith(opponent),
      };
}

/// Square tile with the letter of the result.
class ResultMark extends StatelessWidget {
  const ResultMark({super.key, required this.result, this.size = 40});

  final MatchResult result;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (background, foreground, letter) = switch (result) {
      MatchResult.win => (
          AppTheme.statusWin,
          AppTheme.graphite,
          l10n.resultLetterWin
        ),
      MatchResult.loss => (
          AppTheme.statusLoss,
          AppTheme.graphite,
          l10n.resultLetterLoss
        ),
      MatchResult.draw => (
          AppTheme.raised,
          AppTheme.chalk,
          l10n.resultLetterDraw
        ),
      MatchResult.abandoned => (AppTheme.raised, AppTheme.muted, '–'),
    };

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.26),
        ),
        child: Text(
          letter,
          style: AppTheme.clock(size * 0.56, foreground),
        ),
      ),
    );
  }
}
