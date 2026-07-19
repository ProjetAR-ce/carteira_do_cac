# Banners de apoiadores

O app baixa este `sponsors.json` (via `raw.githubusercontent.com`) e mostra os
banners num carrossel discreto no dashboard. **Basta editar este arquivo no
GitHub e salvar** — todos os apps atualizam sozinhos na próxima vez que
abrirem com internet. Sem internet, o app usa a última versão baixada
(cache local); quem nunca teve internet simplesmente não vê banner.

## Como adicionar um patrocinador

1. Coloque a imagem do banner na pasta `sponsors/images/` deste repositório
   (ou use qualquer URL `https` sua).
2. Adicione uma entrada em `sponsors.json`:

```json
{
  "version": 1,
  "sponsors": [
    {
      "id": "clube-tiro-xyz",
      "name": "Clube de Tiro XYZ",
      "image": "https://raw.githubusercontent.com/ProjetAR-ce/carteira_do_cac/main/sponsors/images/clube-tiro-xyz.png",
      "link": "https://www.clubexyz.com.br",
      "active": true
    }
  ]
}
```

## Regras dos campos

| Campo    | Obrigatório | Descrição                                                        |
|----------|-------------|------------------------------------------------------------------|
| `id`     | sim         | Identificador único, sem espaços (ex: `advocacia-fulano`)        |
| `name`   | sim         | Nome do patrocinador                                             |
| `image`  | sim         | URL **https** da imagem do banner                                |
| `link`   | não         | Site/WhatsApp aberto ao tocar no banner                          |
| `active` | não         | `false` pausa o banner sem apagar a entrada (padrão: `true`)     |

## Especificação da imagem

- **Proporção 3:1** — recomendado **1200×400 px** (PNG ou JPG)
- Fundo escuro combina melhor com o visual do app (tema verde-escuro)
- Peso ideal abaixo de 300 KB (é baixada pelo 4G do usuário)

## Dicas

- Trocou a arte de um patrocinador? Use uma URL nova (ou outro nome de
  arquivo) — o app detecta a mudança e baixa a imagem nova.
- Quando o site de gestão de anúncios existir, basta servir um JSON neste
  mesmo formato e trocar `sponsorsUrl` em
  `lib/core/constants/app_constants.dart`.
