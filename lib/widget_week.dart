import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'model.dart';

Future<ui.Image> _img(String asset) async {
  final c = await ui.instantiateImageCodec((await rootBundle.load(asset)).buffer.asUint8List());
  return (await c.getNextFrame()).image;
}

/// 이번 주 7일 시간표 격자를 한 장의 그림으로 만들어 위젯('week')에 넘긴다.
Future<void> renderWeek(DateTime now, List<Ev> Function(DateTime) on, int avatar, int? viewStart, int? viewEnd, List<int> wd) async {
  final mon = dday(now).subtract(Duration(days: now.weekday - 1));
  final days = [for (var i = 0; i < 7; i++) mon.add(Duration(days: i))];
  final raw = [for (final d in days) on(d)];
  final rawAll = raw.expand((e) => e).toList();
  final auto0 = rawAll.fold(8, (m, e) => e.start ~/ 60 < m ? e.start ~/ 60 : m).clamp(0, 23);
  final auto1 = rawAll.fold(17, (m, e) => (e.end - 1) ~/ 60 > m ? (e.end - 1) ~/ 60 : m).clamp(auto0, 23);
  final h0 = viewStart ?? auto0; // 직접 정한 시간이 있으면 그걸 쓴다
  final h1 = viewEnd != null ? viewEnd - 1 : auto1;
  // 보이는 시간 밖 일정은 그리지 않는다
  final per = [for (final l in raw) l.where((e) => e.end > h0 * 60 && e.start < (h1 + 1) * 60).toList()];
  final all = per.expand((e) => e).toList();
  const w = 430.0, h = 560.0, left = 24.0, headH = 74.0, pad = 8.0;
  final gridH = h - headH - pad - 6;
  final ph = gridH / (h1 - h0 + 1);
  final colW = (w - 2 * pad - left) / wd.length;
  double y(int min) => ((min - h0 * 60) / 60 * ph).clamp(0, gridH);

  final m = moodAt(now, on(now));
  final av = await _img(chickOf(m));
  final mi = await _img('assets/icons/${m.icon}.png');
  final ki = <String, ui.Image>{for (final k in kinds) k.icon: await _img('assets/icons/${k.icon}.png')};
  final icons = <String, ui.Image>{};
  for (final e in all) {
    if (e.icon.isNotEmpty && !icons.containsKey(e.icon)) icons[e.icon] = await _img('assets/games/${e.icon}.png');
  }

  const red = Color(0xFFEF4444), brand = Color(0xFFF5A300), sub = Color(0xFF9A8878);

  Widget block(Ev e) {
    final c = kinds[e.kind].color;
    final h = (e.end - e.start) / 60 * ph;
    final tall = h > 84;
    Widget pic(double s) => e.icon.isNotEmpty
        ? ClipRRect(borderRadius: BorderRadius.circular(3), child: RawImage(image: icons[e.icon], width: s, height: s))
        : RawImage(image: ki[kinds[e.kind].icon], width: s, height: s);
    final time = TextStyle(fontSize: 11.5, height: 1, fontWeight: FontWeight.w800, color: Colors.white);
    final title = Text(e.title,
        textAlign: TextAlign.center,
        maxLines: tall ? 2 : 1,
        style: TextStyle(fontSize: tall ? 14 : 12, height: 1.1, fontWeight: FontWeight.w800, color: Colors.white));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(c, Colors.white, .2)!, c]),
        borderRadius: BorderRadius.circular(9),
        boxShadow: [BoxShadow(color: c.withValues(alpha: .3), blurRadius: 3, offset: const Offset(0, 1))],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(children: [
        if (h > 50) ...[ // 칸이 작으면 시간은 앱에서 보고, 위젯엔 제목만
          Align(alignment: Alignment.topCenter, child: FittedBox(fit: BoxFit.scaleDown, child: Text(hhmm(e.start), style: time))),
          Align(alignment: Alignment.bottomCenter, child: FittedBox(fit: BoxFit.scaleDown, child: Text(hhmm(e.end), style: time))),
        ],
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: tall ? colW - 6 : null,
              child: !tall && h > 50 // 중간 높이: 아이콘을 제목 옆에
                  ? Row(mainAxisSize: MainAxisSize.min, children: [pic(22), const SizedBox(width: 3), title])
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      if (tall) ...[pic(27), title]
                      else if (h > 30) ...[ // 낮은 칸: 그림+제목, 아래에 시작 시간
                        Row(mainAxisSize: MainAxisSize.min, children: [pic(15), const SizedBox(width: 2), title]),
                        Text(hhmm(e.start), style: time),
                      ] else
                        title,
                    ]),
            ),
          ),
        ),
      ]),
    );
  }
  final nowY = y(now.hour * 60 + now.minute);
  final card = Directionality(
    textDirection: TextDirection.ltr,
    child: DefaultTextStyle(
      style: const TextStyle(decoration: TextDecoration.none, color: Color(0xFF1F2430)),
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(color: const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(26)),
        child: Stack(children: [
          // 앱 주간 화면처럼: 연한 배경 + 흰 카드
          const Positioned(
            top: 34,
            left: pad,
            right: pad,
            bottom: pad,
            child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(18)))),
          ),
          // 위: 캐릭터 + 한마디 + 이번 주 날짜
          Positioned(
            top: 4,
            left: 12,
            right: 14,
            height: 28,
            child: Row(children: [
              RawImage(image: av, width: 30, height: 30),
              const SizedBox(width: 5),
              RawImage(image: mi, width: 16, height: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(m.msg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
              ),
              Text('${mon.month}/${mon.day} ~ ${days[6].month}/${days[6].day}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: brand)),
            ]),
          ),
          // 요일 머리글
          for (final i in wd)
            Positioned(
              top: 38,
              left: pad + left + wd.indexOf(i) * colW,
              width: colW,
              height: 38,
              child: Column(children: [
                Text(dayNames[i],
                    style: TextStyle(
                        fontSize: 9,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: i == 6 ? red : sub)),
                Container(
                  width: 19,
                  height: 19,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: dkey(days[i]) == dkey(now) ? const Color(0xFFFFC93C) : null, shape: BoxShape.circle),
                  child: Text('${days[i].day}',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF3A2A22))),
                ),
              ]),
            ),
          // 격자
          Positioned(
            top: headH,
            left: pad,
            right: pad,
            height: gridH,
            child: Stack(children: [
              for (var hr = h0; hr <= h1; hr++) ...[
                Positioned(
                    top: (hr - h0) * ph,
                    left: 0,
                    width: left - 4,
                    child: Text('$hr', textAlign: TextAlign.right, style: const TextStyle(fontSize: 9, color: sub))),
                Positioned(
                    top: (hr - h0) * ph,
                    left: left,
                    right: 0,
                    height: 1,
                    child: const ColoredBox(color: Color(0xFFEEF0F5))),
              ],
              for (final i in wd) ...[
                Positioned(
                    top: 0,
                    bottom: 0,
                    left: left + wd.indexOf(i) * colW,
                    width: 1,
                    child: const ColoredBox(color: Color(0xFFEEF0F5))),
                if (dkey(days[i]) == dkey(now))
                  Positioned(
                      top: 0,
                      bottom: 0,
                      left: left + wd.indexOf(i) * colW,
                      width: colW,
                      child: ColoredBox(color: brand.withValues(alpha: .07))),
                for (final e in per[i])
                  Positioned(
                    top: y(e.start) + 1,
                    left: left + wd.indexOf(i) * colW + 1,
                    width: colW - 2,
                    height: (y(e.end) - y(e.start) - 2).clamp(14, gridH),
                    child: block(e),
                  ),
              ],
              if (nowY > 0 && nowY < gridH)
                Positioned(
                    top: nowY, left: left, right: 0, height: 2, child: const ColoredBox(color: red)),
            ]),
          ),
        ]),
      ),
    ),
  );

  await HomeWidget.renderFlutterWidget(card,
      key: 'week', logicalSize: const Size(w, h), pixelRatio: 3);
}
