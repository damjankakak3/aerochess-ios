import 'package:chess/chess.dart' as ch;

/// Material for each color, with the usual 1/3/3/5/9 values.
({int white, int black}) materialScore(ch.Chess game) {
  int white = 0;
  int black = 0;
  for (final square in _allSquares) {
    final piece = game.get(square);
    if (piece == null) continue;
    final value = _pieceValue(piece.type);
    if (piece.color == ch.Color.WHITE) {
      white += value;
    } else {
      black += value;
    }
  }
  return (white: white, black: black);
}

/// Positive when [myColor] is ahead.
int materialAdvantage(ch.Chess game, ch.Color myColor) {
  final score = materialScore(game);
  final diff = score.white - score.black;
  return myColor == ch.Color.WHITE ? diff : -diff;
}

int _pieceValue(ch.PieceType type) {
  if (type == ch.PieceType.PAWN) return 1;
  if (type == ch.PieceType.KNIGHT) return 3;
  if (type == ch.PieceType.BISHOP) return 3;
  if (type == ch.PieceType.ROOK) return 5;
  if (type == ch.PieceType.QUEEN) return 9;
  return 0; // KING
}

const List<String> _allSquares = <String>[
  'a8', 'b8', 'c8', 'd8', 'e8', 'f8', 'g8', 'h8',
  'a7', 'b7', 'c7', 'd7', 'e7', 'f7', 'g7', 'h7',
  'a6', 'b6', 'c6', 'd6', 'e6', 'f6', 'g6', 'h6',
  'a5', 'b5', 'c5', 'd5', 'e5', 'f5', 'g5', 'h5',
  'a4', 'b4', 'c4', 'd4', 'e4', 'f4', 'g4', 'h4',
  'a3', 'b3', 'c3', 'd3', 'e3', 'f3', 'g3', 'h3',
  'a2', 'b2', 'c2', 'd2', 'e2', 'f2', 'g2', 'h2',
  'a1', 'b1', 'c1', 'd1', 'e1', 'f1', 'g1', 'h1',
];
