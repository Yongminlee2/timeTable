import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'model.dart';

Future<ui.Image> _img(String asset) async {
  final c = await ui.instantiateImageCodec((await rootBundle.load(asset)).buffer.asUint8List());
  return (await c.getNextFrame()).image;
}

const _bg = {
  Face.sleep: [Color(0xFF3B3F7A), Color(0xFF1E2250)],
  Face.study: [Color(0xFF7E57C2), Color(0xFF512DA8)],
  Face.sport: [Color(0xFF43C37E), Color(0xFF1E8E5A)],
  Face.eat: [Color(0xFFFFA94D), Color(0xFFF0791B)],
  Face.play: [Color(0xFFFF6FA5), Color(0xFFD6336C)],
  Face.rush: [Color(0xFFFF7043), Color(0xFFD84315)],
  Face.free: [Color(0xFF4C8DF6), Color(0xFF2F63C7)],
  Face.done: [Color(0xFFFFCA3A), Color(0xFFF59F00)],
};
const _decor = {
  Face.sleep: '💤', Face.study: '📚', Face.sport: '⚽', Face.eat: '🍴',
  Face.play: '✨', Face.rush: '💦', Face.free: '🎵', Face.done: '🎉',
};

/// 위젯 카드 한 장을 그림으로 만들어 안드로이드 위젯에 넘긴다 (글씨·배치가 폰마다 같게).
Future<void> renderCard(DateTime now, List<Ev> today, int avatar) async {
  final m = moodAt(now, today);
  final t = now.hour * 60 + now.minute;
  Ev? cur, next;
  for (final e in today) {
    if (t >= e.start && t < e.end) cur ??= e;
    if (e.start > t) next ??= e;
  }
  final av = await _img('assets/roblox/a$avatar.png');
  final icons = <String, ui.Image>{};
  for (final e in [cur, next]) {
    if (e != null && e.icon.isNotEmpty) icons[e.icon] = await _img('assets/games/${e.icon}.png');
  }
  final g = _bg[m.face]!;
  final sleeping = m.face == Face.sleep;

  Widget row(String label, Ev? e, String empty, {bool until = false}) => Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .22), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          if (e == null)
            Text(empty, style: const TextStyle(fontSize: 15, color: Colors.white))
          else ...[
            e.icon.isEmpty
                ? Text(kinds[e.kind].emoji, style: const TextStyle(fontSize: 17))
                : ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: RawImage(image: icons[e.icon], width: 20, height: 20)),
            const SizedBox(width: 5),
            Expanded(
              child: Text(e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            Text(until ? '~' : hhmm(e.start), style: const TextStyle(fontSize: 13, color: Colors.white)),
          ],
        ]),
      );

  final card = Directionality(
    textDirection: TextDirection.ltr,
    child: DefaultTextStyle(
      style: const TextStyle(decoration: TextDecoration.none),
      child: Container(
        width: 360,
        height: 170,
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Row(children: [
          SizedBox(
            width: 110,
            child: Stack(alignment: Alignment.center, children: [
              Transform.rotate(
                angle: m.face == Face.rush ? -.14 : m.face == Face.play ? .1 : 0,
                child: Opacity(opacity: sleeping ? .6 : 1, child: RawImage(image: av, width: 104, height: 104)),
              ),
              Positioned(top: 2, right: 0, child: Text(_decor[m.face]!, style: const TextStyle(fontSize: 24))),
              Positioned(
                bottom: 0,
                left: 4,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Text(m.emoji, style: const TextStyle(fontSize: 24)),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${now.month}/${now.day}(${dayNames[now.weekday - 1]})  ${m.msg}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold)),
              row('지금', cur, '자유시간 🙂', until: true),
              row('다음', next, '오늘 끝! 🎉'),
            ]),
          ),
        ]),
      ),
    ),
  );

  await HomeWidget.renderFlutterWidget(card,
      key: 'card', logicalSize: const Size(360, 170), pixelRatio: 3);
}
