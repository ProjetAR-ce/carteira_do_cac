/// Textos legais embutidos no app, para abrir sem internet.
///
/// A fonte é docs/termos-de-uso.md e docs/politica-de-privacidade.md (o site
/// usa os mesmos arquivos). Mudou lá, copie para cá: o teste
/// test/legal/legal_texts_test.dart falha se os dois ficarem diferentes.
abstract final class LegalTexts {
  /// Aumente quando os termos ou a política mudarem de forma importante: o
  /// app volta a pedir o aceite. Precisa bater com "Versão N" nos textos.
  static const String version = '1';

  /// Aviso discreto da Galeria de Documentos.
  static const String galleryNote = 'Se possível, leve também o documento original.';

  /// Aviso para quem cadastra um CRAF; mostrar com o link [crafNoticeUrl].
  /// Base: IN DG/PF 330/2026, que dá calendário próprio a esses registros.
  static const String crafNotice =
      'CRAF concedido antes de 21/07/2023 pode ter um calendário próprio de renovação, diferente da '
      'data impressa. Confira o prazo no site oficial.';
  static const String crafNoticeUrl =
      'https://www.gov.br/pf/pt-br/assuntos/noticias/2026/04/pf-define-datas-para-cacs-renovarem-certificados-de-registro-de-arma-de-fogo';

  /// Frase da tela de aceite sobre perda de dados.
  static const String dataLossNotice =
      'Seus dados ficam neste aparelho e nós não temos cópia. Desinstalar, '
      'formatar ou perder o celular apaga tudo. O caminho garantido para '
      'recuperar é o backup que você fizer, com a sua senha.';

