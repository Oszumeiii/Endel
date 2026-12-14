import 'package:flutter/material.dart';
import 'player_glass_surface.dart';
import '../../../../core/language/generated/l10n.dart';
import '../../domain/entities/soundscape_item.dart';
import '../../domain/enums/wave_style.dart';
import '../../domain/services/audio_player_service.dart';

/// Original top track capsule; colors follow the current app theme.
class SoundscapeHudHeader extends StatelessWidget {
  const SoundscapeHudHeader({
    super.key,
    required this.soundscape,
    required this.audioStatus,
    required this.activeWaveStyle,
    required this.isAutoVisual,
    this.onTapSoundscape,
    this.onTapVisualSelector,
    this.onTapTuneSound,
  });
  final SoundscapeItem soundscape;
  final AudioEngineStatus audioStatus;
  final WaveStyle activeWaveStyle;
  final bool isAutoVisual;
  final VoidCallback? onTapSoundscape;
  final VoidCallback? onTapVisualSelector;
  final VoidCallback? onTapTuneSound;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final s = S.maybeOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                key: const Key('choose_track_button'),
                onTap: onTapSoundscape,
                borderRadius: BorderRadius.circular(22),
                child: Ink(
                  decoration: playerGlassDecoration(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          audioStatus == AudioEngineStatus.playing
                              ? Icons.graphic_eq_rounded
                              : Icons.music_note_rounded,
                          color: colors.primary,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      soundscape.category.label.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 1,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '· ${soundscape.category.bpmLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                soundscape.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: colors.onSurfaceVariant,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (onTapTuneSound != null) ...[
            const SizedBox(width: 8),
            IconButton(
              key: const Key('tune_sound_button'),
              tooltip: s?.playerTune ?? 'Tune Sound',
              onPressed: onTapTuneSound,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ],
      ),
    );
  }
}
