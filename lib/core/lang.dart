/// Current UI language. Set from settings; English is the default.
bool appIsBangla = false;

/// The text for the current language.
String tr(String en, String bn) => appIsBangla ? bn : en;

/// English for the error messages the server writes in Bangla.
const _serverMessages = {
  'অনেকবার চেষ্টা করা হয়েছে। ১৫ মিনিট পর আবার চেষ্টা করুন।': 'Too many attempts. Try again in 15 minutes.',
  'অপর্যাপ্ত ব্যালান্স': 'Not enough balance',
  'পর্যাপ্ত শেয়ার নেই': 'Not enough shares',
  'এই শেয়ারের দাম পাওয়া যায়নি': 'No price is available for this share',
  'শুধু অপেক্ষমাণ অর্ডার বাতিল করা যায়': 'Only pending orders can be cancelled',
  'কোডটি ভুল অথবা মেয়াদ শেষ হয়ে গেছে': 'The code is wrong or has expired',
  'অনেকবার ভুল কোড দেওয়া হয়েছে। নতুন কোড চান।': 'Too many wrong codes. Request a new one.',
};

/// Messages with a number or name inside.
final _serverPatterns = <(RegExp, String Function(Match))>[
  (RegExp(r'^একসাথে সর্বোচ্চ (\d+)টা অ্যালার্ট'), (m) => 'You can keep at most ${m[1]} active alerts'),
  (RegExp(r'^ওয়াচলিস্টে সর্বোচ্চ (\d+)টা'), (m) => 'A watchlist holds at most ${m[1]} shares'),
  (RegExp(r'^পোর্টফোলিও আবার রিসেট করা যাবে (\S+)'), (m) => 'You can reset the portfolio again after ${m[1]}'),
  (RegExp(r'^(\S+) এখন লেনদেনের জন্য বন্ধ'), (m) => '${m[1]} is not open for trading'),
];

/// A server message in the current language. Unknown messages stay as sent.
String serverText(String message) {
  if (appIsBangla) return message;
  final known = _serverMessages[message];
  if (known != null) return known;
  for (final (pattern, english) in _serverPatterns) {
    final match = pattern.firstMatch(message);
    if (match != null) return english(match);
  }
  return message;
}
