import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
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
  List<FlSpot> tempSpots = [];
  List<FlSpot> umidSpots = [];
  List<FlSpot> gasSpots = [];
  List<Map<String, dynamic>> historico = [];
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
    _subscription = _database
        .ref('historico/device_001')
        .limitToLast(50)
        .onValue
        .listen((event) {
      if (!mounted) return;
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        List<Map<String, dynamic>> items = [];
        data.forEach((key, value) {
          if (value is Map) items.add(Map<String, dynamic>.from(value));
        });
        items.sort((a, b) =>
            a['timestamp'].toString().compareTo(b['timestamp'].toString()));

        List<FlSpot> tList = [], uList = [], gList = [];
        for (int i = 0; i < items.length; i++) {
          final item = items[i];
          tList
              .add(FlSpot(i.toDouble(), (item['temperatura'] ?? 0).toDouble()));
          uList.add(FlSpot(i.toDouble(), (item['umidade'] ?? 0).toDouble()));
          gList.add(FlSpot(i.toDouble(), (item['nivelGas'] ?? 0).toDouble()));
        }
        setState(() {
          historico = items;
          tempSpots = tList;
          umidSpots = uList;
          gasSpots = gList;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('Estatisticas'),
        backgroundColor: AppColors.backgroundDark,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Temperatura'),
            Tab(text: 'Umidade'),
            Tab(text: 'Gas'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : historico.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bar_chart,
                          size: 64, color: AppColors.textSecondary),
                      const SizedBox(height: 16),
                      const Text('Sem dados ainda',
                          style: TextStyle(
                              fontSize: 18, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      const Text(
                          'O ESP32 precisa enviar dados para gerar graficos',
                          style: TextStyle(
                              fontSize: 14, color: AppColors.textTertiary),
                          textAlign: TextAlign.center),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildChart(
                        tempSpots, 'Temperatura (C)', AppColors.temperature),
                    _buildChart(umidSpots, 'Umidade (%)', AppColors.humidity),
                    _buildChart(gasSpots, 'Gas (ppm)', AppColors.gas),
                  ],
                ),
    );
  }

  Widget _buildChart(List<FlSpot> spots, String label, Color color) {
    if (spots.isEmpty)
      return const Center(
          child: Text('Sem dados',
              style: TextStyle(color: AppColors.textSecondary)));
    final values = spots.map((s) => s.y).toList();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final media = values.reduce((a, b) => a + b) / values.length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(children: [
            _statCard('Min', minV.toStringAsFixed(1), Colors.blue),
            const SizedBox(width: 8),
            _statCard('Media', media.toStringAsFixed(1), color),
            const SizedBox(width: 8),
            _statCard('Max', maxV.toStringAsFixed(1), AppColors.error),
          ]),
          const SizedBox(height: 24),
          SizedBox(height: 200, child: LineChart(LineChartData(
              gridData: FlGridData(
                show: true,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: AppColors.border, strokeWidth: 1),
                getDrawingVerticalLine: (v) =>
                    FlLine(color: AppColors.border, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i % 10 == 0 && i < historico.length) {
                      try {
                        final d = DateTime.parse(
                            historico[i]['timestamp'].toString());
                        return Text(
                            '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                                fontSize: 9, color: AppColors.textSecondary));
                      } catch (e) {
                        return const Text('');
                      }
                    }
                    return const Text('');
                  },
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary)),
                )),
              ),
              borderData: FlBorderData(
                  show: true, border: Border.all(color: AppColors.border)),
              minY: (minV - 5).clamp(0, double.infinity),
              maxY: maxV + 5,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: color,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData:
                      BarAreaData(show: true, color: color.withOpacity(0.15)),
                )
              ],
            )),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
        child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Column(children: [
        Text(label,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
      ]),
    ));
  }
}



