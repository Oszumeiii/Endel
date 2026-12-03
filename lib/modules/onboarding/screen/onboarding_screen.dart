import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../core/app/app_router.dart';
import '../../../core/language/generated/l10n.dart';
import '../../../data/local/shared_prefs/storage.dart';
import '../widgets/onboarding_visual.dart';

@RoutePage()
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.onCompleteOverride,
    this.previewOnly = false,
  });

  final bool previewOnly;

  final Future<void> Function()? onCompleteOverride;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _background =>
      _isDark ? const Color(0xFF07090A) : Theme.of(context).colorScheme.surface;
  Color get _accent =>
      _isDark ? const Color(0xFFBBD9CF) : Theme.of(context).colorScheme.primary;
  Color get _muted => _isDark
      ? const Color(0xFFA0AAA8)
      : Theme.of(context).colorScheme.onSurfaceVariant;
  Color get _text => _isDark
      ? const Color(0xFFF3F5F2)
      : Theme.of(context).colorScheme.onSurface;
  Color get _introBackground =>
      _isDark ? const Color(0xFF0C122B) : Theme.of(context).colorScheme.surface;
  Color get _pageAccent =>
      _step < 3 ? OnboardingVisual.accentFor(context, _step) : _accent;

  int _step = 0;
  bool _movingForward = true;
  String? _goal;
  final Set<String> _times = {};
  int? _minutes;
  bool _saving = false;

  bool get _canContinue => switch (_step) {
    3 => _goal != null,
    4 => _times.isNotEmpty,
    5 => _minutes != null,
    _ => true,
  };

  void _go(int step) {
    if (step == _step) return;
    setState(() {
      _movingForward = step > _step;
      _step = step;
    });
  }

  Widget _pageTransition(Widget child, Animation<double> animation) {
    final isIncoming = child.key == ValueKey(_step);
    final direction = _movingForward ? 1.0 : -1.0;
    return IgnorePointer(
      ignoring: !isIncoming,
      child: ExcludeSemantics(
        excluding: !isIncoming,
        child: FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset((isIncoming ? direction : -direction) * .12, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
      ),
    );
  }

  Future<void> _complete() async {
    if (_saving) return;
    if (widget.previewOnly) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = true);
    try {
      if (widget.onCompleteOverride != null) {
        await widget.onCompleteOverride!();
      } else {
        await Storage.setOnboardingPreferences(
          goal: _goal,
          listeningTimes: _times.toList(),
          sessionMinutes: _minutes,
        );
        if (_goal != null) await Storage.setSoundscapeCategoryId(_goal);
        await Storage.setHasSeenOnboarding(true);
      }
      if (!mounted) return;
      await context.router.replace(const MainRoute());
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).onboardingSaveError)),
      );
    }
  }

  List<_Choice> _goals(S s) => [
    _Choice(
      'focus',
      s.onboardingFocus,
      s.onboardingFocusDetail,
      Icons.center_focus_strong_rounded,
    ),
    _Choice(
      'relax',
      s.onboardingRelax,
      s.onboardingRelaxDetail,
      Icons.spa_outlined,
    ),
    _Choice(
      'sleep',
      s.onboardingSleep,
      s.onboardingSleepDetail,
      Icons.bedtime_outlined,
    ),
    _Choice(
      'activity',
      s.onboardingActivity,
      s.onboardingActivityDetail,
      Icons.waves_rounded,
    ),
    _Choice(
      'adhd',
      s.onboardingAdhd,
      s.onboardingAdhdDetail,
      Icons.blur_on_rounded,
    ),
  ];

  List<_Choice> _moments(S s) => [
    _Choice(
      'morning',
      s.onboardingMorning,
      s.onboardingMorningDetail,
      Icons.wb_sunny_outlined,
    ),
    _Choice(
      'work',
      s.onboardingWork,
      s.onboardingWorkDetail,
      Icons.work_outline_rounded,
    ),
    _Choice(
      'evening',
      s.onboardingEvening,
      s.onboardingEveningDetail,
      Icons.wb_twilight_rounded,
    ),
    _Choice(
      'bedtime',
      s.onboardingBedtime,
      s.onboardingBedtimeDetail,
      Icons.nights_stay_outlined,
    ),
  ];

  List<_Choice> _durations(S s) => [
    _Choice(
      '15',
      s.onboardingMinutes15,
      s.onboardingMinutes15Detail,
      Icons.timelapse_rounded,
    ),
    _Choice(
      '25',
      s.onboardingMinutes25,
      s.onboardingMinutes25Detail,
      Icons.timelapse_rounded,
    ),
    _Choice(
      '45',
      s.onboardingMinutes45,
      s.onboardingMinutes45Detail,
      Icons.timelapse_rounded,
    ),
    _Choice(
      '60',
      s.onboardingMinutes60,
      s.onboardingMinutes60Detail,
      Icons.timelapse_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final intro = _step < 3;
    final pageAccent = _pageAccent;
    final titles = [
      s.onboardingTitle1,
      s.onboardingTitle2,
      s.onboardingTitle3,
      s.onboardingGoalTitle,
      s.onboardingTimeTitle,
      s.onboardingDurationTitle,
      s.onboardingReadyTitle,
    ];
    final descriptions = [
      s.onboardingDesc1,
      s.onboardingDesc2,
      s.onboardingDesc3,
      s.onboardingGoalDesc,
      s.onboardingTimeDesc,
      s.onboardingDurationDesc,
      s.onboardingReadyDesc,
    ];

    return PopScope(
      canPop: _step == 0 && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        backgroundColor: intro ? _introBackground : _background,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.8, -0.65),
              radius: 1.15,
              colors: [
                intro
                    ? pageAccent.withValues(alpha: .18)
                    : _accent.withValues(alpha: _isDark ? .14 : .08),
                intro ? _introBackground : _background,
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          if (_step > 0)
                            IconButton(
                              key: const Key('onboarding_back_button'),
                              tooltip: s.onboardingBack,
                              onPressed: _saving ? null : () => _go(_step - 1),
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: _text,
                              ),
                            )
                          else
                            const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'RESONA',
                              style: TextStyle(
                                color: _text,
                                fontSize: 13,
                                letterSpacing: 4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (_step < 6)
                            Flexible(
                              child: TextButton(
                                key: const Key('onboarding_skip_button'),
                                style: TextButton.styleFrom(
                                  foregroundColor: _muted,
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => _go(_step < 3 ? 3 : 6),
                                child: Text(
                                  _step < 3
                                      ? s.onboardingSkip
                                      : s.onboardingLater,
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              label: '${_step + 1} / 7',
                              child: Row(
                                children: List.generate(
                                  7,
                                  (index) => Expanded(
                                    child: AnimatedContainer(
                                      duration:
                                          MediaQuery.disableAnimationsOf(
                                            context,
                                          )
                                          ? Duration.zero
                                          : const Duration(milliseconds: 360),
                                      curve: Curves.easeInOut,
                                      height: 3,
                                      margin: EdgeInsets.only(
                                        right: index == 6 ? 0 : 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: index <= _step
                                            ? pageAccent
                                            : _text.withValues(alpha: .12),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '0${_step + 1} / 07',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 11,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 420),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: _pageTransition,
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                                alignment: Alignment.topCenter,
                                fit: StackFit.expand,
                                children: [...previousChildren, ?currentChild],
                              ),
                          child: SingleChildScrollView(
                            key: ValueKey(_step),
                            padding: const EdgeInsets.fromLTRB(28, 30, 28, 20),
                            child: Column(
                              crossAxisAlignment: intro
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.start,
                              children: [
                                if (_step < 3) ...[
                                  OnboardingVisual(
                                    step: _step,
                                    previewLabel: s.onboardingPreview,
                                  ),
                                  const SizedBox(height: 28),
                                ],
                                Text(
                                  _step < 3
                                      ? s.onboardingDiscover
                                      : s.onboardingPersonalize,
                                  textAlign: intro
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  style: TextStyle(
                                    color: pageAccent,
                                    fontSize: 10,
                                    letterSpacing: 2,
                                    height: 1.6,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    titles[_step],
                                    textAlign: intro
                                        ? TextAlign.center
                                        : TextAlign.start,
                                    style: TextStyle(
                                      color: _text,
                                      fontSize: 34,
                                      height: 1.15,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: -.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  descriptions[_step],
                                  textAlign: intro
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 15,
                                    height: 1.65,
                                  ),
                                ),
                                const SizedBox(height: 28),
                                if (_step < 3) _featureTags(s),
                                if (_step == 3)
                                  ..._goals(s).map(
                                    (choice) => _choiceCard(
                                      choice,
                                      selected: _goal == choice.id,
                                      onTap: () =>
                                          setState(() => _goal = choice.id),
                                    ),
                                  ),
                                if (_step == 4)
                                  ..._moments(s).map(
                                    (choice) => _choiceCard(
                                      choice,
                                      multiple: true,
                                      selected: _times.contains(choice.id),
                                      onTap: () => setState(() {
                                        if (!_times.add(choice.id)) {
                                          _times.remove(choice.id);
                                        }
                                      }),
                                    ),
                                  ),
                                if (_step == 5)
                                  ..._durations(s).map(
                                    (choice) => _choiceCard(
                                      choice,
                                      selected:
                                          _minutes.toString() == choice.id,
                                      onTap: () => setState(
                                        () => _minutes = int.parse(choice.id),
                                      ),
                                    ),
                                  ),
                                if (_step == 6) _summary(s),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: Key(
                                _step == 6
                                    ? 'onboarding_get_started_button'
                                    : 'onboarding_next_button',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: pageAccent,
                                foregroundColor: _isDark
                                    ? _background
                                    : Colors.white,
                                disabledBackgroundColor: _isDark
                                    ? const Color(0xFF27332F)
                                    : Theme.of(
                                        context,
                                      ).colorScheme.surfaceContainerHighest,
                                disabledForegroundColor: _muted,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _saving || !_canContinue
                                  ? null
                                  : () {
                                      if (_step == 6) {
                                        _complete();
                                      } else {
                                        _go(_step + 1);
                                      }
                                    },
                              child: _saving
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _isDark
                                            ? _background
                                            : Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _step == 6
                                                ? s.onboardingGetStarted
                                                : s.onboardingNext,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          if (_step >= 3) ...[
                            const SizedBox(height: 12),
                            Text(
                              s.onboardingLocalNote,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _muted,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureTags(S s) {
    final tags = switch (_step) {
      0 => ['Focus', 'Relax', 'Sleep', 'Activity', 'ADHD'],
      1 => [s.onboardingTune, s.onboardingVisual],
      _ => [s.onboardingZen],
    };
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: tags
          .map(
            (label) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _pageAccent.withValues(alpha: .08),
                border: Border.all(color: _pageAccent.withValues(alpha: .2)),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(label, style: TextStyle(color: _text, fontSize: 12)),
            ),
          )
          .toList(),
    );
  }

  Widget _choiceCard(
    _Choice choice, {
    required bool selected,
    required VoidCallback onTap,
    bool multiple = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: _isDark
              ? (selected ? const Color(0xFF1B2B26) : const Color(0xFF121818))
              : (selected
                    ? _accent.withValues(alpha: .1)
                    : Theme.of(context).colorScheme.surfaceContainerLowest),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: Key('onboarding_choice_${choice.id}'),
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? _accent.withValues(alpha: .65)
                      : _text.withValues(alpha: .07),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    choice.icon,
                    color: selected ? _accent : _muted,
                    size: 24,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.title,
                          style: TextStyle(
                            color: _text,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          choice.detail,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : multiple
                        ? Icons.check_box_outline_blank_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? _accent : _muted,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(S s) {
    final goal = _goal == null
        ? s.onboardingDefaultMode
        : _goals(s).firstWhere((c) => c.id == _goal).title;
    final moments = _moments(
      s,
    ).where((c) => _times.contains(c.id)).map((c) => c.title).join(' · ');
    final duration = _minutes == null
        ? s.onboardingDefaultDuration
        : _durations(s).firstWhere((c) => c.id == '$_minutes').title;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _isDark
            ? const Color(0xFF131E1B)
            : _accent.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _accent.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline_rounded, color: _accent, size: 42),
          const SizedBox(height: 28),
          for (final row in [
            (s.onboardingGoalLabel, goal),
            (
              s.onboardingTimeLabel,
              moments.isEmpty ? s.onboardingNotSet : moments,
            ),
            (s.onboardingDurationLabel, duration),
          ]) ...[
            Text(
              row.$1,
              style: TextStyle(
                color: _accent,
                fontSize: 10,
                letterSpacing: 1.4,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              row.$2,
              style: TextStyle(color: _text, fontSize: 18, height: 1.5),
            ),
            const SizedBox(height: 22),
          ],
        ],
      ),
    );
  }
}

class _Choice {
  const _Choice(this.id, this.title, this.detail, this.icon);
  final String id;
  final String title;
  final String detail;
  final IconData icon;
}
