import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_card.dart';

String dkey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime dday(DateTime d) => DateTime(d.year, d.month, d.day);
String hhmm(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
const dayNames = ['월', '화', '수', '목', '금', '토', '일'];

class Kind {
  final String name, emoji;
  final Color color;
  const Kind(this.name, this.emoji, this.color);
}

const kinds = [
  Kind('학교', '🏫', Color(0xFF4C8DF6)),
  Kind('학원', '📚', Color(0xFF9B6BE8)),
  Kind('운동', '⚽', Color(0xFF3FB67A)),
  Kind('식사', '🍚', Color(0xFFF59E42)),
  Kind('놀이', '🎮', Color(0xFFEF6C9A)),
  Kind('기타', '⭐', Color(0xFF8A94A6)),
];

/// 일정 하나. days 가 비면 date 하루짜리, 아니면 from 날짜부터 매주 days 요일 반복.
class Ev {
  String id, title;
  int kind, start, end; // start/end = 하루 중 분
  String date; // 하루짜리 날짜 or 반복 시작일 (yyyy-MM-dd)
  List<int> days; // 1=월 … 7=일
  List<String> skips; // 반복에서 빠지는 날
  String icon; // '' 이면 종류 이모지, 아니면 assets/games/<icon>.png

  Ev({
    required this.id,
    required this.title,
    required this.kind,
    required this.start,
    required this.end,
    required this.date,
    this.days = const [],
    this.skips = const [],
    this.icon = '',
  });

  bool get repeats => days.isNotEmpty;

  bool occursOn(DateTime d) {
    final k = dkey(d);
    if (!repeats) return date == k;
    return days.contains(d.weekday) && k.compareTo(date) >= 0 && !skips.contains(k);
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'kind': kind, 'start': start, 'end': end,
        'date': date, 'days': days, 'skips': skips, 'icon': icon,
      };

  factory Ev.fromJson(Map<String, dynamic> j) => Ev(
        id: j['id'], title: j['title'], kind: j['kind'], start: j['start'],
        end: j['end'], date: j['date'],
        days: List<int>.from(j['days']), skips: List<String>.from(j['skips']),
        icon: j['icon'] ?? '',
      );
}

class Store extends ChangeNotifier {
  final List<Ev> events = [];
  SharedPreferences? _p;
  int avatar = 0;
  static const avatarCount = 11;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    avatar = _p!.getInt('avatar') ?? 0;
    final s = _p!.getString('events');
    if (s != null) {
      events.addAll((jsonDecode(s) as List).map((e) => Ev.fromJson(e)));
    }
    pushWidget();
  }

  void setAvatar(int i) {
    avatar = i;
    _p?.setInt('avatar', i);
    notifyListeners();
    pushWidget();
  }

  List<Ev> on(DateTime d) =>
      events.where((e) => e.occursOn(d)).toList()..sort((a, b) => a.start - b.start);

  void _changed() {
    _p?.setString('events', jsonEncode(events.map((e) => e.toJson()).toList()));
    notifyListeners();
    pushWidget();
  }

  void save(Ev e) {
    events.removeWhere((x) => x.id == e.id);
    events.add(e);
    _changed();
  }

  /// 반복 일정에서 [d] 하루만 빼기 (하루짜리면 통째로 삭제).
  void removeOne(Ev e, DateTime d) {
    if (!e.repeats) {
      events.removeWhere((x) => x.id == e.id);
    } else {
      e.skips = [...e.skips, dkey(d)];
    }
    _changed();
  }

  void remove(Ev e) {
    events.removeWhere((x) => x.id == e.id);
    _changed();
  }

  /// 홈화면 위젯에 오늘 일정과 캐릭터 상태를 넘긴다.
  Future<void> pushWidget() async {
    try {
      final now = DateTime.now();
      final list = on(now);
      final m = moodAt(now, list);
      final nowMin = now.hour * 60 + now.minute;
      final lines = list.take(6).map((e) {
        final cur = nowMin >= e.start && nowMin < e.end ? '▶' : ' ';
        return '$cur${hhmm(e.start)} ${kinds[e.kind].emoji} ${e.title}';
      }).join('\n');
      await HomeWidget.saveWidgetData('head',
          '${m.emoji} ${now.month}/${now.day}(${dayNames[now.weekday - 1]})');
      await HomeWidget.saveWidgetData('msg', m.msg);
      await HomeWidget.saveWidgetData('avatar', avatar);
      await renderCard(now, list, avatar);
      await HomeWidget.saveWidgetData('lines', lines.isEmpty ? '오늘은 일정이 없어요' : lines);
      await HomeWidget.updateWidget(
          qualifiedAndroidName: 'com.peep.kidtable.TimetableWidget', iOSName: 'TimetableWidget');
    } catch (_) {} // 위젯 없는 환경(테스트 등)에서는 무시
  }
}

enum Face { sleep, study, sport, eat, play, rush, free, done }

class Mood {
  final Face face;
  final String emoji, msg;
  const Mood(this.face, this.emoji, this.msg);
}

/// 지금 시각과 오늘 일정으로 캐릭터 상태를 고른다.
Mood moodAt(DateTime now, List<Ev> today) {
  final t = now.hour * 60 + now.minute;
  if (t < 6 * 60 || t >= 22 * 60) return const Mood(Face.sleep, '😴', '쿨쿨… 잘 자요');
  for (final e in today) {
    if (t >= e.start && t < e.end) {
      final left = e.end - t;
      switch (e.kind) {
        case 0:
          return Mood(Face.study, '📖', '${e.title} 중! $left분 남았어요');
        case 1:
          return Mood(Face.study, '✏️', '${e.title} 열공 중! $left분 남았어요');
        case 2:
          return Mood(Face.sport, '💪', '${e.title} 신난다! $left분 남았어요');
        case 3:
          return Mood(Face.eat, '😋', '냠냠 ${e.title} 시간');
        case 4:
          return Mood(Face.play, '🤩', '${e.title} 시간이다!');
        default:
          return Mood(Face.free, '🙂', '${e.title} 하는 중 ($left분 남음)');
      }
    }
  }
  final next = today.where((e) => e.start > t).toList();
  if (next.isNotEmpty) {
    final n = next.first, d = n.start - t;
    if (d <= 30) return Mood(Face.rush, '😳', '${n.title}까지 $d분! 서두르자');
    return Mood(Face.free, '😎', '다음은 ${hhmm(n.start)} ${n.title}');
  }
  if (t < 12 * 60) return const Mood(Face.free, '☀️', '좋은 아침! 오늘도 힘내요');
  return const Mood(Face.done, '🥳', '오늘 일정 끝! 푹 쉬어요');
}
