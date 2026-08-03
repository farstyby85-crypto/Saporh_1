import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey(_index),
            child: switch (_index) {
              0 => const HomeScreen(),
              1 => const CoursesScreen(),
              2 => const DiscussionsScreen(),
              _ => const ProfileScreen(),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          for (final item in _destinations)
            NavigationDestination(
              icon: Icon(item.$1, color: AppColors.inkFaint),
              selectedIcon: Icon(item.$1, color: AppColors.deepTeal),
              label: item.$2,
            ),
        ],
      ),
      floatingActionButton: _index == 2
          ? FloatingActionButton.extended(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.deepTeal,
                    content: Text(
                      'قريباً: إنشاء سؤال جديد في المجتمع',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.edit_rounded),
              label: Text(
                'سؤال جديد',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              ),
            )
          : null,
    );
  }
}
