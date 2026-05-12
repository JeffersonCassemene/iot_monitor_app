import 'package:flutter/foundation.dart';
import '../models/sensor_model.dart';
import '../services/firebase_service.dart';
import '../core/constants.dart';

/// ============================================================================
/// SENSOR CONTROLLER
/// ============================================================================
/// Gerencia estado dos sensores e comunicaçÀo com Firebase

class SensorController extends ChangeNotifier {
  // Services
  final FirebaseService _firebaseService = FirebaseService();

  // Estado
  SensorData? _currentData;
  DeviceModel? _device;
  List<SensorReading> _history = [];
  bool _isLoading = false;
  String? _error;
  
  // ID do dispositivo atual
  String _deviceId = AppConstants.defaultDeviceId;

  // ============================= GETTERS =============================

  SensorData? get currentData => _currentData;
  DeviceModel? get device => _device;
  List<SensorReading> get history => _history;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get deviceId => _deviceId;

  // Dados dos sensores individuais
  double get temperature => _currentData?.temperature ?? 0;
  double get humidity => _currentData?.humidity ?? 0;
  int get gasLevel => _currentData?.gasLevel ?? 0;
  int get airQuality => _currentData?.airQuality ?? 0;
  bool get flameDetected => _currentData?.flameDetected ?? false;
  int get alertLevel => _currentData?.alertLevel ?? 0;
  String get status => _currentData?.status ?? 'DESCONHECIDO';

  // Status do dispositivo
  bool get isOnline => _device?.isOnline ?? false;
  bool get alarmEnabled => _device?.alarmEnabled ?? true;
  ConnectionStatus get connectionStatus =>
      _device?.connectionStatus ?? ConnectionStatus.disconnected;

  // Verificações de estado
  bool get isEmergency => _currentData?.isEmergency ?? false;
  bool get isSevere => _currentData?.isSevere ?? false;
  bool get isNormal => _currentData?.isNormal ?? true;
  bool get hasData => _currentData != null;

  // ============================= INICIALIZAÇÀO =============================

  /// Inicializa o controller e conecta ao Firebase
  Future<void> initialize({String? deviceId}) async {
    if (deviceId != null) {
      _deviceId = deviceId;
    }

    setLoading(true);
    clearError();

    try {
      // Carrega dados iniciais
      await loadCurrentData();
      await loadDeviceInfo();

      // Inicia listeners em tempo real
      _startRealtimeListeners();

      // ignore: avoid_print
      print('✅ SensorController inicializado');
    } catch (e) {
      setError('Erro ao inicializar: $e');
      // ignore: avoid_print
      print('❌ Erro ao inicializar SensorController: $e');
    } finally {
      setLoading(false);
    }
  }

  // ============================= CARREGAMENTO DE DADOS =============================

  /// Carrega dados atuais do sensor
  Future<void> loadCurrentData() async {
    try {
      final data = await _firebaseService.getLatestSensorData(_deviceId);
      
      if (data != null) {
        _currentData = data;
        notifyListeners();
      }
    } catch (e) {
      setError('Erro ao carregar dados: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar dados do sensor: $e');
    }
  }

  /// Carrega informações do dispositivo
  Future<void> loadDeviceInfo() async {
    try {
      final device = await _firebaseService.getDevice(_deviceId);
      
      if (device != null) {
        _device = device;
        notifyListeners();
      }
    } catch (e) {
      setError('Erro ao carregar dispositivo: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar dispositivo: $e');
    }
  }

  /// Carrega histórico de leituras
  Future<void> loadHistory({
    int hours = 24,
    SensorType? type,
  }) async {
    setLoading(true);
    clearError();

    try {
      final historyData = await _firebaseService.getSensorHistory(
        deviceId: _deviceId,
        limitHours: hours,
      );

      if (type != null) {
        // Converte para SensorReading do tipo específico
        _history = historyData
            .map((data) => SensorReading.fromSensorData(data, type))
            .toList();
      } else {
        // Se nÀo especificar tipo, usa temperatura por padrÀo
        _history = historyData
            .map((data) => SensorReading.fromSensorData(data, SensorType.temperature))
            .toList();
      }

      notifyListeners();
      // ignore: avoid_print
      print('✅ Histórico carregado: ${_history.length} leituras');
    } catch (e) {
      setError('Erro ao carregar histórico: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar histórico: $e');
    } finally {
      setLoading(false);
    }
  }

  // ============================= REAL-TIME LISTENERS =============================

