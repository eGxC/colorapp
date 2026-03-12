import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';

/// Horizontal style selector widget
class StyleSelector extends StatelessWidget {
  final List<StyleModel> styles;
  final String selectedStyleId;
  final ValueChanged<StyleModel> onStyleSelected;

  const StyleSelector({
    super.key,
    required this.styles,
    required this.selectedStyleId,
    required this.onStyleSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: styles.length,
        itemBuilder: (context, index) {
          final style = styles[index];
          final isSelected = style.id == selectedStyleId;

          return GestureDetector(
            onTap: () => onStyleSelected(style),
            child: Container(
              width: 100,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getIconForStyle(style.id),
                    size: 32,
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    style.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getIconForStyle(String styleId) {
    switch (styleId) {
      case 'simple':
        return Icons.circle_outlined;
      case 'detailed':
        return Icons.auto_awesome;
      case 'pencil_sketch':
        return Icons.edit;
      case 'cartoon':
        return Icons.face;
      case 'ink':
        return Icons.brush;
      case 'minimalist':
        return Icons.minimize;
      case 'pixel_art':
        return Icons.grid_on;
      case 'crosshatch':
        return Icons.texture;
      default:
        return Icons.palette;
    }
  }
}
