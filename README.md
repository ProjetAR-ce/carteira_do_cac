<div align="center">

<img src="assets/icons/app_icon.png" alt="Carteira do CAC" width="120" />

# Carteira do CAC

**Seus documentos, seu acervo de armas e seus prazos, organizados no seu aparelho.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Plataforma-Android%20%7C%20iOS-3DDC84?logo=android&logoColor=white)](#como-rodar)
[![Offline First](https://img.shields.io/badge/Funciona-sem%20internet-1F3023)](#-privacidade)
[![Status](https://img.shields.io/badge/Status-Beta-c9a85c)](#)
[![Licença](https://img.shields.io/badge/Licença-Todos%20os%20direitos%20reservados-lightgrey)](#licença)

</div>

---

App para o **CAC** (Colecionador, Atirador Desportivo e Caçador) organizar
tudo o que hoje vive espalhado em pastas, grupos de WhatsApp e papel: os
documentos pessoais, o acervo de armas com seus documentos vinculados, os
prazos de vencimento e o histórico de habitualidade — tudo isso guardado
**no celular**, sem depender de internet.

O app é **gratuito**, para maiores de 18 anos, e mantido por publicidade de
clubes de tiro e despachantes, identificada na tela inicial. Quem quiser pode
apoiar com uma compra opcional pela loja, que não libera nenhum recurso.

> App privado, sem vínculo com órgão público. Ele organiza cópias e não emite
> documento oficial.

## ✨ Funcionalidades

| | |
|---|---|
| 🗂️ **Documentos pessoais** | CR, documento de identidade e outros, com data de emissão e validade. |
| 🔫 **Acervo de armas** | Cadastro com documentos vinculados (CRAF, guias e outros) — cada tela mostra só os tipos que fazem sentido no contexto. Foto pré-definida por tipo de arma (pistola, revólver, carabina/fuzil, espingarda), com opção de trocar pela foto real. |
| 📸 **Anexos** | Fotografe o documento com a câmera, escolha da galeria ou anexe um **PDF** direto dos arquivos do celular. Visualizador embutido de imagem e PDF. |
| 🔔 **Alertas de vencimento** | Notificações locais antes dos documentos vencerem, com status colorido (em dia, atenção, alerta, urgente, vencido) e um aviso destacado na tela inicial quando algo vence em até 7 dias. |
| 🔒 **Proteção por biometria** | Na primeira abertura o app pergunta se você quer protegê-lo com o bloqueio do próprio celular (biometria / PIN / padrão). Também dá pra criar um PIN exclusivo do app. |
| 🎯 **Habitualidade** | Registro de treinos e competições por ano, com relatório anual em **PDF** para a sua organização. A comprovação oficial é da entidade de tiro. |
| 📦 **Controle de munição** | Saldo por calibre (compras − consumo); registrar um treino pode descontar do estoque automaticamente. |
| 🪪 **Galeria de Documentos** | Documentos em tela cheia (CR primeiro, depois os de cada arma) para consultar rápido. |
| 💾 **Backup criptografado** | Exporta um arquivo `.cacbkp` (AES-256 com senha) com todo o acervo, fotos e PDFs, para restaurar em outro celular. Sem o arquivo e a senha não há recuperação. |
| 📂 **Menu lateral recolhível** | Tela inicial enxuta (armas + documentos pessoais); as demais funções ficam a um toque de distância no menu lateral. |

Todas as funcionalidades secundárias vivem num menu lateral recolhível —
a tela inicial mostra só o essencial: seu acervo de armas e seus
documentos pessoais.

## 🔐 Privacidade

O acervo (armas, documentos, fotos, PDFs, habitualidade e munição) fica
**no aparelho**, sem cópia conosco. No iPhone, o Backup do iCloud, se ligado,
pode incluir os dados do app; no Android nada vai sozinho ao Google Drive. Desinstalar, formatar ou perder o celular apaga tudo;
só o backup feito pela pessoa permite recuperar.

O app usa a internet para baixar os anúncios. A contagem de exibições e cliques
começa desligada e só acontece se a pessoa permitir; nesse caso o servidor
registra o anúncio, o estado aproximado e um código diário, sem gravar o IP
junto desses registros.

- [Política de privacidade](docs/politica-de-privacidade.md)
  (pública em https://carteiradocac.projetarsolucoes.com/politica-de-privacidade)
- [Termos de uso](docs/termos-de-uso.md)

Esses dois arquivos são a fonte única: o app traz o mesmo texto em
`lib/features/legal/data/legal_texts.dart`, e um teste confere se estão iguais.

## 🧱 Stack

- [Flutter](https://flutter.dev) (Dart 3), Material 3, tema escuro
- Estado: `flutter_riverpod` · Navegação: `go_router`
- Banco local: `sqflite` · Segredos: `flutter_secure_storage`
- Biometria: `local_auth` · Notificações: `flutter_local_notifications`
- Anexos: `image_picker`, `file_picker`, `flutter_pdfview`
- Relatórios em PDF: pacote `pdf`

## 🚀 Como rodar

Pré-requisito: [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado (canal stable).

```bash
git clone https://github.com/ProjetAR-ce/carteira_do_cac.git
cd carteira_do_cac
flutter pub get
flutter run
```

> Para assinar o release Android, copie `android/key.properties` e
> `android/upload-keystore.jks` da máquina original. Nenhum dos dois é
> versionado neste repositório.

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

## 📁 Estrutura do projeto

```
lib/
├── core/            # tema, rotas, banco de dados, notificações, utilitários
├── features/
│   ├── about/       # tela Sobre e política de privacidade
│   ├── ammo/        # controle de munição por calibre
│   ├── approach/    # Galeria de Documentos (tela cheia)
│   ├── auth/        # bloqueio por biometria/PIN e tela de primeira abertura
│   ├── backup/      # exportar/restaurar backup criptografado
│   ├── dashboard/   # tela principal (armas + documentos pessoais) e menu lateral
│   ├── documents/   # cadastro/edição de documentos e anexos
│   ├── habituality/ # registro de treinos/competições e relatório em PDF
│   ├── legal/       # aceite, termos e textos legais
│   ├── renewal/     # checklist e contatos de renovação do CR (fora do menu)
│   ├── settings/    # configurações (segurança, notificações, backup)
│   ├── sponsors/    # publicidade de clubes e despachantes
│   ├── support/     # apoio voluntário, comprado na loja (não libera recurso)
│   └── weapons/     # acervo de armas e documentos vinculados
└── shared/          # modelos e widgets reutilizáveis (ex: arte por tipo de arma)
```

## 🧪 Testes

```bash
flutter analyze
flutter test
```

## 📜 Licença

Repositório público para fins de transparência e portfólio — **todos os
direitos reservados**. Uso, cópia ou redistribuição do código exigem
autorização prévia do autor.

## 💬 Contato

PROJETAR SOLUCOES TECNOLOGIA LTDA, CNPJ 59.890.944/0001-24.
Dúvidas, sugestões ou publicidade de clubes de tiro e despachantes:
**licencaambiental@projetarsolucoes.com**

---

<div align="center">

Feito com 🎯 e Flutter para a comunidade CAC brasileira.

</div>
