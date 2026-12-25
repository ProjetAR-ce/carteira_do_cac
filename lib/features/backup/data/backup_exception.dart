/// Erro de backup com mensagem pronta para mostrar à pessoa.
class BackupException implements Exception {
  final String message;
  BackupException(this.message);

  @override
  String toString() => message;
}
