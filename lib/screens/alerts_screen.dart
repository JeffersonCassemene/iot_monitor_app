import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/alert_controller.dart';
import '../widgets/alert_banner.dart';
import '../core/theme.dart';
import '../core/constants.dart';

/// ============================================================================
/// ALERTS SCREEN
/// ============================================================================
/// Tela com lista completa de alertas e filtros

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertas'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Ativos', icon: Icon(Icons.warning_amber)),
            Tab(text: 'Histórico', icon: Icon(Icons.history)),
          ],
        ),
        actions: [
          Consumer<AlertController>(
            builder: (context, alertController, _) {
              if (!alertController.hasActiveAlerts) return const SizedBox();

              return IconButton(
                icon: const Icon(Icons.check_circle_outline),
                tooltip: 'Resolver todos',
                onPressed: () async {
                  final confirmed = await _showConfirmDialog(
                    context,
                    'Resolver Todos os Alertas?',
                    'Esta açÀo marcará todos os alertas ativos como resolvidos.',
                  );

                  if (confirmed == true) {
                    await alertController.resolveAllAlerts();
                    
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Todos os alertas foram resolvidos'),
                          backgroundColor: AppTheme.normalColor,
                        ),
                      );
                    }
                  }
                },
              );
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _ActiveAlertsTab(),
          _HistoryAlertsTab(),
        ],
      ),
    );
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context,
    String title,
    String message,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// ACTIVE ALERTS TAB
/// ============================================================================

class _ActiveAlertsTab extends StatelessWidget {
  const _ActiveAlertsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<AlertController>(
      builder: (context, alertController, _) {
        if (alertController.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (alertController.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppTheme.severeColor,
                ),
                const SizedBox(height: AppTheme.paddingM),
                Text(
                  'Erro ao carregar alertas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.paddingS),
                Text(
                  alertController.error!,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textTertiary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.paddingL),
                ElevatedButton.icon(
                  onPressed: () => alertController.refresh(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar Novamente'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: alertController.refresh,
          child: ListView(
            padding: EdgeInsets.all(context.horizontalPadding),
            children: [
              // Estatísticas
              if (alertController.statistics != null) ...[
                _StatisticsCard(
                  statistics: alertController.statistics!,
                ),
                const SizedBox(height: AppTheme.paddingL),
              ],

              // Filtros rápidos
              if (alertController.hasActiveAlerts) ...[
                Wrap(
                  spacing: AppTheme.paddingS,
                  runSpacing: AppTheme.paddingS,
                  children: [
                    _FilterChip(
                      label: 'Todos (${alertController.activeAlertsCount})',
                      isSelected: true,
                      onTap: () {
                        // TODO: Implementar filtro
                      },
                    ),
                    if (alertController.emergencyAlerts.isNotEmpty)
                      _FilterChip(
                        label: 'Emergência (${alertController.emergencyAlerts.length})',
                        color: AppTheme.emergencyColor,
                        onTap: () {
                          // TODO: Filtrar apenas emergência
                        },
                      ),
                    if (alertController.severeAlerts.isNotEmpty)
                      _FilterChip(
                        label: 'Grave (${alertController.severeAlerts.length})',
                        color: AppTheme.severeColor,
                        onTap: () {
                          // TODO: Filtrar apenas grave
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppTheme.paddingL),
              ],

              // Lista de alertas
              AlertList(
                alerts: alertController.activeAlerts,
                onAlertTap: (alert) {
                  _showAlertDetails(context, alert, alertController);
                },
                onResolve: (alert) {
                  alertController.resolveAlert(alert.id);
                },
                showActions: true,
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAlertDetails(
    BuildContext context,
    alert,
    AlertController alertController,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(AppTheme.paddingXL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.textTertiary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.paddingL),

                // Título
                Text(
                  alert.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: AppTheme.paddingM),

                // Nível
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.paddingM,
                    vertical: AppTheme.paddingS,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.getAlertColor(alert.level.value)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppTheme.getAlertIcon(alert.level.value),
                        size: 20,
                        color: AppTheme.getAlertColor(alert.level.value),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        alert.level.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.getAlertColor(alert.level.value),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.paddingL),

                // Mensagem
                Text(
                  alert.message,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: AppTheme.paddingL),

                // Informações
                _InfoRow(
                  icon: Icons.access_time,
                  label: 'Detectado',
                  value: alert.dateFormatted,
                ),
                const SizedBox(height: AppTheme.paddingS),
                _InfoRow(
                  icon: Icons.category,
                  label: 'Tipo',
                  value: alert.type.title,
                ),

                const SizedBox(height: AppTheme.paddingXL),

                // BotÀo de resolver
                if (!alert.resolved)
                  ElevatedButton.icon(
                    onPressed: () {
                      alertController.resolveAlert(alert.id);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Marcar como Resolvido'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// ============================================================================
/// HISTORY ALERTS TAB
/// ============================================================================

class _HistoryAlertsTab extends StatelessWidget {
  const _HistoryAlertsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<AlertController>(
      builder: (context, alertController, _) {
        final resolvedAlerts = alertController.allAlerts
            .where((a) => a.resolved)
            .toList();

        if (resolvedAlerts.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppTheme.paddingXL),
              child: Text('Nenhum alerta resolvido'),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: alertController.refresh,
          child: ListView(
            padding: EdgeInsets.all(context.horizontalPadding),
            children: [
              AlertList(
                alerts: resolvedAlerts,
                showActions: false,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// ============================================================================
/// STATISTICS CARD
/// ============================================================================

class _StatisticsCard extends StatelessWidget {
  final statistics;

  const _StatisticsCard({required this.statistics});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.paddingL),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estatísticas',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.paddingM),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Total',
                  value: statistics.totalAlerts.toString(),
                  color: AppTheme.primaryColor,
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Ativos',
                  value: statistics.activeAlerts.toString(),
                  color: AppTheme.severeColor,
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Resolvidos',
                  value: statistics.resolvedAlerts.toString(),
                  color: AppTheme.normalColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// ============================================================================
/// FILTER CHIP
/// ============================================================================

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.isSelected = false,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppTheme.primaryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.paddingM,
          vertical: AppTheme.paddingS,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? chipColor
              : chipColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppTheme.radiusRound),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : chipColor,
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// INFO ROW
/// ============================================================================

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppTheme.textTertiary,
        ),
        const SizedBox(width: AppTheme.paddingS),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(width: AppTheme.paddingS),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}