  /// Inicia listeners em tempo real
  void _startRealtimeListeners() {
    // Listener para dados do sensor
    _firebaseService.getSensorDataStream(_deviceId).listen(
      (data) {
        if (data != null) {
          _currentData = data;
          notifyListeners();
        }
      },
      onError: (error) {
        setError('Erro no stream de dados: $error');
        // ignore: avoid_print
        print('❌ Erro no stream de dados: $error');
      },
    );

    // Listener para status do dispositivo
    _firebaseService.getDeviceStream(_deviceId).listen(
      (device) {
        if (device != null) {
          _device = device;
          notifyListeners();
        }
      },
      onError: (error) {
        setError('Erro no stream do dispositivo: $error');
        // ignore: avoid_print
        print('❌ Erro no stream do dispositivo: $error');
      },
    );

    // ignore: avoid_print
    print('✅ Listeners em tempo real iniciados');
  }

  // ============================= CONTROLE DO ALARME =============================

  /// Ativa/desativa alarme
  Future<bool> toggleAlarm() async {
    if (_device == null) return false;

    final newState = !_device!.alarmEnabled;

    try {
      final success = await _firebaseService.toggleAlarm(_deviceId, newState);

      if (success) {
        _device = _device!.copyWith(alarmEnabled: newState);
        notifyListeners();
        // ignore: avoid_print
        print('✅ Alarme ${newState ? "ativado" : "desativado"}');
      }

      return success;
    } catch (e) {
      setError('Erro ao alterar alarme: $e');
      // ignore: avoid_print
      print('❌ Erro ao alterar alarme: $e');
      return false;
    }
  }

  /// Ativa alarme
  Future<bool> enableAlarm() async {
    if (_device?.alarmEnabled ?? false) return true;
    return await toggleAlarm();
  }

  /// Desativa alarme
  Future<bool> disableAlarm() async {
    if (!(_device?.alarmEnabled ?? true)) return true;
    return await toggleAlarm();
  }

  // ============================= ATUALIZAÇÀO MANUAL =============================

  /// Força atualizaçÀo dos dados
  Future<void> refresh() async {
    setLoading(true);
    clearError();

    try {
      await Future.wait([
        loadCurrentData(),
        loadDeviceInfo(),
      ]);

      // ignore: avoid_print
      print('✅ Dados atualizados manualmente');
    } catch (e) {
      setError('Erro ao atualizar: $e');
      // ignore: avoid_print
      print('❌ Erro ao atualizar dados: $e');
    } finally {
      setLoading(false);
    }
  }

  // ============================= HELPERS =============================

  /// Define estado de loading
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Define erro
  void setError(String message) {
    _error = message;
    notifyListeners();
  }

  /// Limpa erro
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Altera ID do dispositivo
  Future<void> setDeviceId(String newDeviceId) async {
    if (newDeviceId == _deviceId) return;

    _deviceId = newDeviceId;
    _currentData = null;
    _device = null;
    _history.clear();

    // Reinicializa com novo ID
    await initialize();
  }

  // ============================= FORMATAÇÀO =============================

  /// Retorna temperatura formatada
  String get temperatureFormatted => _currentData?.temperatureFormatted ?? '--°C';

  /// Retorna umidade formatada
  String get humidityFormatted => _currentData?.humidityFormatted ?? '--%';

  /// Retorna nível de gás formatado
  String get gasLevelFormatted => '${gasLevel} ppm';

  /// Retorna qualidade do ar formatada
  String get airQualityFormatted => '${airQuality} ppm';

  /// Retorna última atualizaçÀo
  String get lastUpdate => _currentData?.dateFormatted ?? '--';

  // ============================= CÁLCULOS =============================

  /// Retorna percentual de risco do gás (0-100)
  double get gasRiskPercentage {
    if (gasLevel <= AppConstants.gasNormalMax) return 0;
    if (gasLevel >= 1000) return 100;
    return ((gasLevel - AppConstants.gasNormalMax) / (1000 - AppConstants.gasNormalMax)) * 100;
  }

  /// Retorna percentual de risco do ar (0-100)
  double get airRiskPercentage {
    if (airQuality <= AppConstants.airNormalMax) return 0;
    if (airQuality >= 1000) return 100;
    return ((airQuality - AppConstants.airNormalMax) / (1000 - AppConstants.airNormalMax)) * 100;
  }

  /// Retorna percentual de temperatura (0-100)
  double get temperaturePercentage {
    if (temperature <= AppConstants.tempNormalMax) return 0;
    if (temperature >= 60) return 100;
    return ((temperature - AppConstants.tempNormalMax) / (60 - AppConstants.tempNormalMax)) * 100;
  }

  // ============================= LIMPEZA =============================

  @override
  void dispose() {
    // Cleanup se necessário
    super.dispose();
  }
}


