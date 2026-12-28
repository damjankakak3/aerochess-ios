import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_localizations.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../ui/brand_mark.dart';
import '../ui/responsive.dart';
import '../ui/result_mark.dart';
import 'connection_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  void _refresh() {
    if (mounted) setState(() {});
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _refresh());
  }

  void _goToConnection({required bool isHost}) {
    _open(ConnectionScreen(isHost: isHost));
  }

  void _resumeGame() {
    final game = DBService.getActiveGame();
    if (game == null) {
      _refresh();
      return;
    }
    _open(ConnectionScreen(
      isHost: game['isHost'] == true,
      isResume: true,
      resumeGame: game,
      targetOpponent: game['opponentName'],
      targetOpponentIsPlaceholder: game['opponentNameIsPlaceholder'] == true ||
          (game['version'] == 2 && game['opponentName'] == 'Ellenfél'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final username = DBService.getUsername() ?? l10n.playerFallbackName;
    // The board replaced the connection route, so that route's Future is
    // already done. Read the save again when the board closes.
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    final activeGame = visible ? DBService.getActiveGame() : null;
    final recent = DBService.getHistory().reversed.take(3).toList();
    final wide = Responsive.isTwoPane(context);

    return Scaffold(
      body: SafeArea(
        child: ContentWidth(
          maxWidth: 880,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Row(
                children: [
                  const BrandMark(size: 26),
                  const SizedBox(width: 10),
                  Text(
                    'AeroChess',
                    style: text.titleMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.tooltipMatchHistory,
                    onPressed: () => _open(const HistoryScreen()),
                    icon: const Icon(Icons.history),
                  ),
                  IconButton(
                    tooltip: l10n.tooltipSettings,
                    onPressed: () => _open(const SettingsScreen()),
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                l10n.welcomeGreeting(username),
                style: text.displaySmall!.copyWith(fontSize: 34),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              if (activeGame != null) ...[
                _ResumeCard(
                  activeGame: activeGame,
                  onResume: _resumeGame,
                  onDiscard: () async {
                    await DBService.discardSavedGame(activeGame);
                    _refresh();
                  },
                ),
                const SizedBox(height: 16),
              ],
              _BoardTiles(
                wide: wide,
                host: _TileData(
                  pawn: 'assets/pieces/pixel/wP.svg',
                  title: l10n.createGameTitle,
                  subtitle: l10n.createGameSubtitle,
                  onTap: () => _goToConnection(isHost: true),
                ),
                join: _TileData(
                  pawn: 'assets/pieces/pixel/bP.svg',
                  title: l10n.joinGameTitle,
                  subtitle: l10n.joinGameSubtitle,
                  onTap: () => _goToConnection(isHost: false),
                ),
              ),
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 36),
                Row(
                  children: [
                    Text(l10n.recentGamesTitle, style: text.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _open(const HistoryScreen()),
                      child: Text(l10n.seeAllGames),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                for (final entry in recent)
                  _RecentRow(match: Map<String, dynamic>.from(entry as Map)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TileData {
  const _TileData({
    required this.pawn,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String pawn;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

/// Host and Join as two board squares. Stacked on phones, side by side on
/// wide screens.
class _BoardTiles extends StatelessWidget {
  const _BoardTiles({
    required this.wide,
    required this.host,
    required this.join,
  });

  final bool wide;
  final _TileData host;
  final _TileData join;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(26);
    const seam = 3.0;
    final hostTile = _BoardTile(
      data: host,
      color: AppTheme.boardLight,
      radius: wide
          ? const BorderRadius.horizontal(left: r)
          : const BorderRadius.vertical(top: r),
    );
    final joinTile = _BoardTile(
      data: join,
      color: AppTheme.boardDark,
      radius: wide
          ? const BorderRadius.horizontal(right: r)
          : const BorderRadius.vertical(bottom: r),
    );

    if (wide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: hostTile),
            const SizedBox(width: seam),
            Expanded(child: joinTile),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [hostTile, const SizedBox(height: seam), joinTile],
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({
    required this.data,
    required this.color,
    required this.radius,
  });

  final _TileData data;
  final Color color;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const ink = Color(0xFF0B0C0F);

    return Semantics(
      button: true,
      label: '${data.title}. ${data.subtitle}',
      excludeSemantics: true,
      child: Material(
        color: color,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: data.onTap,
          splashColor: Colors.black.withValues(alpha: 0.08),
          highlightColor: Colors.black.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SvgPicture.asset(data.pawn, width: 44, height: 44),
                    const Spacer(),
                    const Icon(Icons.arrow_forward, color: ink, size: 22),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  data.title,
                  style: text.headlineSmall!.copyWith(color: ink),
                ),
                const SizedBox(height: 4),
                Text(
                  data.subtitle,
                  style: text.bodyMedium!.copyWith(
                    color: ink.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.activeGame,
    required this.onResume,
    required this.onDiscard,
  });

  final Map<String, dynamic> activeGame;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final opponent =
        activeGame['opponentName']?.toString() ?? l10n.opponentFallbackName;
    final pendingResult = activeGame['pendingResult'] == true;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
      decoration: BoxDecoration(
        color: AppTheme.slate,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        pendingResult
                            ? l10n.pendingResult
                            : l10n.interruptedMatchTitle,
                        style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      l10n.interruptedMatchOpponent(opponent),
                      style: text.bodySmall!.copyWith(color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: onResume,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                child: Text(pendingResult ? l10n.retry : l10n.resume),
              ),
            ],
          ),
          TextButton(
            onPressed: onDiscard,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.statusLoss,
              padding: EdgeInsets.zero,
            ),
            child: Text(pendingResult
                ? l10n.dismissResultReminder
                : l10n.discardSavedMatch),
          ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.match});

  final Map<String, dynamic> match;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final result = MatchResult.parse(match['result']);
    final opponent =
        match['opponentName']?.toString() ?? l10n.opponentFallbackName;
    final date = match['date']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ResultMark(result: result, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              result.headline(l10n, opponent),
              style: text.bodyLarge!.copyWith(fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(date, style: text.bodySmall!.copyWith(color: AppTheme.muted)),
        ],
      ),
    );
  }
}
