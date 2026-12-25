# Publicidade no app

> **Esta pasta não é mais usada.** Os banners passaram a ser gerenciados pelo
> painel do site, e o `sponsors.json` que ficava aqui foi removido.

O app lê `AppConstants.sponsorsUrl`, que hoje aponta para
`https://carteiradocac.projetarsolucoes.com/api/sponsors`. O app
só mostra as categorias `clube` e `despachante`. Anúncio de loja, sem categoria ou
com categoria desconhecida é ignorado: as lojas de aplicativos proíbem facilitar a
venda de armas e munição.

## O que fazer agora, em vez de editar arquivo

Tudo pelo painel administrativo (endereço secreto, guardado na Vercel):

- **Subir um banner:** *Banners → Novo banner*. Você envia a imagem, escolhe a
  categoria (clube ou despachante) e o destino — site ou WhatsApp, com o
  link `wa.me` montado a partir do telefone.
- **Pausar ou tirar do ar:** botão *Pausar* na lista de banners. Vale na hora.
- **Mensalidade:** *Mensalidades*. Dar baixa no pagamento lança a entrada no
  caixa e mantém o banner no ar; quando a vigência vence sem renovação, o
  banner **sai do ar sozinho**, sem ninguém precisar desligar nada.

## Especificação da imagem (não mudou)

- **Quadrada (1:1)** — recomendado **800×800 px** (PNG, JPG ou WebP)
- Fundo escuro combina melhor com o visual do app (tema verde-escuro)
- O quadrado é pequeno na tela (até 200 px): use logo grande e pouco texto. O canto
  superior direito fica sob o botão de opções
- Endereço `https`, arquivo PNG, JPG ou WebP de até 2 MB (fora disso o app não
  baixa); o ideal é abaixo de 300 KB (é baixada pelo 4G do usuário)

## Como os espaços funcionam

São dois quadrados na tela inicial, com o rótulo "Publicidade": Clube e Despachante.
Espaço sem anunciante não aparece, e sem nenhum anunciante o painel some. Com mais de
um na mesma categoria, o quadrado alterna entre eles a cada 6 segundos.

O botão de opções (ou o toque longo) mostra o nome do anunciante e "Denunciar
anúncio", que abre um e-mail para o contato do app.

## Medição

O `link` que o app recebe não é o site do anunciante: é um redirecionador
(`/r/<id>`) que registra o clique e leva o usuário ao destino. Só abre link `https`.

Exibições e cliques só são contados se a pessoa permitir (`AdMetricsPreference`,
desligado por padrão). Sem permissão o app não chama `/api/eventos` e abre o link com
`?m=0`, que o site precisa respeitar. Os números do painel são, portanto, parciais.

As impressões vão em lote. Uma impressão conta quando pelo menos metade do anúncio
fica visível por cerca de um segundo, e no máximo uma vez por anúncio a cada abertura
do app. Até a versão 1.0.4 não havia essa escolha e cada volta do rodízio contava de
novo, então os números caem com a 1.1.0 sem que o público tenha diminuído.
