import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maritime_nav_poc/core/theme/app_theme.dart';
import 'package:maritime_nav_poc/core/providers/providers.dart';
import 'package:maritime_nav_poc/features/map/presentation/map_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: MaritimeNavApp(),
    ),
  );
}

class MaritimeNavApp extends ConsumerWidget {
  const MaritimeNavApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Marine Nav POC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const MapScreen(),
    );
  }
}
