import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sensor_model.dart';
import '../models/alert_model.dart';
import '../core/constants.dart';

/// ============================================================================
/// FIREBASE SERVICE
/// ============================================================================
/// Gerencia toda comunicaçÀo com Firebase Firestore em tempo real

class FirebaseService {
  // Singleton pattern
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  // Instncia do Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================= SENSOR DATA =============================

  /// Stream de dados dos sensores em tempo real
  /// Retorna atualizações automáticas quando ESP32 envia novos dados
  Stream<SensorData?> getSensorDataStream(String deviceId) {
    return _firestore
        .collection(AppConstants.sensorDataCollection)
        .doc(deviceId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;
      return SensorData.fromFirestore(snapshot);
    }).handleError((error) {
      // ignore: avoid_print
      print('❌ Erro ao obter stream de dados: $error');
      return null;
    });
  }

  /// Obtém última leitura dos sensores (single read)
  Future<SensorData?> getLatestSensorData(String deviceId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.sensorDataCollection)
          .doc(deviceId)
          .get();

      if (!doc.exists) {
        // ignore: avoid_print
        print('⚠️ Documento de sensor nÀo encontrado para: $deviceId');
        return null;
      }

      return SensorData.fromFirestore(doc);
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter dados do sensor: $e');
      return null;
    }
  }

  /// Atualiza dados dos sensores (usado pelo ESP32)
  Future<bool> updateSensorData(String deviceId, SensorData data) async {
    try {
      await _firestore
          .collection(AppConstants.sensorDataCollection)
          .doc(deviceId)
          .set(data.toMap(), SetOptions(merge: true));

      // ignore: avoid_print
      print('✅ Dados do sensor atualizados');
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao atualizar dados do sensor: $e');
      return false;
    }
  }

  // ============================= HISTÓRICO =============================

  /// Obtém histórico de leituras (últimas 24h, 7 dias, etc)
  Future<List<SensorData>> getSensorHistory({
    required String deviceId,
    int limitHours = 24,
    int limit = 100,
  }) async {
    try {
      final cutoffTime = DateTime.now().subtract(Duration(hours: limitHours));

      final querySnapshot = await _firestore
          .collection(AppConstants.historyCollection)
          .where('deviceId', isEqualTo: deviceId)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(cutoffTime))
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => SensorData.fromFirestore(doc))
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter histórico: $e');
      return [];
    }
  }

  /// Salva leitura no histórico
  Future<void> saveSensorToHistory(SensorData data) async {
    try {
      await _firestore
          .collection(AppConstants.historyCollection)
          .add(data.toMap());

      // ignore: avoid_print
      print('✅ Leitura salva no histórico');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao salvar no histórico: $e');
    }
  }

  // ============================= DEVICE =============================

  /// Stream do status do dispositivo
  Stream<DeviceModel?> getDeviceStream(String deviceId) {
    return _firestore
        .collection(AppConstants.devicesCollection)
        .doc(deviceId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;
      return DeviceModel.fromFirestore(snapshot);
    }).handleError((error) {
      // ignore: avoid_print
      print('❌ Erro ao obter stream do dispositivo: $error');
      return null;
    });
  }

  /// Obtém informações do dispositivo
  Future<DeviceModel?> getDevice(String deviceId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.devicesCollection)
          .doc(deviceId)
          .get();

      if (!doc.exists) {
        // ignore: avoid_print
        print('⚠️ Dispositivo nÀo encontrado: $deviceId');
        return null;
      }

      return DeviceModel.fromFirestore(doc);
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter dispositivo: $e');
      return null;
    }
  }

  /// Atualiza status do dispositivo
  Future<void> updateDeviceStatus({
    required String deviceId,
    bool? isOnline,
    bool? alarmEnabled,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'lastUpdate': FieldValue.serverTimestamp(),
      };

      if (isOnline != null) updates['isOnline'] = isOnline;
      if (alarmEnabled != null) updates['alarmEnabled'] = alarmEnabled;

      await _firestore
          .collection(AppConstants.devicesCollection)
          .doc(deviceId)
          .update(updates);

      // ignore: avoid_print
      print('✅ Status do dispositivo atualizado');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao atualizar status do dispositivo: $e');
    }
  }

  /// Ativa/desativa alarme remotamente
  Future<bool> toggleAlarm(String deviceId, bool enabled) async {
    try {
      await _firestore
          .collection(AppConstants.devicesCollection)
          .doc(deviceId)
          .update({'alarmEnabled': enabled});

      // ignore: avoid_print
      print('✅ Alarme ${enabled ? "ativado" : "desativado"}');
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao alterar alarme: $e');
      return false;
    }
  }

  // ============================= ALERTAS =============================

  /// Stream de alertas ativos
  Stream<List<AlertModel>> getActiveAlertsStream(String deviceId) {
    return _firestore
        .collection(AppConstants.alertsCollection)
        .where('deviceId', isEqualTo: deviceId)
        .where('resolved', isEqualTo: false)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AlertModel.fromFirestore(doc))
          .toList();
    }).handleError((error) {
      // ignore: avoid_print
      print('❌ Erro ao obter alertas ativos: $error');
      return <AlertModel>[];
    });
  }

  /// Obtém todos os alertas (com filtros)
  Future<List<AlertModel>> getAlerts({
    required String deviceId,
    bool? resolved,
    AlertLevel? level,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
  }) async {
    try {
      Query query = _firestore
          .collection(AppConstants.alertsCollection)
          .where('deviceId', isEqualTo: deviceId);

      // Filtros opcionais
      if (resolved != null) {
        query = query.where('resolved', isEqualTo: resolved);
      }

      if (level != null) {
        query = query.where('level', isEqualTo: level.value);
      }

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      query = query.orderBy('timestamp', descending: true).limit(limit);

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => AlertModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter alertas: $e');
      return [];
    }
  }

  /// Cria novo alerta
  Future<String?> createAlert(AlertModel alert) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.alertsCollection)
          .add(alert.toMap());

      // ignore: avoid_print
      print('✅ Alerta criado: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao criar alerta: $e');
      return null;
    }
  }

  /// Resolve alerta
  Future<bool> resolveAlert(String alertId) async {
    try {
      await _firestore
          .collection(AppConstants.alertsCollection)
          .doc(alertId)
          .update({
        'resolved': true,
        'resolvedAt': FieldValue.serverTimestamp(),
      });

      // ignore: avoid_print
      print('✅ Alerta resolvido: $alertId');
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao resolver alerta: $e');
      return false;
    }
  }

  /// Resolve todos os alertas ativos
  Future<int> resolveAllActiveAlerts(String deviceId) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.alertsCollection)
          .where('deviceId', isEqualTo: deviceId)
          .where('resolved', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {
          'resolved': true,
          'resolvedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      // ignore: avoid_print
      print('✅ ${snapshot.docs.length} alertas resolvidos');
      return snapshot.docs.length;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao resolver alertas: $e');
      return 0;
    }
  }

  // ============================= ESTATÍSTICAS =============================

  /// Obtém estatísticas dos alertas
  Future<StatisticsModel> getAlertStatistics(String deviceId) async {
    try {
      final alerts = await getAlerts(
        deviceId: deviceId,
        limit: AppConstants.historyLimit,
      );

      return StatisticsModel.fromAlerts(alerts);
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter estatísticas: $e');
      return StatisticsModel(
        totalAlerts: 0,
        activeAlerts: 0,
        resolvedAlerts: 0,
        emergencyCount: 0,
        severeCount: 0,
        moderateCount: 0,
      );
    }
  }

  // ============================= CONFIGURAÇÕES DE USUÁRIO =============================

  /// Salva número de emergência
  Future<void> saveEmergencyNumber({
    required String userId,
    required String number,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set({
        'emergencyNumber': number,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // ignore: avoid_print
      print('✅ Número de emergência salvo');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao salvar número de emergência: $e');
    }
  }

  /// Obtém configurações do usuário
  Future<Map<String, dynamic>?> getUserSettings(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!doc.exists) return null;

      return doc.data();
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao obter configurações do usuário: $e');
      return null;
    }
  }

  /// Atualiza configurações do usuário
  Future<void> updateUserSettings({
    required String userId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set({
        ...settings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // ignore: avoid_print
      print('✅ Configurações atualizadas');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao atualizar configurações: $e');
    }
  }

  // ============================= BATCH OPERATIONS =============================

  /// Limpa histórico antigo (manutençÀo)
  Future<int> cleanOldHistory({
    required String deviceId,
    int daysToKeep = 30,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));

      final snapshot = await _firestore
          .collection(AppConstants.historyCollection)
          .where('deviceId', isEqualTo: deviceId)
          .where('timestamp', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      final batch = _firestore.batch();
      
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      // ignore: avoid_print
      print('✅ ${snapshot.docs.length} registros antigos removidos');
      return snapshot.docs.length;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro ao limpar histórico: $e');
      return 0;
    }
  }

  // ============================= REALTIME LISTENERS =============================

  /// Listener para detectar mudanças críticas e disparar ações
  Stream<bool> getEmergencyStatusStream(String deviceId) {
    return _firestore
        .collection(AppConstants.sensorDataCollection)
        .doc(deviceId)
        .snapshots()
        .map<bool>((snapshot) {  // ✅ CORRIGIDO: Cast explícito <bool>
      if (!snapshot.exists) return false;

      final data = snapshot.data() as Map<String, dynamic>;
      final alertLevel = data['nivelAlerta'] ?? 0;

      return alertLevel >= 3; // Emergência
    }).handleError((error) {
      // ignore: avoid_print
      print('❌ Erro ao monitorar emergência: $error');
      return false;
    });
  }

  // ============================= TESTE DE CONEXÀO =============================

  /// Testa conexÀo com Firebase
  Future<bool> testConnection() async {
    try {
      await _firestore
          .collection('_test')
          .doc('connection')
          .set({'timestamp': FieldValue.serverTimestamp()});

      // ignore: avoid_print
      print('✅ ConexÀo com Firebase OK');
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Erro na conexÀo com Firebase: $e');
      return false;
    }
  }

  // ============================= DISPOSE =============================

  /// Limpa recursos (se necessário)
  void dispose() {
    // Cleanup se necessário
  }
}


