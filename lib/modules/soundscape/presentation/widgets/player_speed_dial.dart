import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'player_glass_surface.dart';

class PlayerSpeedDial extends StatefulWidget {
  const PlayerSpeedDial({
    super.key,
    required this.onClock,
    required this.onSettings,
    required this.availableHeight,
    this.onTheme,
  });

  final double availableHeight;
  final VoidCallback onClock;
  final VoidCallback onSettings;
  final VoidCallback? onTheme;

  @override
  State<PlayerSpeedDial> createState() => _PlayerSpeedDialState();
}

class _PlayerSpeedDialState extends State<PlayerSpeedDial>
    with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  final _anchor = LayerLink();
  late final AnimationController _animation;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 150),
    );
  }

  void _show() {
    setState(() => _open = true);
    _portal.show();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 1;
    } else {
      _animation.forward();
    }
  }

  Future<void> _close() async {
    setState(() => _open = false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 0;
    } else {
      await _animation.reverse();
    }
    if (mounted && !_open) _portal.hide();
  }

  Future<void> _act(VoidCallback action) async {
    await _close();
    if (mounted) action();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  Widget _fab({bool overlay = false}) => Semantics(
    expanded: _open,
    child: SizedBox.square(
      dimension: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Theme.of(context).brightness == Brightness.dark
                      ? playerAccentGradient
                      : playerLightAccentGradient,
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFCAAEFF).withValues(alpha: .7)
                        : const Color(0xFF6244AA).withValues(alpha: .45),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? .3
                            : .16,
                      ),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: Key(overlay ? 'speed_dial_close_button' : 'speed_dial_button'),
            tooltip: Localizations.localeOf(context).languageCode == 'vi'
                ? (_open ? 'Đóng menu' : 'Mở menu')
                : (_open ? 'Close menu' : 'Open menu'),
            onPressed: _open ? _close : _show,
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: Colors.white,
            ),
            icon: Icon(
              _open ? Icons.close_rounded : Icons.menu_rounded,
              size: 23,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _open) _close();
      },
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (context) {
          final size = media.size;
          return Focus(
            autofocus: true,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.escape) {
                _close();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: FadeTransition(
                    opacity: _animation,
                    child: ModalBarrier(
                      key: const Key('speed_dial_barrier'),
                      dismissible: true,
                      onDismiss: _close,
                      semanticsLabel: vi ? 'Đóng menu' : 'Close menu',
                      color: Colors.black.withValues(alpha: dark ? .32 : .18),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: CompositedTransformFollower(
                      link: _anchor,
                      showWhenUnlinked: false,
                      targetAnchor: Alignment.bottomRight,
                      followerAnchor: Alignment.topRight,
                      offset: Offset(
                        0,
                        widget.availableHeight < 500 ? 12 : 120,
                      ),
                      child: FadeTransition(
                        opacity: _animation,
                        child: SlideTransition(
                          position:
                              Tween(
                                begin: const Offset(0, -.06),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: _animation,
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: math.min(280, size.width - 32),
                              maxHeight: math.max(
                                80,
                                widget.availableHeight -
                                    (widget.availableHeight < 500 ? 100 : 320),
                              ),
                            ),
                            child: SingleChildScrollView(
                              key: const Key('speed_dial_scroll'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _DialAction(
                                    key: const Key('speed_dial_clock'),
                                    label: vi ? 'Kiểu đồng hồ' : 'Clock mode',
                                    icon: Icons.alarm_rounded,
                                    onTap: () => _act(widget.onClock),
                                  ),
                                  if (widget.onTheme != null) ...[
                                    const SizedBox(height: 14),
                                    _DialAction(
                                      key: const Key('toggle_theme_button'),
                                      label: vi
                                          ? 'Sáng / Tối'
                                          : 'Light / Dark mode',
                                      icon: dark
                                          ? Icons.light_mode_outlined
                                          : Icons.dark_mode_outlined,
                                      onTap: () => _act(widget.onTheme!),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  _DialAction(
                                    key: const Key('settings_button'),
                                    label: vi ? 'Cài đặt' : 'Settings',
                                    icon: Icons.settings_outlined,
                                    onTap: () => _act(widget.onSettings),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: CompositedTransformFollower(
                      link: _anchor,
                      targetAnchor: Alignment.topRight,
                      followerAnchor: Alignment.topRight,
                      showWhenUnlinked: false,
                      child: _fab(overlay: true),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        child: CompositedTransformTarget(link: _anchor, child: _fab()),
      ),
    );
  }
}

class _DialAction extends StatelessWidget {
  const _DialAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  Widget _glass(BuildContext context, Widget child, double radius) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: DecoratedBox(
        decoration:
            playerGlassDecoration(
              context,
              radius: radius,
              selected: true,
            ).copyWith(
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .55),
                width: 1.2,
              ),
            ),
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: _glass(
                context,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                24,
              ),
            ),
            const SizedBox(width: 9),
            _glass(
              context,
              SizedBox.square(
                dimension: 50,
                child: Icon(
                  icon,
                  size: 25,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              25,
            ),
          ],
        ),
      ),
    ),
  );
}
