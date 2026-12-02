import 'dart:async';
import 'package:flutter/material.dart';
import 'mascot.dart';
import 'model.dart';

final store = Store();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '우리 시간표',
        theme: ThemeData(colorSchemeSeed: const Color(0xFF4C8DF6), useMaterial3: true),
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
  DateTime _week = _monday(DateTime.now());
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _sel = dday(DateTime.now());

  static DateTime _monday(DateTime d) => dday(d).subtract(Duration(days: d.weekday - 1));

  @override
  void initState() {
    super.initState();
    store.addListener(_r);
    // 시간이 흐르면 캐릭터 표정이 바뀌도록 30초마다 다시 그림
    _t = Timer.periodic(const Duration(seconds: 30), (_) => _r());
  }

  void _r() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    _t?.cancel();
    store.removeListener(_r);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = store.on(now);
    final mood = moodAt(now, today);
    final nowMin = now.hour * 60 + now.minute;
    final cur = today.where((e) => nowMin >= e.start && nowMin < e.end);
    final shirt = cur.isNotEmpty ? kinds[cur.first.kind].color : const Color(0xFF4C8DF6);

    return DefaultTabController(
      length: 3,
      initialIndex: 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('우리 시간표'),
          bottom: const TabBar(
            labelStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            tabs: [
              Tab(icon: Icon(Icons.today), text: '일간'),
              Tab(icon: Icon(Icons.view_week), text: '주간'),
              Tab(icon: Icon(Icons.calendar_month), text: '월간'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => editEv(context, null, _sel),
          icon: const Icon(Icons.add),
          label: const Text('일정'),
        ),
        body: Column(children: [
          Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: shirt.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              // 캐릭터를 누르면 다른 로블록스 친구로 바꿀 수 있어요
              GestureDetector(
                onTap: () => _pickAvatar(context),
                child: Opacity(
                  opacity: mood.face == Face.sleep ? .55 : 1,
                  child: Image.asset('assets/roblox/a${store.avatar}.png', width: 100, height: 100),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${mood.emoji} ${mood.msg}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('오늘 일정 ${today.length}개 · 캐릭터를 눌러 바꿔요',
                      style: const TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
              ),
              Mascot(face: mood.face, shirt: shirt, size: 64),
            ]),
          ),
          Expanded(child: TabBarView(children: [_dayView(now), _weekView(now), _monthView()])),
        ]),
      ),
    );
  }

  void _pickAvatar(BuildContext context) => showModalBottomSheet(
        context: context,
        builder: (_) => GridView.count(
          crossAxisCount: 4,
          padding: const EdgeInsets.all(12),
          children: [
            for (var i = 0; i < Store.avatarCount; i++)
              InkWell(
                onTap: () {
                  store.setAvatar(i);
                  Navigator.pop(context);
                },
                child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Image.asset('assets/roblox/a$i.png')),
              ),
          ],
        ),
      );

  // ───────── 일간 (시간대별 막대) ─────────
  static const _h0 = 6, _h1 = 23, _hh = 60.0; // 6시~23시, 한 시간 60px

  Widget _dayView(DateTime now) {
    final list = store.on(_sel);
    final isToday = dkey(_sel) == dkey(now);
    double y(int min) => ((min - _h0 * 60) / 60 * _hh).clamp(0, (_h1 - _h0 + 1) * _hh);
    return Column(children: [
      _nav('${_sel.month}/${_sel.day}(${dayNames[_sel.weekday - 1]})',
          () => setState(() => _sel = _sel.subtract(const Duration(days: 1))),
          () => setState(() => _sel = _sel.add(const Duration(days: 1))),
          () => setState(() => _sel = dday(DateTime.now()))),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 90),
          child: SizedBox(
            height: (_h1 - _h0 + 1) * _hh,
            child: Stack(children: [
              for (var h = _h0; h <= _h1; h++)
                Positioned(
                  top: (h - _h0) * _hh,
                  left: 0,
                  right: 0,
                  child: Row(children: [
                    SizedBox(width: 44, child: Text('${h.toString().padLeft(2, '0')}:00', style: const TextStyle(fontSize: 12, color: Colors.black45))),
                    const Expanded(child: Divider(height: 1)),
                  ]),
                ),
              // ponytail: 시간이 겹치는 일정은 겹쳐 그림, 필요하면 나란히 배치로 업그레이드
              for (final e in list)
                Positioned(
                  top: y(e.start),
                  height: (y(e.end) - y(e.start)).clamp(34, 2000),
                  left: 50,
                  right: 0,
                  child: GestureDetector(
                    onTap: () => editEv(context, e, _sel),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: kinds[e.kind].color.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        evIcon(e, 28),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${e.title}\n${hhmm(e.start)}-${hhmm(e.end)}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, height: 1.2)),
                        ),
                      ]),
                    ),
                  ),
                ),
              if (isToday)
                Positioned(
                  top: y(now.hour * 60 + now.minute),
                  left: 40,
                  right: 0,
                  child: const Row(children: [
                    Icon(Icons.circle, size: 10, color: Colors.red),
                    Expanded(child: Divider(height: 2, thickness: 2, color: Colors.red)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    ]);
  }

  // ───────── 주간 ─────────
  Widget _weekView(DateTime now) {
    final end = _week.add(const Duration(days: 6));
    return Column(children: [
      _nav('${_week.month}/${_week.day} ~ ${end.month}/${end.day}',
          () => setState(() => _week = _week.subtract(const Duration(days: 7))),
          () => setState(() => _week = _week.add(const Duration(days: 7))),
          () => setState(() => _week = _monday(DateTime.now()))),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 90),
          children: [for (var i = 0; i < 7; i++) _dayCard(_week.add(Duration(days: i)), now)],
        ),
      ),
    ]);
  }

  Widget _nav(String title, VoidCallback prev, VoidCallback next, VoidCallback today) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(onPressed: prev, icon: const Icon(Icons.chevron_left)),
          TextButton(
              onPressed: today,
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          IconButton(onPressed: next, icon: const Icon(Icons.chevron_right)),
        ],
      );

  Widget _dayCard(DateTime d, DateTime now) {
    final isToday = dkey(d) == dkey(now);
    final list = store.on(d);
    return Card(
      color: isToday ? Theme.of(context).colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 44,
            child: Column(children: [
              Text(dayNames[d.weekday - 1],
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: d.weekday == 7 ? Colors.red : d.weekday == 6 ? Colors.blue : null)),
              Text('${d.day}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('쉬는 날 🛋️', style: TextStyle(color: Colors.black45)))
                : Column(children: [for (final e in list) _evTile(e, d)]),
          ),
          IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => editEv(context, null, d),
              icon: const Icon(Icons.add_circle_outline)),
        ]),
      ),
    );
  }

  Widget _evTile(Ev e, DateTime d) {
    final k = kinds[e.kind];
    return InkWell(
      onTap: () => editEv(context, e, d),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
            color: k.color.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: k.color, width: 4))),
        child: Row(children: [
          evIcon(e, 26),
          const SizedBox(width: 6),
          Expanded(child: Text(e.title, overflow: TextOverflow.ellipsis)),
          if (e.repeats) const Icon(Icons.repeat, size: 14),
          const SizedBox(width: 4),
          Text('${hhmm(e.start)}-${hhmm(e.end)}', style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }

  // ───────── 월간 ─────────
  Widget _monthView() {
    final first = _month;
    final lead = first.weekday - 1;
    final days = DateTime(first.year, first.month + 1, 0).day;
    final rows = ((lead + days) / 7).ceil();
    final sel = store.on(_sel);
    return Column(children: [
      _nav('${first.year}년 ${first.month}월',
          () => setState(() => _month = DateTime(first.year, first.month - 1)),
          () => setState(() => _month = DateTime(first.year, first.month + 1)),
          () => setState(() {
                _month = DateTime(DateTime.now().year, DateTime.now().month);
                _sel = dday(DateTime.now());
              })),
      Row(children: [
        for (final n in dayNames)
          Expanded(child: Center(child: Text(n, style: const TextStyle(fontWeight: FontWeight.bold)))),
      ]),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++) Expanded(child: _cell(r * 7 + c - lead + 1, days)),
        ]),
      const Divider(),
      Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('${_sel.month}/${_sel.day}(${dayNames[_sel.weekday - 1]})',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
      Expanded(
        child: sel.isEmpty
            ? const Center(child: Text('일정이 없어요'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 90),
                children: [for (final e in sel) _evTile(e, _sel)]),
      ),
    ]);
  }

  Widget _cell(int n, int days) {
    if (n < 1 || n > days) return const SizedBox(height: 46);
    final d = DateTime(_month.year, _month.month, n);
    final list = store.on(d);
    final sel = dkey(d) == dkey(_sel);
    final today = dkey(d) == dkey(DateTime.now());
    return GestureDetector(
      onTap: () => setState(() => _sel = d),
      child: Container(
        height: 46,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: sel ? Theme.of(context).colorScheme.primaryContainer : null,
          border: today ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$n', style: TextStyle(color: d.weekday == 7 ? Colors.red : null)),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final e in list.take(4))
              Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(color: kinds[e.kind].color, shape: BoxShape.circle)),
          ]),
        ]),
      ),
    );
  }
}

