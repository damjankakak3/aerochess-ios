import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../l10n/app_localizations.dart';

/// Returns 'q', 'r', 'b' or 'n'.
Future<String?> showPromotionDialog(BuildContext context, ch.Color color) {
  final colorPrefix = color == ch.Color.WHITE ? 'w' : 'b';
  final scheme = Theme.of(context).colorScheme;
  // The black pieces are nearly invisible on a dark background.
  final pieceBackground = color == ch.Color.BLACK
      ? const Color(0xFFD7D9DC)
      : scheme.surfaceContainerHighest;

  Widget piece(String promo, double size) {
    final typeLetter = switch (promo) {
      'q' => 'Q',
      'r' => 'R',
      'b' => 'B',
      _ => 'N',
    };
    return SvgPicture.asset(
      'assets/pieces/pixel/$colorPrefix$typeLetter.svg',
      width: size,
      height: size,
    );
  }

  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      alignment: Alignment.center,
      constraints: const BoxConstraints(maxWidth: 340),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(AppLocalizations.of(context)!.promotionTitle),
      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      content: SizedBox(
        width: 288,
        child: Row(
          children: [
            for (final promo in ['q', 'r', 'b', 'n'])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Material(
                      color: pieceBackground,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(promo),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: piece(promo, 52),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
