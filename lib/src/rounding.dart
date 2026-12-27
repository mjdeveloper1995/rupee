/// What to do when an amount doesn't land on a whole paisa.
///
/// Negative amounts mirror positive ones, so a refund always cancels the
/// charge it came from.
enum Rounding {
  /// To the nearest, and a half goes away from zero: 0.5 becomes 1.
  halfUp,

  /// To the nearest, and a half goes to the even neighbour: 0.5 becomes 0 and
  /// 1.5 becomes 2. Also called banker's rounding.
  halfEven,

  /// Always away from zero.
  up,

  /// Always towards zero, which drops the fraction.
  down,
}

/// Divides exactly, then rounds the result to a whole number.
BigInt divideRounded(BigInt numerator, BigInt denominator, Rounding rounding) {
  final negative = numerator.isNegative != denominator.isNegative;
  final n = numerator.abs();
  final d = denominator.abs();
  var quotient = n ~/ d;
  final remainder = n.remainder(d);
  if (remainder > BigInt.zero) {
    final half = (remainder * BigInt.two).compareTo(d);
    final roundUp = switch (rounding) {
      Rounding.halfUp => half >= 0,
      Rounding.halfEven => half > 0 || (half == 0 && quotient.isOdd),
      Rounding.up => true,
      Rounding.down => false,
    };
    if (roundUp) quotient += BigInt.one;
  }
  return negative ? -quotient : quotient;
}
