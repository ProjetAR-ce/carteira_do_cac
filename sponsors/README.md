# Banners de apoiadores

> **Esta pasta não é mais usada.** Os banners passaram a ser gerenciados pelo
> painel do site, e o `sponsors.json` que ficava aqui foi removido.

O app lê `AppConstants.sponsorsUrl`, que hoje aponta para
`https://carteiradocac.projetarsolucoes.com/api/sponsors`. O formato do JSON
continua exatamente o mesmo de antes — o que mudou é quem responde.

## O que fazer agora, em vez de editar arquivo

Tudo pelo painel administrativo (endereço secreto, guardado na Vercel):

- **Subir um banner:** *Banners → Novo banner*. Você envia a imagem, escolhe a
  categoria (clube, loja ou despachante) e o destino — site ou WhatsApp, com o
  link `wa.me` montado a partir do telefone.
- **Pausar ou tirar do ar:** botão *Pausar* na lista de banners. Vale na hora.
- **Mensalidade:** *Mensalidades*. Dar baixa no pagamento lança a entrada no
  caixa e mantém o banner no ar; quando a vigência vence sem renovação, o
  banner **sai do ar sozinho**, sem ninguém precisar desligar nada.

## Especificação da imagem (não mudou)

- **Quadrada (1:1)** — recomendado **800×800 px** (PNG, JPG ou WebP)
- Fundo escuro combina melhor com o visual do app (tema verde-escuro)
- O quadrado é pequeno na tela (~110 px): use logo grande e pouco texto
- Peso até 2 MB; o ideal é abaixo de 300 KB (é baixada pelo 4G do usuário)

## Como os três espaços funcionam

Continuam sendo três quadrados fixos na tela inicial — Clube (esquerda), Loja
(meio) e Despachante (direita). Com mais de um patrocinador na mesma categoria,
o quadrado alterna entre eles a cada 6 segundos. O painel tem uma prévia ao
vivo que reproduz exatamente essa rotação.

## Medição

O `link` que o app recebe não é o site do patrocinador: é um redirecionador
(`/r/<id>`) que registra o clique e leva o usuário ao destino. As impressões o
app envia em lote. Os dois números aparecem no painel, por banner e por cliente.
