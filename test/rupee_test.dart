import 'dart:convert';
import 'dart:math';

import 'package:rupee/rupee.dart';
import 'package:test/test.dart';

List<int> paiseOf(List<Rupee> amounts) => [for (final a in amounts) a.paise];

void main() {
  group('creating', () {
    test('from rupees and paise', () {
      expect(Rupee(125).paise, 12500);
      expect(Rupee.paise(12550), Rupee.from(125.5));
      expect(Rupee.zero, Rupee(0));
    });

    test('from a number reads what was written, not the nearest double', () {
      expect((1.005 * 100).round(), 100, reason: 'the bug this avoids');
      expect(Rupee.from(1.005).paise, 101);
      expect(Rupee.from(0.1) + Rupee.from(0.2), Rupee.from(0.3));
      expect(Rupee.from(19.99).paise, 1999);
      expect(Rupee.from(-1.005).paise, -101);
      expect(Rupee.from(1e-7).paise, 0);
      expect(Rupee.from(1e3).paise, 100000);
    });

    test('from a number refuses NaN and infinity', () {
      expect(() => Rupee.from(double.nan), throwsArgumentError);
      expect(() => Rupee.from(double.infinity), throwsArgumentError);
    });

    test('refuses amounts too big to count exactly', () {
      expect(Rupee.paise(Rupee.maxPaise).paise, Rupee.maxPaise);
      expect(
        () => Rupee.paise(Rupee.maxPaise) + Rupee.paise(1),
        throwsRangeError,
      );
      expect(() => Rupee.paise(-Rupee.maxPaise) * 2, throwsRangeError);
      expect(() => Rupee.from(1e21), throwsRangeError);
    });
  });

  group('parsing', () {
    const good = {
      '₹1,25,000.50': 12500050,
      '125000.5': 12500050,
      '125,000': 12500000,
      '1,234,567': 123456700,
      '12,34,567': 123456700,
      'Rs. 500/-': 50000,
      'rs 500': 50000,
      'INR 1200': 120000,
      '-₹50': -5000,
      '₹-50': -5000,
      '- 50': -5000,
      ' ₹ 5 ': 500,
      '.75': 75,
      '0': 0,
      '-0': 0,
    };
    good.forEach((text, paise) {
      test('reads "$text"', () => expect(Rupee.parse(text).paise, paise));
    });

    for (final text in [
      '',
      '₹',
      '-',
      '.',
      'abc',
      '1,2,3',
      '1,25,00',
      '12,3456',
      ',100',
      '1.005',
      '1.',
      '1.2.3',
      '--5',
      '-₹-5',
      r'$5',
      '1e5',
      '5 lakh',
      '90071992547409.92',
      '99999999999999999999999',
    ]) {
      test('refuses "$text"', () {
        expect(Rupee.tryParse(text), isNull);
        expect(() => Rupee.parse(text), throwsFormatException);
      });
    }

    test('reads back everything it formats', () {
      final random = Random(1);
      for (var i = 0; i < 5000; i++) {
        final size = pow(10, random.nextInt(16)).toInt();
        final amount = Rupee.paise(
          (random.nextDouble() * size).floor() * (random.nextBool() ? 1 : -1),
        );
        expect(Rupee.parse(amount.format()), amount);
        expect(Rupee.parse(amount.format(symbol: 'Rs. ')), amount);
      }
    });
  });

  group('arithmetic', () {
    test('adds, subtracts, multiplies and negates', () {
      expect(Rupee(10) + Rupee(5), Rupee(15));
      expect(Rupee(10) - Rupee(15), Rupee(-5));
      expect(Rupee.paise(33) * 3, Rupee.paise(99));
      expect(-Rupee(5), Rupee(-5));
      expect(-Rupee.zero, Rupee.zero);
      expect(Rupee(-5).abs(), Rupee(5));
    });

    test('times and percent round once, at the end', () {
      expect(Rupee.from(39.95).times(1.5).paise, 5993);
      expect(Rupee(200).percent(2.5), Rupee(5));
      expect(Rupee.from(10.10).percent(5).paise, 51);
      expect(
        Rupee.from(10.10).percent(5, rounding: Rounding.halfEven).paise,
        50,
      );
    });

    test('every rounding, with refunds mirroring charges', () {
      const results = {
        Rounding.halfUp: [0, 1, 1, 1, 2],
        Rounding.halfEven: [0, 0, 1, 1, 2],
        Rounding.up: [1, 1, 1, 2, 2],
        Rounding.down: [0, 0, 0, 1, 1],
      };
      const paise = [0.4, 0.5, 0.6, 1.4, 1.5];
      results.forEach((rounding, expected) {
        for (var i = 0; i < paise.length; i++) {
          final amount = Rupee.paise(1).times(paise[i], rounding: rounding);
          expect(amount.paise, expected[i], reason: '$rounding ${paise[i]}');
          expect(
            Rupee.paise(-1).times(paise[i], rounding: rounding),
            -amount,
            reason: '$rounding -${paise[i]}',
          );
        }
      });
    });

    test('rounds a bill to whole rupees', () {
      final bill = Rupee.from(1249.50);
      expect(bill.roundToRupee(), Rupee(1250));
      expect(bill.roundToRupee() - bill, Rupee.paise(50));
      expect(Rupee.from(1249.49).roundToRupee(), Rupee(1249));
    });

    test('compares, sorts and hashes', () {
      final list = [Rupee(3), Rupee(-1), Rupee(2)]..sort();
      expect(list, [Rupee(-1), Rupee(2), Rupee(3)]);
      expect(Rupee(1) < Rupee(2) && Rupee(2) >= Rupee(2), isTrue);
      expect(Rupee(1) > Rupee(2) || Rupee(3) <= Rupee(2), isFalse);
      expect({Rupee(1), Rupee.paise(100)}, hasLength(1));
    });

    test('totals a list', () {
      expect([Rupee(1), Rupee.paise(50)].total, Rupee.from(1.5));
      expect(<Rupee>[].total, Rupee.zero);
    });

    test('goes through JSON as paise', () {
      final json = jsonEncode({'price': Rupee.from(99.9)});
      expect(json, '{"price":9990}');
      final data = jsonDecode(json) as Map<String, dynamic>;
      expect(Rupee.fromJson(data['price'] as int), Rupee.from(99.9));
    });
  });

  group('sharing out', () {
    test('split gives the extra paise to the first ones', () {
      expect(paiseOf(Rupee(100).split(3)), [3334, 3333, 3333]);
      expect(paiseOf(Rupee(-100).split(3)), [-3334, -3333, -3333]);
      expect(paiseOf(Rupee.paise(2).split(3)), [1, 1, 0]);
    });

    test('allocate follows the ratios', () {
      expect(paiseOf(Rupee(1000).allocate([50, 30, 20])), [
        50000,
        30000,
        20000,
      ]);
      // 1.4, 1.6 and 0 paise: the one that lost more gets the paisa.
      expect(paiseOf(Rupee.paise(3).allocate([7, 8, 0])), [1, 2, 0]);
    });

    test('refuses impossible splits', () {
      expect(() => Rupee(1).split(0), throwsArgumentError);
      expect(() => Rupee(1).allocate([]), throwsArgumentError);
      expect(() => Rupee(1).allocate([0, 0]), throwsArgumentError);
      expect(() => Rupee(1).allocate([2, -1]), throwsArgumentError);
    });

    test('never loses or invents a paisa', () {
      final random = Random(2);
      for (var i = 0; i < 5000; i++) {
        final amount = Rupee.paise(random.nextInt(4000000000) - 2000000000);
        final ratios = [
          1,
          for (var j = random.nextInt(8); j > 0; j--) random.nextInt(1000),
        ];
        expect(amount.allocate(ratios).total, amount);
        final parts = paiseOf(amount.split(random.nextInt(12) + 1))..sort();
        expect(parts.last - parts.first, lessThanOrEqualTo(1));
      }
    });
  });

  group('formatting', () {
    test('groups the Indian way at every length', () {
      const expected = {
        1: '₹1',
        999: '₹999',
        1000: '₹1,000',
        12345: '₹12,345',
        123456: '₹1,23,456',
        1234567: '₹12,34,567',
        12345678: '₹1,23,45,678',
        123456789: '₹12,34,56,789',
        90071992547409: '₹9,00,71,99,25,47,409',
      };
      expected.forEach((rupees, text) {
        expect(Rupee(rupees).format(paise: PaiseDisplay.never), text);
      });
    });

    test('paise', () {
      expect(Rupee(500).format(), '₹500.00');
      expect(Rupee.paise(5).toString(), '₹0.05');
      expect(Rupee(500).format(paise: PaiseDisplay.whenNeeded), '₹500');
      expect(
        Rupee.from(500.5).format(paise: PaiseDisplay.whenNeeded),
        '₹500.50',
      );
      expect(Rupee.from(999.5).format(paise: PaiseDisplay.never), '₹1,000');
    });

    test('sign and symbol', () {
      expect(Rupee(-1500).format(), '-₹1,500.00');
      expect(Rupee(1500).format(symbol: ''), '1,500.00');
      expect(Rupee.paise(-40).format(paise: PaiseDisplay.never), '₹0');
    });

    test('compact', () {
      final expected = {
        Rupee(0): '₹0',
        Rupee.from(999.5): '₹999.50',
        Rupee(1000): '₹1K',
        Rupee(12500): '₹12.5K',
        Rupee(125000): '₹1.25L',
        Rupee(125600): '₹1.26L',
        Rupee(34000000): '₹3.4Cr',
        Rupee(123456789000): '₹12,345.68Cr',
        Rupee(2000000000000): '₹2L Cr',
        Rupee(-125000): '-₹1.25L',
      };
      expected.forEach((amount, text) {
        expect(amount.formatCompact(), text);
      });
    });

    test('compact moves up a unit instead of showing 100 lakh', () {
      expect(Rupee(99999).formatCompact(), '₹1L');
      expect(Rupee(9999999).formatCompact(), '₹1Cr');
      expect(Rupee(999999999999).formatCompact(), '₹1L Cr');
      expect(Rupee(9994000).formatCompact(), '₹99.94L');
    });

    test('compact options', () {
      expect(Rupee(125000).formatCompact(long: true), '₹1.25 lakh');
      expect(Rupee(125000).formatCompact(decimals: 0), '₹1L');
      expect(Rupee(125000).formatCompact(symbol: ''), '1.25L');
      expect(() => Rupee(1).formatCompact(decimals: -1), throwsRangeError);
    });
  });
}
