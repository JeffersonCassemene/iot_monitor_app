import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../design_system/app_colors.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  final bool alarmeSonoroAtivo;
  final Function(bool) onAlarmeSonoroChanged;

  const SettingsScreen({
    super.key,
    required this.alarmeSonoroAtivo,
    required this.onAlarmeSonoroChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _alarmeSonoro;

  @override
  void initState() {
    super.initState();
    _alarmeSonoro = widget.alarmeSonoroAtivo;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? 'Usuario';
    final email = user?.email ?? 'Sem email';

    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          // Background blob
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 240,
              height: 240,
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
                      _glassBtn(
                        Icons.arrow_back,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      const Text('Configuracoes',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    children: [
                      // Profile card
                      _glassContainer(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primaryLight
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  name.isNotEmpty
                                      ? name[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(email,
                                      style: const TextStyle(
                                          color: Color(0xFF8E94A0),
                                          fontSize: 13)),
                                ],
                              ),
                            ),
                            _glassBtn(
                              Icons.edit_outlined,
                              () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const EditProfileScreen())),
                              small: true,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      _sectionLabel('Dispositivo'),
                      const SizedBox(height: 10),
                      _settingTile(
                        icon: Icons.router_outlined,
                        iconColor: AppColors.info,
                        title: 'ID do Dispositivo',
                        subtitle: 'device_001',
                        trailing: _badge('Offline', AppColors.error),
                      ),

                      const SizedBox(height: 20),
                      _sectionLabel('Notificacoes'),
                      const SizedBox(height: 10),
                      _settingTile(
                        icon: Icons.volume_up_outlined,
                        iconColor: AppColors.primary,
                        title: 'Alarme Sonoro',
                        subtitle: 'Tocar som ao receber alerta',
                        trailing: Switch(
                          value: _alarmeSonoro,
                          onChanged: (value) {
                            setState(() => _alarmeSonoro = value);
                            widget.onAlarmeSonoroChanged(value);
                          },
                          activeColor: AppColors.primary,
                          trackColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.primary.withOpacity(0.3)
                                : Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _settingTile(
                        icon: Icons.notifications_outlined,
                        iconColor: AppColors.warning,
                        title: 'Notificacoes Push',
                        subtitle: 'Alertas via Firebase Messaging',
                        trailing: _badge('Ativo', AppColors.success),
                      ),

                      const SizedBox(height: 20),
                      _sectionLabel('Limiares dos Sensores'),
                      const SizedBox(height: 10),
                      _settingTile(
                        icon: Icons.local_gas_station_outlined,
                        iconColor: AppColors.gas,
                        title: 'MQ-2 (Gas inflamavel)',
                        subtitle: 'Moderado: 400 ppm | Critico: 800 ppm',
                      ),
                      const SizedBox(height: 8),
                      _settingTile(
                        icon: Icons.air,
                        iconColor: AppColors.info,
                        title: 'MQ-135 (Qualidade do ar)',
                        subtitle: 'Moderado: 300 ppm | Critico: 600 ppm',
                      ),
                      const SizedBox(height: 8),
                      _settingTile(
                        icon: Icons.thermostat_outlined,
                        iconColor: AppColors.temperature,
                        title: 'Temperatura',
                        subtitle: 'Moderada: 35°C | Critica: 50°C',
                      ),

                      const SizedBox(height: 20),
                      _sectionLabel('Sobre o App'),
                      const SizedBox(height: 10),
                      _settingTile(
                        icon: Icons.info_outlined,
                        iconColor: AppColors.info,
                        title: 'Versao do App',
                        subtitle: '1.0.0 — IoT Monitor ESP32',
                      ),
                      const SizedBox(height: 8),
                      _settingTile(
                        icon: Icons.code_outlined,
                        iconColor: const Color(0xFF8B5CF6),
                        title: 'Desenvolvido por',
                        subtitle: 'Jefferson',
                      ),

                      const SizedBox(height: 32),
                      // Logout button
                      GestureDetector(
                        onTap: () => _handleLogout(context),
                        child: _glassContainer(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          borderColor: AppColors.error.withOpacity(0.4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout, color: AppColors.error, size: 20),
                              const SizedBox(width: 10),
                              Text('Sair da Conta',
                                  style: TextStyle(
                                      color: AppColors.error,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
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

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(text,
          style: const TextStyle(
              color: Color(0xFF8E94A0),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8)),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: _glassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Color(0xFF8E94A0), fontSize: 12)),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
            if (onTap != null && trailing == null)
              const Icon(Icons.chevron_right,
                  color: Color(0xFF6B7280), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback onTap, {bool small = false}) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.all(small ? 8 : 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: Icon(icon,
                color: Colors.white70, size: small ? 18 : 20),
          ),
        ),
      ),
    );
  }

  Widget _glassContainer({
    required Widget child,
    EdgeInsets? padding,
    Color? borderColor,
  }) {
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
                color: borderColor ?? Colors.white.withOpacity(0.1), width: 1),
          ),
          child: child,
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E2430),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sair da conta?',
            style: TextStyle(color: Colors.white, fontSize: 17)),
        content: const Text('Voce precisara fazer login novamente.',
            style: TextStyle(color: Color(0xFF8E94A0))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar',
                style: TextStyle(color: Color(0xFF8E94A0))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await FirebaseAuth.instance.signOut();
      // ✅ O StreamBuilder em main.dart detecta o signOut e volta para LoginScreen.
      // Não é necessário navegar manualmente.
    }
  }
}
