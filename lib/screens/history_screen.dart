import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../services/db_service.dart';
import '../ui/responsive.dart';
import '../models/match_reason.dart';
import '../ui/result_mark.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final history = DBService.getHistory().reversed.toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.matchHistoryTitle)),
      body: ContentWidth(
        child: history.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.emoji_events_outlined,
                        size: 48, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text(
                      l10n.emptyHistoryMessage,
                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: history.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final match = history[index] as Map;
                  final result = match['result'] as String;
                  final opponent = match['opponentName'] as String;
                  final reason = MatchReason.fromHistory(match, l10n);
                  final date = match['date'] as String? ?? '';
                  // Old entries have no points.
                  final myPoints = match['myPoints'];
                  final opponentPoints = match['opponentPoints'];
                  final hasScore = myPoints is int && opponentPoints is int;

                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                      leading: ResultMark(result: MatchResult.parse(result)),
                      title: Text(
                        MatchResult.parse(result).headline(l10n, opponent),
                        style:
                            Theme.of(context).textTheme.titleMedium!.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      subtitle: Text(
                        '$reason  •  $date',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      trailing: hasScore
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.scale,
                                      size: 13, color: AppTheme.muted),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$myPoints : $opponentPoints',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Text(
                              date,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall!
                                  .copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
