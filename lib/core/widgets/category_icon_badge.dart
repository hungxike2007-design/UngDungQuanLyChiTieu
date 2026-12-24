import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    required this.colorHex,
    this.size = 44,
    this.iconSize = 22,
    this.isSelected = false,
  });

  final String iconKey;
  final String colorHex;
  final double size;
  final double iconSize;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final color = IconRegistry.parseColor(colorHex);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isSelected ? color : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: isSelected
            ? Border.all(color: color, width: 2)
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        IconRegistry.getIcon(iconKey),
        size: iconSize,
        color: isSelected ? Colors.white : color,
      ),
    );
  }
}
