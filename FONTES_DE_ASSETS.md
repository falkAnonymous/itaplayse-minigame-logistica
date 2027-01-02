# Fontes de assets — Itaplayse Minigame Logística

Jogo de demonstração educativa para o curso de Logística do Senac Itaperuna.
Não é para venda; a venda é proibida. Equipe pequena, feito para contribuir
com o curso.

## Modelos 3D gerados (Hyper3D Rodin, conta do David)
Pasta `assets-hyper3d/` (originais) e `modelos-otimizados/` (versões leves
para Quest/C71: textura reduzida + simplificação com UV preservado).
Gerados por prompt de texto em 29/12/2026 com os créditos da conta do David:
mãos de funcionário, empilhadeira, transpalete manual, caminhão baú,
entregador, funcionário de estoque, palete de madeira, caixas de papelão e
demais itens listados em `assets-hyper3d/MANIFESTO.md`.

## Arte procedural original
Cenário blockout pixelado, personagens animados da missão, mãos articuladas
de reserva, pochete e itens do inventário (estilete, caneta, prancheta,
nota fiscal, leitor, fita) quando não houver modelo gerado: código próprio
do projeto (Godot), sem asset externo.

## Assets externos da comunidade
Nenhum até 29/12/2026. Se algum entrar, registrar aqui: nome, autor,
fonte/URL e licença (preferência CC0/livre).

## Atualização 29/12/2026 (v3.0)
- 30 modelos Hyper3D Rodin gerados e otimizados (ver `assets-hyper3d/MANIFESTO.md`): mãos, entregador, funcionário, pochete, caixa de ferramentas, estilete, caneta, prancheta/nota, leitor, fita, caminhão, empilhadeira, transpalete, carrinho, esteira, palete, 3 caixas, prateleira, terminal, cancela, cone, engradado, extintor, escada, filme stretch, impressora de etiquetas, mesa de conferência, grade de doca. Custo: 15 créditos (saldo 40).
- Otimização própria: decimação (gltfpack sem quantização KHR), texturas reduzidas, mãos separadas esquerda/direita. Nenhum asset externo da comunidade foi usado.

## Atualização 02/01/2027 (modelos do Claude)
Modelados por script em Blender, sem asset externo. Os geradores ficam em
`novo-jogo/assets/modelagem/` e o `build.sh` copia os arquivos para `jogo/modelos/`.

| Arquivo no jogo | Gerador | Textura |
|---|---|---|
| `mao-luva-direita`, `mao-luva-esquerda` | `kit-escala/gerar_maos.py` | própria, por script |
| `mesa-conferencia-nova` | `kit-escala/gerar_kit.py` | própria, por script |
| `caminhao-bau-novo`, `caminhao-doca` | `caminhao-e-racks/gerar_caminhao_e_racks.py` | `lateral_bau.png`, própria, com a marca do jogo |
| `rack-cheio` | `caminhao-e-racks/gerar_caminhao_e_racks.py` | do kit, própria |
| `empilhadeira-nova`, `prateleira-missao` | `empilhadeira-e-prateleira/gerar_empilhadeira_e_prateleira.py` | sem textura, só cor |
