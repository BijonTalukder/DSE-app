import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../state/providers.dart';
import '../widgets.dart';

final _emailRe = RegExp(r'^\S+@\S+\.\S+$');

String? _validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return tr('Enter your email', 'ইমেইল লিখুন');
  if (!_emailRe.hasMatch(v.trim())) return tr('Enter a valid email, like name@example.com', 'সঠিক ইমেইল লিখুন, যেমন name@example.com');
  return null;
}

String? _validatePassword(String? v) {
  if (v == null || v.isEmpty) return tr('Enter your password', 'পাসওয়ার্ড লিখুন');
  if (v.length < 6) return tr('Password must be at least 6 characters', 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে');
  return null;
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.subtitle, required this.child, required this.onBack, this.showLogo = false});
  final String title, subtitle;
  final Widget child;
  final VoidCallback onBack;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // These screens replace the stack, so both back buttons are handled here.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: onBack)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (showLogo) ...[
                  Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.show_chart_rounded, color: c.onAccent),
                    ),
                    const SizedBox(width: 10),
                    Text('DSE Sim', style: AppText.num(18, weight: FontWeight.w700, color: c.ink)),
                  ]),
                  const SizedBox(height: 40),
                ],
                Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.25)),
                const SizedBox(height: 8),
                Text(subtitle, style: TextStyle(fontSize: 15, color: c.muted, height: 1.5)),
                const SizedBox(height: 28),
                child,
              ]),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller, this.label, this.onSubmit, this.autofill = AutofillHints.password});
  final TextEditingController controller;
  final String? label;
  final VoidCallback? onSubmit;
  final String autofill;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _obscure,
        autofillHints: [widget.autofill],
        validator: _validatePassword,
        textInputAction: widget.onSubmit != null ? TextInputAction.done : TextInputAction.next,
        onFieldSubmitted: (_) => widget.onSubmit?.call(),
        decoration: InputDecoration(
          labelText: widget.label ?? tr('Password', 'পাসওয়ার্ড'),
          suffixIcon: IconButton(
            tooltip: _obscure ? tr('Show password', 'পাসওয়ার্ড দেখুন') : tr('Hide password', 'পাসওয়ার্ড লুকান'),
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.downBg, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(Icons.error_outline_rounded, color: c.down, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: TextStyle(color: c.down, fontSize: 13))),
      ]),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  /// Where to return after signing in.
  final String? from;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(_email.text, _password.text);
      TextInput.finishAutofillContext();
    } catch (e) {
      setState(() => _error = errorText(e) == 'Invalid email or password' ? tr('Email or password did not match', 'ইমেইল বা পাসওয়ার্ড মেলেনি') : errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final expired = ref.watch(authProvider.select((a) => a.expired));
    final from = widget.from;
    // Going back to an account-only page would just bounce here again.
    final back = from != null && !needsAccount(Uri.parse(from).path) ? from : '/home';
    return _AuthScaffold(
      showLogo: true,
      onBack: () => context.go(back),
      title: tr('Welcome back', 'আবার স্বাগতম'),
      subtitle: tr('Sign in to your virtual portfolio.', 'আপনার ভার্চুয়াল পোর্টফোলিওতে ঢুকুন।'),
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (expired && _error == null) _ErrorBox(tr('Your session expired. Please log in again.', 'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।')),
            if (_error != null) _ErrorBox(_error!),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
              decoration: InputDecoration(labelText: tr('Email', 'ইমেইল')),
            ),
            const SizedBox(height: 14),
            _PasswordField(controller: _password, onSubmit: _submit),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => context.go(authLocation('/forgot', widget.from)), child: Text(tr('Forgot password?', 'পাসওয়ার্ড ভুলে গেছেন?'), style: TextStyle(color: c.muted))),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent)) : Text(tr('Log in', 'লগইন')),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _busy ? null : () => context.go(authLocation('/register', widget.from)), child: Text(tr('Create new account', 'নতুন অ্যাকাউন্ট খুলুন'))),
          ]),
        ),
      ),
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.from});
  final String? from;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).register(_name.text, _email.text, _password.text);
      TextInput.finishAutofillContext();
    } catch (e) {
      final msg = errorText(e);
      setState(() => _error = msg == 'Email already registered' ? tr('This email already has an account. Please log in.', 'এই ইমেইলে আগেই অ্যাকাউন্ট আছে। লগইন করুন।') : msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _AuthScaffold(
      onBack: () => context.go(authLocation('/login', widget.from)),
      title: tr('Create account', 'অ্যাকাউন্ট খুলুন'),
      subtitle: tr('Start with ৳1,00,000 virtual money. No real money needed.', 'শুরুতেই পাবেন ৳১,০০,০০০ ভার্চুয়াল টাকা। আসল টাকা লাগবে না।'),
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) _ErrorBox(_error!),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              maxLength: 60,
              validator: (v) => (v == null || v.trim().isEmpty) ? tr('Enter your name', 'আপনার নাম লিখুন') : null,
              decoration: InputDecoration(labelText: tr('Name', 'নাম'), counterText: ''),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
              decoration: InputDecoration(labelText: tr('Email', 'ইমেইল')),
            ),
            const SizedBox(height: 14),
            _PasswordField(controller: _password, onSubmit: _submit, autofill: AutofillHints.newPassword),
            const SizedBox(height: 8),
            Text(tr('At least 6 characters.', 'কমপক্ষে ৬ অক্ষর।'), style: TextStyle(fontSize: 12, color: c.muted)),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent)) : Text(tr('Create account', 'অ্যাকাউন্ট খুলুন')),
            ),
            const SizedBox(height: 16),
            Text(
              tr('By creating an account you accept that this is an educational simulation. No real money is involved and nothing here is investment advice.', 'অ্যাকাউন্ট খুলে আপনি মেনে নিচ্ছেন যে এটা শিক্ষার জন্য একটা সিমুলেশন। এখানে আসল টাকা নেই, আর কোনো কিছুই বিনিয়োগ পরামর্শ নয়।'),
              style: TextStyle(fontSize: 12, color: c.muted, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ]),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.from});
  final String? from;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_validateEmail(_email.text) != null) {
      _form.currentState!.validate();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(repositoryProvider).forgotPassword(_email.text.trim());
      setState(() => _codeSent = true);
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).resetPassword(_email.text, _otp.text, _password.text);
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _AuthScaffold(
      onBack: () => context.go(authLocation('/login', widget.from)),
      title: _codeSent ? tr('Enter the code', 'কোড লিখুন') : tr('Reset password', 'পাসওয়ার্ড রিসেট'),
      subtitle: _codeSent
          ? tr('A 6 digit code was sent to ${_email.text.trim()}. Enter it with a new password within 10 minutes.', '${_email.text.trim()}-এ একটা ৬ সংখ্যার কোড পাঠানো হয়েছে। ১০ মিনিটের মধ্যে কোড আর নতুন পাসওয়ার্ড দিন।')
          : tr('A 6 digit code will be sent to your email.', 'আপনার ইমেইলে একটা ৬ সংখ্যার কোড পাঠানো হবে।'),
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_error != null) _ErrorBox(_error!),
          TextFormField(
            controller: _email,
            enabled: !_codeSent,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
            decoration: InputDecoration(labelText: tr('Email', 'ইমেইল')),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _otp,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              validator: (v) => (v == null || v.length != 6) ? tr('Enter the 6 digit code', '৬ সংখ্যার কোডটা লিখুন') : null,
              style: AppText.num(20, letterSpacing: 6),
              decoration: InputDecoration(labelText: tr('Code', 'কোড')),
            ),
            const SizedBox(height: 14),
            _PasswordField(controller: _password, label: tr('New password', 'নতুন পাসওয়ার্ড'), onSubmit: _reset, autofill: AutofillHints.newPassword),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : (_codeSent ? _reset : _send),
            child: _busy
                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent))
                : Text(_codeSent ? tr('Change password', 'পাসওয়ার্ড বদলান') : tr('Send code', 'কোড পাঠান')),
          ),
          if (_codeSent)
            TextButton(onPressed: _busy ? null : _send, child: Text(tr('Resend code', 'আবার কোড পাঠান'), style: TextStyle(color: c.muted))),
        ]),
      ),
    );
  }
}
