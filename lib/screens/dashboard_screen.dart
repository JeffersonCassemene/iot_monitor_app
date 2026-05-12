import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../design_system/app_colors.dart';
import 'settings_screen.dart';
import 'alert_screen.dart';
import 'history_screen.dart';
import 'stats_screen.dart';
import 'dart:async';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _database = FirebaseDatabase.instance;
  Map<String, dynamic>? sensorData;
  bool isLoading = true;
  bool isOnline = false;
  StreamSubscription? _subscription;
  Timer? _statusCheckTimer;

  @override
  void initState() {
    super.initState();
    _listenToSensorData();
    _startStatusCheckTimer();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _statusCheckTimer?.cancel();
    super.dispose();
  }

  void _startStatusCheckTimer() {
    _statusCheckTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _checkOnlineStatus();
    });
  }

  int _calcularNivelAlerta() {
    if (sensorData == null) return 0;
    final chamaDetectada = sensorData!['chamaDetectada'] == true;
    final gas = sensorData!['nivelGas'] ?? 0;
    final temperatura = sensorData!['temperatura'] ?? 0.0;
    final qualidadeAr = sensorData!['qualidadeAr'] ?? 0;
    if (chamaDetectada || gas >= 800 || temperatura >= 50 || qualidadeAr >= 600) {
      return 2; // CRITICO
    } else if (gas >= 400 || temperatura >= 35 || qualidadeAr >= 300) {
      return 1; // MODERADO
    }
    return 0; // NORMAL
  }

  void _checkOnlineStatus() {
    if (sensorData != null && sensorData!['timestamp'] != null) {
      try {
        final timestamp = sensorData!['timestamp'].toString();
        final dataHora = DateTime.parse(timestamp);
        final agora = DateTime.now();
        final diferenca = agora.difference(dataHora);
        final wasOnline = isOnline;
        isOnline = diferenca.inSeconds < 30;
        if (wasOnline != isOnline && mounted) {
          setState(() {});
          print('Status: ${isOnline ? "ONLINE" : "OFFLINE"}');
        }
      } catch (e) {
        print('Erro timestamp: $e');
      }
    }
  }

  void _listenToSensorData() {
    _subscription = _database.ref('sensor_data/device_001').onValue.listen((event) {
      if (mounted) {
        setState(() {
          if (event.snapshot.value != null) {
            sensorData = Map<String, dynamic>.from(event.snapshot.value as Map);
            _checkOnlineStatus();
          } else {
            sensorData = null;
            isOnline = false;
          }
          isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('IoT Monitor'),
        backgroundColor: AppColors.backgroundDark,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AlertScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(alarmeSonoroAtivo: true, onAlarmeSonoroChanged: (v) {})));
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => isLoading = true);
          await Future.delayed(const Duration(seconds: 1));
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStatusCard(),
              const SizedBox(height: 16),
              if (_calcularNivelAlerta() > 0) _buildAlertBanner(_calcularNivelAlerta()),
              if (_calcularNivelAlerta() > 0) const SizedBox(height: 16),
              const Text('Sensores', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              if (isLoading)
                const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
              else if (sensorData != null)
                Column(
                  children: [
                    _buildSensorCard('Temperatura', '${sensorData!['temperatura']?.toStringAsFixed(1) ?? '--'}C', Icons.thermostat, AppColors.temperature),
                    const SizedBox(height: 12),
                    _buildSensorCard('Umidade', '${sensorData!['umidade']?.toStringAsFixed(0) ?? '--'}%', Icons.water_drop, AppColors.humidity),
                    const SizedBox(height: 12),
                    _buildSensorCard('Gas', '${sensorData!['nivelGas'] ?? '--'} ppm', Icons.air, AppColors.gas),
                    const SizedBox(height: 12),
                    _buildSensorCard('Qualidade do Ar', '${sensorData!['qualidadeAr'] ?? '--'}', Icons.air_outlined, AppColors.info),
                  ],
                )
              else
                _buildNoDataCard(),
              const SizedBox(height: 24),
              if (sensorData != null && sensorData!['timestamp'] != null)
                Center(
                  child: Text(
                    'Ultima atualizacao: ${_formatTimestamp(sensorData!['timestamp'])}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAlertBanner(int nivel) {
    final color = nivel == 2 ? AppColors.error : Colors.orange;
    final titulo = nivel == 2 ? 'EMERGENCIA' : 'ALERTA MODERADO';
    String mensagem = '';
    
    if (sensorData!['chamaDetectada'] == true) {
      mensagem = 'CHAMA DETECTADA! Verifique o ambiente imediatamente.';
    } else if ((sensorData!['nivelGas'] ?? 0) >= 800) {
      mensagem = 'Nivel de gas CRITICO: ${sensorData!['nivelGas']} ppm';
    } else if ((sensorData!['temperatura'] ?? 0) >= 50) {
      mensagem = 'Temperatura CRITICA: ${sensorData!['temperatura']}C';
    } else if ((sensorData!['nivelGas'] ?? 0) >= 400) {
      mensagem = 'Nivel de gas elevado: ${sensorData!['nivelGas']} ppm';
    } else if ((sensorData!['temperatura'] ?? 0) >= 35) {
      mensagem = 'Temperatura elevada: ${sensorData!['temperatura']}C';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, size: 32, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 4),
                Text(mensagem, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOnline ? [AppColors.success.withOpacity(0.8), AppColors.success] : [AppColors.cardBackground, AppColors.cardBackground],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isOnline ? AppColors.success : AppColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isOnline ? Icons.check_circle : Icons.offline_bolt, size: 32, color: isOnline ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isOnline ? 'SISTEMA ONLINE' : 'OFFLINE', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isOnline ? Colors.white : AppColors.textSecondary)),
                    Text(isOnline ? 'ESP32 Conectado' : 'Aguardando ESP32', style: TextStyle(fontSize: 14, color: isOnline ? Colors.white70 : AppColors.textTertiary)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: isOnline ? Colors.white.withOpacity(0.2) : AppColors.error.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                child: Text(isOnline ? 'Online' : 'Offline', style: TextStyle(color: isOnline ? Colors.white : AppColors.error, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isOnline ? 'Sistema operando normalmente.' : 'Aguardando conexao com ESP32.',
            style: TextStyle(fontSize: 13, color: isOnline ? Colors.white70 : AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 32, color: color)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataCard() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        children: [
          Icon(Icons.cloud_off, size: 64, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          const Text('Aguardando ESP32', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          const Text('Conecte o ESP32 ao Wi-Fi', style: TextStyle(fontSize: 14, color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(color: AppColors.cardBackground, border: const Border(top: BorderSide(color: AppColors.border, width: 1))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.dashboard, 'Dashboard', true, null),
            _buildNavItem(Icons.warning_amber, 'Alertas', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlertScreen()))),
            _buildNavItem(Icons.history, 'Historico', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
            _buildNavItem(Icons.bar_chart, 'Stats', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()))),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isActive, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? AppColors.primary : AppColors.textSecondary, size: 28),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: isActive ? AppColors.primary : AppColors.textSecondary, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    try {
      final date = DateTime.parse(timestamp.toString());
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inSeconds < 60) return '${diff.inSeconds}s atras';
      if (diff.inMinutes < 60) return '${diff.inMinutes}min atras';
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp.toString();
    }
  }
}




