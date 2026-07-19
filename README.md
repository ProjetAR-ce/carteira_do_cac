# Carteira do CAC

Carteira digital para o **CAC** (Colecionador, Atirador Desportivo e Caçador) — guarde seus documentos, acervo de armas e prazos de validade em um só lugar, **100% offline** no seu celular.

## Funcionalidades

- **Documentos pessoais**: CR, Certificado de Clube e outros, com data de emissão e validade.
- **Acervo de armas**: cadastro das armas com documentos vinculados (CRAF, Guia de Tráfego, Nota Fiscal, Registro SIGMA) — cada tela mostra apenas os tipos de documento que fazem sentido no contexto.
- **Anexos**: fotografe o documento com a câmera, escolha uma foto da galeria ou **anexe um PDF direto dos arquivos do celular**. Visualizador embutido de imagem e PDF.
- **Alertas de vencimento**: notificações locais antes dos documentos vencerem, com status colorido (em dia, atenção, alerta, urgente, vencido).
- **Proteção por biometria**: na primeira abertura o app pergunta se você quer protegê-lo com o bloqueio do próprio celular (Face ID / Touch ID / digital / PIN / padrão). Também é possível criar um PIN exclusivo do app.
- **Habitualidade**: registro de treinos e competições por ano, com relatório anual em **PDF** para a renovação do CR.
- **Controle de munição**: saldo por calibre (compras − consumo); registrar um treino pode descontar do estoque automaticamente.
- **Modo abordagem**: documentos essenciais em tela cheia (CR primeiro, depois os de cada arma) para mostrar rapidamente numa fiscalização.
- **Renovação do CR**: checklist persistente do que juntar + contatos de apoio (despachante, advogado, clube) com atalho de WhatsApp e ligação.
- **Backup criptografado**: exporta um arquivo `.cacbkp` (AES-256 com senha) com todo o acervo, fotos e PDFs — restaure em qualquer celular novo.
- **Offline-first**: todos os dados ficam no aparelho (SQLite + armazenamento seguro). Nada é enviado para servidores.
- **Widget** de tela inicial (Android) com vencimentos e habitualidades do ano.

## Stack

- [Flutter](https://flutter.dev) (Dart 3), Material 3, tema escuro
- Estado: `flutter_riverpod` · Navegação: `go_router`
- Banco local: `sqflite` · Segredos: `flutter_secure_storage`
- Biometria: `local_auth` · Notificações: `flutter_local_notifications`
- Anexos: `image_picker`, `file_picker`, `flutter_pdfview`

## Como rodar

Pré-requisito: [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado (canal stable).

```bash
git clone https://github.com/ProjetAR-ce/carteira_do_cac.git
cd carteira_do_cac
flutter pub get
flutter run
```

> **Chaves locais (fora do git):** copie
> `lib/core/constants/secrets.example.dart` para
> `lib/core/constants/secrets.dart` e preencha a chave da AbacatePay
> (doações via PIX). Sem ela o app compila normalmente, só desativa a
> tela de doação. Para assinar o release Android, copie também
> `android/key.properties` + `android/upload-keystore.jks` da máquina
> original.

### Android (APK)

```bash
flutter build apk --release
# saída: build/app/outputs/flutter-apk/app-release.apk
```

### iOS (requer um Mac com Xcode)

```bash
cd ios && pod install && cd ..
flutter run                       # em um simulador ou iPhone conectado
flutter build ipa --release       # para distribuição (exige conta Apple Developer)
```

No primeiro build no Xcode, selecione seu time de assinatura em
`Runner → Signing & Capabilities`. As permissões de câmera, galeria e
Face ID já estão declaradas no `Info.plist`.

## Estrutura do projeto

```
lib/
├── core/            # tema, rotas, banco de dados, notificações, utilitários
├── features/
│   ├── auth/        # bloqueio por biometria/PIN e tela de primeira abertura
│   ├── dashboard/   # tela principal com documentos pessoais e resumo
│   ├── documents/   # cadastro/edição de documentos e anexos
│   ├── settings/    # configurações (segurança, notificações)
│   └── weapons/     # acervo de armas e documentos vinculados
└── shared/          # modelos e widgets reutilizáveis
```

## Privacidade

Todos os dados ficam apenas no aparelho do usuário — nada é coletado ou
enviado a servidores. Política completa em
[docs/politica-de-privacidade.md](docs/politica-de-privacidade.md)
(use esta URL do GitHub nas fichas da Play Store / App Store).

## Testes

```bash
flutter analyze
flutter test
```
