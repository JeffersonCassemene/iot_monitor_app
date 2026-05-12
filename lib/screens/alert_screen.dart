import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../design_system/app_colors.dart';
import 'dart:async';

class AlertScreen extends StatefulWidget {
  const AlertScreen({super.key});

  @override
  State<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends State<AlertScreen> {
  final _database = FirebaseDatabase.instance;
  List<Map<String, dynamic>> alertas = [];
  StreamSubscription? _subscription;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _listenToAlerts();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _listenToAlerts() {
    _subscription = _database.ref('sensor_data/device_001').onValue.listen((event) {
      if (event.snapshot.value != null && mounted) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        final timestamp = data['timestamp'] ?? DateTime.now().toString();
        
        // Verificar se ja existe alerta com mesmo timestamp
        final existeAlerta = alertas.any((a) => a['timestamp'] == timestamp);
        
        if (!existeAlerta && (data['chamaDetectada'] == true || (data['nivelGas'] ?? 0) > 400)) {
          setState(() {
            alertas.insert(0, {
              'tipo': data['chamaDetectada'] == true ? 'Chama Detectada' : 'Gas Elevado',
              'mensagem': data['chamaDetectada'] == true 
                  ? 'ATENCAO: Chama detectada no ambiente!' 
                  : 'Nivel de gas: ${data['nivelGas']} ppm',
              'timestamp': timestamp,
              'severidade': data['chamaDetectada'] == true || (data['nivelGas'] ?? 0) >= 800 ? 'critico' : 'moderado',
              'resolvido': false,
            });

            if (alertas.length > 100) alertas = alertas.sublist(0, 100);
            isLoading = false;
          });
        }
      }
    });
  }

  void _marcarComoResolvido(int index) {
    setState(() {
      alertas[index]['resolvido'] = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('Alertas'),
        backgroundColor: AppColors.backgroundDark,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () {
              setState(() {
                alertas.removeWhere((a) => a['resolvido'] == true);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Alertas resolvidos removidos'), backgroundColor: AppColors.success),
              );
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : alertas.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: AppColors.success),
                      const SizedBox(height: 16),
                      const Text('Nenhum alerta', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      const Text('O sistema esta operando normalmente', style: TextStyle(fontSize: 14, color: AppColors.textTertiary)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: alertas.length,
                  itemBuilder: (context, index) {
                    final alert = alertas[index];
                    final resolvido = alert['resolvido'] == true;
                    final cor = resolvido ? AppColors.textSecondary : (alert['severidade'] == 'critico' ? AppColors.error : Colors.orange);
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cor),
                      ),
                      child: Row(
                        children: [
                          Icon(resolvido ? Icons.check_circle : Icons.warning, color: cor, size: 32),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(alert['tipo'], style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cor)),
                                const SizedBox(height: 4),
                                Text(alert['mensagem'], style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                                const SizedBox(height: 4),
                                Text(_formatTime(alert['timestamp']), style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
                              ],
                            ),
                          ),
                          if (!resolvido)
                            IconButton(
                              icon: const Icon(Icons.check, color: AppColors.success),
                              onPressed: () => _marcarComoResolvido(index),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  String _formatTime(String timestamp) {
    try {
      final date = DateTime.parse(timestamp);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Data invalida';
    }
  }
}

