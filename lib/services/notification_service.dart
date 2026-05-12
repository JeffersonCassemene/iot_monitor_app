import 'dart:io';
import 'dart:typed_data';  // ✅ CORRIGIDO: Import adicionado
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/alert_model.dart';
import '../core/constants.dart';
import '../core/theme.dart';

/// ============================================================================
/// NOTIFICATION SERVICE
/// ============================================================================
/// Gerencia notificações push (Firebase) e locais do sistema

class NotificationService {
  // Singleton pattern
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Instncias
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Estado
  bool _initialized = false;
  String? _fcmToken;

  // ============================= INICIALIZAÇÀO =============================

  /// Inicializa serviço de notificações
  Future<void> initialize() async {
    if (_initialized) {
      // ignore: avoid_print
      print('⚠️ NotificationService já foi inicializado');
      return;
    }

    try {
      // 1. Solicita permissÀo
      await _requestPermissions();

      // 2. Inicializa notificações locais
      await _initializeLocalNotifications();

      // 3. Configura Firebase Messaging
      await _configureFirebaseMessaging();

      // 4. Obtém FCM token
      await _getFCMToken();

      _initialized = true;
      // ignore: avoid_print
      print('✅ NotificationService inicializado');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao inicializar NotificationService: $e');
    }
  }

  /// Solicita permissões de notificaçÀo
  Future<void> _requestPermissions() async {
    // Firebase Messaging
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: true, // Emergência
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // ignore: avoid_print
      print('✅ Permissões de notificaçÀo concedidas');
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      // ignore: avoid_print
      print('⚠️ Permissões provisórias concedidas');
    } else {
      // ignore: avoid_print
      print('❌ Permissões de notificaçÀo negadas');
    }

