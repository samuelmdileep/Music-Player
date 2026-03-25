import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';

// Import our custom architecture files
import 'core/theme.dart';
import 'providers/player_provider.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  // Required for background service and async initialization
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the Background Service
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.horizonwebs.neon_player.audio',
    androidNotificationChannelName: 'Audio Playback',
    androidNotificationOngoing: true,
    // Allows users to swipe away the notification when paused
    androidStopForegroundOnPause: true,
    // This uses your logo.png that we set as the app icon earlier
    androidNotificationIcon: 'mipmap/ic_launcher', 
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neon Horizon Player',
      debugShowCheckedModeBanner: false, 
      theme: AppTheme.darkTheme, 
      home: const HomeScreen(), 
    );
  }
}