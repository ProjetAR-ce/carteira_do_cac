import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../backup/presentation/backup_screen.dart';
import '../../../gallery/presentation/document_gallery_screen.dart';
import '../../../habituality/presentation/habituality_screen.dart';
import '../../../settings/presentation/settings_screen.dart';

/// Menu lateral com as funcionalidades secundárias, tiradas da tela inicial
/// para deixá-la mais enxuta.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String label, Widget screen) {
      return ListTile(
        minTileHeight: 56,
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.accent, size: 20),
        ),
        title: Text(label, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
        onTap: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
        },
      );
    }

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset('assets/icons/app_icon.png', width: 36, height: 36),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      AppConstants.appName,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 8),
            tile(Icons.photo_library_rounded, 'Galeria de Documentos', const DocumentGalleryScreen()),
            tile(Icons.event_note_rounded, 'Lembrete de Frequências', const HabitualityScreen()),
            tile(Icons.save_alt_rounded, 'Backup e troca de celular', const BackupScreen()),
            tile(Icons.settings_outlined, 'Configurações', const SettingsScreen()),
            // Munição e Renovação continuam fora do menu: ainda não estão
            // prontas para lançar (retorno de atiradores testando o app).
          ],
        ),
      ),
    );
  }
}
