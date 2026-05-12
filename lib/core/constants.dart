library;

/// ============================================================================
/// CONSTANTS - CONFIGURAÇÕES GLOBAIS DO APP
/// ============================================================================

class AppConstants {
  // ============================= FIREBASE CONFIG =============================
  
  /// Collection do dispositivo no Firestore
  static const String devicesCollection = 'devices';
  
  /// Collection dos dados dos sensores
  static const String sensorDataCollection = 'sensor_data';
  
  /// Collection dos alertas
  static const String alertsCollection = 'alerts';
  
  /// Collection dos usuários
  static const String usersCollection = 'users';
  
  /// Collection do histórico
  static const String historyCollection = 'history';
  
  /// ID padrÀo do dispositivo (pode ser dinmico depois)
  static const String defaultDeviceId = 'device_001';
  
  // ============================= LIMIARES =============================
  
  /// Limiares de Gás (MQ-2)
  static const int gasNormalMax = 300;
  static const int gasModerateMax = 600;
  static const int gasSevereMax = 900;
  // Acima de 900 = Emergência
  
  /// Limiares de Qualidade do Ar (MQ-135)
  static const int airNormalMax = 250;
  static const int airModerateMax = 500;
  static const int airSevereMax = 750;
  // Acima de 750 = Emergência
  
  /// Limiares de Temperatura (DHT22)
  static const double tempNormalMax = 30.0;
  static const double tempModerateMax = 40.0;
  static const double tempSevereMax = 50.0;
  // Acima de 50 = Emergência
  
  // ============================= TEXTOS E MENSAGENS =============================
  
  /// Título do App
  static const String appName = 'IoT Monitor';
  
  /// Subtítulo
  static const String appSubtitle = 'Sistema de Monitoramento Inteligente';
  
  /// Mensagens de alerta
  static const Map<int, String> alertMessages = {
    0: 'Sistema operando normalmente. Todos os sensores estÀo dentro dos parmetros seguros.',
    1: 'Alerta moderado detectado. Verifique os sensores e mantenha atençÀo.',
    2: 'ALERTA GRAVE! Níveis críticos detectados. Verifique imediatamente o ambiente.',
    3: 'EMERGÊNCIA! EVACUE O LOCAL IMEDIATAMENTE! Risco extremo detectado.',
  };
  
  /// Descrições dos sensores
  static const String gasDescription = 'Detecta gás inflamável (GLP, propano, butano)';
  static const String airDescription = 'Monitora qualidade do ar (CO2, fumaça, vapores)';
  static const String tempDescription = 'Mede temperatura e umidade do ambiente';
  static const String flameDescription = 'Detecta presença de chamas ou fogo';
  
  // ============================= CONFIGURAÇÕES =============================
  
  /// Intervalo de atualizaçÀo dos dados (segundos)
  static const int updateInterval = 3;
  
  /// Quantidade de itens no histórico
  static const int historyLimit = 100;
  
  /// Timeout para conexÀo Firebase (segundos)
  static const int connectionTimeout = 10;
  
  /// Número de emergência padrÀo (pode ser alterado nas configurações)
  static String defaultEmergencyNumber = '190'; // Polícia
  
  // ============================= ANIMAÇÕES =============================
  
  /// DuraçÀo padrÀo de animações (ms)
  static const int animationDuration = 300;
  
  /// DuraçÀo de animaçÀo de emergência (ms)
  static const int emergencyBlinkDuration = 500;
  
  // ============================= FORMATAÇÀO =============================
  
  /// Formato de data
  static const String dateFormat = 'dd/MM/yyyy';
  
  /// Formato de data e hora
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm:ss';
  
  /// Formato de hora
  static const String timeFormat = 'HH:mm:ss';
  
  // ============================= VALIDAÇÕES =============================
  
  /// Regex para email
  static final RegExp emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  
  /// Regex para telefone brasileiro
  static final RegExp phoneRegex = RegExp(
    r'^\+?55?\s?\(?[1-9]{2}\)?\s?9?[0-9]{4}-?[0-9]{4}$',
  );
  
  /// Comprimento mínimo de senha
  static const int minPasswordLength = 6;
  
  // ============================= NOTIFICAÇÕES =============================
  
