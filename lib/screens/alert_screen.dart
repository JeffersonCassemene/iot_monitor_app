import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../design_system/app_colors.dart';
import 'dart:async';

class AlertScreen extends StatefulWidget {
  const AlertScreen({super.key});

  @override
  State<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends State<AlertScreen>
    with SingleTickerProviderStateMixin {
  final _database = FirebaseDatabase.instance;
  List<Map<String, dynamic>> alertas = [];
  StreamSubscription? _subscription;
  bool isLoading = true;
  late AnimationController _pulseCtrl;

  // Filter: 0=Todos, 1=Ativos, 2=Resolvidos
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _listenToAlerts();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _listenToAlerts() {
    _subscription =
        _database.ref('sensor_data/device_001').onValue.listen((event) {
      if (event.snapshot.value == null || !mounted) {
        setState(() => isLoading = false);
        return;
      }
      final data =
          Map<String, dynamic>.from(event.snapshot.value as Map);
      final timestamp =
          data['timestamp'] ?? DateTime.now().toIso8601String();

      final jaExiste = alertas.any((a) => a['timestamp'] == timestamp);
      final temAlerta = data['chamaDetectada'] == true ||
          (data['nivelGas'] ?? 0) > 400 ||
          (data['qualidadeAr'] ?? 0) > 300 ||
          (data['temperatura'] ?? 0) > 35;

      if (!jaExiste && temAlerta) {
        String tipo;
        String mensagem;
        String severidade;

        if (data['chamaDetectada'] == true) {
          tipo = 'Chama Detectada';
          mensagem = 'ATENCAO: Chama detectada no ambiente!';
          severidade = 'critico';
        } else if ((data['nivelGas'] ?? 0) >= 800) {
          tipo = 'Gas Critico (MQ-2)';
          mensagem = 'Nivel de gas perigoso: ${data['nivelGas']} ppm';
          severidade = 'critico';
        } else if ((data['nivelGas'] ?? 0) >= 400) {
          tipo = 'Gas Elevado (MQ-2)';
          mensagem = 'Nivel de gas elevado: ${data['nivelGas']} ppm';
          severidade = 'moderado';
        } else if ((data['qualidadeAr'] ?? 0) >= 600) {
          tipo = 'Ar Critico (MQ-135)';
          mensagem = 'Qualidade do ar critica: ${data['qualidadeAr']} ppm';
          severidade = 'critico';
        } else if ((data['qualidadeAr'] ?? 0) >= 300) {
          tipo = 'Qualidade do Ar (MQ-135)';
          mensagem =
              'Qualidade do ar comprometida: ${data['qualidadeAr']} ppm';
          severidade = 'moderado';
        } else {
          tipo = 'Temperatura Elevada';
          mensagem =
              'Temperatura acima do normal: ${data['temperatura']}°C';
          severidade = 'moderado';
        }

        setState(() {
          alertas.insert(0, {
            'tipo': tipo,
            'mensagem': mensagem,
            'timestamp': timestamp,
            'severidade': severidade,
            'resolvido': false,
            'gasVal': data['nivelGas'],
            'airVal': data['qualidadeAr'],
            'tempVal': data['temperatura'],
            'chama': data['chamaDetectada'],
          });
          if (alertas.length > 100) alertas = alertas.sublist(0, 100);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    });
  }

  List<Map<String, dynamic>> get _filtered {
    switch (_filterIndex) {
      case 1:
        return alertas.where((a) => a['resolvido'] == false).toList();
      case 2:
        return alertas.where((a) => a['resolvido'] == true).toList();
      default:
        return alertas;
    }
  }

  int get _activeCount =>
      alertas.where((a) => a['resolvido'] == false).length;
  int get _criticalCount => alertas
      .where((a) => a['severidade'] == 'critico' && a['resolvido'] == false)
      .length;

  void _resolve(int index) {
    // Find original index
    final item = _filtered[index];
    final origIdx = alertas.indexWhere((a) => a['timestamp'] == item['timestamp']);
    if (origIdx != -1) setState(() => alertas[origIdx]['resolvido'] = true);
  }

  void _resolveAll() {
    setState(() {
      for (var a in alertas) {
        a['resolvido'] = true;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Todos os alertas foram resolvidos'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          // bg blob
          Positioned(
            top: -80,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  (_criticalCount > 0 ? AppColors.error : AppColors.primary)
                      .withOpacity(0.12),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 12),
                if (alertas.isNotEmpty) ...[
                  _buildSummaryRow(),
                  const SizedBox(height: 12),
                  _buildFilterRow(),
                  const SizedBox(height: 12),
                ],
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          _glassBtn(Icons.arrow_back, () => Navigator.pop(context)),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alertas',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              Text('Historico de eventos detectados',
                  style: TextStyle(color: Color(0xFF8E94A0), fontSize: 11)),
            ],
          ),
          const Spacer(),
          if (_activeCount > 0)
            GestureDetector(
              onTap: _resolveAll,
              child: _glassContainer(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: AppColors.success, size: 16),
                    const SizedBox(width: 6),
                    const Text('Resolver todos',
                        style: TextStyle(
                            color: AppColors.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 8),
          _glassBtn(Icons.delete_sweep_outlined, () {
            setState(() => alertas.removeWhere((a) => a['resolvido'] == true));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Alertas resolvidos removidos'),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _summaryCard(
              'Total',
              '${alertas.length}',
              AppColors.primary,
              Icons.notifications_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryCard(
              'Ativos',
              '$_activeCount',
              _activeCount > 0 ? AppColors.warning : AppColors.success,
              Icons.warning_amber_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryCard(
              'Criticos',
              '$_criticalCount',
              _criticalCount > 0 ? AppColors.error : AppColors.success,
              Icons.emergency_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
      String label, String value, Color color, IconData icon) {
    return _glassContainer(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF8E94A0), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    final labels = ['Todos', 'Ativos', 'Resolvidos'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _glassContainer(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: List.generate(
            labels.length,
            (i) => Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _filterIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _filterIndex == i
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _filterIndex == i
                          ? Colors.white
                          : const Color(0xFF8E94A0),
                      fontSize: 12,
                      fontWeight: _filterIndex == i
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }

    final list = _filtered;

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (_, __) => Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success
                      .withOpacity(0.08 + _pulseCtrl.value * 0.06),
                  border: Border.all(
                      color: AppColors.success.withOpacity(0.3), width: 2),
                ),
                child: const Icon(Icons.check_circle_outline,
                    color: AppColors.success, size: 36),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Nenhum alerta',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('O sistema esta operando normalmente',
                style: TextStyle(color: Color(0xFF8E94A0), fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      itemCount: list.length,
      itemBuilder: (context, i) => _alertCard(list[i], i),
    );
  }

  Widget _alertCard(Map<String, dynamic> alert, int index) {
    final resolvido = alert['resolvido'] == true;
    final isCritico = alert['severidade'] == 'critico';
    final color = resolvido
        ? const Color(0xFF6B7280)
        : isCritico
            ? AppColors.error
            : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _glassContainer(
        padding: const EdgeInsets.all(16),
        borderColor: resolvido ? null : color.withOpacity(0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Icon
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) => Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withOpacity(resolvido
                          ? 0.1
                          : 0.15 + _pulseCtrl.value * 0.08),
                      border: Border.all(
                          color: color.withOpacity(resolvido ? 0.2 : 0.5),
                          width: 1.5),
                    ),
                    child: Icon(
                      resolvido
                          ? Icons.check_circle
                          : isCritico
                              ? Icons.emergency
                              : Icons.warning_amber_rounded,
                      color: color,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(alert['tipo'] ?? '',
                          style: TextStyle(
                              color: color,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(alert['mensagem'] ?? '',
                          style: const TextStyle(
                              color: Color(0xFFB0B8C1), fontSize: 12)),
                    ],
                  ),
                ),
                if (!resolvido)
                  GestureDetector(
                    onTap: () => _resolve(index),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.success.withOpacity(0.4)),
                      ),
                      child: const Icon(Icons.check,
                          color: AppColors.success, size: 18),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Resolvido',
                        style: TextStyle(
                            color: AppColors.success,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Sensor values mini row
            Row(
              children: [
                _miniVal(Icons.air, '${alert['gasVal'] ?? '--'} ppm', AppColors.gas),
                const SizedBox(width: 8),
                _miniVal(Icons.cloud, '${alert['airVal'] ?? '--'} ppm', AppColors.info),
                const SizedBox(width: 8),
                _miniVal(Icons.thermostat, '${alert['tempVal'] ?? '--'}°C', AppColors.temperature),
                const Spacer(),
                Row(
                  children: [
                    const Icon(Icons.access_time,
                        size: 11, color: Color(0xFF6B7280)),
                    const SizedBox(width: 4),
                    Text(_formatTs(alert['timestamp']),
                        style: const TextStyle(
                            color: Color(0xFF6B7280), fontSize: 11)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniVal(IconData icon, String val, Color color) {
    return Row(
      children: [
        Icon(icon, size: 12, color: color.withOpacity(0.7)),
        const SizedBox(width: 3),
        Text(val,
            style: TextStyle(color: color.withOpacity(0.9), fontSize: 11)),
      ],
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: Icon(icon, color: Colors.white70, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _glassContainer(
      {required Widget child, EdgeInsets? padding, Color? borderColor}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: borderColor ?? Colors.white.withOpacity(0.1),
                width: 1),
          ),
          child: child,
        ),
      ),
    );
  }

  String _formatTs(dynamic ts) {
    try {
      final d = DateTime.parse(ts.toString());
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} '
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Data invalida';
    }
  }
}
