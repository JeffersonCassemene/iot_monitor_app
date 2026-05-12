import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../core/constants.dart';

/// ============================================================================
/// STATUS CARD
/// ============================================================================
/// Card que mostra o status geral do sistema com animações

class StatusCard extends StatelessWidget {
  final int alertLevel;
  final String status;
  final bool isOnline;
  final VoidCallback? onTap;

  const StatusCard({
    super.key,
    required this.alertLevel,
    required this.status,
    this.isOnline = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getAlertColor(alertLevel);
    final gradient = AppTheme.getAlertGradient(alertLevel);
    final icon = AppTheme.getAlertIcon(alertLevel);
    final message = AppConstants.alertMessages[alertLevel] ?? '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: AppTheme.elevatedShadow,
        ),
        child: Stack(
          children: [
            // Efeito de brilho de fundo
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Conteúdo
            Padding(
              padding: const EdgeInsets.all(AppTheme.paddingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      // Ícone principal
                      Container(
                        padding: const EdgeInsets.all(AppTheme.paddingM),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: Icon(
                          icon,
                          size: 32,
                          color: Colors.white,
                        ),
                      )
                          .animate(
                            onPlay: (controller) => controller.repeat(),
                          )
                          .scale(
                            duration: alertLevel >= 3 ? 800.ms : 0.ms,
                            curve: Curves.easeInOut,
                            begin: const Offset(1, 1),
                            end: const Offset(1.1, 1.1),
                          ),

                      const SizedBox(width: AppTheme.paddingM),

                      // Status e título
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                // Indicador online/offline
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: isOnline ? Colors.greenAccent : Colors.grey,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isOnline ? 'Online' : 'Offline',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Seta se tiver onTap
                      if (onTap != null)
                        Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.white.withValues(alpha: 0.7),
                          size: 20,
                        ),
                    ],
                  ),

                  const SizedBox(height: AppTheme.paddingL),

                  // Mensagem
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.95),
                      height: 1.5,
                    ),
                  ),

                  // Indicador de emergência piscando
                  if (alertLevel >= 3) ...[
                    const SizedBox(height: AppTheme.paddingM),
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.white,
                          size: 20,
                        )
                            .animate(
                              onPlay: (controller) => controller.repeat(),
                            )
                            .fadeOut(
                              duration: 500.ms,
                            )
                            .then()
                            .fadeIn(
                              duration: 500.ms,
                            ),
                        const SizedBox(width: 8),
                        Text(
                          'ATENÇÀO IMEDIATA NECESSÁRIA',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                            .animate(
                              onPlay: (controller) => controller.repeat(),
                            )
                            .fadeOut(
                              duration: 500.ms,
                            )
                            .then()
                            .fadeIn(
                              duration: 500.ms,
                            ),
                      ],
                    ),
                  ],
                ],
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
}

/// ============================================================================
/// COMPACT STATUS CARD (versÀo menor)
/// ============================================================================

class CompactStatusCard extends StatelessWidget {
  final int alertLevel;
  final String status;
  final VoidCallback? onTap;

  const CompactStatusCard({
    super.key,
    required this.alertLevel,
    required this.status,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = AppTheme.getAlertGradient(alertLevel);
    final icon = AppTheme.getAlertIcon(alertLevel);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.paddingL,
          vertical: AppTheme.paddingM,
        ),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: AppTheme.paddingM),
            Expanded(
              child: Text(
                status,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.white.withValues(alpha: 0.7),
                size: 16,
              ),
          ],
        ),
      ),
    );
  }
}