  /// ID do canal de notificaçÀo normal
  static const String notificationChannelIdNormal = 'normal_alerts';
  
  /// ID do canal de notificaçÀo moderada
  static const String notificationChannelIdModerate = 'moderate_alerts';
  
  /// ID do canal de notificaçÀo grave
  static const String notificationChannelIdSevere = 'severe_alerts';
  
  /// ID do canal de notificaçÀo emergência
  static const String notificationChannelIdEmergency = 'emergency_alerts';
  
  /// Nome do canal de notificaçÀo
  static const String notificationChannelName = 'Alertas IoT Monitor';
  
  /// DescriçÀo do canal
  static const String notificationChannelDescription = 
      'Notificações de alertas do sistema de monitoramento';
  
  // ============================= SHARED PREFERENCES KEYS =============================
  
  static const String keyUserId = 'user_id';
  static const String keyUserEmail = 'user_email';
  static const String keyDeviceId = 'device_id';
  static const String keyEmergencyNumber = 'emergency_number';
  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyThemeMode = 'theme_mode';
  static const String keyFirstLaunch = 'first_launch';
  
  // ============================= GRÁFICOS =============================
  
  /// Quantidade de pontos no gráfico de 24h
  static const int chartDataPoints = 48; // 1 ponto a cada 30min
  
  /// Cores dos gráficos
  static const String chartColorGas = '#F59E0B';
  static const String chartColorTemp = '#EF4444';
  static const String chartColorAir = '#06B6D4';
  
  // ============================= URLS =============================
  
  /// Link para documentaçÀo
  static const String documentationUrl = 'https://github.com/seu-projeto/docs';
  
  /// Link para suporte
  static const String supportUrl = 'https://seu-dominio.com/suporte';
  
  /// Email de suporte
  static const String supportEmail = 'suporte@seu-dominio.com';
  
  // ============================= DEBUG =============================
  
  /// Modo debug (mostrar logs detalhados)
  static const bool debugMode = true;
  
  /// Simular dados quando Firebase nÀo estiver disponível
  static const bool simulateData = false;
}

/// ============================================================================
/// ENUMS
/// ============================================================================

/// Níveis de alerta do sistema
enum AlertLevel {
  normal(0, 'Normal', 'Sistema operando normalmente'),
  moderate(1, 'Alerta Moderado', 'AtençÀo necessária'),
  severe(2, 'Alerta Grave', 'SituaçÀo crítica'),
  emergency(3, 'Emergência', 'EVACUAÇÀO IMEDIATA');

  const AlertLevel(this.value, this.label, this.description);
  
  final int value;
  final String label;
  final String description;
  
  /// Cria AlertLevel a partir de um inteiro
  static AlertLevel fromInt(int value) {
    switch (value) {
      case 0:
        return AlertLevel.normal;
      case 1:
        return AlertLevel.moderate;
      case 2:
        return AlertLevel.severe;
      case 3:
        return AlertLevel.emergency;
      default:
        return AlertLevel.normal;
    }
  }
}

/// Tipo de sensor
enum SensorType {
  gas('Gás', 'MQ-2', 'ppm'),
  air('Qualidade do Ar', 'MQ-135', 'ppm'),
  temperature('Temperatura', 'DHT22', '°C'),
  humidity('Umidade', 'DHT22', '%'),
  flame('Chama', 'IR', 'bool');

  const SensorType(this.name, this.model, this.unit);
  
  final String name;
  final String model;
  final String unit;
}

/// Status da conexÀo
enum ConnectionStatus {
  connected('Conectado', 'Online'),
  disconnected('Desconectado', 'Offline'),
  connecting('Conectando...', 'Aguarde');

  const ConnectionStatus(this.label, this.shortLabel);
  
  final String label;
  final String shortLabel;
}

/// Tipo de alerta
enum AlertType {
  gas('Vazamento de Gás', 'Gás detectado acima do limite seguro'),
  fire('Incêndio', 'Chama ou fogo detectado'),
  temperature('Temperatura Crítica', 'Temperatura acima do limite'),
  airQuality('Qualidade do Ar', 'Ar comprometido ou contaminado'),
  system('Sistema', 'Alerta do sistema');

  const AlertType(this.title, this.description);
  
  final String title;
  final String description;
}


