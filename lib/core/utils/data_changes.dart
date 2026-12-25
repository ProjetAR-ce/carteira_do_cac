import 'package:flutter/foundation.dart';

/// Avisa que algo do acervo foi gravado, apagado ou restaurado. Os
/// repositórios chamam [notify]; quem mostra um resumo dos dados (situação do
/// backup, por exemplo) escuta e se atualiza.
class DataChanges extends ChangeNotifier {
  DataChanges._();
  static final DataChanges instance = DataChanges._();

  void notify() => notifyListeners();
}
