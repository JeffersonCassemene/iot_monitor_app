import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../design_system/app_colors.dart';
import 'settings_screen.dart';
import 'alert_screen.dart';
import 'history_screen.dart';
import 'stats_screen.dart';
import 'dart:async';

// ============================================================
// GAUGE PAINTER — medidor circular estilo painel
// ============================================================
class _GaugePainter extends CustomPainter {
  final double value; // 0.0 – 1.0
  final Color activeColor;
  final double strokeWidth;

  _GaugePainter({
    required this.value,
    required this.activeColor,
    this.strokeWidth = 9,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth * 2) / 2;
    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    // Track background
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Active value arc
    if (value > 0.005) {
      final gradient = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle * value.clamp(0.01, 1.0),
        colors: [activeColor.withOpacity(0.6), activeColor],
      );
      final arcRect = Rect.fromCircle(center: center, radius: radius);
      final valPaint = Paint()
        ..shader = gradient.createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        arcRect,
        startAngle,
        sweepAngle * value.clamp(0.01, 1.0),
        false,
        valPaint,
      );

      // Glow effect
      final glowPaint = Paint()
        ..color = activeColor.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawArc(
        arcRect,
        startAngle,
        sweepAngle * value.clamp(0.01, 1.0),
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.activeColor != activeColor;
}

// ============================================================
// MAIN SCREEN
// ============================================================
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final _database = FirebaseDatabase.instance;
  Map<String, dynamic>? sensorData;
  bool isLoading = true;
  bool isOnline = false;
  StreamSubscription? _subscription;
  Timer? _statusCheckTimer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _listenToSensorData();
    _statusCheckTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _checkOnlineStatus());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _statusCheckTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _checkOnlineStatus() {
    if (sensorData?['timestamp'] == null) return;
    try {
      final diff =
          DateTime.now().difference(DateTime.parse(sensorData!['timestamp'].toString()));
      final nowOnline = diff.inSeconds < 30;
      if (nowOnline != isOnline && mounted) setState(() => isOnline = nowOnline);
    } catch (_) {}
  }

  void _listenToSensorData() {
    _subscription = _database.ref('sensor_data/device_001').onValue.listen((event) {
      if (!mounted) return;
      setState(() {
        sensorData = event.snapshot.value != null
            ? Map<String, dynamic>.from(event.snapshot.value as Map)
            : null;
        isLoading = false;
        _checkOnlineStatus();
      });
    });
  }

  int get _alertLevel {
    if (sensorData == null) return 0;
    final flame = sensorData!['chamaDetectada'] == true;
    final gas = (sensorData!['nivelGas'] ?? 0) as num;
    final temp = (sensorData!['temperatura'] ?? 0) as num;
    final air = (sensorData!['qualidadeAr'] ?? 0) as num;
    if (flame || gas >= 800 || temp >= 50 || air >= 600) return 2;
    if (gas >= 400 || temp >= 35 || air >= 300) return 1;
    return 0;
  }

  double _gasPercent() => ((sensorData?['nivelGas'] ?? 0) as num).toDouble().clamp(0, 1000) / 1000;
  double _airPercent() => ((sensorData?['qualidadeAr'] ?? 0) as num).toDouble().clamp(0, 1000) / 1000;
  double _tempPercent() => ((sensorData?['temperatura'] ?? 0) as num).toDouble().clamp(0, 60) / 60;
  double _humPercent() => ((sensorData?['umidade'] ?? 0) as num).toDouble().clamp(0, 100) / 100;

  Color _gasColor() {
    final v = (sensorData?['nivelGas'] ?? 0) as num;
    if (v >= 800) return const Color(0xFFEF4444);
    if (v >= 400) return const Color(0xFFF59E0B);
    return const Color(0xFF10B981);
  }

  Color _airColor() {
    final v = (sensorData?['qualidadeAr'] ?? 0) as num;
    if (v >= 600) return const Color(0xFFEF4444);
    if (v >= 300) return const Color(0xFFF59E0B);
    return const Color(0xFF06B6D4);
  }

  Color _tempColor() {
    final v = (sensorData?['temperatura'] ?? 0) as num;
    if (v >= 50) return const Color(0xFFEF4444);
    if (v >= 35) return const Color(0xFFF59E0B);
    return const Color(0xFF6366F1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          // ── Animated background blobs ──
          _buildBackground(),
          // ── Content ──
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: const Color(0xFF1E2430),
                    onRefresh: () async {
                      setState(() => isLoading = true);
                      await Future.delayed(const Duration(milliseconds: 800));
                      setState(() => isLoading = false);
                    },
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            children: [
                              const SizedBox(height: 8),
                              _buildStatusCard(),
                              const SizedBox(height: 12),
                              if (_alertLevel > 0) ...[
                                _buildAlertBanner(),
                                const SizedBox(height: 12),
                              ],
                              // ── Gas panels side by side ──
                              Row(
                                children: [
                                  Expanded(child: _buildMQ2Card()),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildMQ135Card()),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // ── Temp + Humidity side by side ──
                              Row(
                                children: [
                                  Expanded(child: _buildTempCard()),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildHumidityCard()),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildFlameCard(),
                              const SizedBox(height: 12),
                              _buildLastUpdateRow(),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          // ── Bottom nav ──
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomNav()),
        ],
      ),
    );
  }

  // ── Background gradient blobs ──────────────────────────────
  Widget _buildBackground() {
    return Stack(
      children: [
        Container(color: const Color(0xFF080C14)),
        Positioned(
          top: -100,
          right: -80,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withOpacity(0.12 + _pulseController.value * 0.04),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 100,
          left: -60,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                const Color(0xFF06B6D4).withOpacity(0.08),
                Colors.transparent,
              ]),
            ),
          ),
        ),
      ],
    );
  }

  // ── Top bar ────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('IoT Monitor',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5)),
              Text('Painel de Sensores',
                  style: TextStyle(color: Color(0xFF8E94A0), fontSize: 12)),
            ],
          ),
          const Spacer(),
          _glassIconBtn(Icons.notifications_outlined, () {
            Navigator.push(
                context, MaterialPageRoute(builder: (_) => const AlertScreen()));
          }),
          const SizedBox(width: 8),
          _glassIconBtn(Icons.settings_outlined, () {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => SettingsScreen(
                        alarmeSonoroAtivo: true, onAlarmeSonoroChanged: (_) {})));
          }),
        ],
      ),
    );
  }

  Widget _glassIconBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: _glassContainer(
        padding: const EdgeInsets.all(10),
        borderRadius: 12,
        child: Icon(icon, color: Colors.white70, size: 22),
      ),
    );
  }

  // ── Status card ────────────────────────────────────────────
  Widget _buildStatusCard() {
    final color = isOnline ? const Color(0xFF10B981) : const Color(0xFF6B7280);
    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.15 + (isOnline ? _pulseController.value * 0.1 : 0)),
                border: Border.all(color: color.withOpacity(0.5), width: 1.5),
              ),
              child: Icon(
                isOnline ? Icons.wifi : Icons.wifi_off,
                color: color,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isOnline ? 'ESP32 Online' : 'Aguardando ESP32',
                    style: TextStyle(
                        color: color, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  isOnline ? 'Dados a ser recebidos em tempo real' : 'Verifique a conexao Wi-Fi do dispositivo',
                  style: const TextStyle(color: Color(0xFF8E94A0), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Text(isOnline ? 'Online' : 'Offline',
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Alert banner ───────────────────────────────────────────
  Widget _buildAlertBanner() {
    final isEmergency = _alertLevel == 2;
    final color = isEmergency ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);
    String msg = '';
    if (sensorData!['chamaDetectada'] == true) {
      msg = 'CHAMA DETECTADA! Evacue imediatamente.';
    } else if ((sensorData!['nivelGas'] ?? 0) >= 800) {
      msg = 'Gas critico: ${sensorData!['nivelGas']} ppm (MQ-2)';
    } else if ((sensorData!['temperatura'] ?? 0) >= 50) {
      msg = 'Temperatura critica: ${sensorData!['temperatura']}°C';
    } else if ((sensorData!['nivelGas'] ?? 0) >= 400) {
      msg = 'Gas elevado: ${sensorData!['nivelGas']} ppm (MQ-2)';
    } else if ((sensorData!['qualidadeAr'] ?? 0) >= 300) {
      msg = 'Qualidade do ar comprometida: ${sensorData!['qualidadeAr']} ppm';
    } else if ((sensorData!['temperatura'] ?? 0) >= 35) {
      msg = 'Temperatura elevada: ${sensorData!['temperatura']}°C';
    }

    return _glassContainer(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      borderColor: color.withOpacity(0.5),
      child: Row(
        children: [
          Icon(isEmergency ? Icons.emergency : Icons.warning_amber_rounded,
              color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEmergency ? 'EMERGENCIA' : 'ALERTA MODERADO',
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(msg,
                    style: const TextStyle(
                        color: Color(0xFFB0B8C1), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── MQ-2 Gas Sensor Card ───────────────────────────────────
  Widget _buildMQ2Card() {
    final val = (sensorData?['nivelGas'] ?? 0) as num;
    final color = _gasColor();
    final percent = _gasPercent();
    String status = val >= 800 ? 'CRITICO' : val >= 400 ? 'MODERADO' : 'Normal';

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.local_gas_station, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sensor MQ-2',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    Text('Gas inflamavel (GLP)',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(120, 120),
                  painter: _GaugePainter(value: percent, activeColor: color),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${val.toInt()}',
                        style: TextStyle(
                            color: color,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    const Text('ppm',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 10)),
                    const SizedBox(height: 2),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(status,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── MQ-135 Air Quality Card ────────────────────────────────
  Widget _buildMQ135Card() {
    final val = (sensorData?['qualidadeAr'] ?? 0) as num;
    final color = _airColor();
    final percent = _airPercent();
    String status = val >= 600 ? 'CRITICO' : val >= 300 ? 'MODERADO' : 'Normal';

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.air, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sensor MQ-135',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    Text('CO2, fumaca, vapores',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(120, 120),
                  painter: _GaugePainter(value: percent, activeColor: color),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${val.toInt()}',
                        style: TextStyle(
                            color: color,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    const Text('ppm',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(status,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Temperature Card ───────────────────────────────────────
  Widget _buildTempCard() {
    final val = (sensorData?['temperatura'] ?? 0) as num;
    final color = _tempColor();
    final percent = _tempPercent();

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.thermostat, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Temperatura',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    Text('Sensor DHT22',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(120, 120),
                  painter: _GaugePainter(value: percent, activeColor: color),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(val.toStringAsFixed(1),
                        style: TextStyle(
                            color: color,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const Text('°C',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _rangeBar('0°', '60°', color),
        ],
      ),
    );
  }

  // ── Humidity Card ──────────────────────────────────────────
  Widget _buildHumidityCard() {
    final val = (sensorData?['umidade'] ?? 0) as num;
    const color = Color(0xFF3B82F6);
    final percent = _humPercent();

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.water_drop, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Umidade',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    Text('Sensor DHT22',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(120, 120),
                  painter: _GaugePainter(value: percent, activeColor: color),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${val.toInt()}',
                        style: const TextStyle(
                            color: color,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const Text('%',
                        style: TextStyle(color: Color(0xFF8E94A0), fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _rangeBar('0%', '100%', color),
        ],
      ),
    );
  }

  // ── Flame Detection Card ───────────────────────────────────
  Widget _buildFlameCard() {
    final detected = sensorData?['chamaDetectada'] == true;
    final color = detected ? const Color(0xFFEF4444) : const Color(0xFF10B981);

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      borderColor: detected ? const Color(0xFFEF4444).withOpacity(0.5) : null,
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color
                    .withOpacity(0.15 + (detected ? _pulseController.value * 0.15 : 0)),
                border: Border.all(
                    color: color.withOpacity(detected ? 0.8 : 0.4), width: 2),
              ),
              child: Icon(
                detected ? Icons.local_fire_department : Icons.fireplace_outlined,
                color: color,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sensor de Chama (IR)',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  detected ? 'CHAMA DETECTADA!' : 'Nenhuma chama detectada',
                  style: TextStyle(
                      color: color, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                Text(
                  detected
                      ? 'Verifique o ambiente imediatamente!'
                      : 'Ambiente seguro',
                  style: const TextStyle(color: Color(0xFF8E94A0), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Text(detected ? 'ALERTA' : 'Normal',
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Last update row ────────────────────────────────────────
  Widget _buildLastUpdateRow() {
    final ts = sensorData?['timestamp'];
    if (ts == null) return const SizedBox.shrink();
    return Center(
      child: Text(
        'Ultima atualizacao: ${_formatTs(ts)}',
        style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11),
      ),
    );
  }

  // ── Bottom Navigation ──────────────────────────────────────
  Widget _buildBottomNav() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1117).withOpacity(0.85),
            border: const Border(
                top: BorderSide(color: Color(0x22FFFFFF), width: 1)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.dashboard_outlined, Icons.dashboard, 'Painel', true, null),
              _navItem(Icons.warning_amber_outlined, Icons.warning_amber, 'Alertas', false,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlertScreen()))),
              _navItem(Icons.history, Icons.history, 'Historico', false,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
              _navItem(Icons.bar_chart_outlined, Icons.bar_chart, 'Stats', false,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData outline, IconData filled, String label,
      bool active, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(active ? filled : outline,
                color: active ? AppColors.primary : const Color(0xFF6B7280),
                size: 22),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    color: active ? AppColors.primary : const Color(0xFF6B7280),
                    fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────
  Widget _rangeBar(String min, String max, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(min, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 9)),
        Text(max, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 9)),
      ],
    );
  }

  Widget _glassContainer({
    required Widget child,
    EdgeInsets? padding,
    double borderRadius = 16,
    Color? borderColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
                color: borderColor ?? Colors.white.withOpacity(0.12), width: 1),
          ),
          child: child,
        ),
      ),
    );
  }

  String _formatTs(dynamic ts) {
    try {
      final d = DateTime.parse(ts.toString());
      final diff = DateTime.now().difference(d);
      if (diff.inSeconds < 60) return '${diff.inSeconds}s atras';
      if (diff.inMinutes < 60) return '${diff.inMinutes}min atras';
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return ts.toString();
    }
  }
}
