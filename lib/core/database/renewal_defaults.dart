/// Itens padrão da lista de renovação do CR, e a troca dos textos antigos
/// (que citavam o SisGCorp) pelos atuais em quem já tinha a lista.
class RenewalDefaults {
  RenewalDefaults._();

  static const _secondAddress = 'Comprovante do segundo endereço de guarda, se houver';
  static const _validCrafs = 'CRAFs das armas dentro da validade';

  static const titles = [
    'Pedido de renovação do CR no Portal da Polícia Federal (gov.br)',
    'Documento de identidade (cópia)',
    'Comprovante de residência atualizado',
    _secondAddress,
    'Certidões negativas (Federal, Estadual, Militar e Eleitoral)',
    'Comprovante de ocupação lícita',
    'Laudo de aptidão psicológica (psicólogo credenciado pela PF)',
    'Comprovante de capacidade técnica (instrutor credenciado pela PF)',
    'Comprovante de filiação ao clube de tiro',
    'Comprovante de habitualidade emitido pela entidade de tiro',
    'DSA - Declaração de Segurança do Acervo',
    _validCrafs,
    'GRU / taxa paga',
  ];

  /// Texto da versão 1.0.4 -> texto atual.
  static const _renamed = {
    'Requerimento de renovação (SisGCorp)':
        'Pedido de renovação do CR no Portal da Polícia Federal (gov.br)',
    'Laudo de aptidão psicológica (psicólogo credenciado)':
        'Laudo de aptidão psicológica (psicólogo credenciado pela PF)',
    'Comprovante de capacidade técnica (instrutor credenciado)':
        'Comprovante de capacidade técnica (instrutor credenciado pela PF)',
    'Comprovante de habitualidade (relatório do app)':
        'Comprovante de habitualidade emitido pela entidade de tiro',
    'Declaração de local seguro do acervo': 'DSA - Declaração de Segurança do Acervo',
  };

  /// O que mudar numa lista existente. Só mexe em itens com o texto padrão
  /// antigo, idêntico; o que a pessoa escreveu, apagou ou marcou fica como
  /// está. Itens novos entram no fim, e só se a lista ainda era a padrão.
  static ({Map<int, String> renames, List<String> additions}) upgradePlan(
    List<Map<String, Object?>> rows,
  ) {
    final renames = <int, String>{};
    final existing = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final title = rows[i]['title'] as String;
      final updated = _renamed[title];
      if (updated != null) renames[i] = updated;
      existing.add(updated ?? title);
    }
    return (
      renames: renames,
      additions: renames.isEmpty
          ? const []
          : [_secondAddress, _validCrafs].where((t) => !existing.contains(t)).toList(),
    );
  }

  /// Aplica [upgradePlan] a uma lista em memória (backup de versão antiga).
  static List<Map<String, Object?>> upgradeRows(List<Map<String, Object?>> rows) {
    final plan = upgradePlan(rows);
    var sort = nextSort(rows);
    return [
      for (var i = 0; i < rows.length; i++)
        if (plan.renames[i] case final title?) {...rows[i], 'title': title} else rows[i],
      for (final title in plan.additions) {'title': title, 'done': 0, 'sort': sort++},
    ];
  }

  static int nextSort(List<Map<String, Object?>> rows) =>
      rows.fold<int>(-1, (m, r) => (r['sort'] as int? ?? 0) > m ? (r['sort'] as int? ?? 0) : m) + 1;
}
