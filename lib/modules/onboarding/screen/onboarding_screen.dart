import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../core/app/app_router.dart';
import '../../../core/language/generated/l10n.dart';
import '../../../data/local/shared_prefs/storage.dart';

/// Màn hình Onboarding gồm 3 trang ngắn gọn giới thiệu & hướng dẫn người mới:
/// 1. 5 chế độ âm thanh khoa học (Relax, Focus, Sleep, Activity, ADHD)
/// 2. Đổi nhạc, tinh chỉnh Tune Sound & chọn hiệu ứng sóng động
/// 3. Hẹn giờ nghe & chế độ Zen (chạm giữa màn hình để ẩn thanh điều khiển)
@RoutePage()
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.onCompleteOverride,
  });

  final Future<void> Function()? onCompleteOverride;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _totalPages = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (widget.onCompleteOverride != null) {
      await widget.onCompleteOverride!();
    } else {
      await Storage.setHasSeenOnboarding(true);
    }
    if (!mounted) return;
    context.router.replace(const MainRoute());
  }

  void _onNextPressed() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  Color _accentForPage(int page) {
    switch (page) {
      case 0:
        return const Color(0xFF6488B4);
      case 1:
        return const Color(0xFF14B8A6);
      default:
        return const Color(0xFF7986CB);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.maybeOf(context);
    final pages = _buildPages(l10n);
    final accent = _accentForPage(_currentPage);
    final isLastPage = _currentPage == _totalPages - 1;

    final skipLabel = l10n?.onboardingSkip ?? 'Skip';
    final nextLabel = l10n?.onboardingNext ?? 'Next';
    final getStartedLabel = l10n?.onboardingGetStarted ?? 'Get Started';

    return Scaffold(
      backgroundColor: const Color(0xFF07090A),
      body: Stack(
        children: [
          // Nền gradient chuyển màu mượt theo từng trang
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 0.95,
                  colors: [
                    accent.withValues(alpha: 0.22),
                    accent.withValues(alpha: 0.05),
                    const Color(0xFF07090A),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top bar: nút Bỏ qua
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedOpacity(
                        opacity: isLastPage ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: isLastPage,
                          child: TextButton(
                            key: const Key('onboarding_skip_button'),
                            onPressed: _completeOnboarding,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white.withValues(
                                alpha: 0.72,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                            ),
                            child: Text(
                              skipLabel,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Nội dung 3 trang
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: pages.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      return _OnboardingPageView(data: pages[index]);
                    },
                  ),
                ),

                // Bottom bar: Indicator + nút Tiếp tục / Bắt đầu
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Row(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_totalPages, (index) {
                          final active = index == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(right: 8),
                            width: active ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: active
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.24),
                            ),
                          );
                        }),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: Key(
                          isLastPage
                              ? 'onboarding_get_started_button'
                              : 'onboarding_next_button',
                        ),
                        onTap: _onNextPressed,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.32),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isLastPage ? getStartedLabel : nextLabel,
                                style: const TextStyle(
                                  color: Color(0xFF07090A),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLastPage
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                                color: const Color(0xFF07090A),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_OnboardingPageData> _buildPages(S? l10n) {
    return [
      _OnboardingPageData(
        title: l10n?.onboardingTitle1 ?? 'Adaptive Soundscapes',
        description:
            l10n?.onboardingDesc1 ??
            'Choose from 5 curated modes — Relax, Focus, Sleep, Activity, and ADHD — to match your state of mind.',
        illustration: const _ModesIllustration(),
      ),
      _OnboardingPageData(
        title: l10n?.onboardingTitle2 ?? 'Tune Sound & Visuals',
        description:
            l10n?.onboardingDesc2 ??
            'Switch tracks at the top, sculpt the sound texture with Tune Sound, or pick your favorite animated wave.',
        illustration: const _CustomizeIllustration(),
      ),
      _OnboardingPageData(
        title: l10n?.onboardingTitle3 ?? 'Timer & Zen Mode',
        description:
            l10n?.onboardingDesc3 ??
            'Set a session timer at the bottom, and tap the center of the screen anytime to hide controls for pure immersion.',
        illustration: const _ZenTimerIllustration(),
      ),
    ];
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String title;
  final String description;
  final Widget illustration;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 540;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                flex: isCompact ? 4 : 5,
                child: Center(child: data.illustration),
              ),
              SizedBox(height: isCompact ? 20 : 36),
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isCompact ? 22 : 26,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                data.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: isCompact ? 13.5 : 15,
                  fontWeight: FontWeight.w400,
                  height: 1.55,
                ),
              ),
              SizedBox(height: isCompact ? 12 : 24),
            ],
          ),
        );
      },
    );
  }
}

class _ModesIllustration extends StatelessWidget {
  const _ModesIllustration();

  @override
  Widget build(BuildContext context) {
    const modes = ['Relax', 'Focus', 'Sleep', 'Activity', 'ADHD'];
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF141618).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF88A0B8).withValues(alpha: 0.65),
                  const Color(0xFF6488B4).withValues(alpha: 0.18),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              size: 38,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: modes
                .map(
                  (mode) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: mode == 'Focus'
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: mode == 'Focus'
                            ? Colors.white.withValues(alpha: 0.4)
                            : Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      mode,
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: mode == 'Focus' ? 1.0 : 0.72,
                        ),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _CustomizeIllustration extends StatelessWidget {
  const _CustomizeIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141618).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GuideRow(
            icon: Icons.music_note_rounded,
            label: 'Track Selector',
            accent: const Color(0xFF14B8A6),
          ),
          const SizedBox(height: 12),
          _GuideRow(
            icon: Icons.tune_rounded,
            label: 'Tune Sound',
            accent: const Color(0xFF5EEAD4),
          ),
          const SizedBox(height: 12),
          _GuideRow(
            icon: Icons.waves_rounded,
            label: 'Wave Visuals',
            accent: const Color(0xFF6488B4),
          ),
        ],
      ),
    );
  }
}

class _ZenTimerIllustration extends StatelessWidget {
  const _ZenTimerIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF141618).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _MiniBadge(icon: Icons.timer_outlined, text: '25:00'),
              _MiniBadge(icon: Icons.touch_app_outlined, text: 'Zen Mode'),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.18),
            ),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.85)),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
