import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';

/// ============================================================================
/// ALERT MODEL
/// ============================================================================
/// Modelo de dados para alertas do sistema

class AlertModel {
  final String id;
  final String deviceId;
  final AlertType type;
  final AlertLevel level;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool resolved;
  final DateTime? resolvedAt;
  final Map<String, dynamic>? sensorData;
  
  AlertModel({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.level,
    required this.title,
    required this.message,
    required this.timestamp,
    this.resolved = false,
    this.resolvedAt,
    this.sensorData,
  });
  
  /// Cria AlertModel a partir de documento Firestore
  factory AlertModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return AlertModel(
      id: doc.id,
      deviceId: data['deviceId'] ?? AppConstants.defaultDeviceId,
      type: _parseAlertType(data['type']),
      level: AlertLevel.fromInt(data['level'] ?? 0),
      title: data['title'] ?? 'Alerta',
      message: data['message'] ?? 'Alerta detectado',
      timestamp: _parseTimestamp(data['timestamp']),
      resolved: data['resolved'] ?? false,
      resolvedAt: data['resolvedAt'] != null 
          ? _parseTimestamp(data['resolvedAt']) 
          : null,
      sensorData: data['sensorData'],
    );
  }
  
  /// Cria AlertModel a partir de Map
  factory AlertModel.fromMap(Map<String, dynamic> map) {
    return AlertModel(
      id: map['id'] ?? '',
      deviceId: map['deviceId'] ?? AppConstants.defaultDeviceId,
      type: _parseAlertType(map['type']),
      level: AlertLevel.fromInt(map['level'] ?? 0),
      title: map['title'] ?? 'Alerta',
      message: map['message'] ?? 'Alerta detectado',
      timestamp: _parseTimestamp(map['timestamp']),
      resolved: map['resolved'] ?? false,
      resolvedAt: map['resolvedAt'] != null 
          ? _parseTimestamp(map['resolvedAt']) 
          : null,
      sensorData: map['sensorData'],
    );
  }
  
  /// Converte para Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deviceId': deviceId,
      'type': type.name,
      'level': level.value,
      'title': title,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
      'resolved': resolved,
      'resolvedAt': resolvedAt != null 
          ? Timestamp.fromDate(resolvedAt!) 
          : null,
      'sensorData': sensorData,
    };
  }
  
  /// Helper para parsear tipo de alerta
  static AlertType _parseAlertType(dynamic type) {
    if (type == null) return AlertType.system;
    
    final typeStr = type.toString().toLowerCase();
    
    if (typeStr.contains('gas') || typeStr.contains('gás')) {
      return AlertType.gas;
    } else if (typeStr.contains('fire') || typeStr.contains('fogo') || 
               typeStr.contains('chama') || typeStr.contains('incendio')) {
      return AlertType.fire;
    } else if (typeStr.contains('temp')) {
      return AlertType.temperature;
    } else if (typeStr.contains('air') || typeStr.contains('ar')) {
      return AlertType.airQuality;
    } else {
      return AlertType.system;
    }
  }
  
  /// Helper para parsear timestamp
  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    
    if (timestamp is Timestamp) {
      return timestamp.toDate();
    } else if (timestamp is String) {
      try {
        return DateTime.parse(timestamp);
      } catch (e) {
        return DateTime.now();
      }
    } else if (timestamp is int) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    
    return DateTime.now();
  }
  
  /// Cria cópia com novos valores
  AlertModel copyWith({
    String? id,
    String? deviceId,
    AlertType? type,
    AlertLevel? level,
    String? title,
    String? message,
    DateTime? timestamp,
    bool? resolved,
    DateTime? resolvedAt,
    Map<String, dynamic>? sensorData,
  }) {
    return AlertModel(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      type: type ?? this.type,
      level: level ?? this.level,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      resolved: resolved ?? this.resolved,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      sensorData: sensorData ?? this.sensorData,
    );
  }
  
  /// Verifica se é emergência
  bool get isEmergency => level == AlertLevel.emergency;
  
  /// Verifica se é grave
  bool get isSevere => level == AlertLevel.severe || level == AlertLevel.emergency;
  
  /// Verifica se está ativo
  bool get isActive => !resolved;
  
  /// Retorna tempo decorrido
  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    
    if (diff.inSeconds < 60) {
      return 'Agora';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}min atrás';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h atrás';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d atrás';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
  
  /// Retorna duraçÀo até resolver
  String get duration {
    if (resolvedAt == null) return 'Em andamento';
    
    final diff = resolvedAt!.difference(timestamp);
    
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}min';
    } else {
      return '${diff.inHours}h ${diff.inMinutes % 60}min';
    }
  }
  
  /// Retorna data formatada completa
  String get dateFormatted {
    return '${timestamp.day.toString().padLeft(2, '0')}/'
           '${timestamp.month.toString().padLeft(2, '0')}/'
           '${timestamp.year} '
           '${timestamp.hour.toString().padLeft(2, '0')}:'
           '${timestamp.minute.toString().padLeft(2, '0')}';
  }
  
  @override
  String toString() {
    return 'AlertModel(type: ${type.name}, level: ${level.label}, resolved: $resolved)';
  }
}

