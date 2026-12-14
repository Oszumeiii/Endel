import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/pomodoro_session.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import 'player_glass_surface.dart';

String _description(PomodoroVariant variant, bool vi) => switch (variant) {
  PomodoroVariant.traditional =>
    vi
        ? 'Chia công việc thành các phiên ngắn, phù hợp email, đọc nhẹ và việc hành chính. Nghỉ dài sau mỗi 4 phiên làm việc.'
        : 'Break everyday tasks into short sessions for email, light reading and admin. Take a long break after every 4 work sessions.',
  PomodoroVariant.deepWork =>
    vi
        ? 'Dành một khoảng tập trung liền mạch cho lập trình, viết lách hoặc phân tích, rồi nghỉ trước khi bắt đầu phiên tiếp theo.'
        : 'Set aside an uninterrupted stretch for coding, writing or analysis, then rest before starting your next session.',
  PomodoroVariant.ultradian =>
    vi
        ? 'Một phiên làm việc dài cho nghiên cứu, thiết kế hệ thống hoặc giải quyết vấn đề phức tạp, xen kẽ khoảng nghỉ dài hơn.'
        : 'A longer work session for research, system design or complex problems, followed by a longer break.',
  PomodoroVariant.flowtime =>
    vi
        ? 'Đồng hồ đếm tiến để bạn chủ động nghỉ khi sẵn sàng. Thời gian nghỉ bằng 1/5 thời gian làm, trong khoảng 5–15 phút.'
        : 'The clock counts up so you can choose when to take a break. Rest for one fifth of your work time, within 5–15 minutes.',
  PomodoroVariant.micro10 =>
    vi
        ? 'Bắt đầu bằng một việc nhỏ khi đang trì hoãn, như trả lời email hoặc đọc vài trang. Phiên ngắn giúp chia nhỏ việc cần làm.'
        : 'Start with one small task when you are putting things off, such as replying to an email or reading a few pages.',
  PomodoroVariant.micro15 =>
    vi
        ? 'Giữ nhịp làm việc nhẹ nhàng cho việc ôn bài, sắp xếp ghi chú hoặc xử lý từng mục trong danh sách việc cần làm.'
        : 'Keep a gentle working rhythm for reviewing lessons, organizing notes or working through a to-do list one item at a time.',
};

class PomodoroControls extends StatelessWidget {
  const PomodoroControls({super.key});

  @override
  Widget build(BuildContext context) {
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final cubit = context.read<SoundscapeCubit>();
    return BlocBuilder<SoundscapeCubit, SoundscapeState>(
      buildWhen: (p, c) =>
          p.pomodoro?.variant != c.pomodoro?.variant ||
          p.pomodoro?.phase != c.pomodoro?.phase ||
          p.pomodoro?.completedWorkSessions !=
              c.pomodoro?.completedWorkSessions ||
          (p.elapsedDuration == Duration.zero) !=
              (c.elapsedDuration == Duration.zero) ||
          p.isLoading != c.isLoading,
      builder: (context, state) {
        final session = state.pomodoro;
        final phase = switch (session?.phase) {
          PomodoroPhase.work => vi ? 'Làm việc' : 'Work',
          PomodoroPhase.shortBreak => vi ? 'Nghỉ ngắn' : 'Short break',
          PomodoroPhase.longBreak => vi ? 'Nghỉ dài' : 'Long break',
          null => '',
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (session != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  '$phase · ${session.completedWorkSessions} ${vi ? 'phiên hoàn thành' : 'sessions completed'}',
                  key: const Key('pomodoro_phase'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (session.isFlowWork)
                TextButton.icon(
                  key: const Key('flowtime_break'),
                  onPressed:
                      state.elapsedDuration > Duration.zero && !state.isLoading
                      ? cubit.finishFlowWork
                      : null,
                  icon: const Icon(Icons.coffee_outlined, size: 18),
                  label: Text(vi ? 'Bắt đầu nghỉ' : 'Take a break'),
                ),
            ],
          ],
        );
      },
    );
  }
}

