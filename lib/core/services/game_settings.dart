import 'save_service.dart';

class GameSettings {
  GameSettings._();

  static int get timerSeconds {
    switch (SaveService.loadTimerMode()) {
      case 'fast': return 10;
      case 'slow': return 25;
      default:     return 15;
    }
  }

  static String get timerMode => SaveService.loadTimerMode();

  static Future<void> setTimerMode(String mode) =>
      SaveService.saveTimerMode(mode);
}
