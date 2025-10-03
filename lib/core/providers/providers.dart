import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maritime_nav_poc/core/database/database.dart';

/// Database provider
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => database.close());
  return database;
});

/// Theme mode provider (light/dark)
final themeModeProvider = StateProvider<bool>((ref) => false); // false = light, true = dark
