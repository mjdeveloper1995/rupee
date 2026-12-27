import 'decimal.dart';
import 'rounding.dart';
import 'rupee.dart';

/// The GST on one amount, where [taxable] plus [tax] is always exactly
/// [total].
///
/// Pass any rate. Rates change, so none are built in.
///
/// Within a state the tax is [cgst] and [sgst], which are always equal. Between
/// states it is all [igst].
final class Gst {
  Gst._({
    required this.rate,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
  });

  /// Adds GST of [rate] percent on top of [taxable].
  ///
  /// ```dart
  /// final gst = Gst.exclusive(Rupee(1000), 18);
  /// gst.cgst; // ₹90.00
  /// gst.total; // ₹1,180.00
  /// ```
  factory Gst.exclusive(
    Rupee taxable,
    num rate, {
    bool interState = false,
    Rounding rounding = Rounding.halfUp,
  }) {
    _checkRate(rate);
    return Gst._split(
      taxable: taxable,
      rate: rate,
      interState: interState,
      part: _part(taxable, rate, interState, rounding, inside: false),
    );
  }

  /// Finds the GST of [rate] percent already inside [total], such as an MRP.
  ///
  /// ```dart
  /// final gst = Gst.inclusive(Rupee(1180), 18);
  /// gst.taxable; // ₹1,000.00
  /// ```
  factory Gst.inclusive(
    Rupee total,
    num rate, {
    bool interState = false,
    Rounding rounding = Rounding.halfUp,
  }) {
    _checkRate(rate);
    final part = _part(total, rate, interState, rounding, inside: true);
    return Gst._split(
      // The total is what the customer pays, so rounding goes to the taxable
      // value and the total stays as given.
      taxable: total - part * (interState ? 1 : 2),
      rate: rate,
      interState: interState,
      part: part,
    );
  }

  factory Gst._split({
    required Rupee taxable,
    required num rate,
    required bool interState,
    required Rupee part,
  }) => Gst._(
    rate: rate,
    taxable: taxable,
    cgst: interState ? Rupee.zero : part,
    sgst: interState ? Rupee.zero : part,
    igst: interState ? part : Rupee.zero,
  );

  /// The full rate in percent, such as 18.
  final num rate;

  /// The amount before tax.
  final Rupee taxable;

  /// Central GST. Zero between states.
  final Rupee cgst;

  /// State GST, or UTGST in a union territory. Zero between states.
  final Rupee sgst;

  /// Integrated GST. Zero within a state.
  final Rupee igst;

  /// All the tax together.
  Rupee get tax => cgst + sgst + igst;

  /// The amount including tax.
  Rupee get total => taxable + tax;

  /// IGST, or one of the two equal halves. Rounding each half once, and not
  /// the whole tax first, is what keeps CGST and SGST the same.
  static Rupee _part(
    Rupee amount,
    num rate,
    bool interState,
    Rounding rounding, {
    required bool inside,
  }) {
    final (:numerator, :denominator) = exactFraction(rate, 'rate');
    final hundred = BigInt.from(100) * denominator;
    final base = inside ? hundred + numerator : hundred;
    return Rupee.paise(
      divideRounded(
        BigInt.from(amount.paise) * numerator,
        base * BigInt.from(interState ? 1 : 2),
        rounding,
      ).toInt(),
    );
  }

  static void _checkRate(num rate) {
    if (!rate.isFinite || rate < 0) {
      throw ArgumentError.value(rate, 'rate', 'must be zero or more');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Gst &&
      other.rate == rate &&
      other.taxable == taxable &&
      other.cgst == cgst &&
      other.sgst == sgst &&
      other.igst == igst;

  @override
  int get hashCode => Object.hash(rate, taxable, cgst, sgst, igst);

  @override
  String toString() => '$taxable + $rate% GST $tax = $total';
}
