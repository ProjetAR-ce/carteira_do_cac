import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import '../../features/documents/data/document_repository.dart';
import '../../features/habituality/data/habituality_repository.dart';
import '../../features/weapons/data/weapon_repository.dart';
import '../../shared/models/document_model.dart';

/// Alimenta o widget da tela inicial (armas, vencimentos e habitualidade).
/// Chame [sync] no início do app e depois de qualquer mudança relevante —
/// ele consulta os repositórios direto, sem depender de providers.
class WidgetService {
  static const _appGroupId = 'group.br.com.carteiracac';
  static const _widgetName = 'CacWidget';

  static Future<void> sync() async {
    try {
      final weapons = await WeaponRepository().getAll();
      final expiring = await DocumentRepository().getExpiringSoon(90);
      final year = DateTime.now().year;
      final habitualityCount = await HabitualityRepository().countForYear(year);

      await HomeWidget.setAppGroupId(_appGroupId);

      final alertCount = expiring
          .where((d) => d.expiryStatus != ExpiryStatus.ok && d.expiryStatus != ExpiryStatus.noExpiry)
          .length;

      final fmt = DateFormat('dd/MM/yy');
      String nextExpiry = '';
      final withDate = expiring.where((d) => d.expiryDate != null);
      if (withDate.isNotEmpty) {
        final next = withDate.first;
        nextExpiry = 'Próximo: ${next.title} em ${fmt.format(next.expiryDate!)}';
      }

      await HomeWidget.saveWidgetData<int>('weapon_count', weapons.length);
      await HomeWidget.saveWidgetData<int>('alert_count', alertCount);
      await HomeWidget.saveWidgetData<String>('next_expiry', nextExpiry);
      await HomeWidget.saveWidgetData<int>('habituality_count', habitualityCount);
      await HomeWidget.saveWidgetData<int>('habituality_year', year);

      await HomeWidget.updateWidget(androidName: _widgetName, iOSName: _widgetName);
    } catch (_) {
      // Widget é acessório: nunca pode derrubar o app.
    }
  }
}
