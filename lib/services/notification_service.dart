import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Главната функция, която "пали" известията
  static Future<void> initialize() async {
    // 1. Поискваме разрешение от клиента (показва системния прозорец)
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Ако клиентът цъкне "Позволявам"
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('Разрешението за известия е дадено!');

      // 2. Взимаме уникалния Push Token на този конкретен телефон
      String? token = await _fcm.getToken();
      if (token != null) {
        await _saveTokenToDatabase(token);
      }

      // 3. Слушаме, ако Google реши тайно да подмени токена в бъдеще
      _fcm.onTokenRefresh.listen((newToken) {
        _saveTokenToDatabase(newToken);
      });
      
    } else {
      debugPrint('Потребителят отказа известията.');
    }
  }

  /// Вътрешна функция, която записва токена в Supabase
  static Future<void> _saveTokenToDatabase(String token) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return; // Ако клиентът не е логнат, няма на кого да го запишем

    try {
      // ОБНОВЯВАМЕ ТОКЕНА В ПРОФИЛА НА КЛИЕНТА
      await _supabase
          .from('profiles') // Временно име на таблицата
          .update({'fcm_token': token})
          .eq('id', user.id);

      debugPrint('FCM Токенът е успешно записан в Supabase!');
    } catch (e) {
      debugPrint('Грешка при запис на токена: $e');
    }
  }
}