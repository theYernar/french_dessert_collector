enum ItemType {
  baguette(
    score: 10,
    hpDelta: 0,
    timeDelta: 0,
    isDessert: true,
    imagePath: 'assets/images/Baguette.png',
    boxImagePath: 'assets/images/baguette_box.png',
  ),
  macaron(
    score: 20,
    hpDelta: 0,
    timeDelta: 0,
    isDessert: true,
    imagePath: 'assets/images/macaron.png',
    boxImagePath: 'assets/images/macaron_box.png',
  ),
  puff(
    score: 30,
    hpDelta: 0,
    timeDelta: 30,
    isDessert: true,
    imagePath: 'assets/images/puff.png',
    boxImagePath: 'assets/images/puff_box.png',
  ),
  bone(
    score: -10,
    hpDelta: 0,
    timeDelta: 0,
    isDessert: false,
    imagePath: 'assets/images/bone.png',
    boxImagePath: 'assets/images/bone_box.png',
  ),
  fishbone(
    score: -20,
    hpDelta: -1,
    timeDelta: 0,
    isDessert: false,
    imagePath: 'assets/images/fishbone.png',
    boxImagePath: 'assets/images/fishbone_box.png',
  );

  const ItemType({
    required this.score,
    required this.hpDelta,
    required this.timeDelta,
    required this.isDessert,
    required this.imagePath,
    required this.boxImagePath,
  });

  final int score;
  final int hpDelta;
  final int timeDelta;
  final bool isDessert;
  final String imagePath;
  final String boxImagePath;
}

class FallingItem {
  FallingItem({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
  });

  final int id;
  final ItemType type;
  double x;
  double y;
}

class GameResult {
  const GameResult({
    required this.playerName,
    required this.score,
    required this.elapsedSeconds,
    required this.caughtCounts,
  });

  final String playerName;
  final int score;
  final int elapsedSeconds;
  final Map<ItemType, int> caughtCounts;
}

class RankingEntry {
  const RankingEntry({
    required this.name,
    required this.elapsedSeconds,
    required this.score,
  });

  final String name;
  final int elapsedSeconds;
  final int score;

  Map<String, dynamic> toJson() => {
        'name': name,
        'elapsedSeconds': elapsedSeconds,
        'score': score,
      };

  factory RankingEntry.fromJson(Map<String, dynamic> json) => RankingEntry(
        name: json['name'] as String,
        elapsedSeconds: json['elapsedSeconds'] as int,
        score: json['score'] as int,
      );
}

String formatTime(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final minutes = (safe ~/ 60).toString().padLeft(2, '0');
  final seconds = (safe % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