Future<void> showPomodoroSelector(BuildContext context) {
  final cubit = context.read<SoundscapeCubit>();
  final vi = Localizations.localeOf(context).languageCode == 'vi';
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => PomodoroSelectorSheet(
      initial: cubit.state.pomodoro,
      vi: vi,
      onApply: (variant, minutes) =>
          cubit.selectPomodoro(variant, longBreakMinutes: minutes),
    ),
  );
}

/// Bounded sheet with independently scrolling choices and a persistent action.
class PomodoroSelectorSheet extends StatefulWidget {
  const PomodoroSelectorSheet({
    super.key,
    this.initial,
    required this.vi,
    required this.onApply,
    this.onStandardTimer,
  });
  final PomodoroSession? initial;
  final bool vi;
  final void Function(PomodoroVariant, int) onApply;
  final VoidCallback? onStandardTimer;

  @override
  State<PomodoroSelectorSheet> createState() => _PomodoroSelectorSheetState();
}

class _PomodoroSelectorSheetState extends State<PomodoroSelectorSheet> {
  late PomodoroVariant _variant =
      widget.initial?.variant ?? PomodoroVariant.traditional;
  late int _longBreak = widget.initial?.longBreakMinutes ?? 20;

  String _title(PomodoroVariant variant) => switch (variant) {
    PomodoroVariant.traditional => widget.vi ? 'Truyền thống' : 'Classic',
    PomodoroVariant.deepWork => widget.vi ? 'Tập trung sâu' : 'Deep focus',
    PomodoroVariant.ultradian => widget.vi ? 'Nhịp siêu ngày' : 'Ultradian',
    PomodoroVariant.flowtime => 'Flowtime',
    PomodoroVariant.micro10 => 'Micro · 10',
    PomodoroVariant.micro15 => 'Micro · 15',
  };

