<div align="center">

<img src="assets/icons/app_icon.png" alt="Carteira do CAC" width="120" />

# Carteira do CAC

**Seus documentos, seu acervo de armas e seus prazos — organizados no bolso, 100% offline.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Plataforma-Android%20%7C%20iOS-3DDC84?logo=android&logoColor=white)](#como-rodar)
[![Offline First](https://img.shields.io/badge/Offline--first-100%25-1F3023)](#privacidade)
[![Status](https://img.shields.io/badge/Status-Beta-c9a85c)](#)
[![Licença](https://img.shields.io/badge/Licença-Todos%20os%20direitos%20reservados-lightgrey)](#licença)

</div>

---

App para o **CAC** (Colecionador, Atirador Desportivo e Caçador) organizar
tudo o que hoje vive espalhado em pastas, grupos de WhatsApp e papel: os
documentos pessoais, o acervo de armas com seus documentos vinculados, os
prazos de vencimento e o histórico de habitualidade — tudo isso guardado
**só no celular**, sem depender de internet nem enviar nada pra nuvem.

O app é **gratuito** (mantido por patrocínio de clubes, despachantes e
advogados especializados, exibido discretamente no dashboard).

## ✨ Funcionalidades

| | |
|---|---|
| 🗂️ **Documentos pessoais** | CR, Certificado de Clube e outros, com data de emissão e validade. |
| 🔫 **Acervo de armas** | Cadastro com documentos vinculados (CRAF, Guia de Tráfego, Nota Fiscal, Registro SIGMA) — cada tela mostra só os tipos que fazem sentido no contexto. Foto pré-definida por tipo de arma (pistola, revólver, carabina/fuzil, espingarda), com opção de trocar pela foto real. |
| 📸 **Anexos** | Fotografe o documento com a câmera, escolha da galeria ou anexe um **PDF** direto dos arquivos do celular. Visualizador embutido de imagem e PDF. |
| 🔔 **Alertas de vencimento** | Notificações locais antes dos documentos vencerem, com status colorido (em dia, atenção, alerta, urgente, vencido) e um aviso destacado na tela inicial quando algo vence em até 7 dias. |
| 🔒 **Proteção por biometria** | Na primeira abertura o app pergunta se você quer protegê-lo com o bloqueio do próprio celular (biometria / PIN / padrão). Também dá pra criar um PIN exclusivo do app. |
| 🎯 **Habitualidade** | Registro de treinos e competições por ano, com relatório anual em **PDF** para a renovação do CR. |
| 📦 **Controle de munição** | Saldo por calibre (compras − consumo); registrar um treino pode descontar do estoque automaticamente. |
| 🪪 **Modo abordagem** | Documentos essenciais em tela cheia (CR primeiro, depois os de cada arma) pra mostrar rapidamente numa fiscalização. |
| 🔁 **Renovação do CR** | Checklist persistente do que juntar + contatos de apoio (despachante, advogado, clube) com atalho de WhatsApp e ligação. |
| 💾 **Backup criptografado** | Exporta um arquivo `.cacbkp` (AES-256 com senha) com todo o acervo, fotos e PDFs — restaure em qualquer celular novo. |
| 📂 **Menu lateral recolhível** | Tela inicial enxuta (armas + documentos pessoais); as demais funções ficam a um toque de distância no menu lateral. |

Todas as funcionalidades secundárias vivem num menu lateral recolhível —
a tela inicial mostra só o essencial: seu acervo de armas e seus
documentos pessoais.

## 🔐 Privacidade

Todos os dados ficam **apenas no aparelho** do usuário — nada é coletado
ou enviado a servidores. A única chamada de rede do app é para buscar a
lista de banners de patrocinadores (sem nenhum dado do usuário). Política
completa em
[docs/politica-de-privacidade.md](docs/politica-de-privacidade.md) —
versão pública (usar nas fichas da Play Store / App Store):
https://projetar-ce.github.io/carteira_do_cac/politica-de-privacidade.html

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

> **Chaves locais (fora do git):** copie
> `lib/core/constants/secrets.example.dart` para
> `lib/core/constants/secrets.dart` e preencha a chave da AbacatePay
> (doações via PIX). Sem ela o app compila normalmente, só desativa a
> tela de doação. Para assinar o release Android, copie também
> `android/key.properties` + `android/upload-keystore.jks` da máquina
> original (nenhum dos dois é versionado neste repositório).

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
│   ├── approach/    # modo abordagem (documentos em tela cheia)
│   ├── auth/        # bloqueio por biometria/PIN e tela de primeira abertura
│   ├── backup/      # exportar/restaurar backup criptografado
│   ├── dashboard/   # tela principal (armas + documentos pessoais) e menu lateral
│   ├── documents/   # cadastro/edição de documentos e anexos
│   ├── habituality/ # registro de treinos/competições e relatório em PDF
│   ├── renewal/     # checklist e contatos de renovação do CR
│   ├── settings/    # configurações (segurança, notificações, backup)
│   ├── sponsors/    # carrossel de banners de patrocinadores
│   ├── support/     # tela de apoio/doação (PIX via AbacatePay)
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

Dúvidas, sugestões ou parcerias de patrocínio (clubes de tiro,
despachantes, advogados especializados): **projetoarce@gmail.com**

---

<div align="center">

Feito com 🎯 e Flutter para a comunidade CAC brasileira.

</div>
