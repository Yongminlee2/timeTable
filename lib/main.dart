import 'dart:async';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:table_calendar/table_calendar.dart';
import 'editor.dart';
import 'mascot.dart';
import 'model.dart';

final store = Store();

/// 위젯이 30분마다 깨워 주면(안드로이드 위젯 갱신 주기) 앱을 안 열어도 위젯 그림을 새로 그린다.
@pragma('vm:entry-point')
Future<void> widgetRefresh(Uri? _) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store().load(); // load() 끝에서 위젯을 다시 그린다
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  await HomeWidget.registerInteractivityCallback(widgetRefresh);  runApp(const App());
}

// ───────── 디자인 기준 (구글/삼성 캘린더 느낌: 연한 배경 + 흰 카드 + 파스텔 블록) ─────────
const bgColor = Color(0xFFF5F6FA);
const ink = Color(0xFF1F2430);
const sub = Color(0xFF8A90A0);
const brand = Color(0xFF5B7CFA);

Color tint(Color c) => Color.alphaBlend(c.withValues(alpha: .16), Colors.white); // 블록 배경 (불투명 파스텔)
Color deep(Color c) => HSLColor.fromColor(c).withLightness(.28).toColor(); // 블록 글씨

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '우리 시간표',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: brand,
          useMaterial3: true,
          scaffoldBackgroundColor: bgColor,
          textTheme: Typography.blackMountainView.apply(bodyColor: ink, displayColor: ink),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.white,
            showDragHandle: true,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          ),
        ),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Timer? _t;
  int _tab = 1; // 0 일간 1 주간 2 월간
  DateTime _sel = dday(DateTime.now()); // 세 화면이 같이 쓰는 기준 날짜

  static DateTime _monday(DateTime d) => dday(d).subtract(Duration(days: d.weekday - 1));

  @override
  void initState() {
    super.initState();
    store.addListener(_r);
    _t = Timer.periodic(const Duration(seconds: 30), (_) => _r()); // 표정 갱신
  }

  void _r() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    _t?.cancel();
    store.removeListener(_r);
    super.dispose();
  }

  void _move(int days) => setState(() => _sel = _sel.add(Duration(days: days)));

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => editEv(context, null, _sel),
        backgroundColor: brand,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 30),
      ),
      body: SafeArea(
        child: Column(children: [
          _header(now),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('일간')),
                  ButtonSegment(value: 1, label: Text('주간')),
                  ButtonSegment(value: 2, label: Text('월간')),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white,
                  selectedBackgroundColor: brand,
                  selectedForegroundColor: Colors.white,
                  foregroundColor: sub,
                  side: BorderSide.none,
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          Expanded(child: [_dayView(now), _weekView(now), _monthView(now)][_tab]),
        ]),
      ),
    );
  }

  // ───────── 위: 인사 카드 ─────────
  Widget _header(DateTime now) {
    final today = store.on(now);
    final mood = moodAt(now, today);
    final nowMin = now.hour * 60 + now.minute;
    final cur = today.where((e) => nowMin >= e.start && nowMin < e.end);
    final color = cur.isNotEmpty ? kinds[cur.first.kind].color : brand;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: color.withValues(alpha: .15), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        GestureDetector(
          onTap: _pickAvatar,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: tint(color), shape: BoxShape.circle),
            child: ClipOval(
              child: Opacity(
                opacity: mood.face == Face.sleep ? .55 : 1,
                child: Image.asset('assets/roblox/a${store.avatar}.png', fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${now.month}월 ${now.day}일 ${dayNames[now.weekday - 1]}요일 · 일정 ${today.length}개',
                style: const TextStyle(fontSize: 12, color: sub, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('${mood.emoji} ${mood.msg}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, height: 1.2)),
          ]),
        ),
        Mascot(face: mood.face, shirt: color, size: 44),
      ]),
    );
  }

  void _pickAvatar() => showModalBottomSheet(
        context: context,
        builder: (_) => GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (var i = 0; i < Store.avatarCount; i++)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  store.setAvatar(i);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: i == store.avatar ? Border.all(color: brand, width: 3) : null,
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Image.asset('assets/roblox/a$i.png'),
                ),
              ),
          ],
        ),
      );

  // ───────── 공통: 날짜 이동 줄 ─────────
  Widget _nav(String title, int step) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          IconButton(onPressed: () => _move(-step), icon: const Icon(Icons.chevron_left, color: sub)),
          Expanded(
            child: Center(
              child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _sel = dday(DateTime.now())),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: const Text('오늘'),
          ),
          IconButton(onPressed: () => _move(step), icon: const Icon(Icons.chevron_right, color: sub)),
        ]),
      );

  /// 파스텔 일정 블록 (왼쪽 굵은 띠 + 연한 배경)
  Widget _block(Ev e, DateTime d, {bool compact = false}) {
    final c = kinds[e.kind].color;
    return GestureDetector(
      onTap: () => editEv(context, e, d),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 10, vertical: compact ? 2 : 8),
        decoration: BoxDecoration(
          color: tint(c),
          borderRadius: BorderRadius.circular(compact ? 8 : 12),
          border: Border(left: BorderSide(color: c, width: compact ? 3 : 4)),
        ),
        child: compact
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // 아이콘 옆에 시작 시간, 제목 한 줄, 그 아래 끝 시간 (1시간 칸에도 시간이 보이게)
                Row(children: [
                  evIcon(e, 14),
                  const SizedBox(width: 2),
                  Expanded(
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown, // 칸이 좁으면 글씨가 줄어서 시간이 안 잘림
                      child: Text(hhmm(e.start),
                          style: TextStyle(fontSize: 9, height: 1, color: deep(c))),
                    ),
                  ),
                ]),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: e.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(
                          text: '\n~${hhmm(e.end)}',
                          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w500)),
                    ]),
                    maxLines: 3,
                    overflow: TextOverflow.fade,
                    style: TextStyle(fontSize: 9.5, height: 1.15, color: deep(c)),
                  ),
                ),
              ])
            : Row(children: [
                evIcon(e, 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(e.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: deep(c))),
                    Text('${hhmm(e.start)} - ${hhmm(e.end)}',
                        style: TextStyle(fontSize: 12, color: deep(c).withValues(alpha: .75))),
                  ]),
                ),
                if (e.repeats) Icon(Icons.repeat, size: 16, color: deep(c)),
              ]),
      ),
    );
  }

  // ───────── 일간 ─────────
  static const _h0 = 6, _h1 = 22, _hh = 64.0;

  Widget _dayView(DateTime now) {
    final list = store.on(_sel);
    final isToday = dkey(_sel) == dkey(now);
    double y(int min) => ((min - _h0 * 60) / 60 * _hh).clamp(0, (_h1 - _h0 + 1) * _hh);
    return Column(children: [
      _nav('${_sel.month}월 ${_sel.day}일 (${dayNames[_sel.weekday - 1]})', 1),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
          child: SizedBox(
            height: (_h1 - _h0 + 1) * _hh,
            child: Stack(children: [
              for (var h = _h0; h <= _h1; h++)
                Positioned(
                  top: (h - _h0) * _hh,
                  left: 0,
                  right: 0,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                        width: 40,
                        child: Text('$h시', style: const TextStyle(fontSize: 11, color: sub, height: 1))),
                    const Expanded(child: Divider(height: 1, color: Color(0xFFE6E8EF))),
                  ]),
                ),
              // ponytail: 시간이 겹치는 일정은 겹쳐 그림 — 나란히 배치로 업그레이드 가능
              for (final e in list)
                Positioned(
                  top: y(e.start) + 1,
                  height: (y(e.end) - y(e.start) - 2).clamp(40, 2000),
                  left: 46,
                  right: 0,
                  child: _block(e, _sel),
                ),
              if (isToday)
                Positioned(
                  top: y(now.hour * 60 + now.minute) - 5,
                  left: 36,
                  right: 0,
                  child: const Row(children: [
                    Icon(Icons.circle, size: 10, color: Color(0xFFEF4444)),
                    Expanded(child: Divider(height: 2, thickness: 2, color: Color(0xFFEF4444))),
                  ]),
                ),
              if (list.isEmpty)
                const Positioned(top: 120, left: 0, right: 0, child: Center(child: Text('쉬는 날이에요 🛋️', style: TextStyle(color: sub)))),
            ]),
          ),
        ),
      ),
    ]);
  }

  // ───────── 주간: 학교 시간표처럼 요일 × 시간 격자 ─────────
  int _wh0 = 8, _wh1 = 18; // 그 주 일정에 맞춰 시간 범위를 자동으로 정함
  double _wph = 46;

  Widget _weekView(DateTime now) {
    final mon = _monday(_sel);
    final sun = mon.add(const Duration(days: 6));
    final all = [for (var i = 0; i < 7; i++) ...store.on(mon.add(Duration(days: i)))];
    _wh0 = all.fold(8, (m, e) => e.start ~/ 60 < m ? e.start ~/ 60 : m).clamp(0, 23);
    _wh1 = all.fold(17, (m, e) => (e.end - 1) ~/ 60 > m ? (e.end - 1) ~/ 60 : m).clamp(_wh0, 23);
    double y(int min) => ((min - _wh0 * 60) / 60 * _wph).clamp(0, (_wh1 - _wh0 + 1) * _wph);
    return Column(children: [
      _nav('${mon.month}/${mon.day} ~ ${sun.month}/${sun.day}', 7),
      Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Row(children: [
          const SizedBox(width: 30),
          for (var i = 0; i < 7; i++)
            Expanded(child: _weekHead(mon.add(Duration(days: i)), now)),
        ]),
      ),
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          // 화면 높이에 맞춰 시간 간격을 늘리고 줄여서 스크롤 없이 한눈에 보이게
          final rows = _wh1 - _wh0 + 1;
          _wph = ((box.maxHeight - 12) / rows).clamp(30.0, 70.0);
          final total = rows * _wph;
          return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18))),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 70),
            child: SizedBox(
              height: total,
              child: Row(children: [
                SizedBox(
                  width: 30,
                  child: Stack(children: [
                    for (var h = _wh0; h <= _wh1; h++)
                      Positioned(
                        top: (h - _wh0) * _wph + 2,
                        left: 0,
                        right: 4,
                        child: Text('$h', textAlign: TextAlign.right, style: const TextStyle(fontSize: 10, color: sub)),
                      ),
                  ]),
                ),
                for (var i = 0; i < 7; i++) Expanded(child: _weekCol(mon.add(Duration(days: i)), now, y)),
              ]),
            ),
          ),
        );
        }),
      ),
    ]);
  }

  Widget _weekHead(DateTime d, DateTime now) {
    final today = dkey(d) == dkey(now);
    return GestureDetector(
      onTap: () => setState(() {
        _sel = d;
        _tab = 0; // 날짜를 누르면 그날 일간 보기로
      }),
      child: Column(children: [
        Text(dayNames[d.weekday - 1],
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: d.weekday == 7 ? const Color(0xFFEF4444) : d.weekday == 6 ? brand : sub)),
        const SizedBox(height: 3),
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: today ? brand : null, shape: BoxShape.circle),
          child: Text('${d.day}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: today ? Colors.white : ink)),
        ),
      ]),
    );
  }

  Widget _weekCol(DateTime d, DateTime now, double Function(int) y) {
    final list = store.on(d);
    final isToday = dkey(d) == dkey(now);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => editEv(context, null, d),
      child: Container(
        decoration: BoxDecoration(
          color: isToday ? brand.withValues(alpha: .05) : null,
          border: const Border(left: BorderSide(color: Color(0xFFEEF0F5))),
        ),
        child: Stack(children: [
          for (var h = _wh0; h <= _wh1; h++)
            Positioned(
              top: (h - _wh0) * _wph,
              left: 0,
              right: 0,
              child: const Divider(height: 1, color: Color(0xFFEEF0F5)),
            ),
          for (final e in list)
            Positioned(
              top: y(e.start) + 1,
              height: (y(e.end) - y(e.start) - 2).clamp(22, 2000),
              left: 1.5,
              right: 1.5,
              child: _block(e, d, compact: true),
            ),
          if (isToday)
            Positioned(
              top: y(now.hour * 60 + now.minute),
              left: 0,
              right: 0,
              child: const Divider(height: 2, thickness: 2, color: Color(0xFFEF4444)),
            ),
        ]),
      ),
    );
  }

  // ───────── 월간 ─────────
  Widget _monthView(DateTime now) {
    final sel = store.on(_sel);
    return Column(children: [
      _nav('${_sel.year}년 ${_sel.month}월', 30),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: TableCalendar<Ev>(
          firstDay: DateTime(2020),
          lastDay: DateTime(2035),
          focusedDay: _sel,
          selectedDayPredicate: (d) => isSameDay(d, _sel),
          onDaySelected: (d, _) => setState(() => _sel = dday(d)),
          onPageChanged: (d) => setState(() => _sel = DateTime(d.year, d.month, 1)),
          eventLoader: store.on,
          startingDayOfWeek: StartingDayOfWeek.monday,
          headerVisible: false,
          rowHeight: 50,
          daysOfWeekHeight: 28,
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            todayDecoration: BoxDecoration(color: brand.withValues(alpha: .15), shape: BoxShape.circle),
            todayTextStyle: const TextStyle(color: brand, fontWeight: FontWeight.w800),
            selectedDecoration: const BoxDecoration(color: brand, shape: BoxShape.circle),
            weekendTextStyle: const TextStyle(color: Color(0xFFEF4444)),
            markersMaxCount: 3,
          ),
          calendarBuilders: CalendarBuilders(
            dowBuilder: (_, d) => Center(
              child: Text(dayNames[d.weekday - 1],
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: d.weekday == 7 ? const Color(0xFFEF4444) : d.weekday == 6 ? brand : sub)),
            ),
            markerBuilder: (_, d, evs) => Positioned(
              bottom: 5,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final e in evs.take(3))
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(color: kinds[e.kind].color, shape: BoxShape.circle),
                  ),
              ]),
            ),
          ),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Text('${_sel.month}월 ${_sel.day}일 (${dayNames[_sel.weekday - 1]})',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ),
      ),
      Expanded(
        child: sel.isEmpty
            ? const Center(child: Text('일정이 없어요', style: TextStyle(color: sub)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                children: [
                  for (final e in sel)
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: _block(e, _sel)),
                ],
              ),
      ),
    ]);
  }
}
