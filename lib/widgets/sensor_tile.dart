import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../core/constants.dart';

/// ============================================================================
/// SENSOR TILE
/// ============================================================================
/// Widget que exibe informações de um sensor individual

class SensorTile extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final double percentage; // 0-100
  final bool isWarning;
  final bool isDanger;
  final VoidCallback? onTap;

  const SensorTile({
    super.key,
    required this.title,
    required this.value,
    this.unit = '',
    required this.icon,
    this.percentage = 0,
    this.isWarning = false,
    this.isDanger = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Define cor baseado no estado
    Color statusColor = AppTheme.normalColor;
    if (isDanger) {
      statusColor = AppTheme.severeColor;
    } else if (isWarning) {
      statusColor = AppTheme.moderateColor;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.paddingL),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: isDanger || isWarning
                ? statusColor.withValues(alpha: 0.3)
                : Colors.transparent,
            width: 2,
          ),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header com ícone e título
            Row(
              children: [
                // Ícone
                Container(
                  padding: const EdgeInsets.all(AppTheme.paddingS),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Icon(
                    icon,
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppTheme.paddingM),

                // Título
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                // Indicador de status
                if (isDanger || isWarning)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  )
                      .animate(
                        onPlay: (controller) => controller.repeat(),
                      )
                      .fadeOut(duration: 800.ms)
                      .then()
                      .fadeIn(duration: 800.ms),
              ],
            ),

            const SizedBox(height: AppTheme.paddingM),

            // Valor principal
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Text(
                    unit,
                    style: TextStyle(
                      fontSize: 16,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: AppTheme.paddingM),

            // Barra de progresso
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusRound),
              child: LinearProgressIndicator(
                value: percentage / 100,
                backgroundColor: AppTheme.surfaceColor,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                minHeight: 6,
              ),
            ),

            const SizedBox(height: AppTheme.paddingXS),

            // Texto de status
            Text(
              _getStatusText(),
              style: TextStyle(
                fontSize: 12,
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.2, end: 0, duration: 300.ms);
  }

  String _getStatusText() {
    if (isDanger) return 'CRÍTICO';
    if (isWarning) return 'AtençÀo';
    return 'Normal';
  }
}

/// ============================================================================
/// COMPACT SENSOR TILE (versÀo horizontal compacta)
/// ============================================================================

class CompactSensorTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  const CompactSensorTile({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tileColor = color ?? AppTheme.primaryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.paddingM),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            // Ícone
            Container(
              padding: const EdgeInsets.all(AppTheme.paddingS),
              decoration: BoxDecoration(
                color: tileColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
              child: Icon(
                icon,
                color: tileColor,
                size: 20,
              ),
            ),

            const SizedBox(width: AppTheme.paddingM),

            // Texto
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // Seta (se tiver onTap)
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios,
                color: AppTheme.textTertiary,
                size: 14,
              ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// SENSOR GRID (para dashboard)
/// ============================================================================

class SensorGrid extends StatelessWidget {
  final double temperature;
  final double humidity;
  final int gasLevel;
  final int airQuality;
  final bool flameDetected;

  const SensorGrid({
    super.key,
    required this.temperature,
    required this.humidity,
    required this.gasLevel,
    required this.airQuality,
    required this.flameDetected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: context.isMobile ? 2 : 4,
      mainAxisSpacing: AppTheme.paddingM,
      crossAxisSpacing: AppTheme.paddingM,
      childAspectRatio: 1.0,
      children: [
        // Temperatura
        SensorTile(
          title: 'Temperatura',
          value: temperature.toStringAsFixed(1),
          unit: '°C',
          icon: Icons.thermostat,
          percentage: _calculateTempPercentage(temperature),
          isWarning: temperature > AppConstants.tempModerateMax,
          isDanger: temperature > AppConstants.tempSevereMax,
        ),

        // Umidade
        SensorTile(
          title: 'Umidade',
          value: humidity.toStringAsFixed(0),
          unit: '%',
          icon: Icons.water_drop,
          percentage: humidity,
          isWarning: humidity < 30 || humidity > 70,
          isDanger: humidity < 20 || humidity > 80,
        ),

        // Gás
        SensorTile(
          title: 'Gás',
          value: gasLevel.toString(),
          unit: 'ppm',
          icon: Icons.air,
          percentage: _calculateGasPercentage(gasLevel),
          isWarning: gasLevel > AppConstants.gasModerateMax,
          isDanger: gasLevel > AppConstants.gasSevereMax,
        ),

        // Qualidade do Ar
        SensorTile(
          title: 'Qualidade do Ar',
          value: airQuality.toString(),
          unit: 'ppm',
          icon: Icons.cloud,
          percentage: _calculateAirPercentage(airQuality),
          isWarning: airQuality > AppConstants.airModerateMax,
          isDanger: airQuality > AppConstants.airSevereMax,
        ),
      ],
    );
  }

  double _calculateTempPercentage(double temp) {
    if (temp <= 20) return 0;
    if (temp >= 60) return 100;
    return ((temp - 20) / 40) * 100;
  }

  double _calculateGasPercentage(int level) {
    if (level <= 0) return 0;
    if (level >= 1000) return 100;
    return (level / 1000) * 100;
  }

  double _calculateAirPercentage(int level) {
    if (level <= 0) return 0;
    if (level >= 1000) return 100;
    return (level / 1000) * 100;
  }
}


