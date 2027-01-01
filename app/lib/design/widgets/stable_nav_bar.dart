import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class NavDestination {
  const NavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// A navigation bar whose items never move. Only the highlight slides, so the
/// muscle memory of where each tab lives survives every transition.
class StableNavBar extends StatelessWidget {
  const StableNavBar({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  });

  final List<NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double itemWidth = constraints.maxWidth / destinations.length;
        return Stack(
          children: <Widget>[
            AnimatedPositioned(
              duration: Duration(milliseconds: 460),
              curve: Curves.easeOutCubic,
              top: padding.top,
              bottom: padding.bottom,
              left: rtl ? null : itemWidth * index,
              right: rtl ? itemWidth * index : null,
              width: itemWidth,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        AppColors.cyan.withValues(alpha: 0.20),
                        AppColors.violet.withValues(alpha: 0.14),
                      ],
                    ),
                    border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.cyan.withValues(alpha: 0.22),
                        blurRadius: 24,
                        spreadRadius: -6,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: List<Widget>.generate(destinations.length, (int i) {
                final NavDestination destination = destinations[i];
                final bool active = i == index;
                return SizedBox(
                  width: itemWidth,
                  child: _NavItem(
                    destination: destination,
                    active: active,
                    onTap: () => onSelected(i),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.active, required this.onTap});

  final NavDestination destination;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedSwitcher(
                  duration: Duration(milliseconds: 260),
                  child: Icon(
                    active ? destination.activeIcon : destination.icon,
                    key: ValueKey<bool>(active),
                    size: 21,
                    color: active ? AppColors.text : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedDefaultTextStyle(
                  duration: Duration(milliseconds: 260),
                  style: AppText.bodySm.copyWith(
                    color: active ? AppColors.text : AppColors.textMuted,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  ),
                  child: Text(destination.label, maxLines: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wide-screen variant: same behaviour, vertical, icons only with a tooltip.
class StableNavRail extends StatelessWidget {
  const StableNavRail({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelected,
  });

  final List<NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    double itemHeight = 62;
    return SizedBox(
      width: 76,
      child: Stack(
        children: <Widget>[
          AnimatedPositioned(
            duration: Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
            top: 8 + itemHeight * index,
            left: 8,
            right: 8,
            height: itemHeight - 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    AppColors.cyan.withValues(alpha: 0.22),
                    AppColors.violet.withValues(alpha: 0.14),
                  ],
                ),
                border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
              ),
            ),
          ),
          Column(
            children: <Widget>[
              const SizedBox(height: 8),
              ...List<Widget>.generate(destinations.length, (int i) {
                final bool active = i == index;
                return Tooltip(
                  message: destinations[i].label,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(i),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: SizedBox(
                        height: itemHeight,
                        child: Center(
                          child: Icon(
                            active ? destinations[i].activeIcon : destinations[i].icon,
                            size: 22,
                            color: active ? AppColors.text : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}