  static const String terms = r'''
# Termos de Uso do Carteira do CAC

**Versão 1 · Última atualização: 25 de dezembro de 2026**

## Resumo

- O app é gratuito, privado e só para pessoas com **18 anos ou mais**.
- O app **organiza cópias** dos seus documentos. Ele não emite documento oficial e **não tem vínculo com órgão público**.
- **Seus dados ficam no aparelho, e nós não temos cópia.** Desinstalar, formatar ou perder o celular apaga tudo. Só o backup que você fizer, com a sua senha, permite recuperar.
- Os alertas ajudam, mas confira sempre a data impressa no documento.

## 1. Quem oferece o app

O Carteira do CAC é oferecido pela **PROJETAR SOLUCOES TECNOLOGIA LTDA**, CNPJ 59.890.944/0001-24, Av. Jose Waldemar Rego, 774, Letra E, Alto Brilhante, Tauá/CE, CEP 63660-000. Contato: **licencaambiental@projetarsolucoes.com**.

## 2. Aceite

Para usar o app, você precisa ter 18 anos ou mais e aceitar estes termos. Se não concordar, não use o app. O app registra no próprio aparelho a versão aceita e a data.

A Política de Privacidade explica como os dados são tratados.

## 3. O que o app faz

O app ajuda Colecionadores, Atiradores Desportivos e Caçadores a organizar documentos, armas, prazos, habitualidade e munição, e a fazer backup. É uma ferramenta de organização pessoal.

O app **não**:

- emite, renova, registra, valida ou autentica documento;
- envia pedido a órgão público;
- dá autorização para ter, portar, transportar ou usar arma;
- vende ou intermedeia a venda de armas, munições, acessórios ou peças;
- presta consultoria jurídica.

## 4. Sem vínculo com órgão público

O app é uma iniciativa privada, sem vínculo com a Polícia Federal, o Exército ou outro órgão público. Informações sobre regras são gerais e podem mudar. Confirme nos canais oficiais, como gov.br/pf.

## 5. Galeria de Documentos

As fotos e os PDFs guardados no app são cópias para consulta e organização. Eles não substituem o documento original nem o documento digital oficial. Se possível, leve também o documento original.

## 6. Alertas de vencimento

Os alertas dependem da data que você digitou, da permissão de notificações, da bateria e das configurações do celular. Podem atrasar ou não aparecer. Confira sempre a data impressa no documento e inicie a renovação com antecedência. O app não substitui o seu controle dos prazos.

O relatório de habitualidade é uma organização das suas anotações. A comprovação oficial deve ser emitida pela entidade de tiro, conforme as regras em vigor.

## 7. Seus dados e o backup

**Seus dados ficam no seu aparelho.** Desinstalar o app, formatar, trocar ou perder o celular apaga tudo.

- A recuperação depende do **backup que você fizer** e da **senha que você escolher**.
- Faça backup com frequência em "Backup e troca de celular" > "Criar backup", principalmente antes de trocar de celular, e guarde o arquivo fora do aparelho.
- **Nós não temos cópia dos dados, do arquivo nem da senha e não conseguimos recuperá-los.**
- Se guardar o backup no Google Drive, iCloud ou outro serviço, valem as regras desse serviço. O arquivo vai cifrado.
- No iPhone, se o Backup do iCloud estiver ligado, o sistema pode incluir os dados do app. No Android, a transferência direta entre aparelhos pode levar o acervo em alguns casos, sem garantia. O caminho garantido é o arquivo de backup com senha.
- Restaurar um backup substitui os dados que estiverem no app.

## 8. Uso correto

Você se compromete a:

- seguir a lei, inclusive as regras sobre armas e munições;
- cadastrar apenas informações verdadeiras e documentos que você possa guardar;
- não usar o app para falsificar, alterar ou se passar por outra pessoa;
- proteger o celular, o PIN e a senha do backup;
- não tentar invadir, prejudicar ou sobrecarregar o app e o servidor.

## 9. Publicidade

O app é gratuito e mantido principalmente por anúncios de clubes de tiro e despachantes, identificados como **"Publicidade"**. Recebemos dos anunciantes para exibi-los. O anúncio não é uma recomendação nossa, e o serviço anunciado é contratado diretamente com o anunciante.

Não aceitamos anúncio de venda de armas, munições, acessórios ou peças. Se encontrar um anúncio irregular ou enganoso, use "Denunciar anúncio" no próprio anúncio ou escreva para o nosso e-mail.

## 10. Apoio voluntário

O app é gratuito. Quem quiser pode apoiar com um pagamento único, em um dos valores mostrados na tela "Apoiar o app".

- O apoio é opcional e **não libera nenhum recurso**. O app funciona igual para quem apoia e para quem não apoia.
- A compra é feita e cobrada pela loja do seu aparelho, App Store ou Google Play. O preço que vale é o mostrado por ela na hora de confirmar. Não recebemos os dados do seu cartão.
- Não é assinatura: não há renovação automática.
- Pedidos de reembolso são feitos à loja, conforme as regras dela. Se precisar de ajuda, escreva para nós. Isso não afasta os seus direitos previstos em lei, inclusive o de arrependimento (art. 49 do Código de Defesa do Consumidor), quando aplicável.

## 11. Propriedade intelectual

A marca, o visual, os textos e o código do app pertencem à Projetar ou a quem os licenciou. Você pode instalar e usar o app de forma pessoal e gratuita. Copiar, revender ou modificar o app exige autorização, exceto nos casos permitidos por lei ou pelas licenças de código aberto dos componentes, listadas em "Sobre".

O que você cadastra continua sendo seu. Você não nos dá nenhuma licença sobre o seu acervo.

## 12. Responsabilidade

Respondemos pelo app na forma da lei. **Nada nestes termos retira ou diminui direitos do Código de Defesa do Consumidor.**

Procuramos manter o app funcionando bem, mas ele pode ter falhas ou ficar indisponível, no todo ou em parte. Se encontrar um problema, avise para que possamos corrigir.

Na medida permitida pela lei, não respondemos por fatos causados exclusivamente por você ou por terceiros, como data digitada errada, uso contrário à lei, perda do celular ou da senha do backup e serviços prestados por anunciantes. Isso não afasta a nossa responsabilidade por defeito do próprio app ou por informação inadequada nossa.

## 13. Encerramento e mudanças

Você pode parar de usar quando quiser: basta desinstalar. Faça um backup antes, se quiser guardar os dados.

Podemos atualizar, alterar ou encerrar recursos. Se pretendermos encerrar o app, avisaremos com antecedência razoável, sempre que possível, para você exportar os seus dados.

Se estes termos mudarem de forma importante, o app mostrará a nova versão e pedirá um novo aceite. As mudanças não retiram direitos já adquiridos.

## 14. Lei e foro

Valem as leis do Brasil. O consumidor pode propor ação no **foro do seu próprio domicílio**. Antes disso, se quiser, fale conosco: tentaremos resolver por e-mail.
''';

