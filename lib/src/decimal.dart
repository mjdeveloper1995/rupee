/// A number as an exact fraction.
typedef Fraction = ({BigInt numerator, BigInt denominator});

final _pattern = RegExp(r'^(-?)(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$');

/// Reads [value] the way it is written, so 1.005 means exactly 1.005 and not
/// the nearest double, 1.00499999999999989.
Fraction exactFraction(num value, String name) {
  final match = _pattern.firstMatch(value.toString());
  if (match == null) {
    throw ArgumentError.value(value, name, 'must be a finite number');
  }
  final decimals = match[3] ?? '';
  final digits = BigInt.parse('${match[1]}${match[2]}$decimals');
  final exponent = int.parse(match[4] ?? '0') - decimals.length;
  final scale = BigInt.from(10).pow(exponent.abs());
  return exponent >= 0
      ? (numerator: digits * scale, denominator: BigInt.one)
      : (numerator: digits, denominator: scale);
}
