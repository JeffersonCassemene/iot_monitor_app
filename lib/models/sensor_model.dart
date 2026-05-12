import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';

/// ============================================================================
/// SENSOR DATA MODEL
/// ============================================================================
/// Modelo de dados para leitura dos sensores do ESP32

class SensorData {
  final String id;
  final String deviceId;
  final double temperature;
  final double humidity;
  final int gasLevel;
  final int airQuality;
  final bool flameDetected;
  final int riskLevel;
  final int alertLevel;
  final String status;
  final DateTime timestamp;
  
  SensorData({
    required this.id,
    required this.deviceId,
    required this.temperature,
    required this.humidity,
    required this.gasLevel,
    required this.airQuality,
    required this.flameDetected,
    required this.riskLevel,
    required this.alertLevel,
    required this.status,
    required this.timestamp,
  });
  
  /// Cria SensorData a partir de documento Firestore
  factory SensorData.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return SensorData(
      id: doc.id,
      deviceId: data['deviceId'] ?? AppConstants.defaultDeviceId,
      temperature: (data['temperatura'] ?? 0).toDouble(),
      humidity: (data['umidade'] ?? 0).toDouble(),
      gasLevel: data['nivelGas'] ?? 0,
      airQuality: data['qualidadeAr'] ?? 0,
      flameDetected: data['chamaDetectada'] ?? false,
      riskLevel: data['nivelRisco'] ?? 0,
      alertLevel: data['nivelAlerta'] ?? 0,
      status: data['status'] ?? 'DESCONHECIDO',
      timestamp: _parseTimestamp(data['timestamp']),
    );
  }
  
  /// Cria SensorData a partir de Map
  factory SensorData.fromMap(Map<String, dynamic> map) {
    return SensorData(
      id: map['id'] ?? '',
      deviceId: map['deviceId'] ?? AppConstants.defaultDeviceId,
      temperature: (map['temperatura'] ?? 0).toDouble(),
      humidity: (map['umidade'] ?? 0).toDouble(),
      gasLevel: map['nivelGas'] ?? 0,
      airQuality: map['qualidadeAr'] ?? 0,
      flameDetected: map['chamaDetectada'] ?? false,
      riskLevel: map['nivelRisco'] ?? 0,
      alertLevel: map['nivelAlerta'] ?? 0,
      status: map['status'] ?? 'DESCONHECIDO',
      timestamp: _parseTimestamp(map['timestamp']),
    );
  }
  
  /// Converte para Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deviceId': deviceId,
      'temperatura': temperature,
      'umidade': humidity,
      'nivelGas': gasLevel,
      'qualidadeAr': airQuality,
      'chamaDetectada': flameDetected,
      'nivelRisco': riskLevel,
      'nivelAlerta': alertLevel,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
    };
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
  SensorData copyWith({
    String? id,
    String? deviceId,
    double? temperature,
    double? humidity,
    int? gasLevel,
    int? airQuality,
    bool? flameDetected,
    int? riskLevel,
    int? alertLevel,
    String? status,
    DateTime? timestamp,
  }) {
    return SensorData(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      gasLevel: gasLevel ?? this.gasLevel,
      airQuality: airQuality ?? this.airQuality,
      flameDetected: flameDetected ?? this.flameDetected,
      riskLevel: riskLevel ?? this.riskLevel,
      alertLevel: alertLevel ?? this.alertLevel,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
    );
  }
  
  /// Retorna AlertLevel enum
  AlertLevel get alertLevelEnum => AlertLevel.fromInt(alertLevel);
  
  /// Verifica se está em situaçÀo de emergência
  bool get isEmergency => alertLevel >= 3;
  
  /// Verifica se está em situaçÀo grave
  bool get isSevere => alertLevel >= 2;
  
  /// Verifica se está normal
  bool get isNormal => alertLevel == 0;
  
  /// Retorna temperatura formatada
  String get temperatureFormatted => '${temperature.toStringAsFixed(1)}°C';
  
  /// Retorna umidade formatada
  String get humidityFormatted => '${humidity.toStringAsFixed(1)}%';
  
  /// Retorna data formatada
  String get dateFormatted {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    
    if (diff.inSeconds < 60) {
      return 'Agora';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}min atrás';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h atrás';
    } else {
      return '${diff.inDays}d atrás';
    }
  }
  
  @override
  String toString() {
    return 'SensorData(temp: $temperature°C, gas: $gasLevel, alert: $alertLevel)';
  }
}

/// ============================================================================
/// DEVICE MODEL
/// ============================================================================
/// Modelo de dados do dispositivo ESP32

class DeviceModel {
  final String id;
  final String name;
  final String location;
  final bool isOnline;
  final DateTime lastUpdate;
  final bool alarmEnabled;
  
  DeviceModel({
    required this.id,
    required this.name,
    required this.location,
    required this.isOnline,
    required this.lastUpdate,
    this.alarmEnabled = true,
  });
  
  factory DeviceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return DeviceModel(
      id: doc.id,
      name: data['name'] ?? 'Dispositivo IoT',
      location: data['location'] ?? 'NÀo especificado',
      isOnline: data['isOnline'] ?? false,
      lastUpdate: SensorData._parseTimestamp(data['lastUpdate']),
      alarmEnabled: data['alarmEnabled'] ?? true,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'isOnline': isOnline,
      'lastUpdate': Timestamp.fromDate(lastUpdate),
      'alarmEnabled': alarmEnabled,
    };
  }
  
  /// Retorna status de conexÀo
  ConnectionStatus get connectionStatus {
    final diff = DateTime.now().difference(lastUpdate);
    
    if (diff.inSeconds < 30) {
      return ConnectionStatus.connected;
    } else {
      return ConnectionStatus.disconnected;
    }
  }
  
  DeviceModel copyWith({
    String? id,
    String? name,
    String? location,
    bool? isOnline,
    DateTime? lastUpdate,
    bool? alarmEnabled,
  }) {
    return DeviceModel(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      isOnline: isOnline ?? this.isOnline,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      alarmEnabled: alarmEnabled ?? this.alarmEnabled,
    );
  }
}

/// ============================================================================
/// SENSOR READING (para gráficos)
/// ============================================================================
/// Modelo simplificado para exibir no gráfico

class SensorReading {
  final DateTime timestamp;
  final double value;
  final SensorType type;
  
  SensorReading({
    required this.timestamp,
    required this.value,
    required this.type,
  });
  
  factory SensorReading.fromSensorData(SensorData data, SensorType type) {
    double value = 0;
    
    switch (type) {
      case SensorType.gas:
        value = data.gasLevel.toDouble();
        break;
      case SensorType.air:
        value = data.airQuality.toDouble();
        break;
      case SensorType.temperature:
        value = data.temperature;
        break;
      case SensorType.humidity:
        value = data.humidity;
        break;
      case SensorType.flame:
        value = data.flameDetected ? 1.0 : 0.0;
        break;
    }
    
    return SensorReading(
      timestamp: data.timestamp,
      value: value,
      type: type,
    );
  }
}


