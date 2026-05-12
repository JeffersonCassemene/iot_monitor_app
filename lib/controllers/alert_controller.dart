import 'package:flutter/foundation.dart';
import '../models/alert_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../core/constants.dart';

/// ============================================================================
/// ALERT CONTROLLER
/// ============================================================================
/// Gerencia estado dos alertas e notificações

class AlertController extends ChangeNotifier {
  // Services
  final FirebaseService _firebaseService = FirebaseService();
  final NotificationService _notificationService = NotificationService();

  // Estado
  List<AlertModel> _activeAlerts = [];
  List<AlertModel> _allAlerts = [];
  StatisticsModel? _statistics;
  bool _isLoading = false;
  String? _error;
  bool _isEmergencyMode = false;

  // ID do dispositivo atual
  String _deviceId = AppConstants.defaultDeviceId;

  // ============================= GETTERS =============================

  List<AlertModel> get activeAlerts => _activeAlerts;
  List<AlertModel> get allAlerts => _allAlerts;
  StatisticsModel? get statistics => _statistics;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmergencyMode => _isEmergencyMode;
  String get deviceId => _deviceId;

  // Contadores
  int get activeAlertsCount => _activeAlerts.length;
  int get totalAlertsCount => _allAlerts.length;
  bool get hasActiveAlerts => _activeAlerts.isNotEmpty;

  // Alertas por nível
  List<AlertModel> get emergencyAlerts =>
      _activeAlerts.where((a) => a.level == AlertLevel.emergency).toList();
  List<AlertModel> get severeAlerts =>
      _activeAlerts.where((a) => a.level == AlertLevel.severe).toList();
  List<AlertModel> get moderateAlerts =>
      _activeAlerts.where((a) => a.level == AlertLevel.moderate).toList();

  bool get hasEmergency => emergencyAlerts.isNotEmpty;
  bool get hasSevere => severeAlerts.isNotEmpty;

  // ============================= INICIALIZAÇÀO =============================

  /// Inicializa o controller
  Future<void> initialize({String? deviceId}) async {
    if (deviceId != null) {
      _deviceId = deviceId;
    }

    setLoading(true);
    clearError();

    try {
      // Carrega alertas ativos
      await loadActiveAlerts();

      // Carrega todos os alertas
      await loadAllAlerts();

      // Carrega estatísticas
      await loadStatistics();

      // Inicia listeners em tempo real
      _startRealtimeListeners();

      // ignore: avoid_print
      print('✅ AlertController inicializado');
    } catch (e) {
      setError('Erro ao inicializar alertas: $e');
      // ignore: avoid_print
      print('❌ Erro ao inicializar AlertController: $e');
    } finally {
      setLoading(false);
    }
  }

  // ============================= CARREGAMENTO DE DADOS =============================

  /// Carrega alertas ativos
  Future<void> loadActiveAlerts() async {
    try {
      final alerts = await _firebaseService.getAlerts(
        deviceId: _deviceId,
        resolved: false,
      );

      _activeAlerts = alerts;
      _checkEmergencyMode();
      notifyListeners();

      // ignore: avoid_print
      print('✅ ${_activeAlerts.length} alertas ativos carregados');
    } catch (e) {
      setError('Erro ao carregar alertas ativos: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar alertas ativos: $e');
    }
  }

  /// Carrega todos os alertas
  Future<void> loadAllAlerts({int limit = 50}) async {
    try {
      final alerts = await _firebaseService.getAlerts(
        deviceId: _deviceId,
        limit: limit,
      );

      _allAlerts = alerts;
      notifyListeners();

      // ignore: avoid_print
      print('✅ ${_allAlerts.length} alertas carregados');
    } catch (e) {
      setError('Erro ao carregar alertas: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar alertas: $e');
    }
  }

