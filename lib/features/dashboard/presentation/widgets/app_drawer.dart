import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../approach/presentation/approach_screen.dart';
import '../../../habituality/presentation/habituality_screen.dart';

/// Menu lateral recolhível com as funcionalidades secundárias, tiradas da
/// tela inicial para deixá-la mais enxuta. É um `Drawer` padrão do Material
/// (sobreposto, não redimensiona o corpo da tela), então já é responsivo por
/// natureza em qualquer largura de tela.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String label, Widget screen) {
      return ListTile(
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
          Navigator.of(context).pop();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
        },
      );
    }

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset('assets/icons/app_icon.png', width: 36, height: 36),
                  ),
                  const SizedBox(width: 12),
                  const Text('Carteira CAC',
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 8),
            tile(Icons.photo_library_rounded, 'Galeria de Documentos', const ApproachScreen()),
            tile(Icons.event_note_rounded, 'Lembrete de Frequências', const HabitualityScreen()),
            // Munição e Renovação continuam fora do menu — ainda não estão
            // prontas o suficiente pra lançar (feedback de atiradores
            // testando o app). Código fica intacto pra quando forem
            // retrabalhadas.
          ],
        ),
      ),
    );
  }
}
