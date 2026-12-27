/// The languages an amount can be written out in.
enum WordsLanguage {
  /// "One lakh rupees only".
  english,

  /// "एक लाख रुपये मात्र".
  hindi,
}

/// Writes out an amount given as whole [rupees] and [paise] from 0 to 99.
String amountInWords({
  required bool negative,
  required int rupees,
  required int paise,
  required WordsLanguage language,
  required bool only,
}) {
  final words = switch (language) {
    WordsLanguage.english => _english,
    WordsLanguage.hindi => _hindi,
  };
  final text = [
    if (negative) words.minus,
    if (rupees > 0 || paise == 0) ...[
      _number(rupees, words),
      rupees == 1 ? words.rupee : words.rupees,
    ],
    if (rupees > 0 && paise > 0) words.and,
    if (paise > 0) ...[
      _number(paise, words),
      paise == 1 ? words.paisa : words.paise,
    ],
    if (only) words.only,
  ].join(' ');
  return text[0].toUpperCase() + text.substring(1);
}

String _number(int value, _Words words) {
  if (value < 100) return words.upTo99[value];
  final (size, unit) = switch (value) {
    >= 10000000 => (10000000, words.crore),
    >= 100000 => (100000, words.lakh),
    >= 1000 => (1000, words.thousand),
    _ => (100, words.hundred),
  };
  final rest = value % size;
  return [
    // Above 99 crore the count of crores is itself a number in words, which
    // gives "one lakh crore".
    _number(value ~/ size, words),
    unit,
    if (rest > 0) _number(rest, words),
  ].join(' ');
}

class _Words {
  const _Words({
    required this.upTo99,
    required this.hundred,
    required this.thousand,
    required this.lakh,
    required this.crore,
    required this.rupee,
    required this.rupees,
    required this.paisa,
    required this.paise,
    required this.and,
    required this.minus,
    required this.only,
  });

  final List<String> upTo99;
  final String hundred;
  final String thousand;
  final String lakh;
  final String crore;
  final String rupee;
  final String rupees;
  final String paisa;
  final String paise;
  final String and;
  final String minus;
  final String only;
}

const _englishUnits = [
  'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', //
  'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
  'sixteen', 'seventeen', 'eighteen', 'nineteen',
];

const _englishTens = [
  'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', //
  'ninety',
];

final _english = _Words(
  upTo99: [
    ..._englishUnits,
    for (final ten in _englishTens)
      for (var unit = 0; unit < 10; unit++)
        unit == 0 ? ten : '$ten-${_englishUnits[unit]}',
  ],
  hundred: 'hundred',
  thousand: 'thousand',
  lakh: 'lakh',
  crore: 'crore',
  rupee: 'rupee',
  rupees: 'rupees',
  paisa: 'paisa',
  paise: 'paise',
  and: 'and',
  minus: 'minus',
  only: 'only',
);

const _hindi = _Words(
  upTo99: [
    'शून्य', 'एक', 'दो', 'तीन', 'चार', 'पाँच', 'छह', 'सात', 'आठ', 'नौ', //
    'दस', 'ग्यारह', 'बारह', 'तेरह', 'चौदह', 'पंद्रह', 'सोलह', 'सत्रह',
    'अठारह', 'उन्नीस',
    'बीस', 'इक्कीस', 'बाईस', 'तेईस', 'चौबीस', 'पच्चीस', 'छब्बीस', 'सत्ताईस',
    'अट्ठाईस', 'उनतीस',
    'तीस', 'इकतीस', 'बत्तीस', 'तैंतीस', 'चौंतीस', 'पैंतीस', 'छत्तीस', 'सैंतीस',
    'अड़तीस', 'उनतालीस',
    'चालीस', 'इकतालीस', 'बयालीस', 'तैंतालीस', 'चौवालीस', 'पैंतालीस',
    'छियालीस', 'सैंतालीस', 'अड़तालीस', 'उनचास',
    'पचास', 'इक्यावन', 'बावन', 'तिरपन', 'चौवन', 'पचपन', 'छप्पन', 'सत्तावन',
    'अट्ठावन', 'उनसठ',
    'साठ', 'इकसठ', 'बासठ', 'तिरसठ', 'चौंसठ', 'पैंसठ', 'छियासठ', 'सड़सठ',
    'अड़सठ', 'उनहत्तर',
    'सत्तर', 'इकहत्तर', 'बहत्तर', 'तिहत्तर', 'चौहत्तर', 'पचहत्तर', 'छिहत्तर',
    'सतहत्तर', 'अठहत्तर', 'उन्यासी',
    'अस्सी', 'इक्यासी', 'बयासी', 'तिरासी', 'चौरासी', 'पचासी', 'छियासी',
    'सत्तासी', 'अट्ठासी', 'नवासी',
    'नब्बे', 'इक्यानवे', 'बानवे', 'तिरानवे', 'चौरानवे', 'पचानवे', 'छियानवे',
    'सत्तानवे', 'अट्ठानवे', 'निन्यानवे',
  ],
  hundred: 'सौ',
  thousand: 'हज़ार',
  lakh: 'लाख',
  crore: 'करोड़',
  rupee: 'रुपया',
  rupees: 'रुपये',
  paisa: 'पैसा',
  paise: 'पैसे',
  and: 'और',
  minus: 'ऋण',
  only: 'मात्र',
);