  /// Carrega estatísticas
  Future<void> loadStatistics() async {
    try {
      _statistics = await _firebaseService.getAlertStatistics(_deviceId);
      notifyListeners();

      // ignore: avoid_print
      print('✅ Estatísticas carregadas');
    } catch (e) {
      setError('Erro ao carregar estatísticas: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar estatísticas: $e');
    }
  }

  /// Carrega alertas com filtros
  Future<List<AlertModel>> loadAlertsWithFilter({
    bool? resolved,
    AlertLevel? level,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      return await _firebaseService.getAlerts(
        deviceId: _deviceId,
        resolved: resolved,
        level: level,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      setError('Erro ao carregar alertas filtrados: $e');
      // ignore: avoid_print
      print('❌ Erro ao carregar alertas filtrados: $e');
      return [];
    }
  }

  // ============================= REAL-TIME LISTENERS =============================

  /// Inicia listeners em tempo real
  void _startRealtimeListeners() {
    // Listener para alertas ativos
    _firebaseService.getActiveAlertsStream(_deviceId).listen(
      (alerts) {
        _activeAlerts = alerts;
        _checkEmergencyMode();
        notifyListeners();

        // Mostra notificaçÀo para novos alertas
        _checkForNewAlerts(alerts);
      },
      onError: (error) {
        setError('Erro no stream de alertas: $error');
        // ignore: avoid_print
        print('❌ Erro no stream de alertas: $error');
      },
    );

    // Listener para status de emergência
    _firebaseService.getEmergencyStatusStream(_deviceId).listen(
      (isEmergency) {
        if (isEmergency && !_isEmergencyMode) {
          _handleEmergency();
        } else if (!isEmergency && _isEmergencyMode) {
          _exitEmergencyMode();
        }
      },
      onError: (error) {
        // ignore: avoid_print
        print('❌ Erro no stream de emergência: $error');
      },
    );

    // ignore: avoid_print
    print('✅ Listeners de alertas iniciados');
  }

  /// Verifica novos alertas e mostra notificaçÀo
  void _checkForNewAlerts(List<AlertModel> newAlerts) {
    for (var alert in newAlerts) {
      // Verifica se é um alerta novo (criado nos últimos 5 segundos)
      final diff = DateTime.now().difference(alert.timestamp);
      if (diff.inSeconds < 5) {
        // Mostra notificaçÀo
        if (alert.level == AlertLevel.emergency) {
          _notificationService.showEmergencyNotification(alert);
        } else {
          _notificationService.showAlertNotification(alert);
        }
      }
    }
  }

  // ============================= GERENCIAMENTO DE ALERTAS =============================

  /// Cria novo alerta
  Future<String?> createAlert({
    required AlertType type,
    required AlertLevel level,
    required String title,
    required String message,
    Map<String, dynamic>? sensorData,
  }) async {
    try {
      final alert = AlertModel(
        id: '', // Será gerado pelo Firebase
        deviceId: _deviceId,
        type: type,
        level: level,
        title: title,
        message: message,
        timestamp: DateTime.now(),
        sensorData: sensorData,
      );

      final alertId = await _firebaseService.createAlert(alert);

      if (alertId != null) {
        // Recarrega alertas
        await loadActiveAlerts();
        // ignore: avoid_print
        print('✅ Alerta criado: $alertId');
      }

      return alertId;
    } catch (e) {
      setError('Erro ao criar alerta: $e');
      // ignore: avoid_print
      print('❌ Erro ao criar alerta: $e');
      return null;
    }
  }

  /// Resolve um alerta
  Future<bool> resolveAlert(String alertId) async {
    try {
      final success = await _firebaseService.resolveAlert(alertId);

      if (success) {
        // Atualiza lista local
        _activeAlerts.removeWhere((a) => a.id == alertId);
        _checkEmergencyMode();
        notifyListeners();

        // Recarrega estatísticas
        await loadStatistics();

        // ignore: avoid_print
        print('✅ Alerta resolvido: $alertId');
      }

      return success;
    } catch (e) {
      setError('Erro ao resolver alerta: $e');
      // ignore: avoid_print
      print('❌ Erro ao resolver alerta: $e');
      return false;
    }
  }

  /// Resolve todos os alertas ativos
  Future<int> resolveAllAlerts() async {
    try {
      final count = await _firebaseService.resolveAllActiveAlerts(_deviceId);

      if (count > 0) {
        _activeAlerts.clear();
        _exitEmergencyMode();
        notifyListeners();

        // Recarrega dados
        await Future.wait([
          loadAllAlerts(),
          loadStatistics(),
        ]);

        // ignore: avoid_print
        print('✅ $count alertas resolvidos');
      }

      return count;
    } catch (e) {
      setError('Erro ao resolver todos os alertas: $e');
      // ignore: avoid_print
      print('❌ Erro ao resolver todos os alertas: $e');
      return 0;
    }
  }

  // ============================= MODO DE EMERGÊNCIA =============================

  /// Verifica e ativa modo de emergência
  void _checkEmergencyMode() {
    final hasEmergencyAlert = _activeAlerts.any((a) => a.isEmergency);

    if (hasEmergencyAlert && !_isEmergencyMode) {
      _handleEmergency();
    } else if (!hasEmergencyAlert && _isEmergencyMode) {
      _exitEmergencyMode();
    }
  }

  /// Ativa modo de emergência
  void _handleEmergency() {
    _isEmergencyMode = true;
    notifyListeners();

    // ignore: avoid_print
    print('🚨 MODO DE EMERGÊNCIA ATIVADO!');

    // TODO: Adicionar ações de emergência:
    // - Tocar som de alarme contínuo
    // - VibraçÀo do celular
    // - Ligar automaticamente para número de emergência (opcional)
    // - Enviar SMS
  }

  /// Desativa modo de emergência
  void _exitEmergencyMode() {
    _isEmergencyMode = false;
    notifyListeners();

    // Cancela notificaçÀo de emergência
    _notificationService.cancelNotification(999999);

    // ignore: avoid_print
    print('✅ Modo de emergência desativado');
  }

  /// Força saída do modo de emergência (açÀo do usuário)
  void forceExitEmergencyMode() {
    _exitEmergencyMode();
  }

  // ============================= FILTROS E ORDENAÇÀO =============================

  /// Filtra alertas por tipo
  List<AlertModel> filterByType(AlertType type) {
    return _allAlerts.where((a) => a.type == type).toList();
  }

  /// Filtra alertas por nível
  List<AlertModel> filterByLevel(AlertLevel level) {
    return _allAlerts.where((a) => a.level == level).toList();
  }

  /// Filtra alertas por período
  List<AlertModel> filterByDate(DateTime start, DateTime end) {
    return _allAlerts.where((a) {
      return a.timestamp.isAfter(start) && a.timestamp.isBefore(end);
    }).toList();
  }

  /// Alertas de hoje
  List<AlertModel> get todayAlerts {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return filterByDate(startOfDay, endOfDay);
  }

  /// Alertas da última semana
  List<AlertModel> get weekAlerts {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    return filterByDate(weekAgo, now);
  }

  // ============================= ATUALIZAÇÀO MANUAL =============================

  /// Força atualizaçÀo dos dados
  Future<void> refresh() async {
    setLoading(true);
    clearError();

    try {
      await Future.wait([
        loadActiveAlerts(),
        loadAllAlerts(),
        loadStatistics(),
      ]);

      // ignore: avoid_print
      print('✅ Alertas atualizados manualmente');
    } catch (e) {
      setError('Erro ao atualizar alertas: $e');
      // ignore: avoid_print
      print('❌ Erro ao atualizar alertas: $e');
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
    _activeAlerts.clear();
    _allAlerts.clear();
    _statistics = null;

    // Reinicializa com novo ID
    await initialize();
  }

  // ============================= LIMPEZA =============================

  @override
  void dispose() {
    // Cleanup se necessário
    super.dispose();
  }
}


