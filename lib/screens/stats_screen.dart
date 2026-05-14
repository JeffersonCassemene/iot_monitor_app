import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import '../design_system/app_colors.dart';
import 'dart:async';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  final _database = FirebaseDatabase.instance;
  StreamSubscription? _subscription;
  late TabController _tabController;

  // Period selector: 0=Horas, 1=Dias, 2=Semanas, 3=Meses
  int _selectedPeriod = 0;
  final _periodLabels = ['Horas', 'Dias', 'Semanas', 'Meses'];

  // All raw data from Firebase
  List<Map<String, dynamic>> _allData = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _loadData() {
    // Read from historico first, fallback reads sensor_data for demo
    _subscription = _database
        .ref('historico/device_001')
        .limitToLast(200)
        .onValue
        .listen((event) {
      if (!mounted) return;
      if (event.snapshot.value != null) {
        final raw = Map<String, dynamic>.from(event.snapshot.value as Map);
        List<Map<String, dynamic>> items = [];
        raw.forEach((key, value) {
          if (value is Map) {
            items.add(Map<String, dynamic>.from(value));
          }
        });
        items.sort((a, b) =>
            a['timestamp'].toString().compareTo(b['timestamp'].toString()));
        setState(() {
          _allData = items;
          isLoading = false;
        });
      } else {
        // No historico data — try sensor_data for at least current reading
        setState(() => isLoading = false);
      }
    }, onError: (_) => setState(() => isLoading = false));
  }

  /// Filter data based on selected period
  List<Map<String, dynamic>> get _filteredData {
    if (_allData.isEmpty) return [];
    final now = DateTime.now();
    Duration cutoff;
    switch (_selectedPeriod) {
      case 0:
        cutoff = const Duration(hours: 24);
        break;
      case 1:
        cutoff = const Duration(days: 7);
        break;
      case 2:
        cutoff = const Duration(days: 30);
        break;
      default:
        cutoff = const Duration(days: 365);
    }
    return _allData.where((item) {
      try {
        final ts = DateTime.parse(item['timestamp'].toString());
        return now.difference(ts) <= cutoff;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  List<FlSpot> _toSpots(String field) {
    final data = _filteredData;
    if (data.isEmpty) return [];
    return data.asMap().entries.map((e) {
      final v = (e.value[field] ?? 0) as num;
      return FlSpot(e.key.toDouble(), v.toDouble());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withOpacity(0.1),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      _glassBtn(Icons.arrow_back, () => Navigator.pop(context)),
                      const SizedBox(width: 12),
                      const Text('Estatisticas',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Period selector
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _glassContainer(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: List.generate(
                        _periodLabels.length,
                        (i) => Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPeriod = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _selectedPeriod == i
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _periodLabels[i],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _selectedPeriod == i
                                      ? Colors.white
                                      : const Color(0xFF8E94A0),
                                  fontSize: 13,
                                  fontWeight: _selectedPeriod == i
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
                ),
                const SizedBox(height: 12),

                // Sensor tabs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _glassContainer(
                    padding: const EdgeInsets.all(4),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: const Color(0xFF8E94A0),
                      dividerColor: Colors.transparent,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 12),
                      tabs: const [
                        Tab(text: 'Temperatura'),
                        Tab(text: 'Gases'),
                        Tab(text: 'Umidade'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary))
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildTempTab(),
                            _buildGasTab(),
                            _buildHumidityTab(),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTempTab() {
    final spots = _toSpots('temperatura');
    return _buildChartPage(
      spots: spots,
      label: 'Temperatura (°C)',
      color: AppColors.temperature,
      unit: '°C',
    );
  }

  Widget _buildGasTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        // MQ-2
        _buildSectionHeader('MQ-2 — Gas Inflamavel (GLP/Propano)',
            AppColors.gas, Icons.local_gas_station),
        const SizedBox(height: 8),
        _buildChartInline(
          spots: _toSpots('nivelGas'),
          color: AppColors.gas,
          unit: 'ppm',
          thresholds: [400, 800],
          thresholdLabels: ['Moderado', 'Critico'],
        ),
        const SizedBox(height: 20),
        // MQ-135
        _buildSectionHeader('MQ-135 — Qualidade do Ar (CO2/Fumaca)',
            AppColors.info, Icons.air),
        const SizedBox(height: 8),
        _buildChartInline(
          spots: _toSpots('qualidadeAr'),
          color: AppColors.info,
          unit: 'ppm',
          thresholds: [300, 600],
          thresholdLabels: ['Moderado', 'Critico'],
        ),
      ],
    );
  }

  Widget _buildHumidityTab() {
    final spots = _toSpots('umidade');
    return _buildChartPage(
      spots: spots,
      label: 'Umidade (%)',
      color: AppColors.humidity,
      unit: '%',
    );
  }

  Widget _buildSectionHeader(String title, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _buildChartPage({
    required List<FlSpot> spots,
    required String label,
    required Color color,
    required String unit,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        if (spots.isEmpty)
          _emptyState()
        else ...[
          _statsRow(spots, color, unit),
          const SizedBox(height: 16),
          _buildChartInline(spots: spots, color: color, unit: unit),
        ],
      ],
    );
  }

  Widget _buildChartInline({
    required List<FlSpot> spots,
    required Color color,
    required String unit,
    List<int>? thresholds,
    List<String>? thresholdLabels,
  }) {
    if (spots.isEmpty) return _emptyState();

    final values = spots.map((s) => s.y).toList();
    final minY = (values.reduce((a, b) => a < b ? a : b) - 5).clamp(0, double.infinity);
    final maxY = values.reduce((a, b) => a > b ? a : b) + 10;

    return _glassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (thresholds != null) ...[
            _statsRow(spots, color, unit),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: Colors.white.withOpacity(0.06), strokeWidth: 1),
                  getDrawingVerticalLine: (_) =>
                      FlLine(color: Colors.white.withOpacity(0.06), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  rightTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i % (spots.length ~/ 5 + 1) == 0) {
                          return Text(_xLabel(i),
                              style: const TextStyle(
                                  fontSize: 9, color: Color(0xFF6B7280)));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (value, _) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                            fontSize: 9, color: Color(0xFF6B7280)),
                      ),
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                minY: minY.toDouble(),
                maxY: maxY.toDouble(),
                extraLinesData: thresholds != null
                    ? ExtraLinesData(
                        horizontalLines: thresholds.asMap().entries.map((e) {
                          final c = e.key == 0
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFEF4444);
                          return HorizontalLine(
                            y: e.value.toDouble(),
                            color: c.withOpacity(0.6),
                            strokeWidth: 1.5,
                            dashArray: [6, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              style: TextStyle(
                                  color: c, fontSize: 9, fontWeight: FontWeight.bold),
                              labelResolver: (_) =>
                                  thresholdLabels?[e.key] ?? '',
                            ),
                          );
                        }).toList(),
                      )
                    : null,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: color,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          color.withOpacity(0.2),
                          color.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow(List<FlSpot> spots, Color color, String unit) {
    final values = spots.map((s) => s.y).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final avg = values.reduce((a, b) => a + b) / values.length;

    return Row(
      children: [
        _statChip('Min', '${min.toStringAsFixed(1)}$unit', Colors.blue),
        const SizedBox(width: 8),
        _statChip('Media', '${avg.toStringAsFixed(1)}$unit', color),
        const SizedBox(width: 8),
        _statChip('Max', '${max.toStringAsFixed(1)}$unit', AppColors.error),
      ],
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Expanded(
      child: _glassContainer(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(color: Color(0xFF8E94A0), fontSize: 11)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.bar_chart, size: 56, color: Colors.white.withOpacity(0.15)),
            const SizedBox(height: 14),
            const Text('Sem dados para este periodo',
                style: TextStyle(color: Color(0xFF8E94A0), fontSize: 15)),
            const SizedBox(height: 8),
            const Text(
              'O ESP32 precisa enviar dados\npara o caminho historico/device_001',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF4B5563), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _xLabel(int i) {
    final data = _filteredData;
    if (i >= data.length) return '';
    try {
      final d = DateTime.parse(data[i]['timestamp'].toString());
      switch (_selectedPeriod) {
        case 0:
          return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
        case 1:
          return '${d.day}/${d.month}';
        default:
          return '${d.day}/${d.month}';
      }
    } catch (_) {
      return '';
    }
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
              border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: Icon(icon, color: Colors.white70, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _glassContainer({required Widget child, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: Colors.white.withOpacity(0.1), width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}
