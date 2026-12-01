import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import 'dashboard_screen.dart';
import '../../projects/presentation/projects_screen.dart';
import '../../reference_library/presentation/reference_library_screen.dart';
import '../../volt_ai/presentation/volt_ai_screen.dart';
import '../../auth_profile/presentation/profile_settings_screen.dart';

class BottomNavNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) {
    state = index;
  }
}

final bottomNavIndexProvider = NotifierProvider<BottomNavNotifier, int>(
  BottomNavNotifier.new,
);

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(bottomNavIndexProvider);
    final isAr = ref.watch(appSettingsProvider).isAr;

    final screens = const [
      DashboardScreen(),
      ProjectsScreen(),
      ReferenceLibraryScreen(),
      VoltAiScreen(),
      ProfileSettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (idx) =>
            ref.read(bottomNavIndexProvider.notifier).setIndex(idx),
        indicatorColor: AppColors.electricCyan.withValues(alpha: 0.2),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon:
                const Icon(Icons.grid_view, color: AppColors.electricCyan),
            label: AppStrings.tr(isAr, 'الحاسبات', 'Calculators'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_special_outlined),
            selectedIcon:
                const Icon(Icons.folder_special, color: AppColors.electricCyan),
            label: AppStrings.tr(isAr, 'مشاريعي', 'Projects'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon:
                const Icon(Icons.menu_book, color: AppColors.electricCyan),
            label: AppStrings.tr(isAr, 'المكتبة والقوانين', 'Library'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.psychology_outlined),
            selectedIcon:
                const Icon(Icons.psychology, color: AppColors.electricCyan),
            label: 'Volt AI',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon:
                const Icon(Icons.person, color: AppColors.electricCyan),
            label: AppStrings.tr(isAr, 'الإعدادات', 'Settings'),
          ),
        ],
      ),
    );
  }
}
