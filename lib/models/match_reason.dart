import '../l10n/app_localizations.dart';

enum MatchReason {
  connectionNotRestored,
  yourTimeExpired,
  opponentTimeExpired,
  checkmate,
  stalemate,
  insufficientMaterial,
  threefoldRepetition,
  fiftyMoveRule,
  opponentResigned,
  resigned,
  timeExpired,
  drawByAgreement,
  exitedReconnect;

  String localized(AppLocalizations l10n, String opponentName) =>
      switch (this) {
        MatchReason.connectionNotRestored => l10n.reasonConnectionNotRestored,
        MatchReason.yourTimeExpired => l10n.reasonYourTimeExpired,
        MatchReason.opponentTimeExpired => l10n.reasonOpponentTimeExpired,
        MatchReason.checkmate => l10n.reasonCheckmate,
        MatchReason.stalemate => l10n.reasonStalemate,
        MatchReason.insufficientMaterial => l10n.reasonInsufficientMaterial,
        MatchReason.threefoldRepetition => l10n.reasonThreefoldRepetition,
        MatchReason.fiftyMoveRule => l10n.reasonFiftyMoveRule,
        MatchReason.opponentResigned =>
          l10n.reasonOpponentResigned(opponentName),
        MatchReason.resigned => l10n.reasonResigned,
        MatchReason.timeExpired => l10n.reasonTimeExpired,
        MatchReason.drawByAgreement => l10n.reasonDrawByAgreement,
        MatchReason.exitedReconnect => l10n.reasonExitedReconnect,
      };

  static String fromHistory(Map match, AppLocalizations l10n) {
    final code = match['reasonCode'];
    final opponentName = match['opponentName'] as String? ?? '';
    for (final reason in MatchReason.values) {
      if (reason.name == code) {
        return reason.localized(l10n, opponentName);
      }
    }

    // Old versions saved the displayed text instead of a code.
    final legacy = match['reason'] as String;
    final legacyReason = _legacyReasons[legacy] ??
        (legacy == '$opponentName feladta.' ||
                legacy == '$opponentName resigned.'
            ? MatchReason.opponentResigned
            : null);
    return legacyReason?.localized(l10n, opponentName) ?? legacy;
  }

  static const _legacyReasons = <String, MatchReason>{
    'A kapcsolat nem állt helyre.': MatchReason.connectionNotRestored,
    'The connection could not be restored.': MatchReason.connectionNotRestored,
    'Lejárt az időd.': MatchReason.yourTimeExpired,
    'Your time has expired.': MatchReason.yourTimeExpired,
    'Az ellenfél ideje lejárt.': MatchReason.opponentTimeExpired,
    "The opponent's time has expired.": MatchReason.opponentTimeExpired,
    'Sakk-matt!': MatchReason.checkmate,
    'Checkmate!': MatchReason.checkmate,
    'Döntetlen — patt.': MatchReason.stalemate,
    'Döntetlen - patt.': MatchReason.stalemate,
    'Draw - stalemate.': MatchReason.stalemate,
    'Döntetlen — nincs elég anyag a matthoz.': MatchReason.insufficientMaterial,
    'Döntetlen - nincs elég anyag a matthoz.': MatchReason.insufficientMaterial,
    'Draw - insufficient material for checkmate.':
        MatchReason.insufficientMaterial,
    'Döntetlen — háromszori ismétlés.': MatchReason.threefoldRepetition,
    'Döntetlen - háromszori ismétlés.': MatchReason.threefoldRepetition,
    'Draw - threefold repetition.': MatchReason.threefoldRepetition,
    'Döntetlen — 50 lépés szabály.': MatchReason.fiftyMoveRule,
    'Döntetlen - 50 lépéses szabály.': MatchReason.fiftyMoveRule,
    'Draw - fifty-move rule.': MatchReason.fiftyMoveRule,
    'Lejárt az idő.': MatchReason.timeExpired,
    'Time has expired.': MatchReason.timeExpired,
    'Döntetlen — megegyezés.': MatchReason.drawByAgreement,
    'Döntetlen - megegyezés.': MatchReason.drawByAgreement,
    'Draw - by agreement.': MatchReason.drawByAgreement,
    'Kiléptél az újracsatlakozásból.': MatchReason.exitedReconnect,
    'You exited the reconnection.': MatchReason.exitedReconnect,
  };
}