// ───────── 추가 / 수정 ─────────
const gameIcons = ['egg', 'rivals', 'nights99', 'brainrot', 'garden', 'adopt'];

Widget evIcon(Ev e, double size) => e.icon.isEmpty
    ? Text(kinds[e.kind].emoji, style: TextStyle(fontSize: size * .8))
    : ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset('assets/games/${e.icon}.png', width: size, height: size));

/// 한 번 누르면 이름·종류·시간이 채워지는 자주 쓰는 일정
const presets = [
  ('학교', 0, 530, 780), ('영어학원', 1, 900, 990), ('수학학원', 1, 960, 1050),
  ('태권도', 2, 1020, 1080), ('피아노', 1, 960, 1020), ('숙제', 1, 1140, 1200),
  ('저녁밥', 3, 1110, 1170), ('게임', 4, 1200, 1260),
];

enum Scope { one, all }

Future<Scope?> _ask(BuildContext c, String what) => showDialog<Scope>(
      context: c,
      builder: (_) => SimpleDialog(title: Text('반복 일정 $what'), children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(c, Scope.one), child: const Text('이 날만')),
        SimpleDialogOption(onPressed: () => Navigator.pop(c, Scope.all), child: const Text('앞으로 전체')),
      ]),
    );

/// [e] 가 null 이면 새 일정, 아니면 수정. [day] 는 눌린 날짜.
Future<void> editEv(BuildContext context, Ev? e, DateTime day) async {
  final r = await showModalBottomSheet<_Result>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _Editor(e, day),
  );
  if (r == null || !context.mounted) return;
  if (r.delete) {
    if (e!.repeats) {
      final s = await _ask(context, '삭제');
      if (s == null) return;
      s == Scope.one ? store.removeOne(e, day) : store.remove(e);
    } else {
      store.remove(e);
    }
    return;
  }
  final n = r.ev;
  if (e != null && e.repeats && n.repeats) {
    final s = await _ask(context, '변경');
    if (s == null) return;
    if (s == Scope.one) {
      // 이 날만 바뀐 하루짜리 일정을 따로 만들고 원본에서는 그날을 뺀다
      store.removeOne(e, day);
      store.save(Ev(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: n.title, kind: n.kind, start: n.start, end: n.end, date: dkey(day), icon: n.icon));
      return;
    }
  }
  store.save(n);
}

