import 'package:dse_sim/core/format.dart';
import 'package:dse_sim/core/lang.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    Fmt.banglaDigits = false;
    appIsBangla = false;
  });

  test('money uses lakh grouping and two decimals', () {
    expect(Fmt.taka(103412.6), '৳1,03,412.60');
    expect(Fmt.taka(8175.68), '৳8,175.68');
    expect(Fmt.taka(12345678.9), '৳1,23,45,678.90');
    expect(Fmt.taka(-612), '−৳612.00');
    expect(Fmt.taka(612, sign: true), '+৳612.00');
  });

  test('decimals split off so they can be dimmed', () {
    expect(Fmt.takaParts(103412.6), ('৳1,03,412', '.60'));
  });

  test('percent and change carry a sign', () {
    expect(Fmt.pct(2.1), '+2.10%');
    expect(Fmt.pct(-0.42), '−0.42%');
    expect(Fmt.pct(0), '0.00%');
    expect(Fmt.change(4.5), '+4.50');
  });

  test('compact money', () {
    expect(Fmt.takaShort(103412), '৳1.03L');
    expect(Fmt.takaShort(25000000), '৳2.5Cr');
    expect(Fmt.takaShort(10000), '৳10K');
  });

  test('Bangla digits option', () {
    Fmt.banglaDigits = true;
    expect(Fmt.taka(103412.6), '৳১,০৩,৪১২.৬০');
    expect(Fmt.pct(2.1), '+২.১০%');
  });

  test('times are shown in Dhaka time', () {
    final t = DateTime.utc(2026, 11, 8, 5, 23);
    expect(Fmt.time(t), '11:23');
    expect(Fmt.date(t), '8 Nov');
    appIsBangla = true;
    expect(Fmt.date(t), '8 নভে');
  });
}
