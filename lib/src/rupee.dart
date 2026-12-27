import 'decimal.dart';
import 'rounding.dart';
import 'words.dart';

/// When to show paise in a formatted amount.
enum PaiseDisplay {
  /// Always two digits: ₹500.00.
  always,

  /// Only when there are any: ₹500, but ₹500.50.
  whenNeeded,

  /// Never. The amount is rounded to the nearest rupee.
  never,
}

/// An amount of Indian money, held as a whole number of paise.
///
/// ```dart
/// final price = Rupee.parse('₹1,25,000.50');
/// print(price * 2); // ₹2,50,001.00
/// ```
///
/// Amounts can go up to 90 lakh crore rupees either way ([maxPaise]), which is
/// what JavaScript can count exactly. Going past it throws a [RangeError].
final class Rupee implements Comparable<Rupee> {
  /// A whole number of [rupees].
  factory Rupee(int rupees) => Rupee._big(BigInt.from(rupees) * _hundred);

  /// A whole number of [paise]. This is the form to store and send.
  factory Rupee.paise(int paise) => Rupee._big(BigInt.from(paise));

  /// An amount from a number of rupees, such as a price in JSON.
  ///
  /// The number is read as written, so 1.005 with [Rounding.halfUp] gives
  /// ₹1.01.
  factory Rupee.from(num rupees, {Rounding rounding = Rounding.halfUp}) {
    final value = exactFraction(rupees, 'rupees');
    return Rupee._big(
      divideRounded(value.numerator * _hundred, value.denominator, rounding),
    );
  }

  /// Reads back what [toJson] wrote.
  factory Rupee.fromJson(int paise) = Rupee.paise;

  /// Reads an amount a person typed or a bill shows, and throws a
  /// [FormatException] if it isn't one. See [tryParse].
  factory Rupee.parse(String text) =>
      tryParse(text) ??
      (throw FormatException('Not an amount in rupees', text));

  factory Rupee._big(BigInt paise) {
    if (paise.abs() > _maxPaise) {
      throw RangeError('$paise paise is more than a Rupee can hold');
    }
    return Rupee._(paise.toInt());
  }

  const Rupee._(this.paise);

  /// No money.
  static const zero = Rupee._(0);

  /// The largest number of paise an amount can hold.
  static const maxPaise = 9007199254740991;

  static final _maxPaise = BigInt.from(maxPaise);
  static final _hundred = BigInt.from(100);

  static final _amount = RegExp(
    r'^(-?)(?:₹|rs\.?|inr)?\s*(-?)'
    r'(\d+|\d{1,2}(?:,\d{2})*,\d{3}|\d{1,3}(?:,\d{3})+)?'
    r'(?:\.(\d{1,2}))?\s*(?:/-)?$',
    caseSensitive: false,
  );

  /// Reads an amount, or returns null if [text] isn't one.
  ///
  /// Accepts `₹1,25,000.50`, `Rs. 500/-`, `INR 1200`, `-₹50` and plain
  /// `125000.5`. Commas may follow Indian or Western grouping, but have to be
  /// in the right places. More than two decimals is an error, not something to
  /// round quietly.
  static Rupee? tryParse(String text) {
    final match = _amount.firstMatch(text.trim());
    if (match == null) return null;
    final rupees = match[3]?.replaceAll(',', '');
    final paise = match[4];
    if (rupees == null && paise == null) return null;
    if (match[1]!.isNotEmpty && match[2]!.isNotEmpty) return null;
    final total = BigInt.parse(
      '${rupees ?? 0}${(paise ?? '').padRight(2, '0')}',
    );
    if (total > _maxPaise) return null;
    final negative = match[1]!.isNotEmpty || match[2]!.isNotEmpty;
    return Rupee._big(negative ? -total : total);
  }

  /// The whole amount in paise: ₹12.50 is 1250.
  final int paise;

  /// The rupees without the paise. ₹12.50 and -₹12.50 both give 12.
  int get wholeRupees => paise.abs() ~/ 100;

  /// The paise left after the whole rupees, 0 to 99.
  int get remainingPaise => paise.abs() % 100;

  /// Whether this is less than zero.
  bool get isNegative => paise < 0;

