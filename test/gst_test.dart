import 'dart:math';

import 'package:rupee/rupee.dart';
import 'package:test/test.dart';

void main() {
  test('adds tax within a state', () {
    final gst = Gst.exclusive(Rupee(1000), 18);
    expect(gst.cgst, Rupee(90));
    expect(gst.sgst, Rupee(90));
    expect(gst.igst, Rupee.zero);
    expect(gst.total, Rupee(1180));
    expect('$gst', '₹1,000.00 + 18% GST ₹180.00 = ₹1,180.00');
  });

  test('adds tax between states', () {
    final gst = Gst.exclusive(Rupee(1000), 18, interState: true);
    expect(gst.igst, Rupee(180));
    expect(gst.cgst + gst.sgst, Rupee.zero);
  });

  test('finds the tax inside a price', () {
    expect(Gst.inclusive(Rupee(1180), 18), Gst.exclusive(Rupee(1000), 18));
    final gst = Gst.inclusive(Rupee(100), 5);
    expect(gst.cgst, Rupee.from(2.38));
    expect(gst.taxable, Rupee.from(95.24));
    expect(gst.total, Rupee(100));
  });

  test('takes fractional and zero rates', () {
    expect(Gst.exclusive(Rupee(10000), 0.25).tax, Rupee(25));
    expect(Gst.exclusive(Rupee(10000), 0).total, Rupee(10000));
  });

  test('refuses impossible rates', () {
    expect(() => Gst.exclusive(Rupee(1), -5), throwsArgumentError);
    expect(() => Gst.inclusive(Rupee(1), double.nan), throwsArgumentError);
  });

  test('always adds up, and the halves are always equal', () {
    final random = Random(3);
    for (var i = 0; i < 5000; i++) {
      final amount = Rupee.paise(random.nextInt(100000000) - 1000000);
      final rate = [0, 0.25, 3, 5, 12, 18, 28, 40][random.nextInt(8)];
      final interState = random.nextBool();
      final added = Gst.exclusive(amount, rate, interState: interState);
      final inside = Gst.inclusive(amount, rate, interState: interState);
      expect(added.taxable, amount);
      expect(inside.total, amount);
      for (final gst in [added, inside]) {
        expect(gst.cgst, gst.sgst);
        expect(gst.taxable + gst.tax, gst.total);
        // Within a paisa for each half of the exact tax.
        final exact = gst.taxable.paise * rate / 100;
        expect((gst.tax.paise - exact).abs(), lessThanOrEqualTo(1.5));
      }
    }
  });
}