class _Result {
  final Ev ev;
  final bool delete;
  _Result(this.ev, [this.delete = false]);
}

class _Editor extends StatefulWidget {
  final Ev? e;
  final DateTime day;
  const _Editor(this.e, this.day);
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final title = TextEditingController(text: widget.e?.title ?? '');
  late int kind = widget.e?.kind ?? 0;
  late int start = widget.e?.start ?? 9 * 60;
  late int end = widget.e?.end ?? 10 * 60;
  late Set<int> days = {...?widget.e?.days};
  late DateTime date = widget.e == null ? widget.day : DateTime.parse(widget.e!.date);
  late String icon = widget.e?.icon ?? '';

  Future<void> _pick(bool isStart) async {
    final cur = isStart ? start : end;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (t == null) return;
    setState(() {
      final m = t.hour * 60 + t.minute;
      if (isStart) {
        end = (end + m - start).clamp(m + 5, 24 * 60 - 1); // 길이 유지
        start = m;
      } else {
        end = m > start ? m : start + 5;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (e == null) ...[
            const Text('빠른 선택'),
            Wrap(spacing: 6, children: [
              for (final p in presets)
                ActionChip(
                  label: Text('${kinds[p.$2].emoji} ${p.$1}'),
                  onPressed: () => setState(() {
                    title.text = p.$1;
                    kind = p.$2;
                    start = p.$3;
                    end = p.$4;
                  }),
                ),
            ]),
            const SizedBox(height: 8),
          ],
          TextField(
              controller: title,
              autofocus: e == null,
              decoration: const InputDecoration(labelText: '무엇을 하나요? (예: 영어학원)')),
          const SizedBox(height: 12),
          Wrap(spacing: 6, children: [
            for (var i = 0; i < kinds.length; i++)
              ChoiceChip(
                label: Text('${kinds[i].emoji} ${kinds[i].name}'),
                selected: kind == i,
                onSelected: (_) => setState(() {
                  kind = i;
                  if (title.text.isEmpty) title.text = kinds[i].name;
                }),
              ),
          ]),
          const SizedBox(height: 8),
          const Text('그림'),
          SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final g in ['', ...gameIcons])
                GestureDetector(
                  onTap: () => setState(() => icon = g),
                  child: Container(
                    width: 48,
                    margin: const EdgeInsets.only(right: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: icon == g ? Theme.of(context).colorScheme.primary : Colors.black12,
                          width: icon == g ? 3 : 1),
                    ),
                    child: g.isEmpty
                        ? Text(kinds[kind].emoji, style: const TextStyle(fontSize: 24))
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset('assets/games/$g.png', width: 38, height: 38)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Row(children: [
            OutlinedButton(onPressed: () => _pick(true), child: Text('시작 ${hhmm(start)}')),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () => _pick(false), child: Text('끝 ${hhmm(end)}')),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(days.isEmpty ? '${date.month}/${date.day}' : '${date.month}/${date.day}부터'),
            onPressed: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035));
              if (d != null) setState(() => date = d);
            },
          ),
          const SizedBox(height: 8),
          const Text('매주 반복 (선택 안 하면 하루만)'),
          Wrap(spacing: 4, children: [
            ActionChip(
                label: const Text('평일'),
                onPressed: () => setState(() => days = {1, 2, 3, 4, 5})),
            ActionChip(
                label: const Text('매일'),
                onPressed: () => setState(() => days = {1, 2, 3, 4, 5, 6, 7})),
            for (var i = 1; i <= 7; i++)
              FilterChip(
                label: Text(dayNames[i - 1]),
                selected: days.contains(i),
                onSelected: (v) => setState(() => v ? days.add(i) : days.remove(i)),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            if (e != null)
              TextButton(
                onPressed: () => Navigator.pop(context, _Result(e, true)),
                child: const Text('삭제', style: TextStyle(color: Colors.red)),
              ),
            const Spacer(),
            FilledButton(
              onPressed: () {
                final n = Ev(
                  id: e?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.text.trim().isEmpty ? kinds[kind].name : title.text.trim(),
                  kind: kind, start: start, end: end, date: dkey(date),
                  days: days.toList()..sort(),
                  skips: e?.skips ?? const [],
                  icon: icon,
                );
                Navigator.pop(context, _Result(n));
              },
              child: const Text('저장'),
            ),
          ]),
        ]),
      ),
    );
  }
}
