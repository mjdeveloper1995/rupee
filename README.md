# rupee

Exact Indian money for Dart and Flutter. Amounts are **whole paise, not doubles**, so bills add up. It also does lakh and crore formatting, fair splits, GST, and amounts in words in English and Hindi.

Pure Dart with no dependencies, so the same code runs in your app, on the web and on your server.

```dart
final price = Rupee.parse('₹1,25,000.50');

print(price * 2);              // ₹2,50,001.00
print(price.formatCompact());  // ₹1.25L
print(price.toWords());        // One lakh twenty-five thousand rupees and fifty paise only
```

> This is an early release. The API may change before 1.0.

## Why not double?

```dart
print(0.1 + 0.2);                          // 0.30000000000000004
print((1.005 * 100).round());              // 100, a paisa short

print(Rupee.from(0.1) + Rupee.from(0.2));  // ₹0.30
print(Rupee.from(1.005));                  // ₹1.01
```

## Install

```sh
dart pub add rupee
```

## Create

```dart
Rupee(500);                // whole rupees
Rupee.paise(50050);        // paise, the form to store and send
Rupee.from(500.5);         // a number from an API
Rupee.parse('Rs. 500/-');  // text, throws if it isn't an amount
Rupee.tryParse(input);     // text, null if it isn't an amount
```

Parsing is strict. Commas have to be in the right places, and more than two decimals is an error instead of a quiet rounding.

## Calculate

```dart
final total = [Rupee(499), Rupee.from(39.95).times(1.5)].total;  // ₹558.93

total.percent(10);                    // ₹55.89
total.roundToRupee();                 // ₹559.00
total.roundToRupee() - total;         // ₹0.07, the round-off on a bill
```

Halves round away from zero. Pass `rounding: Rounding.halfEven`, `up` or `down` for something else.

## Split

The parts always add up to the amount you started with.

```dart
Rupee(100).split(3);                  // [₹33.34, ₹33.33, ₹33.33]
Rupee(1000).allocate([50, 30, 20]);   // [₹500.00, ₹300.00, ₹200.00]
```

`split` gives the extra paise to the first shares, one each, and the same amount always splits the same way. So when friends share a bill, put whoever made the bill first in the list, and they take the extra paisa.

## Format

```dart
final amount = Rupee(1250000);

amount.format();                                // ₹12,50,000.00
amount.format(paise: PaiseDisplay.whenNeeded);  // ₹12,50,000
amount.format(symbol: 'Rs. ');                  // Rs. 12,50,000.00
amount.formatCompact();                         // ₹12.5L
amount.formatCompact(long: true);               // ₹12.5 lakh

amount.toWords();                               // Twelve lakh fifty thousand rupees only
amount.toWords(language: WordsLanguage.hindi);  // बारह लाख पचास हज़ार रुपये मात्र
```

## GST

```dart
final gst = Gst.exclusive(Rupee(1000), 18);  // tax on top
gst.cgst;   // ₹90.00
gst.sgst;   // ₹90.00
gst.total;  // ₹1,180.00

Gst.inclusive(Rupee(1180), 18).taxable;          // ₹1,000.00, tax already inside
Gst.exclusive(Rupee(1000), 18, interState: true).igst;  // ₹180.00
```

You pass the rate, because rates change. CGST and SGST are always equal, and `taxable + tax` is always exactly `total`.

## Save and send

`toJson()` gives the paise as an integer, and `Rupee.fromJson` reads it back. In a database, use an integer column and `amount.paise`.

## Limits

- Rupees only. For many currencies, use [`money2`](https://pub.dev/packages/money2).
- Amounts go up to about 90 lakh crore rupees, which is what JavaScript can count exactly. Going past that throws a `RangeError`.
- `Gst` does the arithmetic. It doesn't know which rate applies to what you sell, and it leaves out cess.
- There is no text field formatter, because that would need Flutter.

## Author

Built by **[Mayur Jain](https://github.com/mjdeveloper1995)**, a mobile developer with 10+ years in Android and Flutter.

[Website](https://mayur-bio.web.app) · [LinkedIn](https://www.linkedin.com/in/mayurjain-mobile) · [GitHub](https://github.com/mjdeveloper1995)
