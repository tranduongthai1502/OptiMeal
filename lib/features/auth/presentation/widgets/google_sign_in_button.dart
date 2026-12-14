// Lucian UX/UI Prompt #401 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#401
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    required this.onPressed,
    required this.isLoading,
    required this.isSuccess,
    super.key,
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final motionDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 550);
    final label = isLoading
        ? (isEnglish ? 'Connecting to Google...' : 'Đang kết nối Google...')
        : isSuccess
            ? (isEnglish ? 'Signed in' : 'Đã đăng nhập')
            : (isEnglish ? 'Continue with Google' : 'Tiếp tục với Google');
    final foreground =
        isDark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);

    return AnimatedSize(
      duration: motionDuration,
      curve: Curves.easeOutBack,
      alignment: Alignment.center,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.only(left: 12, right: 16),
          foregroundColor: foreground,
          backgroundColor: isDark ? const Color(0xFF131314) : Colors.white,
          side: BorderSide(
            color: isDark ? const Color(0xFF8E918F) : const Color(0xFF747775),
          ),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.25,
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: _GoogleStatusMark(
                isLoading: isLoading,
                isSuccess: isSuccess,
              ),
            ),
            const SizedBox(width: 10),
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.18),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: AppText(
                label,
                key: ValueKey(label),
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleStatusMark extends StatefulWidget {
  const _GoogleStatusMark({required this.isLoading, required this.isSuccess});

  final bool isLoading;
  final bool isSuccess;

  @override
  State<_GoogleStatusMark> createState() => _GoogleStatusMarkState();
}

class _GoogleStatusMarkState extends State<_GoogleStatusMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _GoogleStatusMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (widget.isLoading && !_reduceMotion) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSuccess) {
      return const SizedBox(
        key: ValueKey('success'),
        width: 20,
        height: 20,
        child: Icon(Icons.check_rounded, size: 20, color: Color(0xFF34A853)),
      );
    }

    if (widget.isLoading) {
      final spinner = SizedBox(
        key: const ValueKey('loading'),
        width: 20,
        height: 20,
        child: CustomPaint(painter: _GoogleSpinnerPainter()),
      );
      if (_reduceMotion) return spinner;
      return RotationTransition(turns: _controller, child: spinner);
    }

    return const SizedBox(
      key: ValueKey('google'),
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleMarkPainter()),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  static const _colors = [
    Color(0xFFEA4335),
    Color(0xFF4285F4),
    Color(0xFF34A853),
    Color(0xFFFBBC05),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _colors.length; i++) {
      stroke.color = _colors[i];
      canvas.drawArc(rect, -math.pi / 2 + i * math.pi / 2, math.pi / 2 - 0.12,
          false, stroke);
    }
    stroke.color = _colors[1];
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2),
      Offset(size.width - 2, size.height / 2),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleMarkPainter oldDelegate) => false;
}

class _GoogleSpinnerPainter extends CustomPainter {
  _GoogleSpinnerPainter();

  static const _colors = [
    Color(0xFFEA4335),
    Color(0xFF4285F4),
    Color(0xFF34A853),
    Color(0xFFFBBC05),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _colors.length; i++) {
      paint.color = _colors[i];
      canvas.drawArc(rect, i * math.pi / 2, 0.9, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GoogleSpinnerPainter oldDelegate) => false;
}