    // Android: Solicita permissÀo de notificações (Android 13+)
    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
  }

  /// Inicializa notificações locais
  Future<void> _initializeLocalNotifications() async {
    // Configurações Android
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // Configurações iOS/macOS
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
    );

    // Inicializa
    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Cria canais de notificaçÀo (Android)
    await _createNotificationChannels();

    // ignore: avoid_print
    print('✅ Notificações locais inicializadas');
  }

  /// Cria canais de notificaçÀo (Android)
  Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) return;

    // Canal Normal
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'normal_alerts',
        'Alertas Normais',
        description: 'Notificações de status normal',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    // Canal Moderado
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'moderate_alerts',
        'Alertas Moderados',
        description: 'Notificações de alerta moderado',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Canal Grave
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'severe_alerts',
        'Alertas Graves',
        description: 'Notificações de alerta grave',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        ledColor: AppTheme.severeColor,
      ),
    );

    // Canal Emergência (máxima prioridade)
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'emergency_alerts',
        'EMERGÊNCIA',
        description: 'Notificações de emergência',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        ledColor: AppTheme.emergencyColor,
        sound: RawResourceAndroidNotificationSound('emergency_alert'),
      ),
    );

    // ignore: avoid_print
    print('✅ Canais de notificaçÀo criados');
  }

  /// Configura Firebase Messaging
  Future<void> _configureFirebaseMessaging() async {
    // Handler para quando app está em foreground
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handler para quando usuário clica na notificaçÀo (app em background/terminated)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Verifica se app foi aberto por notificaçÀo
    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // ignore: avoid_print
    print('✅ Firebase Messaging configurado');
  }

  /// Obtém FCM token
  Future<String?> _getFCMToken() async {
    try {
      _fcmToken = await _firebaseMessaging.getToken();
      // ignore: avoid_print
      print('✅ FCM Token: $_fcmToken');
      return _fcmToken;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter FCM token: $e');
      return null;
    }
  }

  /// Retorna FCM token atual
  String? get fcmToken => _fcmToken;

  // ============================= NOTIFICAÇÕES LOCAIS =============================

  /// Mostra notificaçÀo local
  Future<void> showLocalNotification(NotificationModel notification) async {
    final androidDetails = AndroidNotificationDetails(
      notification.channelId,
      AppConstants.notificationChannelName,
      channelDescription: AppConstants.notificationChannelDescription,
      importance: _getImportance(notification.level),
      priority: _getPriority(notification.level),
      playSound: true,
      enableVibration: notification.level.value >= 2,
      enableLights: notification.level.value >= 2,
      color: AppTheme.getAlertColor(notification.level.value),
      // Som customizado para emergência
      sound: notification.level == AlertLevel.emergency
          ? const RawResourceAndroidNotificationSound('emergency_alert')
          : null,
      // VibraçÀo intensa para emergência
      vibrationPattern: notification.level == AlertLevel.emergency
          ? Int64List.fromList([0, 1000, 500, 1000, 500, 1000])  // ✅ CORRIGIDO: Int64List importado
          : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: notification.level == AlertLevel.emergency
          ? 'emergency_alert.aiff'
          : null,
      interruptionLevel: _getInterruptionLevel(notification.level),
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    await _localNotifications.show(
      notification.id,
      notification.title,
      notification.body,
      details,
      payload: notification.payload?.toString(),
    );

    // ignore: avoid_print
    print('✅ NotificaçÀo local enviada: ${notification.title}');
  }

  /// Mostra notificaçÀo de alerta
  Future<void> showAlertNotification(AlertModel alert) async {
    final notification = NotificationModel.fromAlert(alert);
    await showLocalNotification(notification);
  }

  /// Mostra notificaçÀo de emergência (tela cheia, vibraçÀo contínua)
  Future<void> showEmergencyNotification(AlertModel alert) async {
    final androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelIdEmergency,
      'EMERGÊNCIA',
      channelDescription: 'Alertas de emergência',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      color: AppTheme.emergencyColor,
      sound: const RawResourceAndroidNotificationSound('emergency_alert'),
      vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000, 500, 1000]),  // ✅ CORRIGIDO
      fullScreenIntent: true, // Tela cheia
      category: AndroidNotificationCategory.alarm,
      ongoing: true, // NÀo pode ser descartada
      autoCancel: false,
    );

    final darwinDetails = const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'emergency_alert.aiff',
      interruptionLevel: InterruptionLevel.critical,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    await _localNotifications.show(
      999999, // ID fixo para emergência
      '🚨 EMERGÊNCIA 🚨',
      alert.message,
      details,
      payload: alert.id,
    );

    // ignore: avoid_print
    print('✅ NotificaçÀo de EMERGÊNCIA enviada');
  }

  /// Cancela notificaçÀo específica
  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
  }

  /// Cancela todas as notificações
  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }

  // ============================= NOTIFICAÇÕES PUSH (FCM) =============================

  /// Handler para mensagens em foreground
  void _handleForegroundMessage(RemoteMessage message) {
    // ignore: avoid_print
    print('📱 Mensagem recebida em foreground: ${message.messageId}');

    // Extrai dados
    final data = message.data;
    final alertLevel = AlertLevel.fromInt(int.tryParse(data['level'] ?? '0') ?? 0);

    // Cria notificaçÀo local
    final notification = NotificationModel(
      id: message.messageId.hashCode,
      title: message.notification?.title ?? 'Alerta',
      body: message.notification?.body ?? 'Novo alerta detectado',
      level: alertLevel,
      timestamp: DateTime.now(),
      payload: data,
    );

    // Mostra notificaçÀo
    showLocalNotification(notification);
  }

  /// Handler para quando usuário clica na notificaçÀo
  void _handleNotificationTap(RemoteMessage message) {
    // ignore: avoid_print
    print('👆 NotificaçÀo clicada: ${message.messageId}');

    // TODO: Navegar para tela específica baseado no payload
    final data = message.data;
    // ignore: avoid_print
    print('Dados: $data');

    // Exemplo: se contém alertId, navegar para tela de alertas
    // if (data.containsKey('alertId')) {
    //   navigatorKey.currentState?.pushNamed('/alerts', arguments: data['alertId']);
    // }
  }

  /// Callback iOS para notificaçÀo em foreground
  void _onDidReceiveLocalNotification(
    int id,
    String? title,
    String? body,
    String? payload,
  ) {
    // ignore: avoid_print
    print('📱 NotificaçÀo local recebida (iOS): $title');
  }

  /// Callback quando notificaçÀo local é clicada
  void _onNotificationTapped(NotificationResponse response) {
    // ignore: avoid_print
    print('👆 NotificaçÀo local clicada: ${response.payload}');

    // TODO: Navegar baseado no payload
  }

  // ============================= TÓPICOS (TOPICS) =============================

  /// Inscreve em tópico do Firebase
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      // ignore: avoid_print
      print('✅ Inscrito no tópico: $topic');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao se inscrever no tópico: $e');
    }
  }

  /// Cancela inscriçÀo em tópico
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      // ignore: avoid_print
      print('✅ DesinscriçÀo do tópico: $topic');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao cancelar inscriçÀo no tópico: $e');
    }
  }

  // ============================= HELPERS =============================

  Importance _getImportance(AlertLevel level) {
    switch (level) {
      case AlertLevel.normal:
        return Importance.defaultImportance;
      case AlertLevel.moderate:
        return Importance.high;
      case AlertLevel.severe:
        return Importance.high;
      case AlertLevel.emergency:
        return Importance.max;
    }
  }

  Priority _getPriority(AlertLevel level) {
    switch (level) {
      case AlertLevel.normal:
        return Priority.defaultPriority;
      case AlertLevel.moderate:
        return Priority.high;
      case AlertLevel.severe:
        return Priority.high;
      case AlertLevel.emergency:
        return Priority.max;
    }
  }

  InterruptionLevel _getInterruptionLevel(AlertLevel level) {
    switch (level) {
      case AlertLevel.normal:
        return InterruptionLevel.passive;
      case AlertLevel.moderate:
        return InterruptionLevel.active;
      case AlertLevel.severe:
        return InterruptionLevel.timeSensitive;
      case AlertLevel.emergency:
        return InterruptionLevel.critical;
    }
  }
}

/// ============================================================================
/// BACKGROUND MESSAGE HANDLER
/// ============================================================================
/// Handler para mensagens quando app está em background/terminated
/// IMPORTANTE: Deve ser funçÀo top-level (fora da classe)

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // ignore: avoid_print
  print('📱 Mensagem recebida em background: ${message.messageId}');

  // Aqui você pode processar a mensagem e mostrar notificaçÀo local
  // Mas NÀO pode atualizar UI diretamente
}


