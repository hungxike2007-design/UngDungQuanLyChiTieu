import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/quick_add_sheet.dart';

/// Khung điều hướng chính với 4 tab + nút FAB `+` nổi bật ở trung tâm.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTapTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final current = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ghi giao dịch nhanh',
        elevation: 3,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () => showQuickAddSheet(context),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      bottomNavigationBar: ColoredBox(
        color: colors.cardBackground,
        child: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: BottomAppBar(
            height: 64,
            color: colors.cardBackground,
            surfaceTintColor: Colors.transparent,
            elevation: 8,
            notchMargin: 8,
            shape: const CircularNotchedRectangle(),
            padding: EdgeInsets.zero,
            child: Row(
              children: [
                _NavItem(
                  label: 'Tổng quan',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  selected: current == 0,
                  onTap: () => _onTapTab(0),
                ),
                _NavItem(
                  label: 'Giao dịch',
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  selected: current == 1,
                  onTap: () => _onTapTab(1),
                ),
                const SizedBox(width: 64), // Khoảng trống cho FAB trung tâm
                _NavItem(
                  label: 'Báo cáo',
                  icon: Icons.pie_chart_outline_rounded,
                  activeIcon: Icons.pie_chart_rounded,
                  selected: current == 2,
                  onTap: () => _onTapTab(2),
                ),
                _NavItem(
                  label: 'Kế hoạch',
                  icon: Icons.tune_outlined,
                  activeIcon: Icons.tune_rounded,
                  selected: current == 3,
                  onTap: () => _onTapTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : context.appColors.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
