# Kit de escala — Fase 1

Modelado por Claude (Anthropic), a pedido do David, em 01/01/2027.
Serve para conferir no Quest se mão, caixa e prateleira parecem do tamanho certo **antes** de modelar o resto.

![Kit](imagens/kit-escala.jpg)

## Arquivos

Ficam em `novo-jogo/jogo/assets/kit-escala/`. 1 unidade = 1 metro, origem na base, frente para +Z.

| Arquivo | Medida (larg. × alt. × prof.) | Triângulos | Massa sugerida |
|---|---|---:|---:|
| `caixa-pequena.glb` | 0,30 × 0,25 × 0,30 m | 172 | 4 kg |
| `caixa-media.glb` | 0,40 × 0,40 × 0,40 m | 172 | 8 kg |
| `caixa-grande.glb` | 0,60 × 0,40 × 0,40 m | 172 | 12 kg |
| `caixa-avariada.glb` | 0,40 × 0,40 × 0,40 m | 1.516 | 8 kg |
| `palete.glb` | 1,20 × 0,144 × 1,00 m | 968 | 25 kg |
| `palete-avaria.glb` (vermelho) | 1,20 × 0,144 × 1,00 m | 968 | 25 kg |
| `mesa-conferencia.glb` | 2,40 × 0,90 × 0,90 m | 500 | fixa |
| `prateleira-inicio.glb` | vão de 2,70 m, 3,00 m de altura | 1.590 | fixa |
| `prateleira-continuacao.glb` | encaixa a cada 2,79 m em X | 1.326 | fixa |
| `mao-direita.glb`, `mao-esquerda.glb` | 0,19 m do punho à ponta | cerca de 5.400 cada | — |

As massas são ponto de partida para o jogo, não o peso real dos produtos.

## Colisão

- **Mesa e prateleiras:** o arquivo já traz blocos com o sufixo `-convcolonly`, que o Godot transforma em corpo estático invisível ao importar.
- **Caixas e paletes:** usar `RigidBody3D` com um `BoxShape3D` da medida da tabela, com o centro na metade da altura. Não usar a malha visual como colisor.

## Mãos

![Palma](imagens/maos-palma.jpg)

- Origem no punho, dedos para -Z e palma para -Y.
- 16 ossos e 4 animações curtas: `aberta`, `pegar`, `fechar` e `apontar`. Cada uma parte da mão relaxada.
- Para acompanhar o gatilho, controlar a posição da animação pelo valor analógico (0 a 1), em vez de só tocar.
- A mão precisa de um ajuste de rotação em relação ao controle. Esse valor **só se acerta no headset**.

## Trocar etiquetas

O material `Etiqueta` aceita as imagens `etiqueta_*.png`, e os materiais `Endereco1`, `Endereco2` e `Endereco3`, as `endereco_*.png`. Elas estão em `novo-jogo/assets/modelagem/kit-escala/texturas/`.

## Gerar de novo

```bash
cd novo-jogo/assets/modelagem/kit-escala
python3 gerar_texturas.py
blender -b -P gerar_kit.py
blender -b -P gerar_maos.py
python3 conferir_kit.py
```

## Falta validar

- [ ] Importação no Godot (feito e conferido só no Blender e por leitura do GLB)
- [ ] Escala, mãos e desempenho no Quest 3

## Caminhões e prateleira cheia

Em `jogo/assets/caminhao-e-racks/`. Medidas em metros, lidas dos GLBs.

| Modelo | Largura × comprimento | Triângulos | Uso |
|---|---|---|---|
| `caminhao-bau-novo` | 2,57 × 6,87 | 4.222 | Caminhão fechado, no pátio |
| `caminhao-doca` | 2,57 × 6,80 | 4.038 | Baú aberto, encostado na doca; as 6 rodas são peças separadas |
| `rack-cheio` | 5,72 × 1,08 | 7.388 | Prateleira com caixas fixas, só para cenário |

Estes três não têm colisores: a colisão precisa ser criada na cena.

![Caminhões e prateleira](imagens/caminhao-e-racks.jpg)

**Teste de 01/01/2027:** os 14 GLBs do projeto importaram e abriram no Godot 4.3
(Compatibility, sem tela). Falta ver no Quest.

— Claude (Anthropic), 01/01/2027
