import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:home_widget/home_widget.dart';
import 'package:table_calendar/table_calendar.dart';
import 'editor.dart';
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
const bgColor = Color(0xFFFFF6E5); // 삐약 시리즈처럼 따뜻한 크림색
const ink = Color(0xFF3A2A22);
const sub = Color(0xFF9A8878);
const brand = Color(0xFFFFC93C); // 병아리 노랑

Color tint(Color c) => Color.alphaBlend(c.withValues(alpha: .16), Colors.white); // 블록 배경 (불투명 파스텔)
Color deep(Color c) => HSLColor.fromColor(c).withLightness(.28).toColor(); // 블록 글씨

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '우리 시간표',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: brand).copyWith(primary: const Color(0xFFF5A300), onPrimary: ink, secondaryContainer: const Color(0xFFFFE9A8)),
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
      body: SafeArea(
        child: Column(children: [
          _header(now),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: Row(children: [
              Expanded(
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
                  selectedForegroundColor: ink,
                  foregroundColor: sub,
                  side: BorderSide.none,
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                tooltip: '일정 추가',
                onPressed: () => editEv(context, null, _sel),
                style: IconButton.styleFrom(backgroundColor: brand, foregroundColor: ink, fixedSize: const Size(52, 52)),
                icon: const Icon(Icons.add, size: 28),
              ),
            ]),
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
        Container(
          width: 76,
          height: 76,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: tint(color), shape: BoxShape.circle),
          child: Image.asset(chickOf(mood)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${now.month}월 ${now.day}일 ${dayNames[now.weekday - 1]}요일 · 일정 ${today.length}개',
                style: const TextStyle(fontSize: 12, color: sub, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Row(children: [
              ico(mood.icon, 26),
              const SizedBox(width: 6),
              Expanded(
                child: Text(mood.msg,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, height: 1.2)),
              ),
            ]),
          ]),
        ),
        GestureDetector(
          onTap: _pickAvatar,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: tint(color), shape: BoxShape.circle),
            child: ClipOval(child: Image.asset('assets/roblox/a${store.avatar}.png', fit: BoxFit.cover)),
          ),
        ),
      ]),
    );
  }

  void _pickAvatar() => showModalBottomSheet(
        context: context,
        builder: (_) => GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.of(context).viewPadding.bottom),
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

  /// 시간표에 보일 시간 범위를 직접 고르는 창
  void _hoursSheet() {
    var s = (store.viewStart ?? 8).toDouble(), e = (store.viewEnd ?? 24).toDouble();
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + MediaQuery.of(ctx).viewPadding.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('시간표에 보이는 시간', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${s.round()}시 ~ ${e.round()}시',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: brand)),
            RangeSlider(
              values: RangeValues(s, e),
              min: 0,
              max: 24,
              divisions: 24,
              labels: RangeLabels('${s.round()}시', '${e.round()}시'),
              onChanged: (v) => set(() {
                // 최소 1시간은 보이게
                s = v.start;
                e = v.end - v.start < 1 ? (v.start + 1).clamp(1, 24) : v.end;
                if (e - s < 1) s = e - 1;
              }),
              onChangeEnd: (_) => store.setView(s.round(), e.round()),
            ),
            const SizedBox(height: 8),
            const Text('보이는 요일 (위젯도 같이)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              for (var i = 0; i < 7; i++)
                FilterChip(
                  label: Text(dayNames[i]),
                  showCheckmark: false,
                  selected: store.wdays.contains(i),
                  onSelected: (v) {
                    final d = {...store.wdays};
                    v ? d.add(i) : d.remove(i);
                    store.setWdays(d.toList());
                    set(() {});
                  },
                ),
              ActionChip(label: const Text('월~금'), onPressed: () { store.setWdays([0, 1, 2, 3, 4]); set(() {}); }),
              ActionChip(label: const Text('전체'), onPressed: () { store.setWdays([0, 1, 2, 3, 4, 5, 6]); set(() {}); }),
            ]),
            Row(children: [
              TextButton(
                onPressed: () {
                  store.setView(null, null);
                  Navigator.pop(ctx);
                },
                child: const Text('자동 (일정에 맞춤)'),
              ),
              const Spacer(),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('확인')),
            ]),
          ]),
        ),
      ),
    );
  }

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
          if (_tab != 2)
            IconButton(
              tooltip: '보이는 시간',
              onPressed: _hoursSheet,
              icon: const Icon(Icons.schedule, color: brand),
            ),
          TextButton(
            onPressed: () => setState(() => _sel = dday(DateTime.now())),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: ink, textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            child: const Text('오늘'),
          ),
          IconButton(onPressed: () => _move(step), icon: const Icon(Icons.chevron_right, color: sub)),
        ]),
      );

  /// 선명한 그라데이션 일정 칸 — 맨 위 시작 시간, 가운데 제목, 맨 아래 끝 시간
  Widget _block(Ev e, DateTime d, {bool compact = false}) {
    final c = kinds[e.kind].color;
    final tf = compact ? 12.0 : 15.0; // 시간 글씨 크기
    final time = TextStyle(fontSize: tf, height: 1, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: .9));
    return GestureDetector(
      onTap: () => editEv(context, e, d),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 12, vertical: compact ? 3 : 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.lerp(c, Colors.white, .2)!, c]),
          borderRadius: BorderRadius.circular(compact ? 10 : 18),
          boxShadow: [
            BoxShadow(color: c.withValues(alpha: .35), blurRadius: compact ? 4 : 10, offset: Offset(0, compact ? 1.5 : 4)),
          ],
        ),
        child: LayoutBuilder(builder: (_, box) {
          if (!compact) {
            // 넓은 칸(일간·월간 목록): 그림 · 이름 · 시간을 가로로
            if (box.maxHeight < 62) {
              return Row(children: [
                evIcon(e, 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
                Text('${hhmm(e.start)}~${hhmm(e.end)}', style: time.copyWith(fontSize: 13)),
              ]);
            }
            return Row(children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .28), shape: BoxShape.circle),
                child: evIcon(e, 36),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, height: 1.15, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${hhmm(e.start)} ~ ${hhmm(e.end)}', style: time.copyWith(fontSize: 14)),
                ]),
              ),
            ]);
          }
          final tall = box.maxHeight > (compact ? 58 : 76); // 칸이 짧으면 그림은 빼고 글씨만
          final title = Text(e.title,
              textAlign: TextAlign.center,
              maxLines: tall ? 2 : 1,
              style: TextStyle(fontSize: compact ? 13 : 18, height: 1.15, fontWeight: FontWeight.w800, color: Colors.white));
          // 보이는 시간에 잘려 아주 낮아진 칸은 제목만 (시간 글씨와 겹치지 않게)
          if (compact && box.maxHeight < 34) return Center(child: FittedBox(fit: BoxFit.scaleDown, child: title));
          return Stack(children: [
            Align(alignment: Alignment.topCenter, child: FittedBox(fit: BoxFit.scaleDown, child: Text(hhmm(e.start), style: time))),
            Align(alignment: Alignment.bottomCenter, child: FittedBox(fit: BoxFit.scaleDown, child: Text(hhmm(e.end), style: time))),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: tall ? box.maxWidth - (compact ? 4 : 24) : null,
                  child: !tall && compact && box.maxHeight > 34 // 중간 높이: 아이콘을 제목 옆에
                      ? Row(mainAxisSize: MainAxisSize.min, children: [evIcon(e, 17), const SizedBox(width: 3), title])
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          if (tall) evIcon(e, compact ? 28 : 36),
                          title,
                        ]),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }
  // ───────── 일간 ─────────
  int get _h0 => store.viewStart ?? 6;
  int get _h1 => (store.viewEnd ?? 23) - 1;
  static const _hh = 64.0;

  Widget _dayView(DateTime now) {
    final list = store.on(_sel).where((e) => e.end > _h0 * 60 && e.start < (_h1 + 1) * 60).toList();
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
                const Positioned(top: 120, left: 0, right: 0, child: Center(child: Text('쉬는 날이에요', style: TextStyle(color: sub)))),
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
    final auto0 = all.fold(8, (m, e) => e.start ~/ 60 < m ? e.start ~/ 60 : m).clamp(0, 23);
    final auto1 = all.fold(17, (m, e) => (e.end - 1) ~/ 60 > m ? (e.end - 1) ~/ 60 : m).clamp(auto0, 23);
    _wh0 = store.viewStart ?? auto0; // 직접 정한 시간이 있으면 그걸 쓴다
    _wh1 = store.viewEnd != null ? store.viewEnd! - 1 : auto1;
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
          for (final i in store.wdays)
            Expanded(child: _weekHead(mon.add(Duration(days: i)), now)),
        ]),
      ),
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          // 화면 높이에 맞추되, 40분짜리 칸에도 시간이 보일 높이는 지킨다 (넘치면 위아래로 밀기)
          final rows = _wh1 - _wh0 + 1;
          _wph = ((box.maxHeight - 12) / rows).clamp(64.0, 80.0);
          final total = rows * _wph;
          return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18))),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 8),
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
                for (final i in store.wdays) Expanded(child: _weekCol(mon.add(Duration(days: i)), now, y)),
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
                color: d.weekday == 7 ? const Color(0xFFEF4444) : d.weekday == 6 ? const Color(0xFF4D8DFF) : sub)),
        const SizedBox(height: 3),
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: today ? brand : null, shape: BoxShape.circle),
          child: Text('${d.day}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ink)),
        ),
      ]),
    );
  }

  Widget _weekCol(DateTime d, DateTime now, double Function(int) y) {
    final list = store.on(d).where((e) => e.end > _wh0 * 60 && e.start < (_wh1 + 1) * 60).toList();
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
            todayDecoration: BoxDecoration(color: brand.withValues(alpha: .3), shape: BoxShape.circle),
            todayTextStyle: const TextStyle(color: ink, fontWeight: FontWeight.w800),
            selectedDecoration: const BoxDecoration(color: brand, shape: BoxShape.circle),
            selectedTextStyle: const TextStyle(color: ink, fontWeight: FontWeight.w900),
            weekendTextStyle: const TextStyle(color: Color(0xFFEF4444)),
            markersMaxCount: 3,
          ),
          calendarBuilders: CalendarBuilders(
            dowBuilder: (_, d) => Center(
              child: Text(dayNames[d.weekday - 1],
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: d.weekday == 7 ? const Color(0xFFEF4444) : d.weekday == 6 ? const Color(0xFF4D8DFF) : sub)),
            ),
            markerBuilder: (_, d, evs) => Positioned(
              bottom: 1,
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
                    Padding(padding: const EdgeInsets.only(bottom: 10), child: SizedBox(height: 84, child: _block(e, _sel))),
                ],
              ),
      ),
    ]);
  }
}
