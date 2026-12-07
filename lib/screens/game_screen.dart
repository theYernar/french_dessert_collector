import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/game_models.dart';
import '../services/ranking_service.dart';
import '../widgets/game_frame.dart';
import 'game_over_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.playerName});

  final String playerName;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const double _playerWidth = 96;
  static const double _playerHeight = 108;
  static const double _itemSize = 48;
  static const double _baseFallSpeed = 160;
  static const double _speedStep = 40;
  static const double _tiltMoveSpeed = 360;

  final _random = Random();
  final _rankingService = RankingService();

  late final Ticker _ticker;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  Duration _lastTick = Duration.zero;
  double _fieldWidth = 0;
  double _fieldHeight = 0;
  double _playerX = 0;
  bool _playerPositioned = false;

  int _score = 0;
  int _hp = 3;
  int _remainingSeconds = 30;
  int _elapsedSeconds = 0;
  int _nextHpMilestone = 50;
  int _nextSpeedMilestone = 100;
  int _speedLevel = 0;

  double _secondAccumulator = 0;
  double _spawnAccumulator = 0;
  int _nextItemId = 0;

  double _tiltX = 0;
  bool _isDragging = false;
  bool _isPaused = false;
  bool _isGameOver = false;
  String? _confirmAction; // 'restart' or 'quit'

  final List<FallingItem> _items = [];
  late Map<ItemType, int> _caughtCounts;

  @override
  void initState() {
    super.initState();
    _resetState();
    _ticker = createTicker(_onTick)..start();
    _listenToTilt();
  }

  void _listenToTilt() {
    try {
      _accelSub = accelerometerEventStream().listen(
        (event) => _tiltX = event.x,
        onError: (_) {},
        cancelOnError: false,
      );
    } catch (_) {
      // Ignore if accelerometer is unavailable on the current platform.
    }
  }

  void _resetState() {
    _score = 0;
    _hp = 3;
    _remainingSeconds = 30;
    _elapsedSeconds = 0;
    _nextHpMilestone = 50;
    _nextSpeedMilestone = 100;
    _speedLevel = 0;
    _secondAccumulator = 0;
    _spawnAccumulator = 0;
    _items.clear();
    _caughtCounts = {for (final type in ItemType.values) type: 0};
    _isPaused = false;
    _isGameOver = false;
    _confirmAction = null;
    _lastTick = Duration.zero;
    if (_fieldWidth > 0) {
      _playerX = (_fieldWidth - _playerWidth) / 2;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _accelSub?.cancel();
    super.dispose();
  }

  void _pauseGame() {
    if (_isPaused || _isGameOver) return;
    _ticker.stop();
    setState(() {
      _isPaused = true;
      _confirmAction = null;
    });
  }

  void _resumeGame() {
    if (!_isPaused || _isGameOver) return;
    setState(() {
      _isPaused = false;
      _confirmAction = null;
    });
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _restartGame() {
    _ticker.stop();
    setState(_resetState);
    _ticker.start();
  }

  void _quitGame() {
    _ticker.stop();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _onTick(Duration elapsed) {
    if (_isPaused || _isGameOver || _fieldWidth == 0 || _fieldHeight == 0) {
      return;
    }

    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }

    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0)
        .clamp(0.0, 0.05);
    _lastTick = elapsed;

    // 1. Move player via phone tilt when not actively dragging.
    if (!_isDragging && _tiltX.abs() > 0.8) {
      final tiltFactor = (-_tiltX / 5.0).clamp(-1.0, 1.0);
      _playerX = (_playerX + tiltFactor * _tiltMoveSpeed * dt)
          .clamp(0.0, max(0.0, _fieldWidth - _playerWidth));
    }

    // 2. Countdown and elapsed timer (in seconds).
    _secondAccumulator += dt;
    while (_secondAccumulator >= 1.0) {
      _secondAccumulator -= 1.0;
      _remainingSeconds -= 1;
      _elapsedSeconds += 1;
      if (_remainingSeconds <= 0) {
        _remainingSeconds = 0;
        _finishGame();
        return;
      }
    }

    // 3. Spawn falling items at random horizontal positions.
    final spawnInterval = (1.0 - _speedLevel * 0.08).clamp(0.42, 1.0);
    _spawnAccumulator += dt;
    if (_spawnAccumulator >= spawnInterval) {
      _spawnAccumulator = 0;
      _spawnItem();
    }

    // 4. Move falling items & check collisions.
    final fallSpeed = _baseFallSpeed + _speedLevel * _speedStep;
    final playerTop = _fieldHeight - _playerHeight - 8;
    final playerRect = Rect.fromLTWH(
      _playerX + 6,
      playerTop + 8,
      _playerWidth - 12,
      _playerHeight - 12,
    );

    for (var i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];
      item.y += fallSpeed * dt;

      final itemRect = Rect.fromLTWH(
        item.x + 4,
        item.y + 4,
        _itemSize - 8,
        _itemSize - 8,
      );

      if (itemRect.overlaps(playerRect)) {
        _collectItem(item.type);
        _items.removeAt(i);
      } else if (item.y + _itemSize >= _fieldHeight) {
        if (item.type.isDessert) {
          _hp -= 1;
        }
        _items.removeAt(i);
      }
    }

    if (_hp <= 0) {
      _hp = 0;
      _finishGame();
      return;
    }

    setState(() {});
  }

  void _spawnItem() {
    final type = ItemType.values[_random.nextInt(ItemType.values.length)];
    final maxX = max(0.0, _fieldWidth - _itemSize - 16);
    final x = 8.0 + _random.nextDouble() * maxX;
    _items.add(
      FallingItem(
        id: _nextItemId++,
        type: type,
        x: x,
        y: -_itemSize,
      ),
    );
  }

  void _collectItem(ItemType type) {
    _caughtCounts[type] = (_caughtCounts[type] ?? 0) + 1;
    _score += type.score;
    _hp += type.hpDelta;
    _remainingSeconds += type.timeDelta;

    while (_score >= _nextHpMilestone) {
      _hp += 1;
      _nextHpMilestone += 50;
    }

    while (_score >= _nextSpeedMilestone) {
      _speedLevel += 1;
      _nextSpeedMilestone += 100;
    }
  }

  Future<void> _finishGame() async {
    if (_isGameOver) return;
    _isGameOver = true;
    _ticker.stop();

    final result = GameResult(
      playerName: widget.playerName,
      score: _score,
      elapsedSeconds: _elapsedSeconds,
      caughtCounts: Map<ItemType, int>.from(_caughtCounts),
    );

    await _rankingService.addRanking(
      RankingEntry(
        name: result.playerName,
        elapsedSeconds: result.elapsedSeconds,
        score: result.score,
      ),
    );

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => GameOverScreen(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isPaused) {
          _pauseGame();
        }
      },
      child: GameFrame(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _fieldWidth = constraints.maxWidth;
            _fieldHeight = constraints.maxHeight;
            if (!_playerPositioned && _fieldWidth > 0) {
              _playerX = (_fieldWidth - _playerWidth) / 2;
              _playerPositioned = true;
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _isDragging = true,
              onHorizontalDragEnd: (_) => _isDragging = false,
              onHorizontalDragCancel: () => _isDragging = false,
              onHorizontalDragUpdate: (details) {
                if (_isPaused || _isGameOver) return;
                setState(() {
                  _playerX = (_playerX + details.delta.dx)
                      .clamp(0.0, max(0.0, _fieldWidth - _playerWidth));
                });
              },
              child: Stack(
                children: [
                  // Falling items
                  for (final item in _items)
                    Positioned(
                      key: ValueKey(item.id),
                      left: item.x,
                      top: item.y,
                      width: _itemSize,
                      height: _itemSize,
                      child: Image.asset(item.type.imagePath),
                    ),

                  // Player character
                  Positioned(
                    left: _playerX,
                    bottom: 8,
                    width: _playerWidth,
                    height: _playerHeight,
                    child: Image.asset(
                      'assets/images/player.png',
                      fit: BoxFit.contain,
                    ),
                  ),

                  // Top HUD (Score, HP, Time, Pause)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _hudBadge(
                              iconPath: 'assets/images/board.png',
                              text: '$_score',
                            ),
                            const SizedBox(height: 6),
                            _hudBadge(
                              iconPath: 'assets/images/life.png',
                              text: 'x$_hp',
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Time : ${formatTime(_remainingSeconds)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: _pauseGame,
                          child: Image.asset(
                            'assets/images/stop.png',
                            width: 44,
                            height: 44,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Pause overlay & confirmation dialog
                  if (_isPaused) _buildPauseOverlay(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _hudBadge({required String iconPath, required String text}) {
    return Container(
      width: 145,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/title_bg.png'),
          fit: BoxFit.fill,
        ),
      ),
      child: Row(
        children: [
          Image.asset(iconPath, width: 24, height: 24),
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Game pause',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 28),
              if (_confirmAction != null) ...[
                _buildConfirmDialog(),
                const SizedBox(height: 20),
              ] else ...[
                _pauseActionButton(
                  assetPath: 'assets/images/play.png',
                  tooltip: 'Continue',
                  onTap: _resumeGame,
                ),
                const SizedBox(height: 20),
                _pauseActionButton(
                  assetPath: 'assets/images/restart.png',
                  tooltip: 'Restart',
                  onTap: () => setState(() => _confirmAction = 'restart'),
                ),
                const SizedBox(height: 20),
                _pauseActionButton(
                  assetPath: 'assets/images/out.png',
                  tooltip: 'Quit',
                  onTap: () => setState(() => _confirmAction = 'quit'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pauseActionButton({
    required String assetPath,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Image.asset(
          assetPath,
          width: 56,
          height: 56,
        ),
      ),
    );
  }

  Widget _buildConfirmDialog() {
    final isRestart = _confirmAction == 'restart';
    final message = isRestart
        ? 'Whether to abandon the current progress and restart the game'
        : 'Whether to abandon the current progress and quit the game';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: () => setState(() => _confirmAction = null),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('No'),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: isRestart ? _restartGame : _quitGame,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Yes'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