/// ============================================================================
/// NOTIFICATION MODEL
/// ============================================================================
/// Modelo para notificações locais

class NotificationModel {
  final int id;
  final String title;
  final String body;
  final AlertLevel level;
  final DateTime timestamp;
  final Map<String, dynamic>? payload;
  
  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.level,
    required this.timestamp,
    this.payload,
  });
  
  factory NotificationModel.fromAlert(AlertModel alert) {
    return NotificationModel(
      id: alert.timestamp.millisecondsSinceEpoch ~/ 1000,
      title: alert.title,
      body: alert.message,
      level: alert.level,
      timestamp: alert.timestamp,
      payload: {'alertId': alert.id, 'type': alert.type.name},
    );
  }
  
  /// Retorna channel ID baseado no nível
  String get channelId {
    switch (level) {
      case AlertLevel.normal:
        return AppConstants.notificationChannelIdNormal;
      case AlertLevel.moderate:
        return AppConstants.notificationChannelIdModerate;
      case AlertLevel.severe:
        return AppConstants.notificationChannelIdSevere;
      case AlertLevel.emergency:
        return AppConstants.notificationChannelIdEmergency;
    }
  }
  
  /// Retorna importncia da notificaçÀo
  int get importance {
    switch (level) {
      case AlertLevel.normal:
        return 2; // Low
      case AlertLevel.moderate:
        return 3; // Default
      case AlertLevel.severe:
        return 4; // High
      case AlertLevel.emergency:
        return 5; // Max
    }
  }
  
  /// Retorna prioridade da notificaçÀo
  int get priority {
    switch (level) {
      case AlertLevel.normal:
        return 0; // Low
      case AlertLevel.moderate:
        return 1; // Default
      case AlertLevel.severe:
        return 1; // High
      case AlertLevel.emergency:
        return 2; // Max
    }
  }
}

/// ============================================================================
/// STATISTICS MODEL
/// ============================================================================
/// Modelo para estatísticas do sistema

class StatisticsModel {
  final int totalAlerts;
  final int activeAlerts;
  final int resolvedAlerts;
  final int emergencyCount;
  final int severeCount;
  final int moderateCount;
  final DateTime? lastAlert;
  final double averageResponseTime; // em minutos
  
  StatisticsModel({
    required this.totalAlerts,
    required this.activeAlerts,
    required this.resolvedAlerts,
    required this.emergencyCount,
    required this.severeCount,
    required this.moderateCount,
    this.lastAlert,
    this.averageResponseTime = 0.0,
  });
  
  factory StatisticsModel.fromAlerts(List<AlertModel> alerts) {
    final active = alerts.where((a) => !a.resolved).length;
    final resolved = alerts.where((a) => a.resolved).length;
    final emergency = alerts.where((a) => a.level == AlertLevel.emergency).length;
    final severe = alerts.where((a) => a.level == AlertLevel.severe).length;
    final moderate = alerts.where((a) => a.level == AlertLevel.moderate).length;
    
    // Calcula tempo médio de resposta
    final resolvedAlerts = alerts.where((a) => a.resolved && a.resolvedAt != null);
    double avgResponseTime = 0.0;
    
    if (resolvedAlerts.isNotEmpty) {
      final totalMinutes = resolvedAlerts.fold<double>(
        0,
        (total, alert) => total + alert.resolvedAt!.difference(alert.timestamp).inMinutes,  // ✅ CORRIGIDO: 'sum' → 'total'
      );
      avgResponseTime = totalMinutes / resolvedAlerts.length;
    }
    
    // Encontra último alerta
    DateTime? lastAlert;
    if (alerts.isNotEmpty) {
      lastAlert = alerts.map((a) => a.timestamp).reduce(
        (a, b) => a.isAfter(b) ? a : b,
      );
    }
    
    return StatisticsModel(
      totalAlerts: alerts.length,
      activeAlerts: active,
      resolvedAlerts: resolved,
      emergencyCount: emergency,
      severeCount: severe,
      moderateCount: moderate,
      lastAlert: lastAlert,
      averageResponseTime: avgResponseTime,
    );
  }
  
  /// Retorna taxa de resoluçÀo (%)
  double get resolutionRate {
    if (totalAlerts == 0) return 0.0;
    return (resolvedAlerts / totalAlerts) * 100;
  }
  
  /// Retorna percentual de emergências (%)
  double get emergencyRate {
    if (totalAlerts == 0) return 0.0;
    return (emergencyCount / totalAlerts) * 100;
  }
}


