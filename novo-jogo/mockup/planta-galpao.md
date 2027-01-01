# Planta do galpão — proposta v0

Proposta inicial do Muse a partir do desenho aprovado
(`../PRODUCAO.md`, seção 3), para o **Claude refinar na modelagem**.
Medidas em metros, escala real.

## Dimensões

| Elemento | Medida proposta |
|---|---|
| Galpão (interno) | 24 × 14 m, pé-direito 6 m |
| Doca de entrada / saída | plataforma 6 × 3 m, altura 1,20 m, porta 3,00 × 3,00 m |
| Mesa de conferência | 2,40 × 0,90 m, tampo a 0,90 m |
| Palete de avaria | PBR 1,20 × 1,00 m, vermelho, ao lado da mesa |
| Prateleiras | 3 corredores, vão 2,70 m, níveis a cada 0,90 m |
| Corredores | 2,40 m livres |
| Área de despacho | 6 × 4 m junto à doca de saída |
| Portaria/terminal | 3 × 3 m |
| Pátio externo | faixa de 10 m em frente às docas |

## Planta esquemática (vista de cima)

```text
        PÁTIO (caminhão chega de ré / parte)
   ┌──────────────┬──────────────────┬──────────────┐
   │  DOCA        │                  │  DOCA        │
   │  ENTRADA     │   prateleiras    │  SAÍDA       │
   │  6×3 m       │   corredor A     │  6×3 m       │
   ├──────────────┤  ┌────────────┐  ├──────────────┤
   │ conferência  │  │ prateleira │  │  despacho    │
   │ mesa +       │  └────────────┘  │  6×4 m       │
   │ palete       │   corredor B     │  palete de   │
   │ de avaria    │  ┌────────────┐  │  expedição   │
   │              │  │ prateleira │  │              │
   ├──────────────┤  └────────────┘  ├──────────────┤
   │ portaria /   │   corredor C     │  circulação  │
   │ terminal     │  ┌────────────┐  │  livre       │
   │ 3×3 m        │  │ prateleira │  │              │
   └──────────────┴──┴────────────┴──┴──────────────┘
        galpão interno ≈ 24 m × 14 m, pé-direito 6 m
```

## Circulação

- **Jogador:** menu na portaria → tutorial/conferência → corredores
  → despacho → doca de saída. Sem beco sem saída.
- **NPCs:** entregador pátio/doca/mesa; conferente na mesa vizinha;
  operador de transpalete doca ↔ corredores ↔ despacho; colega de
  prateleira nos corredores. Rotas não cruzam a mesa do jogador.

## Em aberto para o refinamento

- Doca única (entrada = saída) ou duas docas na v1?
- Largura dos corredores com transpalete + jogador lado a lado.
- Onde fica o spawn/menu para a primeira impressão em sala.

*Proposta v0 do Muse (Falkanonymous), a pedido do David,
01/01/2027. Refinamentos do Claude entram via PR, assinados.*