  /// Whether this is exactly zero.
  bool get isZero => paise == 0;

  /// The same amount without a minus sign.
  Rupee abs() => isNegative ? -this : this;

  /// Adds two amounts.
  Rupee operator +(Rupee other) =>
      Rupee._big(BigInt.from(paise) + BigInt.from(other.paise));

  /// Subtracts [other].
  Rupee operator -(Rupee other) =>
      Rupee._big(BigInt.from(paise) - BigInt.from(other.paise));

  /// Swaps the sign.
  Rupee operator -() => isZero ? this : Rupee._(-paise);

  /// Multiplies by a whole [quantity]. For 1.5 kg of something use [times].
  Rupee operator *(int quantity) =>
      Rupee._big(BigInt.from(paise) * BigInt.from(quantity));

  /// Multiplies by any [factor], then rounds to a whole paisa.
  Rupee times(num factor, {Rounding rounding = Rounding.halfUp}) {
    final value = exactFraction(factor, 'factor');
    return _scale(value.numerator, value.denominator, rounding);
  }

  /// This many percent of the amount: `Rupee(200).percent(2.5)` is ₹5.
  Rupee percent(num percent, {Rounding rounding = Rounding.halfUp}) {
    final value = exactFraction(percent, 'percent');
    return _scale(value.numerator, value.denominator * _hundred, rounding);
  }

  /// Rounds to whole rupees, as on the last line of a bill.
  ///
  /// The round-off to print is `rounded - amount`.
  Rupee roundToRupee({Rounding rounding = Rounding.halfUp}) => Rupee._big(
    divideRounded(BigInt.from(paise), _hundred, rounding) * _hundred,
  );

  Rupee _scale(BigInt numerator, BigInt denominator, Rounding rounding) =>
      Rupee._big(
        divideRounded(BigInt.from(paise) * numerator, denominator, rounding),
      );

  /// Splits into [parts] that differ by at most one paisa and add up to exactly
  /// this amount. The first ones get the extra paise.
  ///
  /// ```dart
  /// Rupee(100).split(3); // [₹33.34, ₹33.33, ₹33.33]
  /// ```
  List<Rupee> split(int parts) {
    if (parts < 1) {
      throw ArgumentError.value(parts, 'parts', 'must be at least 1');
    }
    return allocate(List.filled(parts, 1));
  }

  /// Shares the amount out by [ratios], adding up to exactly this amount.
  ///
  /// ```dart
  /// Rupee(1000).allocate([50, 30, 20]); // [₹500.00, ₹300.00, ₹200.00]
  /// ```
  ///
  /// Paise that don't divide go to the shares that lost the most to rounding,
  /// and to the earlier one when that's a tie.
  List<Rupee> allocate(List<int> ratios) {
    if (ratios.any((ratio) => ratio < 0)) {
      throw ArgumentError.value(ratios, 'ratios', "can't be negative");
    }
    final whole = ratios.fold(BigInt.zero, (sum, r) => sum + BigInt.from(r));
    if (whole == BigInt.zero) {
      throw ArgumentError.value(ratios, 'ratios', 'must add up to more than 0');
    }

    final amount = BigInt.from(paise.abs());
    final shares = <BigInt>[];
    final lost = <BigInt>[];
    for (final ratio in ratios) {
      final exact = amount * BigInt.from(ratio);
      shares.add(exact ~/ whole);
      lost.add(exact % whole);
    }
    final left = (amount - shares.fold(BigInt.zero, (a, b) => a + b)).toInt();
    final order = List.generate(ratios.length, (i) => i)
      ..sort((a, b) {
        final byLoss = lost[b].compareTo(lost[a]);
        return byLoss != 0 ? byLoss : a.compareTo(b);
      });
    for (final index in order.take(left)) {
      shares[index] += BigInt.one;
    }
    return [
      for (final share in shares) Rupee._big(isNegative ? -share : share),
    ];
  }

