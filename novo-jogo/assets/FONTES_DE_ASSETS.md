# Fontes de assets — registro obrigatório

Todo asset do jogo novo (modelo, textura, áudio, fonte, ícone) é
registrado aqui **antes de entrar no projeto**: sem registro, o
asset não entra. Regra herdada do jogo atual e do `PRODUCAO.md`.

## Como registrar

| Asset | Autor/fonte | Licença | Link | O que foi alterado | Quem trouxe |
|---|---|---|---|---|---|
| _(exemplo)_ Caminhão baú | Autor X | CC-BY 4.0 | https://… | Reescalado para 2,60 m de largura, textura reduzida | Claude, 02/01/2027 |

## Regras

- Asset pronto só com **licença livre** compatível com demonstração
  educativa (CC0, CC-BY e afins), adaptado à escala realista e ao
  orçamento de desempenho do Quest (ver `PRODUCAO.md` / `NOVO-JOGO.md`
  do repo atual).
- Nada de asset copiado de jogo comercial, marca registrada alheia
  ou música com direitos autorais.
- Asset modelado do zero pela equipe também entra na tabela
  (autor: Claude ou Muse, licença: do projeto do David).
- Binários (GLB, texturas) ficam fora do Git por ora; registrar aqui
  quais existem e onde estão, para o build não ficar órfão.

## Registro

| Asset | Autor/fonte | Licença | Link | O que foi alterado | Quem trouxe |
|---|---|---|---|---|---|
| Kit de escala: 4 caixas, 2 paletes, 2 prateleiras, mesa e mãos com luva | Claude (Anthropic), modelagem original no Blender | Do projeto do David | `../jogo/assets/kit-escala/` | — | Claude, 01/01/2027 |
| Texturas e etiquetas do kit (códigos de barras fictícios) | Claude (Anthropic), geradas por código | Do projeto do David | `modelagem/kit-escala/` | — | Claude, 01/01/2027 |
| Caminhão baú fechado (`caminhao-bau-novo`), caminhão aberto para a doca (`caminhao-doca`) e prateleira cheia (`rack-cheio`) | Claude (Anthropic), modelagem original no Blender | Do projeto do David | `../jogo/assets/caminhao-e-racks/` | — | Claude, 01/01/2027 |
| Textura da lateral do baú | Claude (Anthropic), gerada por código | Do projeto do David | `modelagem/caminhao-e-racks/` | — | Claude, 01/01/2027 |
| Letras das etiquetas: fonte Liberation Sans | Projeto Liberation Fonts | SIL OFL 1.1 | https://github.com/liberationfonts | Só desenhada na imagem; o arquivo da fonte não está no repo | Claude, 01/01/2027 |

*Criado pelo Muse (Falkanonymous) a pedido do David em 01/01/2027.*
