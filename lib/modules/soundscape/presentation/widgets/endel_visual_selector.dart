import 'package:flutter/material.dart';

import '../../domain/enums/wave_style.dart';

/// Thanh chọn ảnh động (Visual Selector Bar) phong cách tối giản Endel.
/// Nằm trực tiếp bên trên thanh chọn thời gian để người dùng dễ dàng chuyển đổi
/// giữa chế độ Auto và các kiểu sóng ảnh động thủ công.
class EndelVisualSelector extends StatelessWidget {
  const EndelVisualSelector({
    super.key,
    required this.activeWaveStyle,
    required this.isAutoVisual,
    required this.onWaveStyleSelected,
  });

  final WaveStyle activeWaveStyle;
  final bool isAutoVisual;
  final ValueChanged<WaveStyle?> onWaveStyleSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 1. Tùy chọn Tự động chọn theo bài nhạc (Auto)
          _buildChip(
            context: context,
            label: 'AUTO',
            icon: Icons.auto_awesome_rounded,
            isSelected: isAutoVisual,
            onTap: () => onWaveStyleSelected(null),
          ),

          // 2. Danh sách các kiểu ảnh động sóng (WaveStyle)
          ...WaveStyle.values.map((style) {
            final isSelected = !isAutoVisual && activeWaveStyle == style;
            return _buildChip(
              context: context,
              label: _getShortLabel(style),
              icon: style.iconData,
              isSelected: isSelected,
              onTap: () => onWaveStyleSelected(style),
            );
          }),
        ],
      ),
    );
  }

  String _getShortLabel(WaveStyle style) {
    return switch (style) {
      WaveStyle.aurora => 'AURORA',
      WaveStyle.constellation => 'CONSTELLATION',
      WaveStyle.nightSky => 'NIGHT SKY',
      WaveStyle.activity => 'KINETIC',
      WaveStyle.silk => 'SILK',
      WaveStyle.cascade => 'CASCADE',
      WaveStyle.bloom => 'BLOOM',
      WaveStyle.mesh => 'MESH',
      WaveStyle.pulse => 'PULSE',
      WaveStyle.orbit => 'ORBIT',
    };
  }

  Widget _buildChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(
          icon,
          size: 14,
          color: isSelected
              ? colors.onPrimaryContainer
              : colors.onSurfaceVariant,
        ),
        label: Text(
          label,
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          ),
        ),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: colors.primaryContainer,
        backgroundColor: colors.surface.withValues(alpha: .75),
        side: BorderSide(
          color: isSelected ? colors.primary : colors.outlineVariant,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
