import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'portfolio_screen.dart' show confirmDialog;

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final settings = ref.watch(settingsProvider);
    final me = ref.watch(meProvider);
    final user = me.value?.user ?? ref.watch(authProvider).user;

    Widget tile(IconData icon, String title, {String? subtitle, VoidCallback? onTap, Widget? trailing, Color? color}) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(icon, color: color ?? c.ink),
          title: Text(title, style: TextStyle(color: color ?? c.ink, fontSize: 15)),
          subtitle: subtitle == null ? null : Text(subtitle, style: TextStyle(color: c.muted, fontSize: 12.5)),
          trailing: trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: c.muted) : null),
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppBar(title: Text(tr('Profile and settings', 'প্রোফাইল ও সেটিংস'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(children: [
            CircleAvatar(radius: 30, backgroundColor: c.card2, child: Text(user?.initials ?? '', style: TextStyle(fontSize: 18, color: c.ink, fontWeight: FontWeight.w600))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.name ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                Text(user?.email ?? '', style: TextStyle(color: c.muted, fontSize: 13)),
              ]),
            ),
            IconButton(tooltip: tr('Change name', 'নাম বদলান'), icon: const Icon(Icons.edit_outlined), onPressed: user == null ? null : () => _editName(context, ref, user)),
          ]),
          if (user != null) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: KpiTile(label: tr('Total trades', 'মোট ট্রেড'), value: Fmt.integer(user.totalTrades))),
              const SizedBox(width: 10),
              Expanded(child: KpiTile(label: tr('Profitable sales', 'লাভে বিক্রি'), value: Fmt.pct(user.winRate, sign: false))),
            ]),
          ],
          const SizedBox(height: 18),
          SectionHeader(tr('App', 'অ্যাপ')),
          tile(Icons.dark_mode_outlined, tr('Theme', 'থিম'), trailing: DropdownButton<ThemeMode>(
            value: settings.themeMode,
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(14),
            items: [
              DropdownMenuItem(value: ThemeMode.dark, child: Text(tr('Dark', 'ডার্ক'))),
              DropdownMenuItem(value: ThemeMode.light, child: Text(tr('Light', 'লাইট'))),
              DropdownMenuItem(value: ThemeMode.system, child: Text(tr('System', 'সিস্টেম'))),
            ],
            onChanged: (m) => ref.read(settingsProvider.notifier).setThemeMode(m ?? ThemeMode.dark),
          )),
          tile(Icons.language_rounded, tr('Language', 'ভাষা'), trailing: DropdownButton<bool>(
            value: settings.bangla,
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(14),
            items: const [
              DropdownMenuItem(value: false, child: Text('English')),
              DropdownMenuItem(value: true, child: Text('বাংলা')),
            ],
            onChanged: (v) => ref.read(settingsProvider.notifier).setBangla(v ?? false),
          )),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            secondary: Icon(Icons.translate_rounded, color: c.ink),
            title: Text(tr('Bangla digits', 'বাংলা অঙ্কে সংখ্যা'), style: TextStyle(fontSize: 15)),
            subtitle: Text(settings.banglaDigits ? '৳১,০৩,৪১২.৬০' : '৳1,03,412.60', style: TextStyle(color: c.muted, fontSize: 12.5)),
            value: settings.banglaDigits,
            onChanged: (v) => ref.read(settingsProvider.notifier).setBanglaDigits(v),
          ),
          tile(Icons.notifications_none_rounded, tr('Price alerts', 'দামের অ্যালার্ট'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlertsScreen()))),
          const SizedBox(height: 8),
          SectionHeader(tr('Portfolio', 'পোর্টফোলিও')),
          tile(Icons.restart_alt_rounded, tr('Reset portfolio', 'পোর্টফোলিও রিসেট'), subtitle: tr('Remove all shares and start again with ৳1,00,000. Once in 30 days.', 'সব শেয়ার মুছে আবার ৳১,০০,০০০ দিয়ে শুরু। ৩০ দিনে একবার।'), onTap: () => _reset(context, ref)),
          const SizedBox(height: 8),
          SectionHeader(tr('Account', 'অ্যাকাউন্ট')),
          tile(Icons.lock_outline_rounded, tr('Change password', 'পাসওয়ার্ড বদলান'), onTap: () => _changePassword(context, ref)),
          tile(Icons.logout_rounded, tr('Log out', 'লগআউট'), onTap: () async {
            final ok = await confirmDialog(context, tr('Log out?', 'লগআউট করবেন?'), tr('You will need your email and password to sign in again.', 'আবার ঢুকতে ইমেইল আর পাসওয়ার্ড লাগবে।'), tr('Log out', 'লগআউট'), danger: false);
            if (!ok || !context.mounted) return;
            // Leave this account-only page first, or logout would bounce to login.
            final auth = ref.read(authProvider.notifier);
            context.go('/home');
            await auth.logout();
          }),
          tile(Icons.delete_outline_rounded, tr('Delete account', 'অ্যাকাউন্ট ডিলিট'), color: c.down, subtitle: tr('All your data will be permanently removed.', 'আপনার সব তথ্য স্থায়ীভাবে মুছে যাবে।'), onTap: () => _delete(context, ref)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
            child: Text(
              tr('DSE Sim is an educational simulation. No real money or shares are traded and nothing here is investment advice. Prices come from DSE published data and may be delayed. This app is not affiliated with the Dhaka Stock Exchange.\n\nPrivacy policy: ${AppConfig.privacyPolicyUrl}', 'DSE Sim শিক্ষার জন্য একটা সিমুলেশন। এখানে কোনো আসল টাকা বা শেয়ার কেনাবেচা হয় না, আর কোনো কিছুই বিনিয়োগ পরামর্শ নয়। দাম DSE-র প্রকাশিত তথ্য থেকে নেওয়া এবং দেরিতে আসতে পারে। এই অ্যাপ ঢাকা স্টক এক্সচেঞ্জের সাথে যুক্ত নয়।\n\nগোপনীয়তা নীতি: ${AppConfig.privacyPolicyUrl}'),
              style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, User user) async {
    final controller = TextEditingController(text: user.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Change name', 'নাম বদলান')),
        content: TextField(controller: controller, maxLength: 60, autofocus: true, decoration: InputDecoration(labelText: tr('Name', 'নাম'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'বাতিল'))),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Save', 'সেভ'))),
        ],
      ),
    );
    final name = controller.text.trim();
    controller.dispose();
    if (ok != true || name.isEmpty) return;
    try {
      final u = await ref.read(repositoryProvider).updateName(name);
      ref.read(authProvider.notifier).setUser(u);
      ref.invalidate(meProvider);
    } catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(context, tr('Reset your portfolio?', 'পোর্টফোলিও রিসেট করবেন?'),
        tr('All shares and pending orders will be removed and your balance set to ৳1,00,000. Trade history stays. You cannot reset again for 30 days.', 'সব শেয়ার আর অপেক্ষমাণ অর্ডার মুছে যাবে, ব্যালান্স হবে ৳১,০০,০০০। ট্রেড হিস্টরি থেকে যাবে। ৩০ দিনের আগে আবার রিসেট করা যাবে না।'), tr('Reset', 'রিসেট'));
    if (!ok) return;
    try {
      await ref.read(repositoryProvider).resetPortfolio();
      refreshLive(ref);
      ref.invalidate(meProvider);
      if (context.mounted) showMessage(context, tr('Portfolio has been reset', 'পোর্টফোলিও রিসেট হয়েছে'));
    } catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Change password', 'পাসওয়ার্ড বদলান')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: current, obscureText: true, decoration: InputDecoration(labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'))),
          const SizedBox(height: 12),
          TextField(controller: next, obscureText: true, decoration: InputDecoration(labelText: tr('New password (at least 6 characters)', 'নতুন পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'বাতিল'))),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Change', 'বদলান'))),
        ],
      ),
    );
    final cur = current.text;
    final nxt = next.text;
    current.dispose();
    next.dispose();
    if (ok != true) return;
    if (nxt.length < 6) {
      if (context.mounted) showMessage(context, tr('New password must be at least 6 characters', 'নতুন পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে'));
      return;
    }
    try {
      await ref.read(repositoryProvider).changePassword(cur, nxt);
      if (context.mounted) showMessage(context, tr('Password changed', 'পাসওয়ার্ড বদলানো হয়েছে'));
    } catch (e) {
      final msg = errorText(e);
      if (context.mounted) showMessage(context, msg == 'Current password is incorrect' ? tr('Current password did not match', 'বর্তমান পাসওয়ার্ড মেলেনি') : msg);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final c = context.c;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Delete your account?', 'অ্যাকাউন্ট ডিলিট করবেন?')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Your account, portfolio, trade history and learning progress will be permanently removed. This cannot be undone.', 'আপনার অ্যাকাউন্ট, পোর্টফোলিও, ট্রেড হিস্টরি আর শেখার অগ্রগতি স্থায়ীভাবে মুছে যাবে। এটা ফেরানো যাবে না।'), style: TextStyle(color: c.muted)),
          const SizedBox(height: 14),
          TextField(controller: controller, obscureText: true, decoration: InputDecoration(labelText: tr('Enter your password to confirm', 'নিশ্চিত করতে পাসওয়ার্ড দিন'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('No', 'না'))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44), backgroundColor: c.down, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Delete', 'ডিলিট করুন')),
          ),
        ],
      ),
    );
    final password = controller.text;
    controller.dispose();
    if (ok != true) return;
    if (!context.mounted) return;
    final router = GoRouter.of(context);
    try {
      await ref.read(authProvider.notifier).deleteAccount(password);
      router.go('/home');
    } catch (e) {
      final msg = errorText(e);
      if (context.mounted) showMessage(context, msg == 'Password is incorrect' ? tr('Password did not match', 'পাসওয়ার্ড মেলেনি') : msg);
    }
  }
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      try {
        await ref.read(repositoryProvider).markNotificationsRead();
        // Clears the unread dot on the home screen.
        if (mounted) ref.invalidate(notificationsProvider);
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final notes = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Notifications', 'নোটিফিকেশন'))),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(notificationsProvider),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          AsyncView<List<AppNotification>>(
            value: notes,
            onRetry: () => ref.invalidate(notificationsProvider),
            isEmpty: (l) => l.isEmpty,
            empty: EmptyPanel(icon: Icons.notifications_none_rounded, title: tr('No notifications', 'কোনো নোটিফিকেশন নেই'), body: tr('Filled pending orders and price alerts show up here.', 'অপেক্ষমাণ অর্ডার পূরণ হলে বা দামের অ্যালার্ট বাজলে এখানে দেখাবে।')),
            data: (list) => Column(
              children: list.map((n) {
                final icon = switch (n.type) {
                  'PRICE_ALERT' => Icons.notifications_active_outlined,
                  'ORDER_REJECTED' => Icons.error_outline_rounded,
                  _ => Icons.check_circle_outline_rounded,
                };
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: n.type == 'ORDER_REJECTED' ? c.down : (n.type == 'PRICE_ALERT' ? c.gold : c.up)),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w600)),
                  subtitle: Text('${n.body}\n${Fmt.dateTime(n.createdAt)}', style: TextStyle(color: c.muted, fontSize: 12.5)),
                  isThreeLine: true,
                );
              }).toList(),
            ),
          ),
        ]),
      ),
    );
  }
}

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final alerts = ref.watch(alertsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Price alerts', 'দামের অ্যালার্ট'))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        AsyncView<List<PriceAlert>>(
          value: alerts,
          onRetry: () => ref.invalidate(alertsProvider),
          isEmpty: (l) => l.isEmpty,
          empty: EmptyPanel(icon: Icons.notifications_none_rounded, title: tr('No alerts', 'কোনো অ্যালার্ট নেই'), body: tr('Tap the bell on a share page to set an alert.', 'কোনো শেয়ারের পাতায় ঘণ্টা আইকনে ট্যাপ করে অ্যালার্ট চালু করুন।')),
          data: (list) => Column(
            children: list.map((a) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: StockBadge(a.stockCode),
                title: Text(a.stockCode, style: AppText.num(14, color: c.ink)),
                subtitle: Text(
                  tr('${a.direction == 'ABOVE' ? 'Rises above' : 'Falls below'} ৳${Fmt.price(a.targetPrice)}${a.isTriggered ? ' · triggered' : ''}', '${a.direction == 'ABOVE' ? 'উপরে উঠলে' : 'নিচে নামলে'} ৳${Fmt.price(a.targetPrice)}${a.isTriggered ? ' · বেজেছে' : ''}'),
                  style: TextStyle(color: a.isTriggered ? c.gold : c.muted, fontSize: 12.5),
                ),
                trailing: IconButton(
                  tooltip: tr('Delete', 'মুছুন'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    try {
                      await ref.read(repositoryProvider).deleteAlert(a.id);
                      ref.invalidate(alertsProvider);
                    } catch (e) {
                      if (context.mounted) showMessage(context, errorText(e));
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }
}
