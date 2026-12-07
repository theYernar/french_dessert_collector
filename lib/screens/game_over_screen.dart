import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../widgets/game_frame.dart';
import 'rankings_screen.dart';

class GameOverScreen extends StatelessWidget {
  const GameOverScreen({super.key, required this.result});

  final GameResult result;

  String _formatSubtotal(int value) => value > 0 ? '+$value' : '$value';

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
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Game over',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        for (final type in ItemType.values) _buildItemRow(type),
                        const SizedBox(height: 16),
                        _buildSummaryRow(
                          'TIME',
                          formatTime(result.elapsedSeconds),
                        ),
                        const SizedBox(height: 10),
                        _buildSummaryRow('SCORE', '${result.score}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 160,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const RankingsScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Next →',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  Widget _buildItemRow(ItemType type) {
    final count = result.caughtCounts[type] ?? 0;
    final subtotal = count * type.score;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Image.asset(
            type.boxImagePath,
            width: 64,
            height: 56,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Text(
            'x$count',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const Spacer(),
          Text(
            _formatSubtotal(subtotal),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}
