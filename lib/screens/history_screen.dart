import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../design_system/app_colors.dart';
import 'dart:async';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _database = FirebaseDatabase.instance;
  List<Map<String, dynamic>> historico = [];
  bool isLoading = true;
  StreamSubscription? _subscription;

  // Search/filter
  String _searchQuery = '';
  bool _showSearch = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _listenToHistory();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _listenToHistory() {
    _subscription =
        _database.ref('sensor_data/device_001').onValue.listen((event) {
      if (event.snapshot.value == null || !mounted) {
        setState(() => isLoading = false);
        return;
      }
      final data =
          Map<String, dynamic>.from(event.snapshot.value as Map);
      final ts =
          data['timestamp'] ?? DateTime.now().toIso8601String();

      // Avoid duplicates
      if (!historico.any((h) => h['timestamp'] == ts)) {
        setState(() {
          historico.insert(0, {
            'temperatura': data['temperatura'],
            'umidade': data['umidade'],
            'nivelGas': data['nivelGas'],
            'qualidadeAr': data['qualidadeAr'],
            'chamaDetectada': data['chamaDetectada'],
            'nivelAlerta': data['nivelAlerta'] ?? 0,
            'timestamp': ts,
          });
          if (historico.length > 100) historico = historico.sublist(0, 100);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    });
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return historico;
    return historico.where((h) {
      final ts = _formatTs(h['timestamp']).toLowerCase();
      return ts.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  Color _alertColor(int level) {
    switch (level) {
      case 2:
        return AppColors.error;
      case 1:
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  String _alertLabel(Map<String, dynamic> item) {
    if (item['chamaDetectada'] == true) return 'Chama';
    final level = item['nivelAlerta'] ?? 0;
    switch (level) {
      case 2:
        return 'Critico';
      case 1:
        return 'Moderado';
      default:
        return 'Normal';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          // bg blob
          Positioned(
            bottom: 80,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withOpacity(0.07),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 10),
                if (_showSearch) _buildSearchBar(),
                if (historico.isNotEmpty) ...[
                  _buildStatsRow(),
                  const SizedBox(height: 10),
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
              Text('Historico',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              Text('Leituras dos sensores',
                  style: TextStyle(color: Color(0xFF8E94A0), fontSize: 11)),
            ],
          ),
          const Spacer(),
          _glassBtn(
            _showSearch ? Icons.search_off : Icons.search,
            () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) {
                _searchQuery = '';
                _searchCtrl.clear();
              }
            }),
          ),
          const SizedBox(width: 8),
          _glassBtn(Icons.delete_outline, () {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: const Color(0xFF1E2430),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: const Text('Limpar historico?',
                    style: TextStyle(color: Colors.white)),
                content: const Text(
                    'Todo o historico local sera removido.',
                    style: TextStyle(color: Color(0xFF8E94A0))),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar',
                        style: TextStyle(color: Color(0xFF8E94A0))),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() => historico.clear());
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                    child: const Text('Limpar'),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: _glassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: TextField(
          controller: _searchCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            border: InputBorder.none,
            hintText: 'Pesquisar por data...',
            hintStyle: TextStyle(color: Color(0xFF6B7280)),
            prefixIcon:
                Icon(Icons.search, color: Color(0xFF6B7280), size: 18),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _searchQuery = v),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    if (historico.isEmpty) return const SizedBox.shrink();

    final temps = historico
        .where((h) => h['temperatura'] != null)
        .map((h) => (h['temperatura'] as num).toDouble())
        .toList();
    final gases = historico
        .where((h) => h['nivelGas'] != null)
        .map((h) => (h['nivelGas'] as num).toDouble())
        .toList();

    final avgTemp = temps.isNotEmpty
        ? temps.reduce((a, b) => a + b) / temps.length
        : 0.0;
    final maxGas = gases.isNotEmpty
        ? gases.reduce((a, b) => a > b ? a : b)
        : 0.0;
    final alertCount =
        historico.where((h) => (h['nivelAlerta'] ?? 0) > 0).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
              child: _miniStatCard(
                  'Registros', '${historico.length}', AppColors.primary,
                  Icons.list_alt)),
          const SizedBox(width: 8),
          Expanded(
              child: _miniStatCard(
                  'Temp media', '${avgTemp.toStringAsFixed(1)}°C',
                  AppColors.temperature, Icons.thermostat)),
          const SizedBox(width: 8),
          Expanded(
              child: _miniStatCard(
                  'Gas max', '${maxGas.toInt()} ppm', AppColors.gas,
                  Icons.air)),
          const SizedBox(width: 8),
          Expanded(
              child: _miniStatCard(
                  'Alertas', '$alertCount', AppColors.warning,
                  Icons.warning_amber_outlined)),
        ],
      ),
    );
  }

  Widget _miniStatCard(
      String label, String value, Color color, IconData icon) {
    return _glassContainer(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xFF8E94A0), fontSize: 9)),
        ],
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
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
                border: Border.all(
                    color: Colors.white.withOpacity(0.1), width: 2),
              ),
              child: Icon(Icons.history,
                  size: 34, color: Colors.white.withOpacity(0.25)),
            ),
            const SizedBox(height: 20),
            const Text('Nenhum registro',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('As leituras dos sensores aparecerao aqui',
                style: TextStyle(color: Color(0xFF8E94A0), fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final item = list[i];
        final alertColor = _alertColor(item['nivelAlerta'] ?? 0);
        final chama = item['chamaDetectada'] == true;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _glassContainer(
            padding: const EdgeInsets.all(14),
            borderColor:
                chama ? AppColors.error.withOpacity(0.4) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: alertColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        chama
                            ? Icons.local_fire_department
                            : Icons.sensors,
                        color: alertColor,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(_formatTs(item['timestamp']),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: alertColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_alertLabel(item),
                          style: TextStyle(
                              color: alertColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Sensor values grid
                Row(
                  children: [
                    _sensorVal(
                      Icons.thermostat,
                      'Temperatura',
                      '${(item['temperatura'] as num?)?.toStringAsFixed(1) ?? '--'}°C',
                      AppColors.temperature,
                    ),
                    _sensorVal(
                      Icons.water_drop,
                      'Umidade',
                      '${(item['umidade'] as num?)?.toStringAsFixed(0) ?? '--'}%',
                      AppColors.humidity,
                    ),
                    _sensorVal(
                      Icons.local_gas_station,
                      'MQ-2',
                      '${item['nivelGas'] ?? '--'} ppm',
                      AppColors.gas,
                    ),
                    _sensorVal(
                      Icons.air,
                      'MQ-135',
                      '${item['qualidadeAr'] ?? '--'} ppm',
                      AppColors.info,
                    ),
                  ],
                ),
                if (chama) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department,
                            color: AppColors.error, size: 14),
                        SizedBox(width: 6),
                        Text('Chama detectada neste registro',
                            style: TextStyle(
                                color: AppColors.error,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sensorVal(
      IconData icon, String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF8E94A0), fontSize: 9)),
        ],
      ),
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
      return '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')} '
          '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}:'
          '${d.second.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Data invalida';
    }
  }
}