  static const String privacy = r'''
# Política de Privacidade do Carteira do CAC

**Versão 1 · Última atualização: 25 de dezembro de 2026**

## Resumo

- **O seu acervo fica no seu aparelho.** Armas, documentos, fotos, PDFs, habitualidade e munição não são enviados para nós. Cópias fora dele só existem se você exportar, compartilhar ou usar a cópia de segurança do sistema (seção 10).
- **Não temos cópia dos seus dados.** Se você desinstalar o app, formatar, trocar ou perder o celular sem ter feito backup, perde tudo, e nós não conseguimos recuperar.
- Não pedimos cadastro, nome, e-mail nem CPF para usar o app.
- O app mostra publicidade de clubes de tiro e despachantes. Só contamos quando um anúncio aparece ou é tocado **se você permitir**, e você pode mudar de ideia quando quiser.
- Não vendemos dados pessoais, não usamos o seu acervo para escolher anúncios e não montamos perfil de ninguém.

## 1. Quem é responsável

O controlador dos dados descritos nesta política é a **PROJETAR SOLUCOES TECNOLOGIA LTDA**, CNPJ 59.890.944/0001-24, com endereço na Av. Jose Waldemar Rego, 774, Letra E, Alto Brilhante, Tauá/CE, CEP 63660-000.

Canal para qualquer assunto de privacidade: **licencaambiental@projetarsolucoes.com**.

O app é privado, não tem vínculo com órgão público e não envia dados a nenhum deles.

## 2. O que fica no seu aparelho

Você decide o que cadastrar. O app pode guardar no aparelho:

- dados das armas: nome, marca, calibre, número de série, número SIGMA, tipo, foto e observações;
- documentos: tipo, título, datas de emissão e validade, observações, fotos e PDFs, inclusive documento de identidade, se você anexar;
- registros de habitualidade: data, atividade, clube, calibre, quantidade de tiros e observações;
- lançamentos de munição: data, calibre, quantidade e observações;
- lista de renovação e contatos que você salvar, como nome e telefone do despachante;
- PIN do app, guardado de forma embaralhada (nunca o número em si) no armazenamento seguro do sistema;
- preferências, alertas agendados, sua escolha sobre a contagem de anúncios e o registro do aceite dos termos: versão e data.

Nós não recebemos nem conseguimos ver esses dados. No iPhone, o Backup do iCloud pode incluí-los (seção 10).

Se você cadastrar dados de outra pessoa, como o telefone de um contato, guarde só o necessário.

## 3. Biometria

A digital e o rosto são conferidos pelo próprio Android ou iOS. O app recebe apenas a resposta "confirmado" ou "não confirmado" e nunca tem acesso à sua biometria.

## 4. O que sai do aparelho

O app funciona sem internet. Quando há conexão, isto acontece:

- **Lista e imagens dos anúncios.** O app baixa a lista do nosso servidor e as imagens do serviço de armazenamento da Vercel, e guarda uma cópia no aparelho.
- **Anúncios exibidos, somente se você permitir.** O app envia ao nosso servidor os códigos dos anúncios que apareceram na tela. O código é do anúncio, não seu.
- **Toque no anúncio.** O navegador passa por um endereço nosso, que leva você ao site ou WhatsApp do anunciante. O clique só é registrado se você permitir a contagem. A partir dali valem as regras do anunciante e do serviço aberto.

**A contagem começa desligada.** Você escolhe na abertura do app e pode ligar ou desligar em Configurações a qualquer momento. O app funciona do mesmo jeito, com os mesmos anúncios, nos dois casos.

Em toda conexão pela internet, o servidor recebe o endereço IP e uma identificação técnica do programa usado, necessários para responder. Quando a contagem está permitida, o nosso servidor usa essas duas informações para obter:

- o **estado aproximado**, calculado pelo IP. O app não pede nem usa o GPS;
- um **código diário**, calculado a partir do IP, da identificação técnica, da data e de uma chave secreta. Ele serve para estimar quantos aparelhos diferentes viram um anúncio no dia e muda no dia seguinte.

No banco de dados ficam: anúncio, tipo do evento (exibição ou clique), data e hora, estado e código diário. **O IP e a identificação técnica não são gravados nesse banco.** Mesmo assim tratamos esses registros com o cuidado de dados pessoais, porque o código é uma forma de pseudônimo, e não uma garantia de anonimato.

Os anunciantes recebem números somados, nunca registros individuais.

**Apoio voluntário.** Se você decidir apoiar o app, a compra é feita e processada pela Apple (App Store) ou pelo Google (Google Play), conforme as regras delas. **Nós não recebemos os dados do seu cartão.** O app recebe da loja a confirmação e o código da compra, usa isso no próprio aparelho para concluí-la e não envia ao nosso servidor. As lojas nos informam dados das vendas, como produto, data, valor, país e código do pedido, para recebermos o pagamento e cumprirmos obrigações fiscais.

Também sai do aparelho aquilo que **você** mandar: um documento compartilhado, um arquivo de backup salvo em outro lugar, uma ligação ou uma mensagem. Isso segue as regras do serviço que você escolher.

## 5. Site e contato por e-mail

Quando você visita o nosso site ou baixa o app por ele, registramos a página, a origem do acesso, a data e hora, o estado aproximado, o tipo de aparelho (Android, iPhone/iPad, computador ou outro) e o código diário explicado acima. O site usa cookie apenas para o login da nossa área administrativa.

Se você nos escrever, recebemos o seu e-mail e o que você contar na mensagem. Não envie fotos de documentos, CPF nem número de arma.

Se você contratar publicidade, tratamos os dados de cadastro, contato e pagamento da contratação.

## 6. Para que usamos e com qual base legal

- **Entregar os anúncios e manter o serviço no ar e seguro:** legítimo interesse (art. 7º, IX, da Lei Geral de Proteção de Dados, a LGPD).
- **Contar exibições e cliques em anúncios no app,** para prestar contas ao anunciante e manter o app gratuito: o seu **consentimento** (art. 7º, I), que você pode retirar em Configurações. A retirada vale dali em diante; o que já foi contado segue o prazo da seção 8 ou é apagado a seu pedido, quando for possível identificar o registro.
- **Contar visitas e downloads no site:** legítimo interesse (art. 7º, IX).
- **Responder ao seu contato:** legítimo interesse (art. 7º, IX) ou providências ligadas a um contrato, quando você pedir (art. 7º, V).
- **Apoio voluntário:** execução do contrato (art. 7º, V) e obrigações legais, como as fiscais (art. 7º, II).
- **Contratos com anunciantes:** execução do contrato (art. 7º, V) e obrigações legais, como as fiscais (art. 7º, II).
- **Cumprir a lei ou ordem de autoridade e defender direitos em processos:** art. 7º, II e VI.

O aceite na abertura do app vale para os Termos de Uso e confirma que você tomou conhecimento desta política. A permissão para contar anúncios é uma escolha separada e opcional.

## 7. Com quem os dados são tratados

Usamos empresas que trabalham para nós:

- **Vercel:** hospedagem do site, do servidor de anúncios e das imagens;
- **Neon:** banco de dados dos registros da seção 4 e da seção 5.

Também podemos entregar dados quando a lei ou uma ordem válida de autoridade exigir. Como não temos o seu acervo, não temos como entregá-lo. Google e Apple, donos das lojas, tratam os dados de download e pagamento conforme as políticas delas.

**Transferência internacional.** Esses serviços podem processar os dados fora do Brasil, principalmente nos Estados Unidos. Essa transferência está sujeita aos artigos 33 a 36 da LGPD. Você pode pedir informações sobre ela pelo nosso e-mail.

## 8. Por quanto tempo guardamos

- **No seu aparelho:** enquanto você quiser.
- **Registros de exibição, clique, visita e download:** até 12 meses; depois são apagados.
- **Registros de acesso que a lei mande guardar:** o Marco Civil da Internet (art. 15) prevê 6 meses, em sigilo. As empresas de hospedagem também mantêm registros técnicos pelos prazos delas.
- **Mensagens de contato:** pelo tempo necessário para atender você e guardar prova do atendimento.
- **Dados de contratos com anunciantes e de vendas informadas pelas lojas:** durante o contrato e pelos prazos legais.

## 9. Como apagar os seus dados

- **Um item:** apague a arma, o documento ou o registro dentro do app.
- **Tudo:** desinstale o app. No Android também é possível limpar os dados do app nas configurações do sistema.
- **PIN no iPhone:** o sistema pode manter o registro do PIN após a desinstalação. Para tirá-lo, use "Remover autenticação" nas Configurações do app antes de desinstalar.
- **Arquivos que você exportou ou compartilhou:** apague onde você os guardou. Eles não somem junto com o app.

**Atenção:** apagar é definitivo. Se quiser guardar os dados, faça um backup antes.

## 10. Backup

**Os dados só voltam se você tiver feito backup.** Desinstalar, formatar, trocar ou perder o celular apaga tudo o que está no app.

- No menu, abra "Backup e troca de celular" e toque em "Criar backup". O app cria um arquivo cifrado com a senha que **você** escolher.
- Guarde o arquivo **fora do celular** e guarde a senha em lugar seguro.
- Sem o arquivo ou sem a senha, a recuperação não é possível. Nós não temos cópia do arquivo nem da senha.
- Se você salvar o arquivo no Google Drive, no iCloud ou em outro serviço, valem as regras desse serviço. O arquivo vai cifrado.

**Cópia do próprio celular.** Ela não substitui o backup do app:

- **iPhone:** se o Backup do iCloud estiver ligado, o sistema pode incluir os dados do app. Você pode desligar isso nos Ajustes.
- **Android:** o app não envia nada automaticamente ao Google Drive. No Android 12 ou mais novo, a transferência direta de um aparelho para outro pode levar o acervo, dependendo do fabricante e sem garantia. O PIN não vai junto.

O caminho garantido para trocar de celular é o arquivo de backup com senha.

## 11. Segurança

O app guarda os dados na área reservada a ele pelo sistema e permite bloqueio por PIN ou biometria. A comunicação com o nosso servidor usa conexão segura (HTTPS). O arquivo de backup é cifrado com a sua senha.

O banco de dados do app dentro do celular **não tem uma criptografia própria**: ele conta com a proteção do Android ou iOS. Por isso, use bloqueio de tela, mantenha o sistema atualizado e não empreste o celular desbloqueado. Nenhum sistema é totalmente imune a falhas.

Se houver um incidente com risco ou dano relevante envolvendo dados que estejam conosco, avisaremos a Autoridade Nacional de Proteção de Dados (ANPD) e as pessoas afetadas, como manda a LGPD.

## 12. Permissões do celular

- **Câmera:** fotografar documentos e armas.
- **Fotos e arquivos:** anexar imagens e PDFs que você escolher.
- **Notificações:** avisar sobre vencimentos.
- **Biometria:** desbloquear o app.
- **Internet:** baixar anúncios, contar exibições, se você permitir, e falar com a loja no apoio voluntário.

Você pode negar câmera, fotos, notificações e biometria. Só o recurso correspondente deixa de funcionar.

## 13. Seus direitos

O art. 18 da LGPD garante a você:

- confirmar se tratamos dados seus e ter acesso a eles;
- corrigir dados incompletos, errados ou desatualizados;
- pedir anonimização, bloqueio ou eliminação do que for desnecessário, excessivo ou irregular;
- pedir a portabilidade;
- pedir a eliminação do que foi tratado com consentimento, nos limites da lei;
- saber com quem os dados foram compartilhados;
- saber que pode negar o consentimento e o que acontece nesse caso, e revogá-lo, quando essa for a base usada;
- se opor a tratamento feito sem consentimento, quando houver descumprimento da lei.

O acervo que está no aparelho você consulta, corrige e apaga direto no app. Para o restante, escreva para **licencaambiental@projetarsolucoes.com**. O pedido é gratuito.

Como não pedimos nome nem cadastro, pode ser que não consigamos ligar um registro de anúncio a você. Nesse caso explicaremos o motivo e não pediremos mais dados do que o necessário.

Se não ficar satisfeito, você pode reclamar à ANPD, em gov.br/anpd, e aos órgãos de defesa do consumidor.

## 14. Menores de idade

O app é destinado somente a pessoas com **18 anos ou mais**. Não coletamos de propósito dados de crianças e adolescentes. Se souber de algum caso, avise pelo nosso e-mail.

## 15. Mudanças nesta política

A versão atual fica no app e no site, com a data no topo. Se houver mudança importante, avisaremos no app antes de você continuar usando.
''';
}
