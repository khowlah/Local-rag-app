import 'package:flutter/material.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'assistant/assistant_screen.dart';
import 'smart_study/smart_study_screen.dart';
import 'achievements/achievements_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _navigateToIndex(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onNavigateToLibrary: () => _navigateToIndex(1),
        onNavigateToAssistant: () => _navigateToIndex(2),
        onNavigateToStudy: () => _navigateToIndex(3),
        onNavigateToStickers: () => _navigateToIndex(4),
      ),
      const LibraryScreen(),
      const AssistantScreen(),
      const SmartStudyScreen(),
      const AchievementsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _navigateToIndex,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'مكتبتي',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'المساعد',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz),
            label: 'اختبر نفسك',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'الإنجازات',
          ),
        ],
      ),
    );
  }
}
