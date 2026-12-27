// ignore_for_file: avoid_print
import 'package:rupee/rupee.dart';

void main() {
  // A bill with three items.
  final items = [
    Rupee.parse('₹1,499.50'),
    Rupee.from(39.95).times(1.5), // 1.5 kg
    Rupee(250) * 4,
  ];
  final gst = Gst.exclusive(items.total, 18);
  final toPay = gst.total.roundToRupee();

  print('Items       ${items.total}');
  print('CGST 9%     ${gst.cgst}');
  print('SGST 9%     ${gst.sgst}');
  print('Round-off   ${toPay - gst.total}');
  print('To pay      $toPay');
  print(toPay.toWords());
  print(toPay.toWords(language: WordsLanguage.hindi));

  // Three friends share it, and no paisa goes missing.
  print(toPay.split(3));

  // Short forms for a dashboard.
  for (final sales in [Rupee(48500), Rupee(1250000), Rupee(34000000)]) {
    print('${sales.formatCompact()} or ${sales.formatCompact(long: true)}');
  }
}
