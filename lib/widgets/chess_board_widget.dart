import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme.dart';
import 'promotion_dialog.dart';

/// Tap to move. Shows legal moves and the last move.
class ChessBoardWidget extends StatefulWidget {
  final ch.Chess game;
  final bool whiteAtBottom;
  final bool interactable;
  final void Function(String from, String to, String? promotion) onUserMove;

  const ChessBoardWidget({
    super.key,
    required this.game,
    required this.whiteAtBottom,
    required this.interactable,
    required this.onUserMove,
  });

  @override
  State<ChessBoardWidget> createState() => ChessBoardWidgetState();
}

class ChessBoardWidgetState extends State<ChessBoardWidget>
    with SingleTickerProviderStateMixin {
  String? _selected;
  List<ch.Move> _legalForSelected = [];
  String? _lastFrom;
  String? _lastTo;

  late final AnimationController _animCtrl;
  String? _animFrom;
  String? _animTo;
  String? _capturedSquare;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  /// Called by the game screen for both players' moves.
  void animateMove(String from, String to, {String? capturedSquare}) {
    setState(() {
      _lastFrom = from;
      _lastTo = to;
      _animFrom = from;
      _animTo = to;
      _capturedSquare = capturedSquare;
      _selected = null;
      _legalForSelected = [];
    });
    _animCtrl.forward(from: 0).then((_) {
      if (mounted) {
        setState(() {
          _animFrom = null;
          _animTo = null;
          _capturedSquare = null;
        });
      }
    });
  }

  void _onSquareTapped(String square) {
    if (!widget.interactable || widget.game.game_over) return;

    final piece = widget.game.get(square);

    if (_selected == null) {
      if (piece != null && piece.color == widget.game.turn) {
        setState(() {
          _selected = square;
          _legalForSelected = widget.game.generate_moves({'square': square});
        });
      }
      return;
    }

    if (square == _selected) {
      setState(() {
        _selected = null;
        _legalForSelected = [];
      });
      return;
    }

    final candidates =
        _legalForSelected.where((m) => m.toAlgebraic == square).toList();
    if (candidates.isNotEmpty) {
      final from = _selected!;
      setState(() {
        _selected = null;
        _legalForSelected = [];
      });
      if (candidates.first.promotion != null) {
        _showPromotion(from, square);
      } else {
        widget.onUserMove(from, square, null);
      }
      return;
    }

    // Tapping another own piece selects that one.
    if (piece != null && piece.color == widget.game.turn) {
      setState(() {
        _selected = square;
        _legalForSelected = widget.game.generate_moves({'square': square});
      });
    } else {
      setState(() {
        _selected = null;
        _legalForSelected = [];
      });
    }
  }

  Future<void> _showPromotion(String from, String to) async {
    final promo = await showPromotionDialog(context, widget.game.turn);
    if (promo != null) {
      widget.onUserMove(from, to, promo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final squareSize = constraints.maxWidth / 8;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x1FFFFFFF)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Stack(
                children: [
                  ..._buildSquares(squareSize),
                  if (_capturedSquare != null) _buildCapturedGhost(squareSize),
                  ..._buildPieces(squareSize),
                  if (_selected != null) ..._buildMoveDots(squareSize),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  int _displayRow(int rank8Index) =>
      widget.whiteAtBottom ? rank8Index : 7 - rank8Index;
  int _displayCol(int fileIndex) =>
      widget.whiteAtBottom ? fileIndex : 7 - fileIndex;

  String _squareAt(int file, int rank8) {
    // file 0 is a, rank8 0 is the 8th rank
    final fileChar = String.fromCharCode('a'.codeUnitAt(0) + file);
    return '$fileChar${8 - rank8}';
  }

  List<Widget> _buildSquares(double size) {
    final widgets = <Widget>[];
    final kingInCheckSquare = _kingSquareInCheck();

    for (int rank8 = 0; rank8 < 8; rank8++) {
      for (int file = 0; file < 8; file++) {
        final square = _squareAt(file, rank8);
        final isLight = (file + rank8) % 2 == 0;
        final row = _displayRow(rank8);
        final col = _displayCol(file);

        Color color = isLight ? AppTheme.boardLight : AppTheme.boardDark;
        if (square == _lastFrom || square == _lastTo) {
          color = Color.alphaBlend(AppTheme.lastMoveHighlight, color);
        }
        if (square == _selected) {
          color = Color.alphaBlend(AppTheme.selectedHighlight, color);
        }
        if (square == kingInCheckSquare) {
          color = Color.alphaBlend(AppTheme.checkHighlight, color);
        }

        widgets.add(
          Positioned(
            left: col * size,
            top: row * size,
            width: size,
            height: size,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onSquareTapped(square),
              child: Container(color: color),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  String? _kingSquareInCheck() {
    if (!widget.game.in_check) return null;
    final kingIdx = widget.game.kings[widget.game.turn];
    return ch.Chess.algebraic(kingIdx);
  }

  List<Widget> _buildPieces(double size) {
    final widgets = <Widget>[];
    for (int rank8 = 0; rank8 < 8; rank8++) {
      for (int file = 0; file < 8; file++) {
        final square = _squareAt(file, rank8);
        final piece = widget.game.get(square);
        if (piece == null) continue;

        final row = _displayRow(rank8).toDouble();
        final col = _displayCol(file).toDouble();

        // The animation draws the moving piece.
        if (square == _animTo) continue;

        if (square == _animFrom) continue;

        widgets.add(
          Positioned(
            left: col * size,
            top: row * size,
            width: size,
            height: size,
            child: IgnorePointer(child: _pieceWidget(piece, size)),
          ),
        );
      }
    }

    if (_animFrom != null && _animTo != null) {
      final fromIdx = _squareToIndexes(_animFrom!);
      final toIdx = _squareToIndexes(_animTo!);
      final piece = widget.game.get(_animTo!);
      if (piece != null) {
        widgets.add(
          AnimatedBuilder(
            animation: _animCtrl,
            builder: (context, child) {
              final t = CurvedAnimation(
                parent: _animCtrl,
                curve: Curves.easeOut,
              ).value;
              final row = fromIdx[0] + (toIdx[0] - fromIdx[0]) * t;
              final col = fromIdx[1] + (toIdx[1] - fromIdx[1]) * t;
              return Positioned(
                left: col * size,
                top: row * size,
                width: size,
                height: size,
                child: IgnorePointer(child: _pieceWidget(piece, size)),
              );
            },
          ),
        );
      }
    }
    return widgets;
  }

  List<double> _squareToIndexes(String square) {
    final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank8 = 8 - int.parse(square[1]);
    return [
      _displayRow(rank8).toDouble(),
      _displayCol(file).toDouble(),
    ];
  }

  Widget _buildCapturedGhost(double size) {
    final idx = _squareToIndexes(_capturedSquare!);
    // The captured piece is already gone from the game, so fade a dark
    // square instead.
    return AnimatedBuilder(
      animation: _animCtrl,
      builder: (context, child) {
        final t = _animCtrl.value;
        return Positioned(
          left: idx[1] * size,
          top: idx[0] * size,
          width: size,
          height: size,
          child: IgnorePointer(
            child: Opacity(
              opacity: (1 - t) * 0.6,
              child: Center(
                child: Container(
                  width: size * 0.7,
                  height: size * 0.7,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildMoveDots(double size) {
    final widgets = <Widget>[];
    for (final move in _legalForSelected) {
      final square = move.toAlgebraic;
      final idx = _squareToIndexes(square);
      final isCapture =
          move.captured != null || (move.flags & ch.Chess.BITS_EP_CAPTURE) != 0;

      widgets.add(
        Positioned(
          left: idx[1] * size,
          top: idx[0] * size,
          width: size,
          height: size,
          child: IgnorePointer(
            child: Center(
              child: isCapture
                  ? Container(
                      width: size * 0.9,
                      height: size * 0.9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.captureRing,
                          width: size * 0.07,
                        ),
                      ),
                    )
                  : Container(
                      width: size * 0.28,
                      height: size * 0.28,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.moveDot,
                      ),
                    ),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _pieceWidget(ch.Piece piece, double size) {
    final colorPrefix = piece.color == ch.Color.WHITE ? 'w' : 'b';
    final typeLetter = switch (piece.type) {
      ch.PieceType.PAWN => 'P',
      ch.PieceType.KNIGHT => 'N',
      ch.PieceType.BISHOP => 'B',
      ch.PieceType.ROOK => 'R',
      ch.PieceType.QUEEN => 'Q',
      ch.PieceType.KING => 'K',
      _ => 'P',
    };
    return SvgPicture.asset(
      'assets/pieces/pixel/$colorPrefix$typeLetter.svg',
      width: size * 0.92,
      height: size * 0.92,
    );
  }
}