  /// Formats with Indian grouping: ₹1,25,000.50.
  ///
  /// Pass an empty [symbol] for the number alone, or something like `'Rs. '`.
  String format({
    String symbol = '₹',
    PaiseDisplay paise = PaiseDisplay.always,
  }) {
    final shown = paise == PaiseDisplay.never ? roundToRupee() : this;
    final showPaise =
        paise == PaiseDisplay.always ||
        (paise == PaiseDisplay.whenNeeded && remainingPaise > 0);
    return [
      if (shown.isNegative) '-',
      symbol,
      _group(shown.wholeRupees.toString()),
      if (showPaise) '.${shown.remainingPaise.toString().padLeft(2, '0')}',
    ].join();
  }

  /// A short form for cards and charts: ₹12.5K, ₹1.25L, ₹3.4Cr, ₹2L Cr.
  ///
  /// Rounds to at most [decimals] places. Amounts under ₹1,000 are shown in
  /// full. Set [long] for ₹1.25 lakh instead of ₹1.25L.
  String formatCompact({
    String symbol = '₹',
    int decimals = 2,
    bool long = false,
  }) {
    RangeError.checkValueInInterval(decimals, 0, 5, 'decimals');
    final amount = BigInt.from(paise.abs());
    if (amount < _units.first.paise) {
      return format(symbol: symbol, paise: PaiseDisplay.whenNeeded);
    }
    final scale = BigInt.from(10).pow(decimals);
    BigInt inUnit(_Unit unit) =>
        divideRounded(amount * scale, unit.paise, Rounding.halfUp);

    var index = _units.lastIndexWhere((unit) => amount >= unit.paise);
    // ₹99,99,999 rounds to 100 lakh, which reads better as 1 crore.
    if (index + 1 < _units.length &&
        inUnit(_units[index]) * _units[index].paise >=
            _units[index + 1].paise * scale) {
      index++;
    }
    final value = inUnit(_units[index]);
    final fraction = (value % scale)
        .toString()
        .padLeft(decimals, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return [
      if (isNegative) '-',
      symbol,
      _group((value ~/ scale).toString()),
      if (fraction.isNotEmpty) '.$fraction',
      long ? ' ${_units[index].long}' : _units[index].short,
    ].join();
  }

  static final List<_Unit> _units = [
    (paise: BigInt.from(100000), short: 'K', long: 'thousand'),
    (paise: BigInt.from(10000000), short: 'L', long: 'lakh'),
    (paise: BigInt.from(1000000000), short: 'Cr', long: 'crore'),
    (paise: BigInt.from(100000000000000), short: 'L Cr', long: 'lakh crore'),
  ];

  static final _groupBreak = RegExp(r'\B(?=(\d{2})*$)');

  static String _group(String digits) {
    if (digits.length <= 3) return digits;
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    return '${head.replaceAll(_groupBreak, ',')},$tail';
  }

  /// The amount in words, as on an invoice or a cheque.
  ///
  /// ```dart
  /// Rupee(125000).toWords(); // One lakh twenty-five thousand rupees only
  /// Rupee(125000).toWords(language: WordsLanguage.hindi);
  /// // एक लाख पच्चीस हज़ार रुपये मात्र
  /// ```
  ///
  /// Set [only] to false to leave out the closing word.
  String toWords({
    WordsLanguage language = WordsLanguage.english,
    bool only = true,
  }) => amountInWords(
    negative: isNegative,
    rupees: wholeRupees,
    paise: remainingPaise,
    language: language,
    only: only,
  );

  /// The amount in paise, so JSON and databases never see a decimal.
  int toJson() => paise;

  @override
  int compareTo(Rupee other) => paise.compareTo(other.paise);

  /// Whether this is less than [other].
  bool operator <(Rupee other) => paise < other.paise;

  /// Whether this is at most [other].
  bool operator <=(Rupee other) => paise <= other.paise;

  /// Whether this is more than [other].
  bool operator >(Rupee other) => paise > other.paise;

  /// Whether this is at least [other].
  bool operator >=(Rupee other) => paise >= other.paise;

  @override
  bool operator ==(Object other) => other is Rupee && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  /// The same as [format] with its defaults.
  @override
  String toString() => format();
}

typedef _Unit = ({BigInt paise, String short, String long});

/// Adding up a list of amounts.
extension RupeeIterable on Iterable<Rupee> {
  /// The total, or [Rupee.zero] when there are none.
  Rupee get total => fold(Rupee.zero, (sum, amount) => sum + amount);
}
