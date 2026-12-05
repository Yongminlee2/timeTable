import 'package:flutter/material.dart';
import 'main.dart' show store, ink, sub, brand, bgColor;
import 'model.dart';

// ───────── 추가 / 수정 ─────────
const gameIcons = [
  // 삐약영어 그림
  'py_rice', 'py_breakfast', 'py_lunch', 'py_dinner', 'py_bread', 'py_milk', 'py_juice', 'py_fruit', 'py_apple', 'py_banana', 'py_strawberry', 'py_pizza', 'py_cookie', 'py_candy',
  'py_school', 'py_bag', 'py_book', 'py_pencil', 'py_draw', 'py_math', 'py_science', 'py_library', 'py_music', 'py_violin', 'py_dance',
  'py_swim', 'py_soccer', 'py_ball', 'py_baseball', 'py_run', 'py_playground', 'py_park', 'py_game', 'py_toy', 'py_blocks', 'py_movie',
  'py_house', 'py_family', 'py_sleep', 'py_bed', 'py_car', 'py_bus', 'py_hospital', 'py_dentist', 'py_birthday', 'py_present',
  'rice', 'food_curry', 'food_bento', 'food_riceball', 'food_ramen', 'food_spaghetti', 'food_burger', // 밥·간식 (Fluent 3D, MIT)
  'food_pizza', 'food_chicken', 'food_bread', 'food_milk', 'food_apple', 'food_cookie', 'food_icecream', 'food_plate',
  'school', 'backpack','home', 'taekwondo', 'boxing', 'swim', 'soccer', 'abc', 'memo', 'cube', //  수업용 (Fluent 3D, MIT)
  'st_star', 'st_rainbow', 'st_trophy', 'st_heart', 'st_fire', 'st_rocket', 'st_clover', 'st_medal', 'st_firework', 'st_thumb', // 삐약 스티커
  'egg', 'rivals', 'nights99', 'brainrot', 'garden', 'adopt', // 로블록스 게임
];

Widget evIcon(Ev e, double size) => e.icon.isEmpty
    ? ico(kinds[e.kind].icon, size)
    : ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset('assets/games/${e.icon}.png', width: size, height: size));

/// 한 번 누르면 이름·종류·시간이 채워지는 자주 쓰는 일정
const presets = [
  ('학교', 0, 520, 800, 'py_school'), ('맞춤형', 0, 800, 850, 'py_bag'), ('이모집', 5, 1100, 1140, 'py_rice'),
  ('태권도', 2, 820, 880, 'taekwondo'), ('복싱', 2, 900, 960, 'boxing'), ('수영', 2, 1020, 1080, 'py_swim'),
  ('축구', 2, 570, 720, 'py_soccer'), ('영어', 1, 840, 880, 'abc'), ('기탄', 1, 1000, 1050, 'py_draw'),
  ('큐브', 1, 910, 990, 'py_blocks'), ('숙제', 1, 1140, 1200, 'py_pencil'), ('저녁밥', 3, 1110, 1170, 'py_dinner'), ('점심', 3, 720, 780, 'py_lunch'), ('간식', 3, 960, 990, 'py_cookie'),('게임', 4, 1200, 1260, 'py_game'),
];

enum Scope { one, all }

Future<Scope?> _ask(BuildContext c, String what) => showDialog<Scope>(
      context: c,
      builder: (_) => SimpleDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('반복 일정 $what'),
        children: [
          for (final (s, label, sub2) in [
            (Scope.one, '이 날만', '다른 날은 그대로'),
            (Scope.all, '이 날부터 앞으로 전체', '지난 일정은 그대로 남아요'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, s),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text(sub2, style: const TextStyle(fontSize: 13, color: Color(0xFF9A8878))),
                ]),
              ),
            ),
        ],
      ),
    );

