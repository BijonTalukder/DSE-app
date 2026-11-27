import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'shell.dart';

IconData _moduleIcon(String icon) => switch (icon) {
      'chart' => Icons.show_chart_rounded,
      'coin' => Icons.payments_outlined,
      'shield' => Icons.shield_outlined,
      _ => Icons.menu_book_outlined,
    };

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    if (!ref.watch(signedInProvider)) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Learn', 'শিখুন'))),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: const [GuestPanel(from: '/learn')]),
        ),
      );
    }
    final modules = ref.watch(lessonsProvider);
    final progress = ref.watch(learnProvider).value ?? LearnProgress.empty;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Learn', 'শিখুন'))),
      body: SafeArea(
        child: AsyncView<List<LessonModule>>(
          value: modules,
          data: (mods) {
            final all = [for (final m in mods) ...m.lessons];
            final next = all.where((l) => !progress.isDone(l.id)).firstOrNull;
            final done = all.where((l) => progress.isDone(l.id)).length;
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(learnProvider),
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 12, 20, navClearance(context)),
                children: [
                  Text(Fmt.digits(tr('One lesson a day, 5 minutes.', 'দিনে একটা লেসন, 5 মিনিট।')), style: TextStyle(fontSize: 13, color: c.muted)),
                  const SizedBox(height: 16),
                  _Streak(progress: progress),
                  const SizedBox(height: 12),
                  if (next != null)
                    Material(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(22),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => context.push('/lesson/${next.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            CircleAvatar(radius: 20, backgroundColor: c.onAccent, child: Icon(Icons.play_arrow_rounded, color: c.accent)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(next.title, style: TextStyle(color: c.onAccent, fontWeight: FontWeight.w600, fontSize: 15)),
                                Text(Fmt.digits(tr('Next lesson · ${next.minutes} min', 'পরের লেসন · ${next.minutes} মিনিট')), style: TextStyle(color: c.onAccent.withValues(alpha: .65), fontSize: 12)),
                              ]),
                            ),
                            Icon(Icons.chevron_right_rounded, color: c.onAccent),
                          ]),
                        ),
                      ),
                    )
                  else
                    EmptyPanel(icon: Icons.workspace_premium_outlined, title: tr('All lessons done!', 'সব লেসন শেষ!'), body: tr('Now put what you learned into your trades.', 'এখন যা শিখেছেন তা ট্রেডে কাজে লাগান।')),
                  SectionHeader(Fmt.digits(tr('Modules · $done/${all.length} done', 'মডিউল · $done/${all.length} শেষ'))),
                  for (final m in mods) _ModuleCard(module: m, progress: progress),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Streak extends StatelessWidget {
  const _Streak({required this.progress});
  final LearnProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final days = [tr('Su', 'র'), tr('M', 'সো'), tr('Tu', 'ম'), tr('W', 'বু'), tr('Th', 'বৃ'), tr('F', 'শু'), tr('Sa', 'শ')];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Text(Fmt.digits('${progress.streakDays}'), style: AppText.num(38, color: c.gold)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('day streak', 'দিনের স্ট্রিক'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            Text(progress.streakDays == 0 ? tr('Finish a lesson today to start', 'আজ একটা লেসন শেষ করে শুরু করুন') : tr('Do a lesson today to keep your streak', 'আজ একটা লেসন করলে স্ট্রিক চালু থাকবে'),
                style: TextStyle(fontSize: 12, color: c.muted)),
            const SizedBox(height: 8),
            Row(children: List.generate(7, (i) {
              final on = i < progress.thisWeek.length && progress.thisWeek[i];
              return Container(
                margin: const EdgeInsets.only(right: 5),
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? c.gold : c.card2, shape: BoxShape.circle),
                child: Text(days[i], style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: on ? const Color(0xFF1A1000) : c.muted)),
              );
            })),
          ]),
        ),
      ]),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.progress});
  final LessonModule module;
  final LearnProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final done = module.lessons.where((l) => progress.isDone(l.id)).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(20)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          shape: const RoundedRectangleBorder(),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
            child: Icon(_moduleIcon(module.icon), size: 20, color: c.ink),
          ),
          title: Text(module.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: module.lessons.isEmpty ? 0 : done / module.lessons.length, minHeight: 4),
                ),
              ),
              const SizedBox(width: 8),
              Text(Fmt.digits('$done/${module.lessons.length}'), style: TextStyle(fontSize: 11.5, color: c.muted)),
            ]),
          ),
          children: module.lessons.map((l) {
            final isDone = progress.isDone(l.id);
            final score = progress.completed[l.id];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(isDone ? Icons.check_circle_rounded : Icons.play_circle_outline_rounded, color: isDone ? c.up : c.muted),
              title: Text(l.title, style: const TextStyle(fontSize: 14)),
              subtitle: Text(
                Fmt.digits(isDone && score != null ? tr('${l.minutes} min · Quiz $score/${l.quiz.length}', '${l.minutes} মিনিট · কুইজ $score/${l.quiz.length}') : tr('${l.minutes} min', '${l.minutes} মিনিট')),
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
              onTap: () => context.push('/lesson/${l.id}'),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Reads a lesson page by page, then runs its quiz and saves the score.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  int _step = 0; // pages first, then quiz questions, then the result
  final Map<int, int> _answers = {};
  bool _saving = false;
  bool _saved = false;

  Future<void> _save(Lesson l, int score) async {
    if (_saved || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(learnProvider.notifier).complete(l.id, score: score, total: l.quiz.length);
      _saved = true;
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final mods = ref.watch(lessonsProvider).value;
    final lesson = mods?.expand((m) => m.lessons).where((l) => l.id == widget.lessonId).firstOrNull;
    if (lesson == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final pages = lesson.pages.length;
    final total = pages + lesson.quiz.length;
    final isResult = _step >= total;
    final score = [for (var i = 0; i < lesson.quiz.length; i++) if (_answers[i] == lesson.quiz[i].answer) 1].length;

    Widget body;
    if (_step < pages) {
      final p = lesson.pages[_step];
      body = ListView(padding: const EdgeInsets.all(20), children: [
        Text(p.heading, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3)),
        const SizedBox(height: 14),
        Text(p.body, style: const TextStyle(fontSize: 16, height: 1.7)),
        if (p.example != null) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(16)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lightbulb_outline_rounded, color: c.gold, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(p.example!, style: const TextStyle(fontSize: 14, height: 1.6))),
            ]),
          ),
        ],
      ]);
    } else if (!isResult) {
      final qi = _step - pages;
      final q = lesson.quiz[qi];
      final picked = _answers[qi];
      body = ListView(padding: const EdgeInsets.all(20), children: [
        Text(Fmt.digits(tr('Quiz ${qi + 1}/${lesson.quiz.length}', 'কুইজ ${qi + 1}/${lesson.quiz.length}')), style: TextStyle(color: c.muted, fontSize: 13)),
        const SizedBox(height: 8),
        Text(q.question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.35)),
        const SizedBox(height: 18),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Option(
              text: q.options[i],
              state: picked == null ? 0 : (i == q.answer ? 1 : (i == picked ? 2 : 0)),
              onTap: picked != null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      setState(() => _answers[qi] = i);
                    },
            ),
          ),
        if (picked != null)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: picked == q.answer ? c.upBg : c.downBg, borderRadius: BorderRadius.circular(14)),
            child: Text(tr('${picked == q.answer ? 'Correct! ' : 'Not quite. '}${q.explain}', '${picked == q.answer ? 'ঠিক! ' : 'হয়নি। '}${q.explain}'), style: const TextStyle(fontSize: 14, height: 1.5)),
          ),
      ]);
    } else {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(Fmt.digits('$score/${lesson.quiz.length}'), style: AppText.num(56, color: score == lesson.quiz.length ? c.gold : c.ink)),
            const SizedBox(height: 8),
            Text(score == lesson.quiz.length ? tr('Great! All correct.', 'দারুণ! সব ঠিক।') : tr('Lesson done. You can review the ones you missed.', 'লেসন শেষ। ভুলগুলো আরেকবার পড়ে নিতে পারেন।'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(_saving ? tr('Saving…', 'সেভ হচ্ছে…') : (_saved ? tr('Your progress is saved.', 'আপনার অগ্রগতি সেভ হয়েছে।') : ''), style: TextStyle(color: c.muted, fontSize: 13)),
          ]),
        ),
      );
    }

    final canNext = _step < pages || isResult || _answers.containsKey(_step - pages);
    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.title, style: const TextStyle(fontSize: 16)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: (_step.clamp(0, total)) / total, minHeight: 3),
        ),
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: !canNext
                ? null
                : () {
                    if (isResult) {
                      context.pop();
                      return;
                    }
                    setState(() => _step++);
                    if (_step >= total) _save(lesson, score);
                  },
            child: Text(isResult ? tr('Done', 'শেষ') : (_step == pages - 1 ? tr('Start quiz', 'কুইজ শুরু') : tr('Next', 'পরের'))),
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.text, required this.state, this.onTap});
  final String text;
  final int state; // 0 neutral, 1 correct, 2 wrong pick
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final border = state == 1 ? c.up : (state == 2 ? c.down : c.line);
    return Material(
      color: state == 1 ? c.upBg : (state == 2 ? c.downBg : c.card),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
            if (state == 1) Icon(Icons.check_rounded, color: c.up),
            if (state == 2) Icon(Icons.close_rounded, color: c.down),
          ]),
        ),
      ),
    );
  }
}
