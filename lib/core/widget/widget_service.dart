import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import '../../shared/models/document_model.dart';
import '../../shared/models/weapon.dart';

class WidgetService {
  static const _appGroupId = 'group.br.com.carteiracac';
  static const _widgetName = 'CacWidget';

  static Future<void> update({
    required List<Weapon> weapons,
    required List<DocumentModel> expiringDocs,
  }) async {
    await HomeWidget.setAppGroupId(_appGroupId);

    final alertCount = expiringDocs
        .where((d) => d.expiryStatus != ExpiryStatus.ok && d.expiryStatus != ExpiryStatus.noExpiry)
        .length;

    final fmt = DateFormat('dd/MM/yy');
    String nextExpiry = '';
    if (expiringDocs.isNotEmpty) {
      final next = expiringDocs.first;
      if (next.expiryDate != null) {
        nextExpiry = 'Próximo: ${next.title} em ${fmt.format(next.expiryDate!)}';
      }
    }

    await HomeWidget.saveWidgetData<int>('weapon_count', weapons.length);
    await HomeWidget.saveWidgetData<int>('alert_count', alertCount);
    await HomeWidget.saveWidgetData<String>('next_expiry', nextExpiry);

    await HomeWidget.updateWidget(
      androidName: _widgetName,
      iOSName: _widgetName,
    );
  }
}
