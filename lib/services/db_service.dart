import 'package:hive/hive.dart';

class DBService {
  static const String _userBox = 'userBox';
  static const String _historyBox = 'historyBox';
  static const String _gameStateBox = 'gameStateBox';
  static const Duration _resumeLifetime = Duration(minutes: 5);

  static Future<void> init() async {
    await Hive.openBox(_userBox);
    await Hive.openBox(_historyBox);
    await Hive.openBox(_gameStateBox);
  }

  static String? getUsername() {
    final box = Hive.box(_userBox);
    return box.get('username');
  }

  static Future<void> setUsername(String username) async {
    final box = Hive.box(_userBox);
    await box.put('username', username);
  }

  static List<dynamic> getHistory() {
    final box = Hive.box(_historyBox);
    return box.values.toList();
  }

  static Future<void> addMatchToHistory(Map<String, dynamic> matchData) async {
    final box = Hive.box(_historyBox);
    await box.add(matchData);
  }

  static dynamic _historyKey(String gameId) {
    final box = Hive.box(_historyBox);
    for (final key in box.keys.toList().reversed) {
      if (box.get(key)['gameId'] == gameId) return key;
    }
    return null;
  }

  static Map<String, dynamic>? finishedGame(String gameId) {
    final key = _historyKey(gameId);
    if (key == null) return null;
    return Map<String, dynamic>.from(Hive.box(_historyBox).get(key));
  }

  /// Write the history before deleting the save or telling the other phone
  /// that the result arrived. Integer keys keep the entries in order.
  static Future<void> recordResult(Map<String, dynamic> record) async {
    final id = record['gameId'] as String;
    if (_historyKey(id) == null) await addMatchToHistory(record);
    final active = Hive.box(_gameStateBox).get('active');
    if (active is Map && active['gameId'] == id) await clearActiveGame();
  }

  static Future<void> acknowledgeResult(String gameId) async {
    final key = _historyKey(gameId);
    if (key == null) return;
    final box = Hive.box(_historyBox);
    final record = box.get(key) as Map;
    if (record['awaitingAck'] == true) {
      await box.put(key, {...record, 'awaitingAck': false});
    }
  }

  static Future<void> clearHistory() async {
    final box = Hive.box(_historyBox);
    await box.clear();
  }

  static Map<String, dynamic>? getActiveGame() {
    final box = Hive.box(_gameStateBox);
    final raw = box.get('active');
    if (raw is Map) {
      final expiresAt = raw['resumeExpiresAt'];
      final id = raw['gameId'];
      final valid = raw['decision'] != null ||
          (expiresAt is int &&
              DateTime.now().millisecondsSinceEpoch < expiresAt);
      if (valid && (id is! String || _historyKey(id) == null)) {
        return Map<String, dynamic>.from(raw);
      }
      box.delete('active');
    }
    for (final record in getHistory().reversed) {
      if (record is Map && record['awaitingAck'] == true) {
        return {
          ...Map<String, dynamic>.from(record['snapshot']),
          'pendingResult': true
        };
      }
    }
    return null;
  }

  static Future<void> discardSavedGame(Map<String, dynamic> game) async {
    final id = game['gameId'];
    if (id is String && finishedGame(id) != null) {
      await acknowledgeResult(id);
    } else {
      await clearActiveGame();
    }
  }

  static Future<void> saveActiveGame(Map<String, dynamic> data) async {
    final box = Hive.box(_gameStateBox);
    await box.put('active', {
      ...data,
      'resumeExpiresAt':
          DateTime.now().add(_resumeLifetime).millisecondsSinceEpoch,
    });
  }

  static Future<void> clearActiveGame() async {
    final box = Hive.box(_gameStateBox);
    await box.delete('active');
  }
}