  IconData _icon(PomodoroVariant variant) => switch (variant) {
    PomodoroVariant.traditional => Icons.timelapse_rounded,
    PomodoroVariant.deepWork => Icons.code_rounded,
    PomodoroVariant.ultradian => Icons.waves_rounded,
    PomodoroVariant.flowtime => Icons.all_inclusive_rounded,
    PomodoroVariant.micro10 || PomodoroVariant.micro15 => Icons.bolt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final vi = widget.vi;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? const Color(0xFFB9A2FF) : const Color(0xFF7047B5);
    final surface = dark ? const Color(0xFF151525) : const Color(0xFFFCFAFF);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF28213D), Color(0xFF151525), Color(0xFF101320)]
              : const [Color(0xFFF3EDFF), Color(0xFFFCFAFF), Colors.white],
        ),
        border: Border.all(color: accent.withValues(alpha: .18)),
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      margin: const EdgeInsetsDirectional.only(end: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: accent.withValues(alpha: .13),
                      ),
                      child: Icon(
                        Icons.timelapse_rounded,
                        color: accent,
                        size: 25,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Pomodoro',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: vi ? 'Đóng' : 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      style: IconButton.styleFrom(
                        foregroundColor: colors.onSurfaceVariant,
                        backgroundColor: accent.withValues(alpha: .08),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  key: const Key('pomodoro_choices'),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    Text(
                      vi
                          ? 'Tìm nhịp làm việc của bạn'
                          : 'Find your working rhythm',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final variant in PomodoroVariant.values) ...[
                      _choice(context, variant),
                      if (variant == PomodoroVariant.traditional &&
                          _variant == PomodoroVariant.traditional) ...[
                        const SizedBox(height: 8),
                        Text(
                          vi
                              ? 'Nghỉ dài sau mỗi 4 phiên'
                              : 'Long break after every 4 sessions',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final minutes in [15, 20, 25, 30])
                              ChoiceChip(
                                label: Text('$minutes ${vi ? 'phút' : 'min'}'),
                                selected: _longBreak == minutes,
                                selectedColor: accent.withValues(alpha: .2),
                                backgroundColor: surface,
                                checkmarkColor: accent,
                                labelStyle: TextStyle(
                                  color: _longBreak == minutes
                                      ? accent
                                      : colors.onSurfaceVariant,
                                ),
                                side: BorderSide(
                                  color: accent.withValues(
                                    alpha: _longBreak == minutes ? .65 : .15,
                                  ),
                                ),
                                onSelected: (_) =>
                                    setState(() => _longBreak = minutes),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      vi
                          ? 'Tự chuyển pha làm / nghỉ, âm thanh tiếp tục phát. Tạm dừng sẽ dừng cả đồng hồ và âm thanh.'
                          : 'Work and rest advance automatically with continuous audio. Pause stops both the clock and audio.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(
                    top: BorderSide(color: accent.withValues(alpha: .15)),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_title(_variant)} · ${_variant == PomodoroVariant.flowtime ? (vi ? 'Linh hoạt' : 'Flexible') : '${_variant.workMinutes} / ${_variant.breakMinutes} ${vi ? 'phút' : 'min'}'}',
                      key: const Key('pomodoro_selection_summary'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: dark
                            ? playerAccentGradient
                            : playerLightAccentGradient,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .2),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: FilledButton.icon(
                        key: const Key('apply_pomodoro'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          vi ? 'Áp dụng nhịp này' : 'Apply this rhythm',
                        ),
                        onPressed: () {
                          widget.onApply(_variant, _longBreak);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    if (widget.initial != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        vi
                            ? 'Áp dụng sẽ đặt lại phiên hiện tại.'
                            : 'Applying resets your current session.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (widget.onStandardTimer != null)
                      TextButton(
                        onPressed: () {
                          widget.onStandardTimer!();
                          Navigator.pop(context);
                        },
                        child: Text(
                          vi ? 'Về hẹn giờ thông thường' : 'Use standard timer',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choice(BuildContext context, PomodoroVariant variant) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _variant == variant;
    final vi = widget.vi;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? const Color(0xFFB9A2FF) : const Color(0xFF7047B5);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? accent.withValues(alpha: dark ? .14 : .10)
            : (dark
                  ? Colors.white.withValues(alpha: .035)
                  : Colors.white.withValues(alpha: .8)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected
                ? accent.withValues(alpha: .85)
                : accent.withValues(alpha: .15),
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('pomodoro_${variant.name}'),
          onTap: () => setState(() => _variant = variant),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: selected
                            ? (dark
                                  ? playerAccentGradient
                                  : playerLightAccentGradient)
                            : null,
                        color: selected ? null : accent.withValues(alpha: .08),
                      ),
                      child: Icon(
                        _icon(variant),
                        color: selected ? Colors.white : accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _title(variant),
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 21,
                      color: selected ? accent : accent.withValues(alpha: .3),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    Text(
                      variant.workMinutes == null
                          ? (vi ? 'Làm linh hoạt' : 'Flexible work')
                          : '${variant.workMinutes} ${vi ? 'phút làm' : 'min work'}',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selected ? accent : colors.onSurface,
                      ),
                    ),
                    Text(
                      variant == PomodoroVariant.flowtime
                          ? (vi ? '5–15 phút nghỉ' : '5–15 min rest')
                          : '${variant.breakMinutes} ${vi ? 'phút nghỉ' : 'min rest'}',
                      style: text.titleMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _description(variant, vi),
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                if (selected) ...[
                  if (variant.workMinutes != null) ...[
                    const SizedBox(height: 12),
                    ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Row(
                          children: [
                            Expanded(
                              flex: variant.workMinutes!,
                              child: Container(height: 4, color: accent),
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              flex: variant.breakMinutes,
                              child: Container(
                                height: 4,
                                color: accent.withValues(alpha: .3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
