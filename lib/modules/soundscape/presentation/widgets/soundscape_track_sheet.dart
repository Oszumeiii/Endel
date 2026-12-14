import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/language/generated/l10n.dart';
import '../../domain/entities/soundscape_item.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import 'player_glass_surface.dart';
import 'soundscape_track_artwork.dart';

class SoundscapeTrackSheet extends StatefulWidget {
  const SoundscapeTrackSheet({super.key, required this.cubit});

  final SoundscapeCubit cubit;

  @override
  State<SoundscapeTrackSheet> createState() => _SoundscapeTrackSheetState();
}

class _SoundscapeTrackSheetState extends State<SoundscapeTrackSheet> {
  bool _selecting = false;
  String? _error;

  Future<void> _select(SoundscapeItem track) async {
    if (_selecting) return;
    setState(() {
      _selecting = true;
      _error = null;
    });
    try {
      await widget.cubit.selectSoundscape(track);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              S.maybeOf(context)?.playerError ??
              'Unable to play audio. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _selecting = false);
    }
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
          color: dark ? const Color(0xFF39374F) : colors.outlineVariant,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF29233F), Color(0xFF17182B), Color(0xFF111323)]
              : [colors.surface, colors.surfaceContainerLow],
          stops: dark ? const [0, .4, 1] : null,
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s?.playerTracks ?? 'Choose a track',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: dark
                              ? const Color(0xFFE8DDFF)
                              : colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: s?.playerClose ?? 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: colors.error),
                    semanticsLabel: _error,
                  ),
                ),
              Expanded(
                child: BlocBuilder<SoundscapeCubit, SoundscapeState>(
                  bloc: widget.cubit,
                  buildWhen: (p, c) =>
                      p.selectedSoundscape != c.selectedSoundscape ||
                      p.availableSoundscapes != c.availableSoundscapes ||
                      p.audioStatus != c.audioStatus,
                  builder: (context, state) => CustomScrollView(
                    key: const Key('track_sheet_scroll'),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.graphic_eq_rounded,
                                size: 17,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${state.selectedCategory.label.toUpperCase()} · ${state.selectedCategory.bpmLabel}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    letterSpacing: .6,
                                  ),
                                ),
                              ),
                              Text(
                                '${state.availableSoundscapes.length} ${vi ? 'bài' : 'tracks'}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverList.separated(
                          itemCount: state.availableSoundscapes.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final track = state.availableSoundscapes[index];
                            final selected =
                                track.id == state.selectedSoundscape.id;
                            return Semantics(
                              selected: selected,
                              child: CustomPaint(
                                foregroundPainter: selected
                                    ? const PlayerAccentStroke(
                                        radius: 20,
                                        width: 1.5,
                                      )
                                    : null,
                                child: Ink(
                                  decoration: playerGlassDecoration(
                                    context,
                                    radius: 20,
                                    selected: selected,
                                  ),
                                  child: InkWell(
                                    key: Key('track_${track.id}'),
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: _selecting
                                        ? null
                                        : () => _select(track),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          SoundscapeTrackArtwork(
                                            track: track,
                                            selected: selected,
                                            size: 56,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  track.title,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: colors.onSurface,
                                                      ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  track.subtitle,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant,
                                                        height: 1.4,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          if (selected)
                                            Icon(
                                              state.isPlaying
                                                  ? Icons.graphic_eq_rounded
                                                  : Icons.check_circle_rounded,
                                              color: colors.primary,
                                              size: 23,
                                              semanticLabel: state.isPlaying
                                                  ? (vi
                                                        ? 'Đang phát'
                                                        : 'Now playing')
                                                  : (vi
                                                        ? 'Đã chọn'
                                                        : 'Selected'),
                                            )
                                          else
                                            Icon(
                                              Icons.play_circle_outline_rounded,
                                              color: colors.onSurfaceVariant
                                                  .withValues(alpha: .6),
                                              size: 23,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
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
