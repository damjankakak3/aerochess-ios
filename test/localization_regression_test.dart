import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:aerochess/l10n/app_localizations.dart';
import 'package:aerochess/l10n/app_localizations_en.dart';
import 'package:aerochess/l10n/app_localizations_hu.dart';
import 'package:aerochess/main.dart';
import 'package:aerochess/models/match_reason.dart';
import 'package:aerochess/screens/settings_screen.dart';
import 'package:aerochess/services/db_service.dart';
import 'package:aerochess/utils/opponent_match.dart';

void main() {
  late Directory directory;
  setUpAll(() async {
    directory = Directory.systemTemp.createTempSync('aerochess-test-');
    Hive.init(directory.path);
    await DBService.init();
  });
  tearDownAll(() async {
    await Hive.close();
    directory.deleteSync(recursive: true);
  });

  test('an actual player called Opponent is not a reconnect wildcard', () {
    expect(matchesOpponent('Opponent', 'Someone else', isPlaceholder: false),
        isFalse);
    expect(
        matchesOpponent('Opponent', 'Opponent', isPlaceholder: false), isTrue);
    expect(matchesOpponent('Opponent', 'Someone else', isPlaceholder: true),
        isTrue);
  });

  test('new history reasons follow the current language, old ones remain', () {
    final match = {
      'opponentName': 'Alex',
      'reasonCode': MatchReason.opponentResigned.name,
      'reason': 'Alex resigned.',
    };
    expect(
        MatchReason.fromHistory(match, AppLocalizationsHu()), 'Alex feladta.');
    expect(
        MatchReason.fromHistory(match, AppLocalizationsEn()), 'Alex resigned.');
    expect(
        MatchReason.fromHistory(
            {'reason': 'Döntetlen — patt.'}, AppLocalizationsEn()),
        'Draw - stalemate.');
    expect(
        MatchReason.fromHistory(
            {'opponentName': 'Alex', 'reason': 'Alex feladta.'},
            AppLocalizationsEn()),
        'Alex resigned.');
    expect(
        MatchReason.fromHistory(
            {'reason': 'Legacy reason'}, AppLocalizationsHu()),
        'Legacy reason');
  });

  testWidgets('settings credit the pieces and open the licenses',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SettingsScreen(),
    ));
    await tester.pumpAndSettle();
    final licenses = find.text('Licenses');
    await tester.scrollUntilVisible(licenses, 100,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Pieces by therealqtpi (Lichess)'), findsOneWidget);
    await tester.tap(licenses);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('secondary supported system language is selected',
      (tester) async {
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    tester.binding.platformDispatcher.localesTestValue = const [
      Locale('de'),
      Locale('hu'),
    ];
    await tester.pumpWidget(const AeroChessApp());
    // Let the launch animation finish and hand over to onboarding.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Kezdés'), findsOneWidget);
  });
}
