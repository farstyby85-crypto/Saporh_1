import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'courses_screen.dart';
import 'discussions_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  static const _destinations = [
    (Icons.home_rounded, 'الرئيسية'),
    (Icons.menu_book_rounded, 'الدورات'),
    (Icons.forum_rounded, 'النقاشات'),
    (Icons.person_rounded, 'حسابي'),
  ];

  Widget _pageForIndex() {
    // Stable page identity — tabs refresh via realtimeTick listeners,
    // without remounting (preserves scroll / form state).
    return KeyedSubtree(
      key: ValueKey(_index),
      child: switch (_index) {
        0 => const HomeScreen(),
        1 => const CoursesScreen(),
        2 => const DiscussionsScreen(),
        _ => const ProfileScreen(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isTablet(context);

    // Tablets (iPad / large Android): side rail. Phones: bottom bar.
    if (wide) {
      return Scaffold(
        body: GradientBackground(
          child: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (value) =>
                      setState(() => _index = value),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.white.withValues(alpha: 0.92),
                  indicatorColor: AppColors.mint,
                  selectedIconTheme:
                      const IconThemeData(color: AppColors.deepTeal),
                  unselectedIconTheme:
                      const IconThemeData(color: AppColors.inkFaint),
                  destinations: [
                    for (final item in _destinations)
                      NavigationRailDestination(
                        icon: Icon(item.$1),
                        label: Text(item.$2),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: constrainContent(
                    context: context,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _pageForIndex(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: GradientBackground(
        child: constrainContent(
          context: context,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _pageForIndex(),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final item in _destinations)
            NavigationDestination(
              icon: Icon(item.$1, color: AppColors.inkFaint),
              selectedIcon: Icon(item.$1, color: AppColors.deepTeal),
              label: item.$2,
            ),
        ],
      ),
    );
  }
}
