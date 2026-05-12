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

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('ConfiguraÃ§Ãµes'),
        backgroundColor: AppColors.backgroundDark,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: AppColors.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'UsuÃ¡rio',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'Sem email',
                        style: const TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.white),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('Dispositivo'),
          const SizedBox(height: 12),

          _buildSettingCard(
            icon: Icons.router,
            iconColor: AppColors.info,
            title: 'ID do Dispositivo',
            subtitle: 'device_001',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('Offline', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('NotificaÃ§Ãµes'),
          const SizedBox(height: 12),

          _buildSettingCard(
            icon: Icons.volume_up,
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
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('Sobre'),
          const SizedBox(height: 12),

          _buildSettingCard(
            icon: Icons.info,
            iconColor: AppColors.info,
            title: 'Versão do App',
            subtitle: '1.0.0',
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              onPressed: () => _handleLogout(context),
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Sair da Conta', style: TextStyle(fontSize: 16, color: AppColors.error, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          const SizedBox(height: 24),

          Center(
            child: Text('Desenvolvido por Jefferson', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: iconColor.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        subtitle: subtitle != null ? Text(subtitle, style: TextStyle(fontSize: 14, color: AppColors.textSecondary)) : null,
        trailing: trailing,
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text('Sair da conta?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('VocÃª precisarÃ¡ fazer login novamente.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }
}






