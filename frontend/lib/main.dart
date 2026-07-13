import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/app.dart';
import 'package:zimstay_finder/data/local/local_database.dart';
import 'package:zimstay_finder/features/notifications/data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env optional — use --dart-define or demo mode
  }

  await LocalDatabase.instance.database;
  try {
    await NotificationService.instance.initialize();
  } catch (_) {
    // Notifications unavailable on web/some platforms
  }

  runApp(const ProviderScope(child: ZimStayApp()));
}
