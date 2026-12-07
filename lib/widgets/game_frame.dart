import 'package:flutter/material.dart';

class GameFrame extends StatelessWidget {
  const GameFrame({
    super.key,
    required this.child,
    this.backgroundImage,
  });

  final Widget child;
  final String? backgroundImage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _woodBar(),
            Expanded(
              child: backgroundImage == null
                  ? child
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          backgroundImage!,
                          fit: BoxFit.cover,
                        ),
                        Container(color: Colors.white.withValues(alpha: 0.72)),
                        child,
                      ],
                    ),
            ),
            _woodBar(),
          ],
        ),
      ),
    );
  }

  Widget _woodBar() {
    return Image.asset(
      'assets/images/bottom_bg.png',
      width: double.infinity,
      height: 18,
      fit: BoxFit.fill,
    );
  }
}
