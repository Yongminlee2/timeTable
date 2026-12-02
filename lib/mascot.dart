import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';

/// 네모난 블록 캐릭터. 표정·소품·옷 색이 [face] 에 따라 바뀐다.
class Mascot extends StatelessWidget {
  final Face face;
  final Color shirt;
  final double size;
  const Mascot({super.key, required this.face, required this.shirt, this.size = 120});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size * .8,
        height: size,
        child: CustomPaint(painter: _P(face, shirt)),
      );
}

class _P extends CustomPainter {
  final Face face;
  final Color shirt;
  _P(this.face, this.shirt);

  static const skin = Color(0xFFF7D154);
  static const ink = Color(0xFF2B2B2B);

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 80, s.height / 100); // 80x100 좌표계
    final f = Paint()..color = skin;
    void r(double x, double y, double w, double h, Paint p) =>
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(4)), p);
    final line = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    final fill = Paint()..color = ink;

    final sweat = face == Face.rush;
    // 다리 · 몸통 · 팔
    r(24, 74, 15, 24, Paint()..color = const Color(0xFF5BA05B));
    r(41, 74, 15, 24, Paint()..color = const Color(0xFF5BA05B));
    r(22, 42, 36, 34, Paint()..color = shirt);
    final armUp = face == Face.sport || face == Face.play || face == Face.done;
    r(8, armUp ? 22 : 42, 14, armUp ? 26 : 30, f);
    r(58, armUp ? 22 : 42, 14, armUp ? 26 : 30, f);
    // 머리 + 머리카락
    r(18, 4, 44, 40, f);
    r(18, 2, 44, 12, Paint()..color = const Color(0xFF5A3A22));

    // 눈
    switch (face) {
      case Face.sleep:
        for (final x in [30.0, 50.0]) {
          c.drawArc(Rect.fromLTWH(x - 5, 20, 10, 8), 0, 3.14, false, line);
        }
      case Face.sport || Face.done || Face.eat:
        for (final x in [30.0, 50.0]) {
          c.drawArc(Rect.fromLTWH(x - 5, 21, 10, 9), 3.14, 3.14, false, line);
        }
      case Face.play:
        for (final x in [30.0, 50.0]) {
          _star(c, Offset(x, 25), 6, Paint()..color = const Color(0xFFE53935));
        }
      case Face.rush:
        for (final x in [30.0, 50.0]) {
          c.drawCircle(Offset(x, 25), 5, Paint()..color = Colors.white);
          c.drawCircle(Offset(x, 25), 5, line..strokeWidth = 1.5);
          c.drawCircle(Offset(x, 25), 2, fill);
        }
        line.strokeWidth = 2.5;
      case Face.study:
        for (final x in [30.0, 50.0]) {
          c.drawCircle(Offset(x, 26), 3, fill);
        }
        c.drawLine(const Offset(25, 18), const Offset(35, 20), line);
        c.drawLine(const Offset(55, 18), const Offset(45, 20), line);
      case Face.free:
        for (final x in [30.0, 50.0]) {
          c.drawCircle(Offset(x, 25), 3, fill);
        }
    }
    // 입
    switch (face) {
      case Face.sleep:
        c.drawLine(const Offset(36, 36), const Offset(44, 36), line);
      case Face.study:
        c.drawLine(const Offset(35, 36), const Offset(45, 36), line);
      case Face.rush:
        c.drawOval(Rect.fromCenter(center: const Offset(40, 37), width: 8, height: 9), fill);
      case Face.sport || Face.eat || Face.play:
        c.drawArc(Rect.fromLTWH(32, 29, 16, 12), 0, 3.14, true, fill);
      case Face.free || Face.done:
        c.drawArc(Rect.fromLTWH(32, 30, 16, 9), 0, 3.14, false, line);
    }
    // 소품
    switch (face) {
      case Face.study: // 책
        r(26, 50, 28, 20, Paint()..color = const Color(0xFFD94F4F));
        r(30, 54, 20, 12, Colors.white.toPaint());
      case Face.sport: // 공
        c.drawCircle(const Offset(68, 14), 8, Colors.white.toPaint());
        c.drawCircle(const Offset(68, 14), 8, line..strokeWidth = 1.5);
        line.strokeWidth = 2.5;
      case Face.eat: // 밥그릇
        c.drawArc(Rect.fromLTWH(26, 52, 28, 22), 0, 3.14, true, Colors.white.toPaint());
        c.drawArc(Rect.fromLTWH(26, 52, 28, 22), 0, 3.14, true, line..strokeWidth = 1.5);
        line.strokeWidth = 2.5;
      case Face.sleep:
        final t = TextPainter(
          text: TextSpan(text: 'Z z', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF5C6BC0))),
          textDirection: TextDirection.ltr,
        );
        t.layout();
        t.paint(c, const Offset(60, -2));
      default:
    }
    if (sweat) c.drawOval(const Rect.fromLTWH(60, 14, 5, 8), Paint()..color = const Color(0xFF4FC3F7));
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * .45;
      final a = -1.5708 + i * 0.6283;
      final pt = Offset(o.dx + rad * math.cos(a), o.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(_P o) => o.face != face || o.shirt != shirt;
}

extension on Color {
  Paint toPaint() => Paint()..color = this;
}
