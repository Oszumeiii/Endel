import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/language/generated/l10n.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import 'soundscape_track_artwork.dart';

class SoundscapeTrackSheet extends StatelessWidget {
  const SoundscapeTrackSheet({super.key, required this.cubit});
  final SoundscapeCubit cubit;
  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s?.playerTracks ?? 'Choose a track',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: s?.playerClose ?? 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: BlocBuilder<SoundscapeCubit, SoundscapeState>(
                  bloc: cubit,
                  buildWhen: (p, c) =>
                      p.selectedSoundscape != c.selectedSoundscape ||
                      p.availableSoundscapes != c.availableSoundscapes,
                  builder: (context, state) => ListView.separated(
                    itemCount: state.availableSoundscapes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = state.availableSoundscapes[index];
                      final selected = state.selectedSoundscape.id == item.id;
                      return ListTile(
                        key: Key('track_${item.id}'),
                        selected: selected,
                        selectedTileColor: theme.colorScheme.primaryContainer,
                        tileColor: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: .5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        leading: SoundscapeTrackArtwork(
                          track: item,
                          selected: selected,
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(Icons.check_circle_rounded)
                            : null,
                        onTap: () async {
                          await cubit.selectSoundscape(item);
                          if (context.mounted) Navigator.pop(context);
                        },
                      );
                    },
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
