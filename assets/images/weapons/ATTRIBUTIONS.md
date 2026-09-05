# Créditos das imagens pré-definidas por tipo de arma

Fonte: buscas no Google Imagens com o filtro "Direitos de uso: Reutilização
comercial e adaptação" (uso comercial/marketing liberado), confirmado pelo
autor do app. Arquivos originais ficam em `imagens/` (fora do bundle do
app e fora do git) para referência, na máquina do autor.

Todas passaram pelo mesmo tratamento antes de virar asset: fundo removido
(vira transparente), traçado convertido para um único tom sólido e
recentralizado num canvas quadrado transparente de 600x600 — é assim que
o app consegue exibir tipos de arma com proporções originais bem
diferentes (pistola quase quadrada, carabina bem alongada) sempre do
mesmo tamanho visual dentro do card, sem cortar nem esticar a imagem
(`WeaponTypeArt` usa `BoxFit.contain`).

- `pistola.png` — de `imagens/pistola.png`.
- `revolver.png` — de `imagens/revolver.jpg`.
- `carabina.png` — de `imagens/19528089-...vetor.jpg` (rotacionada para
  ficar na horizontal, igual às demais).
- `espingarda.png` — de `imagens/espingarda.webp`.

## Imagens descartadas

Duas imagens fornecidas junto com as acima (`imagens/revolver.webp` e
`imagens/carabinafuzil.webp`) NÃO foram usadas: ambas são previews de
banco de imagens pago (Dreamstime) com marca d'água visível no próprio
arquivo ("dreamstime.com", "VECTOR 10") — não podem ser distribuídas no
app, nem por licença nem porque a marca d'água ficaria visível para o
usuário final.