/// [e] 가 null 이면 새 일정, 아니면 수정. [day] 는 눌린 날짜.
/// 반복 일정을 "앞으로 전체" 바꾸면 지난 일정은 남기고 이 날부터 새 일정으로 갈아탄다.
Future<void> editEv(BuildContext context, Ev? e, DateTime day) async {
  final r = await showModalBottomSheet<_Result>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _Editor(e, day),
  );
  if (r == null || !context.mounted) return;
  if (r.delete) {
    if (e!.repeats) {
      final s = await _ask(context, '삭제');
      if (s == null) return;
      s == Scope.one ? store.removeOne(e, day) : store.endBefore(e, day);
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
      store.removeOne(e, day);
      store.save(Ev(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: n.title, kind: n.kind, start: n.start, end: n.end, date: dkey(day), icon: n.icon));
      return;
    }
    store.endBefore(e, day); // 지난 일정은 그대로, 이 날 전에서 끝내기
    n.id = DateTime.now().microsecondsSinceEpoch.toString();
    n.skips = const [];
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
  // 반복 일정을 열면 "눌린 날"부터 바뀌는 걸로 시작한다
  late DateTime date = widget.e == null || widget.e!.repeats ? widget.day : DateTime.parse(widget.e!.date);
  late String until = widget.e?.until ?? ''; // 반복이 끝나는 날 ('' = 계속)
  late String icon = widget.e?.icon ?? '';

  Future<void> _pickTime(bool isStart) async {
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

  Future<DateTime?> _pickDate(String help, DateTime init, [DateTime? first]) => showDatePicker(
      context: context,
      helpText: help,
      initialDate: first != null && init.isBefore(first) ? first : init,
      firstDate: first ?? DateTime(2020),
      lastDate: DateTime(2035));

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: sub)),
      );

  Widget _card(String top, String main, VoidCallback onTap, {Color? color}) => Expanded(
        child: Material(
          color: color ?? bgColor,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Text(top, style: const TextStyle(fontSize: 12, color: sub, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(main, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
              ]),
            ),
          ),
        ),
      );

  Widget _pic(String g, double s, [int? k]) => g.isEmpty
      ? ico(kinds[k ?? kind].icon, s)
      : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/games/$g.png', width: s, height: s));

  String _md(String k) => k.isEmpty ? '계속' : '${int.parse(k.substring(5, 7))}/${int.parse(k.substring(8))}';

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final rep = days.isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 4, 18, 14 + MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).viewPadding.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e == null ? '새 일정' : '일정 고치기', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          if (e == null) ...[
            _label('빠른 선택 (누르면 자동으로 채워져요)'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in presets)
                ActionChip(
                  avatar: _pic(p.$5, 24, p.$2),
                  label: Text(p.$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  backgroundColor: bgColor,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  onPressed: () => setState(() {
                    title.text = p.$1;
                    kind = p.$2;
                    start = p.$3;
                    end = p.$4;
                    icon = p.$5;
                  }),
                ),
            ]),
          ],
          _label('이름'),
          TextField(
            controller: title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: '예: 영어학원',
              filled: true,
              fillColor: bgColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
          _label('종류 (색깔)'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < kinds.length; i++)
              ChoiceChip(
                avatar: ico(kinds[i].icon, 22),
                label: Text(kinds[i].name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                selected: kind == i,
                showCheckmark: false,
                selectedColor: kinds[i].color.withValues(alpha: .28),
                backgroundColor: bgColor,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                onSelected: (_) => setState(() {
                  kind = i;
                  if (title.text.isEmpty) title.text = kinds[i].name;
                }),
              ),
          ]),
          _label('그림'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final g in ['', ...gameIcons])
              GestureDetector(
                onTap: () => setState(() => icon = g),
                child: Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: icon == g ? kinds[kind].color.withValues(alpha: .22) : bgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: icon == g ? Border.all(color: kinds[kind].color, width: 3) : null,
                  ),
                  child: _pic(g, 36),
                ),
              ),
          ]),
          _label('시간'),
          Row(children: [
            _card('시작', hhmm(start), () => _pickTime(true)),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('~', style: TextStyle(fontSize: 22, color: sub))),
            _card('끝', hhmm(end), () => _pickTime(false)),
          ]),
          _label('반복 요일 (하나도 안 고르면 하루만)'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (label, set) in [('평일', {1, 2, 3, 4, 5}), ('매일', {1, 2, 3, 4, 5, 6, 7}), ('반복 없음', <int>{})])
              ActionChip(
                label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                backgroundColor: bgColor,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                onPressed: () => setState(() => days = {...set}),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => days.contains(i) ? days.remove(i) : days.add(i)),
                  child: Container(
                    height: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: days.contains(i) ? brand : bgColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(dayNames[i - 1],
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: days.contains(i) ? ink : i == 7 ? const Color(0xFFEF4444) : sub)),
                  ),
                ),
              ),
          ]),
          _label('언제부터 언제까지?'),
          Row(children: [
            _card(rep ? '시작하는 날' : '날짜', _md(dkey(date)), () async {
              final d = await _pickDate('시작하는 날', date);
              if (d == null) return;
              setState(() {
                date = d;
                if (until.isNotEmpty && until.compareTo(dkey(d)) < 0) until = '';
              });
            }),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('~', style: TextStyle(fontSize: 22, color: sub))),
            _card('끝나는 날', rep ? _md(until) : '하루만', () async {
              final d = await _pickDate('끝나는 날 (이 날까지 반복)', until.isEmpty ? date.add(const Duration(days: 30)) : DateTime.parse(until), date);
              if (d == null) return;
              setState(() {
                until = dkey(d);
                if (days.isEmpty) days = {date.weekday}; // 끝을 정했으면 반복: 시작 요일로 매주
              });
            }),
          ]),
          if (rep && until.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => setState(() => until = ''), child: const Text('끝나는 날 없이 계속하기')),
            ),
          const SizedBox(height: 16),
          Row(children: [
            if (e != null)
              TextButton(
                onPressed: () => Navigator.pop(context, _Result(e, true)),
                child: const Text('삭제', style: TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: brand,
                  foregroundColor: ink,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                onPressed: () {
                  final n = Ev(
                    id: e?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                    title: title.text.trim().isEmpty ? kinds[kind].name : title.text.trim(),
                    kind: kind, start: start, end: end, date: dkey(date),
                    days: days.toList()..sort(),
                    skips: e?.skips ?? const [],
                    until: rep ? until : '',
                    icon: icon,
                  );
                  Navigator.pop(context, _Result(n));
                },
                child: const Text('저장'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}