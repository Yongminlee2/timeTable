import 'package:flutter/material.dart';
import 'main.dart' show store;
import 'model.dart';

// ───────── 추가 / 수정 ─────────
const gameIcons = [
  'school', 'backpack', 'rice', 'home', 'taekwondo', 'boxing', 'swim', 'soccer', 'abc', 'memo', 'cube', //  수업용 (Fluent 3D, MIT)
  'egg', 'rivals', 'nights99', 'brainrot', 'garden', 'adopt', // 로블록스 게임
];

Widget evIcon(Ev e, double size) => e.icon.isEmpty
    ? ico(kinds[e.kind].icon, size)
    : ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset('assets/games/${e.icon}.png', width: size, height: size));

/// 한 번 누르면 이름·종류·시간이 채워지는 자주 쓰는 일정
const presets = [
  ('학교', 0, 520, 800, 'school'), ('맞춤형', 0, 800, 850, 'backpack'), ('이모집', 5, 1100, 1140, 'rice'),
  ('태권도', 2, 820, 880, 'taekwondo'), ('복싱', 2, 900, 960, 'boxing'), ('수영', 2, 1020, 1080, 'swim'),
  ('축구', 2, 570, 720, 'soccer'), ('영어', 1, 840, 880, 'abc'), ('기탄', 1, 1000, 1050, 'memo'),
  ('큐브', 1, 910, 990, 'cube'), ('숙제', 1, 1140, 1200, ''), ('저녁밥', 3, 1110, 1170, ''), ('게임', 4, 1200, 1260, ''),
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
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).viewPadding.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (e == null) ...[
            const Text('빠른 선택'),
            Wrap(spacing: 6, children: [
              for (final p in presets)
                ActionChip(
                  avatar: p.$5.isEmpty ? ico(kinds[p.$2].icon, 20) : Image.asset('assets/games/${p.$5}.png', width: 20, height: 20),
                  label: Text(p.$1),
                  onPressed: () => setState(() {
                    title.text = p.$1;
                    kind = p.$2;
                    start = p.$3;
                    end = p.$4;
                    icon = p.$5;
                  }),
                ),
            ]),
            const SizedBox(height: 8),
          ],
          TextField(
              controller: title,
              decoration: const InputDecoration(labelText: '무엇을 하나요? (예: 영어학원)')),
          const SizedBox(height: 12),
          Wrap(spacing: 6, children: [
            for (var i = 0; i < kinds.length; i++)
              ChoiceChip(
                avatar: ico(kinds[i].icon, 20),
                label: Text(kinds[i].name),
                selected: kind == i,
                showCheckmark: false,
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
                        ? ico(kinds[kind].icon, 32)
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
                  until: e?.until ?? '',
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
