/// Contas de calendário por dia civil, ignorando a hora. Um documento que
/// vence "amanhã" falta 1 dia tanto às 8h quanto às 23h.
class CivilDate {
  CivilDate._();

  /// Dias corridos de [from] até [to] (negativo se [to] já passou).
  /// Compara em UTC para que horário de verão não encurte nenhum dia.
  static int daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;

  /// Mesmo dia civil deslocado de [days], no horário local informado.
  static DateTime shift(DateTime date, int days, {int hour = 0}) =>
      DateTime(date.year, date.month, date.day + days, hour);
}
