import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Política de privacidade embutida no app — precisa funcionar offline,
/// como todo o resto. A versão pública (mesma redação) fica em
/// docs/politica-de-privacidade.md e é a URL informada nas lojas.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'Resumo',
      'O Carteira do CAC foi feito para funcionar 100% no seu aparelho. Seus '
          'dados de armas, documentos, fotos e PDFs nunca são enviados para '
          'nossos servidores — até porque não temos servidores que recebam '
          'dados de usuários. Não exigimos cadastro, não pedimos e-mail, não '
          'coletamos estatísticas de uso e não usamos rastreadores.',
    ),
    (
      '1. Dados que o app armazena (somente no seu aparelho)',
      '• Cadastro de armas (nome, marca, calibre, número de série, SIGMA, fotos);\n'
          '• Documentos (tipo, datas, fotos e PDFs anexados);\n'
          '• PIN do aplicativo, guardado apenas como hash criptográfico no '
          'armazenamento seguro do sistema (nunca em texto puro);\n'
          '• Preferências do aplicativo.\n\n'
          'Tudo fica na área privada do app, protegida pelo sistema '
          'operacional, e só existe no seu celular.',
    ),
    (
      '2. O que o app NÃO faz',
      '• Não coleta, transmite, vende nem compartilha dados pessoais;\n'
          '• Não exige conta ou cadastro;\n'
          '• Não usa analytics, publicidade rastreada ou rastreadores;\n'
          '• Não acessa seus contatos, localização ou mensagens.',
    ),
    (
      '3. Biometria (digital / Face ID)',
      'O desbloqueio por biometria é processado pelo próprio sistema '
          'operacional. O app nunca vê nem armazena sua digital ou seu rosto — '
          'apenas recebe do sistema a resposta "autenticado" ou "não '
          'autenticado".',
    ),
    (
      '4. Uso de internet (banners e doações)',
      'O app usa internet apenas para: (1) baixar os banners dos apoiadores '
          'exibidos na tela inicial — uma requisição comum de download, sem '
          'nenhum dado pessoal ou do seu acervo junto; e (2) gerar o PIX de '
          'doação, quando VOCÊ decide apoiar o app — nesse caso apenas o '
          'valor escolhido é enviado ao processador de pagamentos AbacatePay '
          '(abacatepay.com), que gera o QR Code. Nada do seu acervo é '
          'enviado. O app funciona normalmente sem internet.',
    ),
    (
      '5. Permissões solicitadas',
      '• Câmera — fotografar seus documentos e armas;\n'
          '• Fotos/arquivos — anexar imagens da galeria e PDFs;\n'
          '• Notificações — avisar vencimentos próximos;\n'
          '• Biometria — desbloquear o aplicativo.\n\n'
          'Todas são opcionais: negar uma permissão só desativa o recurso '
          'correspondente.',
    ),
    (
      '6. Exclusão de dados',
      'Você pode apagar qualquer arma ou documento dentro do app. Para apagar '
          'tudo, basta desinstalar o aplicativo — como não mantemos cópia de '
          'nada, a exclusão é imediata e definitiva.',
    ),
    (
      '7. Crianças e adolescentes',
      'O app destina-se a Colecionadores, Atiradores Desportivos e Caçadores '
          'registrados, e não é direcionado a menores de 18 anos.',
    ),
    (
      '8. LGPD (Lei nº 13.709/2018)',
      'Como os dados ficam exclusivamente no seu aparelho e sob seu controle, '
          'você exerce diretamente os direitos de acesso, correção e exclusão '
          'previstos na LGPD dentro do próprio app.',
    ),
    (
      '9. Contato',
      'Dúvidas sobre privacidade: projetoarce@gmail.com',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Política de Privacidade'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: responsivePadding(context, horizontal: 20, top: 20, bottom: 20),
        children: [
          const Text(
            'Última atualização: 19 de julho de 2026',
            style: TextStyle(color: AppColors.textDisabled, fontSize: 12),
          ),
          const SizedBox(height: 20),
          for (final (title, body) in _sections) ...[
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
