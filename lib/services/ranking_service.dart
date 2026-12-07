import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_models.dart';

class RankingService {
  static const _storageKey = 'french_dessert_rankings';

  Future<List<RankingEntry>> getRankings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    final entries = decoded
        .map((e) => RankingEntry.fromJson(e as Map<String, dynamic>))
        .toList();

    entries.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.elapsedSeconds.compareTo(a.elapsedSeconds);
    });
    return entries;
  }

  Future<void> addRanking(RankingEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await getRankings();
    entries.add(entry);
    entries.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.elapsedSeconds.compareTo(a.elapsedSeconds);
    });

    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
