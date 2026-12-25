const Map<String, String> _enToBnDigits = {
  '0': '০',
  '1': '১',
  '2': '২',
  '3': '৩',
  '4': '৪',
  '5': '৫',
  '6': '৬',
  '7': '৭',
  '8': '৮',
  '9': '৯',
};

const Map<String, String> _bnToEnDigits = {
  '০': '0',
  '১': '1',
  '২': '2',
  '৩': '3',
  '৪': '4',
  '৫': '5',
  '৬': '6',
  '৭': '7',
  '৮': '8',
  '৯': '9',
};

const List<String> _bnMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

const List<String> _bnWeekdays = [
  'সোমবার',
  'মঙ্গলবার',
  'বুধবার',
  'বৃহস্পতিবার',
  'শুক্রবার',
  'শনিবার',
  'রবিবার',
];

/// Converts English digits in [input] to Bangla digits.
String toBnDigits(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    buffer.write(_enToBnDigits[ch] ?? ch);
  }
  return buffer.toString();
}

/// Converts Bangla digits in [input] to English ASCII digits.
String toEnDigits(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    buffer.write(_bnToEnDigits[ch] ?? ch);
  }
  return buffer.toString();
}

/// Normalizes a phone number (Bangla or English digits, spaces, dashes, +880)
/// for reliable instant search and customer auto-fill.
String normalizePhone(String raw) {
  var digits = toEnDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('880') && digits.length >= 13) {
    digits = digits.substring(2);
  } else if (digits.startsWith('88') && digits.length >= 12) {
    digits = digits.substring(2);
  }
  return digits;
}

/// Formats a numeric amount cleanly in Bangla digits with Taka symbol.
String formatTaka(num amount, {bool withSymbol = true}) {
  final isWhole = amount % 1 == 0;
  final raw = isWhole ? amount.toInt().toString() : amount.toStringAsFixed(1);
  // Add thousands comma for readability (Indian/BD style optional -> simple 3-digit grouping).
  final parts = raw.split('.');
  final intPart = parts[0];
  final negative = intPart.startsWith('-');
  final digits = negative ? intPart.substring(1) : intPart;
  final formattedInt = _addCommas(digits);
  final signed = negative ? '-$formattedInt' : formattedInt;
  final combined = parts.length > 1 ? '$signed.${parts[1]}' : signed;
  final bn = toBnDigits(combined);
  return withSymbol ? '$bn ৳' : bn;
}

String _addCommas(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.add(rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.add(rest);
  return '${groups.reversed.join(',')},$last3';
}

/// Formats quantity in Bangla digits (e.g. 1 -> ১, 1.5 -> ১.৫).
String formatQty(double qty) {
  final raw = qty % 1 == 0 ? qty.toInt().toString() : qty.toStringAsFixed(1);
  return toBnDigits(raw);
}

/// Formats an inch measurement value nicely (e.g. 42.0 -> ৪২, 42.5 -> ৪২.৫).
String formatInch(double value) {
  if (value % 1 == 0) return toBnDigits(value.toInt().toString());
  return toBnDigits(value.toStringAsFixed(1).replaceAll(RegExp(r'0$'), ''));
}

/// Formats date in short Bangla style, e.g. ২৫ ডিসেম্বর ২০২৬.
String formatBnDate(DateTime date, {bool includeWeekday = false}) {
  final day = toBnDigits(date.day.toString());
  final month = _bnMonths[date.month - 1];
  final year = toBnDigits(date.year.toString());
  final base = '$day $month $year';
  if (includeWeekday) {
    return '${_bnWeekdays[date.weekday - 1]}, $base';
  }
  return base;
}

/// Returns compact dd/mm date in Bangla, e.g. ২৫/১২.
String formatBnShortDate(DateTime date) {
  final d = toBnDigits(date.day.toString().padLeft(2, '0'));
  final m = toBnDigits(date.month.toString().padLeft(2, '0'));
  return '$d/$m';
}

/// True if two [DateTime] values fall on the same local calendar day.
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Parses a double from Bangla or English numeric text.
double? parseBnDouble(String raw) {
  final cleaned = toEnDigits(raw).trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

/// Parses spoken Bangla measurement text into a map of field keys -> inch values.
/// Example: "লম্বা ৪২ বুক ৩৮ কোমর ৩৪ হাতা ১৬.৫"
Map<String, double> parseVoiceMeasurements(
  String spoken,
  Map<String, List<String>> fieldKeywords,
) {
  final normalized = toEnDigits(spoken)
      .replaceAll('সাড়ে ', 'সাড়ে ')
      .replaceAll('ইঞ্চি', '')
      .replaceAll(':', ' ')
      .replaceAll('-', ' ');
  final tokens = normalized
      .split(RegExp(r'[\s,।;]+'))
      .where((t) => t.isNotEmpty)
      .toList();

  final result = <String, double>{};
  String? pendingKey;

  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i].toLowerCase();
    String? matchedKey;
    for (final entry in fieldKeywords.entries) {
      if (entry.value.any((kw) => token == kw.toLowerCase() || token.contains(kw.toLowerCase()))) {
        matchedKey = entry.key;
        break;
      }
    }
    if (matchedKey != null) {
      pendingKey = matchedKey;
      continue;
    }

    if (pendingKey != null) {
      final numVal = double.tryParse(token);
      if (numVal != null && numVal > 0 && numVal < 120) {
        var finalVal = numVal;
        if (i + 1 < tokens.length &&
            (tokens[i + 1] == 'সাড়ে' || tokens[i + 1] == 'আধা' || tokens[i + 1] == 'হাফ')) {
          finalVal += 0.5;
          i++;
        }
        result[pendingKey] = finalVal;
        pendingKey = null;
      }
    }
  }
  return result;
}
