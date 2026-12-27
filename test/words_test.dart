import 'package:rupee/rupee.dart';
import 'package:test/test.dart';

void main() {
  test('English', () {
    final expected = {
      Rupee(0): 'Zero rupees only',
      Rupee(1): 'One rupee only',
      Rupee.paise(1): 'One paisa only',
      Rupee.paise(50): 'Fifty paise only',
      Rupee(100): 'One hundred rupees only',
      Rupee(1010): 'One thousand ten rupees only',
      Rupee.from(125000.5):
          'One lakh twenty-five thousand rupees and fifty paise only',
      Rupee(12345678):
          'One crore twenty-three lakh forty-five thousand six hundred '
          'seventy-eight rupees only',
      Rupee(1000000000000): 'One lakh crore rupees only',
      Rupee(-5): 'Minus five rupees only',
    };
    expected.forEach((amount, words) => expect(amount.toWords(), words));
  });

  test('Hindi', () {
    final expected = {
      Rupee(0): 'शून्य रुपये मात्र',
      Rupee(1): 'एक रुपया मात्र',
      Rupee.from(0.01): 'एक पैसा मात्र',
      Rupee(125000): 'एक लाख पच्चीस हज़ार रुपये मात्र',
      Rupee.from(151.75): 'एक सौ इक्यावन रुपये और पचहत्तर पैसे मात्र',
      Rupee(20000000): 'दो करोड़ रुपये मात्र',
    };
    expected.forEach((amount, words) {
      expect(amount.toWords(language: WordsLanguage.hindi), words);
    });
  });

  test('without the closing word', () {
    expect(Rupee(5).toWords(only: false), 'Five rupees');
  });

  test('every number up to 99 has its own word', () {
    for (final language in WordsLanguage.values) {
      final words = {
        for (var i = 0; i < 100; i++)
          Rupee.paise(i * 100).toWords(language: language, only: false),
      };
      expect(words, hasLength(100));
    }
  });
}
