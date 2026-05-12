import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/alert_model.dart';
import '../core/theme.dart';
import '../core/constants.dart';

/// ============================================================================
/// ALERT BANNER
/// ============================================================================
/// Banner que exibe alertas com animações e ações

class AlertBanner extends StatelessWidget {
  final AlertModel alert;
  final VoidCallback? onTap;
  final VoidCallback? onResolve;
  final bool showActions;

  const AlertBanner({
    super.key,
    required this.alert,
    this.onTap,
    this.onResolve,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getAlertColor(alert.level.value);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingM),
        padding: const EdgeInsets.all(AppTheme.paddingL),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: color.withValues(alpha: 0.5),
            width: 2,
          ),
          boxShadow: alert.level == AlertLevel.emergency
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ]
              : AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Ícone
                Container(
                  padding: const EdgeInsets.all(AppTheme.paddingS),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Icon(
                    _getTypeIcon(),
                    color: color,
                    size: 24,
                  ),
                ),

                const SizedBox(width: AppTheme.paddingM),

                // Título e nível
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.paddingS,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          alert.level.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Badge de emergência
                if (alert.isEmergency)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.paddingS,
                      vertical: AppTheme.paddingXS,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.emergencyColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '🚨 URGENTE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  )
                      .animate(
                        onPlay: (controller) => controller.repeat(),
                      )
                      .fadeOut(duration: 500.ms)
                      .then()
                      .fadeIn(duration: 500.ms),
              ],
            ),

            const SizedBox(height: AppTheme.paddingM),

            // Mensagem
            Text(
              alert.message,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: AppTheme.paddingM),

            // Footer
            Row(
              children: [
                // Timestamp
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: AppTheme.textTertiary,
                ),
                const SizedBox(width: 4),
                Text(
                  alert.timeAgo,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textTertiary,
                  ),
                ),

                const Spacer(),

                // BotÀo de resolver
                if (showActions && !alert.resolved && onResolve != null)
                  TextButton.icon(
                    onPressed: onResolve,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Resolver'),
                    style: TextButton.styleFrom(
                      foregroundColor: color,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.paddingM,
                        vertical: AppTheme.paddingS,
                      ),
                    ),
                  ),

                // Badge de resolvido
                if (alert.resolved)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.paddingM,
                      vertical: AppTheme.paddingS,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.normalColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusS),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppTheme.normalColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Resolvido',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.normalColor,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideX(begin: -0.2, end: 0, duration: 300.ms);
  }

  IconData _getTypeIcon() {
    switch (alert.type) {
      case AlertType.gas:
        return Icons.air;
      case AlertType.fire:
        return Icons.local_fire_department;
      case AlertType.temperature:
        return Icons.thermostat;
      case AlertType.airQuality:
        return Icons.cloud;
      case AlertType.system:
        return Icons.settings;
    }
  }
}

/// ============================================================================
/// COMPACT ALERT BANNER (versÀo simplificada)
/// ============================================================================

class CompactAlertBanner extends StatelessWidget {
  final AlertModel alert;
  final VoidCallback? onTap;

  const CompactAlertBanner({
    super.key,
    required this.alert,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getAlertColor(alert.level.value);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingS),
        padding: const EdgeInsets.all(AppTheme.paddingM),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusS),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Ícone
            Icon(
              _getTypeIcon(),
              color: color,
              size: 20,
            ),

            const SizedBox(width: AppTheme.paddingM),

            // Texto
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    alert.timeAgo,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),

            // Status
            if (alert.resolved)
              Icon(
                Icons.check_circle,
                color: AppTheme.normalColor,
                size: 20,
              )
            else
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getTypeIcon() {
    switch (alert.type) {
      case AlertType.gas:
        return Icons.air;
      case AlertType.fire:
        return Icons.local_fire_department;
      case AlertType.temperature:
        return Icons.thermostat;
      case AlertType.airQuality:
        return Icons.cloud;
      case AlertType.system:
        return Icons.settings;
    }
  }
}

/// ============================================================================
/// ALERT LIST (lista de alertas)
/// ============================================================================

class AlertList extends StatelessWidget {
  final List<AlertModel> alerts;
  final Function(AlertModel)? onAlertTap;
  final Function(AlertModel)? onResolve;
  final bool showActions;
  final bool compact;

  const AlertList({
    super.key,
    required this.alerts,
    this.onAlertTap,
    this.onResolve,
    this.showActions = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.paddingXL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: AppTheme.normalColor.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.paddingM),
              Text(
                'Nenhum alerta',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: AppTheme.paddingS),
              Text(
                'Sistema operando normalmente',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: alerts.length,
      itemBuilder: (context, index) {
        final alert = alerts[index];

        if (compact) {
          return CompactAlertBanner(
            alert: alert,
            onTap: onAlertTap != null ? () => onAlertTap!(alert) : null,
          );
        }

        return AlertBanner(
          alert: alert,
          onTap: onAlertTap != null ? () => onAlertTap!(alert) : null,
          onResolve: onResolve != null && !alert.resolved
              ? () => onResolve!(alert)
              : null,
          showActions: showActions,
        );
      },
    );
  }
}


