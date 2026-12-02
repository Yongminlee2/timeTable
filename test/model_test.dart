import 'package:flutter_test/flutter_test.dart';
import 'package:timetable/model.dart';

void main() {
  test('반복·이날만 빼기·시간별 표정', () {
    final e = Ev(id: '1', title: '영어', kind: 1, start: 900, end: 960,
        date: '2026-12-01', days: [2, 4]); // 화·목
    expect(e.occursOn(DateTime(2026, 12, 3)), true); // 목
    expect(e.occursOn(DateTime(2026, 12, 4)), false); // 금
    expect(e.occursOn(DateTime(2026, 11, 26)), false); // 시작일 전
    e.skips = ['2026-12-03'];
    expect(e.occursOn(DateTime(2026, 12, 3)), false);
    expect(e.occursOn(DateTime(2026, 12, 8)), true);

    expect(moodAt(DateTime(2026, 12, 3, 23), []).face, Face.sleep);
    expect(moodAt(DateTime(2026, 12, 8, 15, 10), [e]).face, Face.study);
    expect(moodAt(DateTime(2026, 12, 8, 14, 45), [e]).face, Face.rush);
  });
}