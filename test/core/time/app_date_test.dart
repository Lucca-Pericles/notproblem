import 'package:agile_knowledge/core/time/app_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converte horário UTC para São Paulo', () {
    final value = toSaoPauloTime(DateTime.utc(2026, 11, 30, 15, 45));

    expect(value, DateTime.utc(2026, 11, 30, 12, 45));
  });
}
