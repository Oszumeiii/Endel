import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/pomodoro_session.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';

String _name(PomodoroVariant variant, bool vi) => switch (variant) {
  PomodoroVariant.traditional =>
    vi ? 'Truyền thống · 25 / 5' : 'Classic · 25 / 5',
  PomodoroVariant.deepWork => '52 / 17',
  PomodoroVariant.ultradian =>
    vi ? 'Nhịp siêu ngày · 90 / 20' : 'Ultradian · 90 / 20',
  PomodoroVariant.flowtime => 'Flowtime',
  PomodoroVariant.micro10 => 'Micro · 10 / 2',
  PomodoroVariant.micro15 => 'Micro · 15 / 3',
};

String _description(PomodoroVariant variant, bool vi) => switch (variant) {
  PomodoroVariant.traditional =>
    vi
        ? 'Email, hành chính, đọc nhẹ. Nghỉ dài sau mỗi 4 phiên làm việc.'
        : 'Email, admin and light reading. A long break after every 4 work sessions.',
  PomodoroVariant.deepWork =>
    vi
        ? 'Lập trình, viết lách, phân tích dữ liệu. Làm 52 phút, nghỉ 17 phút.'
        : 'Coding, writing and data analysis. Work for 52 minutes, rest for 17.',
  PomodoroVariant.ultradian =>
    vi
        ? 'Bài toán phức tạp, thiết kế hệ thống, nghiên cứu. Làm 90 phút, nghỉ 20 phút.'
        : 'Complex problems, system design and research. Work for 90 minutes, rest for 20.',
  PomodoroVariant.flowtime =>
    vi
        ? 'Đếm tiến, không ngắt khi đang vào guồng. Bấm nghỉ khi mệt; thời gian nghỉ = thời gian làm ÷ 5, giới hạn 5–15 phút.'
        : 'Count up without interrupting your flow. Take a break when ready: work time ÷ 5, limited to 5–15 minutes.',
  PomodoroVariant.micro10 || PomodoroVariant.micro15 =>
    vi
        ? 'Khởi động khi trì hoãn hoặc ít năng lượng. Phiên ngắn giúp bắt đầu dễ hơn.'
        : 'Get started when procrastinating or low on energy. Short sessions make starting easier.',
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
            TextButton.icon(
              key: const Key('pomodoro_selector'),
              icon: const Icon(Icons.timelapse_rounded, size: 18),
              label: Text(
                session == null
                    ? 'Pomodoro'
                    : 'Pomodoro · ${_name(session.variant, vi)}',
              ),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: false,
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
              ),
            ),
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

  String _hint(PomodoroVariant variant) => switch (variant) {
    PomodoroVariant.traditional =>
      widget.vi
          ? 'Email · Đọc nhẹ · Hành chính'
          : 'Email · Light reading · Admin',
    PomodoroVariant.deepWork =>
      widget.vi
          ? 'Lập trình · Viết lách · Phân tích'
          : 'Coding · Writing · Analysis',
    PomodoroVariant.ultradian =>
      widget.vi ? 'Nghiên cứu · Thiết kế hệ thống' : 'Research · System design',
    PomodoroVariant.flowtime =>
      widget.vi ? 'Nghỉ khi bạn sẵn sàng' : 'Rest when you’re ready',
    PomodoroVariant.micro10 =>
      widget.vi ? 'Bắt đầu nhẹ nhàng' : 'An easy first step',
    PomodoroVariant.micro15 =>
      widget.vi
          ? 'Tạo đà cho ngày ít năng lượng'
          : 'Build momentum on low-energy days',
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
    return SizedBox(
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
                  Expanded(
                    child: Text(
                      'Pomodoro',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: vi ? 'Đóng' : 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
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
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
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
                  FilledButton.icon(
                    key: const Key('apply_pomodoro'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: Text(vi ? 'Áp dụng nhịp này' : 'Apply this rhythm'),
                    onPressed: () {
                      widget.onApply(_variant, _longBreak);
                      Navigator.pop(context);
                    },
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
    );
  }

  Widget _choice(BuildContext context, PomodoroVariant variant) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _variant == variant;
    final vi = widget.vi;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? colors.primaryContainer.withValues(alpha: .55)
            : colors.surfaceContainerHighest.withValues(alpha: .35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 1.5 : 1,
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
                    Icon(
                      _icon(variant),
                      color: selected
                          ? colors.primary
                          : colors.onSurfaceVariant,
                      size: 22,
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
                      color: selected ? colors.primary : colors.outlineVariant,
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
                  _hint(variant),
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(height: 10),
                  Text(
                    _description(variant, vi),
                    style: text.bodySmall?.copyWith(height: 1.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
