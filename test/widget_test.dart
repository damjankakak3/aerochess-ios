import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chess/chess.dart' as ch;

import 'package:aerochess/theme.dart';
import 'package:aerochess/widgets/chess_board_widget.dart';
import 'package:aerochess/widgets/promotion_dialog.dart';
import 'package:aerochess/l10n/app_localizations.dart';

void main() {
  testWidgets('ChessBoardWidget renders and displays pieces',
      (WidgetTester tester) async {
    final game = ch.Chess();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: ChessBoardWidget(
            game: game,
            whiteAtBottom: true,
            interactable: true,
            onUserMove: (from, to, promotion) {},
          ),
        ),
      ),
    );

    expect(find.byType(ChessBoardWidget), findsOneWidget);
    expect(
        find.byType(Text), findsNothing); // No rank/file labels on the board.

    expect(game.get('e2'), isNotNull);
    expect(game.get('e2')!.type, equals(ch.PieceType.PAWN));
  });

  test('Theme: Google Material 3 dark scheme, grey board', () {
    final theme = AppTheme.darkTheme;
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.brightness, Brightness.dark);
    expect(AppTheme.boardLight, const Color(0xFFD7D9DC));
    expect(AppTheme.boardDark, const Color(0xFF797D83));
  });

  testWidgets('promotion chooser and options stay centered on a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showPromotionDialog(context, ch.Color.BLACK),
            child: const Text('Promote'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Promote'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final choices = find.descendant(of: dialog, matching: find.byType(Row));
    expect((tester.getCenter(dialog).dx - 160).abs(), lessThan(1));
    expect((tester.getCenter(choices).dx - 160).abs(), lessThan(1));
    expect(
      find.descendant(of: choices, matching: find.byType(InkWell)),
      findsNWidgets(4),
    );
    expect(tester.takeException(), isNull);
  });
}
