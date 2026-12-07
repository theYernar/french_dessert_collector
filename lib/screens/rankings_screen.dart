import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/ranking_service.dart';
import '../widgets/game_frame.dart';
import 'username_screen.dart';

class RankingsScreen extends StatefulWidget {
  const RankingsScreen({super.key});

  @override
  State<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends State<RankingsScreen> {
  final _rankingService = RankingService();
  late final Future<List<RankingEntry>> _rankingsFuture;

  @override
  void initState() {
    super.initState();
    _rankingsFuture = _rankingService.getRankings();
  }

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      child: Stack(
        children: [
          Positioned(
            right: 8,
            bottom: 4,
            child: Image.asset(
              'assets/images/player.png',
              height: 120,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              children: [
                const Text(
                  'Rankings',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                _buildRow(
                  rank: 'Rank',
                  name: 'Name',
                  time: 'Time',
                  score: 'Score',
                  isHeader: true,
                ),
                const Divider(color: Colors.black26, thickness: 1),
                Expanded(
                  child: FutureBuilder<List<RankingEntry>>(
                    future: _rankingsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final entries = snapshot.data ?? [];
                      if (entries.isEmpty) {
                        return const Center(
                          child: Text(
                            'No rankings yet',
                            style: TextStyle(fontSize: 16, color: Colors.black54),
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: _buildRow(
                              rank: '${index + 1}',
                              name: entry.name,
                              time: formatTime(entry.elapsedSeconds),
                              score: '${entry.score}',
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const UsernameScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    '- Tap To Retry -',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow({
    required String rank,
    required String name,
    required String time,
    required String score,
    bool isHeader = false,
  }) {
    final style = TextStyle(
      fontSize: isHeader ? 18 : 17,
      fontWeight: FontWeight.bold,
      color: Colors.black,
    );

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(rank, textAlign: TextAlign.center, style: style),
        ),
        Expanded(
          flex: 4,
          child: Text(
            name,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(time, textAlign: TextAlign.center, style: style),
        ),
        Expanded(
          flex: 2,
          child: Text(score, textAlign: TextAlign.center, style: style),
        ),
      ],
    );
  }
}
