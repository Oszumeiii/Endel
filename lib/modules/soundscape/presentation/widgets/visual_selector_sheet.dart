import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/language/generated/l10n.dart';
import '../../domain/enums/wave_style.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import '../painters/visual_thumbnail_painter.dart';

enum _VisualGroup {
  all('All', 'Tất cả'),
  cosmic('Cosmic', 'Vũ trụ'),
  fluid('Fluid', 'Dòng chảy'),
  geometric('Geometric', 'Hình học'),
  motion('Motion', 'Chuyển động');

  const _VisualGroup(this.en, this.vi);
  final String en;
  final String vi;

  bool includes(WaveStyle style) => switch (this) {
    all => true,
    cosmic => const {
      WaveStyle.constellation,
      WaveStyle.nightSky,
      WaveStyle.orbit,
    }.contains(style),
    fluid => const {
      WaveStyle.aurora,
      WaveStyle.silk,
      WaveStyle.cascade,
    }.contains(style),
    geometric => const {WaveStyle.bloom, WaveStyle.mesh}.contains(style),
    motion => const {WaveStyle.activity, WaveStyle.pulse}.contains(style),
  };
}

class VisualSelectorSheet extends StatefulWidget {
  const VisualSelectorSheet({super.key, required this.cubit});

  final SoundscapeCubit cubit;

  @override
  State<VisualSelectorSheet> createState() => _VisualSelectorSheetState();
}

class _VisualSelectorSheetState extends State<VisualSelectorSheet> {
  _VisualGroup _filter = _VisualGroup.all;

  Future<void> _select(WaveStyle style) async {
    await widget.cubit.setManualWaveStyle(style);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: dark ? const Color(0xFF353551) : colors.outlineVariant,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF252043), Color(0xFF15172B), Color(0xFF101224)]
              : [colors.surface, colors.surfaceContainerLow],
          stops: dark ? const [0, .36, 1] : null,
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .88,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: .38),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s?.playerVisuals ?? 'Visual space',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: dark
                              ? const Color(0xFFE4D8FF)
                              : colors.onSurface,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: s?.playerClose ?? 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Expanded(
                child:
                    BlocSelector<
                      SoundscapeCubit,
                      SoundscapeState,
                      ({bool auto, WaveStyle active})
                    >(
                      bloc: widget.cubit,
                      selector: (state) => (
                        auto: state.isAutoVisual,
                        active: state.activeWaveStyle,
                      ),
                      builder: (context, visual) => ListView(
                        key: const Key('visual_space_scroll'),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                            child: Text(
                              s?.playerVisualDesc ??
                                  'Choose the atmosphere for your listening space.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          _AutoVisualCard(
                            title: s?.playerAuto ?? 'Auto',
                            description:
                                s?.playerAutoDesc ??
                                'Follow the visual style of your selected track.',
                            value: visual.auto,
                            onChanged: (enabled) =>
                                widget.cubit.setManualWaveStyle(
                                  enabled ? null : visual.active,
                                ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final group in _VisualGroup.values)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(vi ? group.vi : group.en),
                                      selected: _filter == group,
                                      showCheckmark: false,
                                      shape: const StadiumBorder(),
                                      selectedColor: colors.primaryContainer,
                                      side: BorderSide(
                                        color: _filter == group
                                            ? colors.primary
                                            : colors.outlineVariant,
                                      ),
                                      onSelected: (_) =>
                                          setState(() => _filter = group),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              const gap = 10.0;
                              final oneColumn =
                                  constraints.maxWidth < 290 ||
                                  MediaQuery.textScalerOf(context).scale(1) >
                                      1.35;
                              final width = oneColumn
                                  ? constraints.maxWidth
                                  : (constraints.maxWidth - gap) / 2;
                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final style in WaveStyle.values.where(
                                    _filter.includes,
                                  ))
                                    SizedBox(
                                      width: width,
                                      child: _VisualCard(
                                        style: style,
                                        active: visual.active == style,
                                        activeLabel: vi
                                            ? 'Đang dùng'
                                            : 'Active',
                                        onTap: () => _select(style),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoVisualCard extends StatelessWidget {
  const _AutoVisualCard({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: value ? colors.primary : colors.outlineVariant,
          width: value ? 1.5 : 1,
        ),
        gradient: LinearGradient(
          colors: [
            colors.primary.withValues(alpha: value ? .22 : .10),
            colors.secondary.withValues(alpha: value ? .13 : .05),
          ],
        ),
        boxShadow: [
          if (value && dark)
            BoxShadow(
              color: colors.primary.withValues(alpha: .15),
              blurRadius: 20,
            ),
        ],
      ),
      child: SwitchListTile(
        key: const Key('visual_auto'),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(description),
        secondary: Icon(Icons.auto_awesome_rounded, color: colors.primary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _VisualCard extends StatelessWidget {
  const _VisualCard({
    required this.style,
    required this.active,
    required this.activeLabel,
    required this.onTap,
  });

  final WaveStyle style;
  final bool active;
  final String activeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final edge = active
        ? (theme.brightness == Brightness.dark
              ? colors.primary
              : const Color(0xFF8D73FF))
        : const Color(0xFF444561);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return Semantics(
      selected: active,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (active)
              BoxShadow(color: edge.withValues(alpha: .26), blurRadius: 14),
          ],
        ),
        child: Material(
          color: const Color(0xFF15182D),
          shape: shape.copyWith(
            side: BorderSide(color: edge, width: active ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('visual_${style.id}'),
            onTap: onTap,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: VisualThumbnailPainter(style)),
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x10111426),
                          Color(0xEE101225),
                        ],
                        stops: [0, .40, 1],
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 110),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: active
                              ? _ActiveVisualBadge(
                                  label: activeLabel,
                                  edge: edge,
                                )
                              : const SizedBox(height: 24),
                        ),
                        const SizedBox(height: 33),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                style.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (active) ...[
                              const SizedBox(width: 5),
                              Icon(
                                Icons.check_circle_rounded,
                                color: edge,
                                size: 19,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveVisualBadge extends StatelessWidget {
  const _ActiveVisualBadge({required this.label, required this.edge});

  final String label;
  final Color edge;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xE0393257),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: edge.withValues(alpha: .65)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: const TextStyle(color: Color(0xFFF0E9FF), fontSize: 10),
      ),
    ),
  );
}
