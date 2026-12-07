import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:french_dessert_collector/main.dart';
import 'package:french_dessert_collector/models/game_models.dart';
import 'package:french_dessert_collector/screens/game_over_screen.dart';
import 'package:french_dessert_collector/services/ranking_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home -> Username validation -> Game -> Pause flow',
      (tester) async {
    await tester.pumpWidget(const FrenchDessertCollectorApp());

    // Home page
    expect(find.text('French dessert\ncollector'), findsOneWidget);
    expect(find.text('- Game Start -'), findsOneWidget);

    await tester.tap(find.text('- Game Start -'));
    await tester.pumpAndSettle();

    // Username page requires non-empty text
    expect(find.text('Player Name'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Please input your name'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Alice');
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Game page initial HUD
    expect(find.text('0'), findsOneWidget);
    expect(find.text('x3'), findsOneWidget);
    expect(find.text('Time : 00:30'), findsOneWidget);

    // Pause game via stop button
    final pauseFinder = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/images/stop.png',
    );
    await tester.tap(pauseFinder);
    await tester.pump();

    expect(find.text('Game pause'), findsOneWidget);

    // Quit confirmation dialog
    await tester.tap(find.bySemanticsLabel('Quit'));
    await tester.pump();
    expect(
      find.text('Whether to abandon the current progress and quit the game'),
      findsOneWidget,
    );

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    // Returned to Home
    expect(find.text('- Game Start -'), findsOneWidget);
  });

  testWidgets('Game Over displays breakdown and Rankings sorts by score',
      (tester) async {
    final service = RankingService();
    await service.addRanking(
      const RankingEntry(name: 'user02', elapsedSeconds: 660, score: 115),
    );
    await service.addRanking(
      const RankingEntry(name: 'user01', elapsedSeconds: 780, score: 250),
    );

    const result = GameResult(
      playerName: 'user02',
      score: 120,
      elapsedSeconds: 45,
      caughtCounts: {
        ItemType.baguette: 3,
        ItemType.macaron: 5,
        ItemType.puff: 1,
        ItemType.bone: 2,
        ItemType.fishbone: 1,
      },
    );

    await tester.pumpWidget(
      const MaterialApp(home: GameOverScreen(result: result)),
    );

    expect(find.text('Game over'), findsOneWidget);
    expect(find.text('+30'), findsNWidgets(2)); // baguette & puff
    expect(find.text('+100'), findsOneWidget);
    expect(find.text('-20'), findsNWidgets(2)); // bone & fishbone
    expect(find.text('00:45'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);

    // Navigate to Rankings
    await tester.tap(find.text('Next →'));
    await tester.pumpAndSettle();

    expect(find.text('Rankings'), findsOneWidget);
    expect(find.text('user01'), findsOneWidget);
    expect(find.text('user02'), findsOneWidget);
    expect(find.text('13:00'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);

    // Tap To Retry navigates to Username page
    await tester.tap(find.text('- Tap To Retry -'));
    await tester.pumpAndSettle();
    expect(find.text('Player Name'), findsOneWidget);
  });

  test('RankingService persists and sorts entries descending by score',
      () async {
    final service = RankingService();
    await service.addRanking(
      const RankingEntry(name: 'Low', elapsedSeconds: 30, score: 40),
    );
    await service.addRanking(
      const RankingEntry(name: 'High', elapsedSeconds: 90, score: 300),
    );
    await service.addRanking(
      const RankingEntry(name: 'Mid', elapsedSeconds: 60, score: 150),
    );

    final rankings = await service.getRankings();
    expect(rankings.map((e) => e.name).toList(), ['High', 'Mid', 'Low']);
  });
}
