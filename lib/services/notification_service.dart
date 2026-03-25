import 'package:just_audio_background/just_audio_background.dart';

class NotificationService {
  static Future<void> init() async {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.horizonwebs.neon_player.audio',
      androidNotificationChannelName: 'Audio Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
      // This ensures that clicking the notification from the lock screen 
      // brings the user straight back to your Neon PlayerView
      androidNotificationClickStartsActivity: true,
    );
  }
}