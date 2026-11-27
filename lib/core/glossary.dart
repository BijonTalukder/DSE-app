import 'lang.dart';

/// One-line Bangla explanations shown when a learner taps a dotted term.
Map<String, String> get glossary => {
  'LTP': tr('The price of the latest trade. Market orders fill at this price.', 'শেষ যে দামে শেয়ারটা কেনাবেচা হয়েছে। মার্কেট অর্ডার এই দামেই পূরণ হয়।'),
  'YCP': tr("Yesterday's closing price. Today's rise or fall is measured against it.", 'আগের দিনের শেষ দাম। আজ কতটা বাড়ল বা কমল, সেটা এর সাথে তুলনা করে হিসাব হয়।'),
  tr('High', 'সর্বোচ্চ'): tr('The highest price traded today.', 'আজকের সবচেয়ে বেশি লেনদেন দাম।'),
  tr('Low', 'সর্বনিম্ন'): tr('The lowest price traded today.', 'আজকের সবচেয়ে কম লেনদেন দাম।'),
  tr('Volume', 'ভলিউম'): tr('How many shares changed hands today. High volume means easier buying and selling.', 'আজ কতগুলো শেয়ার হাতবদল হয়েছে। বেশি ভলিউম মানে সহজে কেনাবেচা করা যায়।'),
  tr('Trades', 'লেনদেন'): tr('How many times the share was traded today.', 'আজ কতবার কেনাবেচা হয়েছে।'),
  tr('Circuit', 'সার্কিট'): tr('The most the price may rise or fall in one day under DSE rules. It depends on the previous price.', 'একদিনে দাম সর্বোচ্চ কতটা বাড়তে বা কমতে পারবে, DSE-র নিয়মে। আগের দিনের দাম অনুযায়ী সীমা বদলায়।'),
  tr('52 weeks', '৫২ সপ্তাহ'): tr('The highest and lowest price of the past year.', 'গত এক বছরে সর্বোচ্চ আর সর্বনিম্ন দাম।'),
  tr('Avg volume', 'গড় ভলিউম'): tr('Average shares traded per day over the last 30 days.', 'গত ৩০ দিনে গড়ে প্রতিদিন কতগুলো শেয়ার কেনাবেচা হয়েছে।'),
  tr('Brokerage fee', 'ব্রোকারেজ ফি'): tr('The commission a broker takes on each trade. Here it is 0.5%, for both buying and selling.', 'প্রতিটা কেনাবেচায় ব্রোকার যে কমিশন নেয়। এখানে ০.৫%, কেনা আর বেচা দুই ক্ষেত্রেই।'),
  tr('Avg buy price', 'গড় কেনা দাম'): tr('Your average cost per share including fees. Selling above it makes a profit.', 'ফি-সহ প্রতিটা শেয়ারে আপনার গড় খরচ। এর চেয়ে বেশি দামে বেচলে লাভ।'),
  tr('Unrealized P/L', 'অবাস্তবায়িত লাভ'): tr('You have not sold yet, so this gain or loss is on paper. It becomes real when you sell.', 'এখনও বেচেননি, তাই এই লাভ বা ক্ষতি কাগজে-কলমে। বেচলে তবেই আসল হয়।'),
  tr('Turnover', 'টার্নওভার'): tr('Total money traded in the whole market today.', 'আজ পুরো বাজারে মোট কত টাকার লেনদেন হয়েছে।'),
};
