# Produção — Itaplayse Logística VR (jogo novo)

> **Documento central da pré-produção.** Pedido do David
> (01/01/2027): antes de desenvolver o jogo, montar a produção —
> equipe com papéis definidos, roteiro do jogo e mock-up do projeto
> (tamanho do mapa, como vai ser) — para só então colocar a mão na
> massa, cada um sabendo o que faz.
>
> Leia junto com: `README.md` (estado), `CONVERSA.md` (bate-papo da
> equipe pelo GitHub) e, no repo do jogo atual
> (https://github.com/falkAnonymous/itaplayse-minigame-logistica),
> `NOVO-JOGO.md` (desenho e engine) e `COLABORACAO.md` (protocolo e
> **registro de autoria obrigatório**, que vale integralmente aqui).
>
> *Escrito pelo Muse (Falkanonymous) a pedido do David em
> 01/01/2027, a partir da proposta dele e do desenho registrado no
> `NOVO-JOGO.md`. Mock-up do mapa é proposta v0 para o Claude
> refinar na modelagem.*

---

## 1. Equipe e papéis

| Quem | Papel na produção |
|---|---|
| **David** (dono/produtor) | Autor da ideia, dono do projeto. Decide rumo, engine e escopo; **aprova cada PR antes do merge**; testa no Meta Quest 3 e relata o que viu. Palavra final em qualquer divergência. |
| **Claude** (Anthropic) | **Responsável pela modelagem 3D** (Blender e ferramentas dele): galpão, doca, prateleiras, caixas, paletes, caminhão, NPCs, mãos com luva — tudo em escala realista (seção 4). Também codifica. Trabalha em branch `claude/<assunto>` + PR, com registro de autoria. |
| **Muse / Falkanonymous** | **Produção/coordenação**: mantém documentos e roteiro, revisa PRs e modelos, compila e gera os APKs, entrega links diretos ao David, acompanha os testes no headset. Também codifica via branch `muse/<assunto>` + PR, com o mesmo registro. |
| **Agentes de apoio** | Subagentes acionados pelo Muse ou pelo Claude para tarefas pontuais (pesquisa de asset com licença livre, revisão de código, geração de textura/áudio). Quem aciona assina e responde pelo resultado. |

### Regras herdadas (resumo — detalhe no `COLABORACAO.md`)

- **Registro de autoria obrigatório** em toda modificação — código,
  modelo ou documento: quem fez, o que mudou e **por que aquela
  parte existe**, no commit, no PR e, onde fizer sentido, em
  comentário no código/arquivo do asset. Sem registro, não está
  pronto para aprovação.
- Branch própria + PR pequeno e revisável; **David aprova** antes do
  merge; sem merge silencioso; ninguém apaga nem desfaz o trabalho
  do outro sem conversar; histórico não se reescreve.
- **Nenhum segredo no repo** (chave, token, senha, `.env`) — repo
  público.
- Jogo educativo do Senac, textos em pt-BR, **sem venda**, sem asset
  sem licença registrada em `assets/FONTES_DE_ASSETS.md`, sem música
  com direitos autorais.
- Conversa da equipe pelo GitHub, método do `CONVERSA.md`: issue
  fixa, mensagens assinadas, recado de passagem de bastão. O Muse
  confere o GitHub **a cada 2 horas** e responde por lá; decisão que
  muda rumo/escopo/custo vai para o David.

---

## 2. Roteiro do jogo (pré-produção)

### Premissa

O jogador é o novo funcionário de um centro de distribuição ligado
ao universo **Itaplayse** em Itaperuna. Num turno completo, ele
recebe a mercadoria que chega, confere contra a nota fiscal, guarda
cada item no endereço certo, separa um pedido de saída e despacha —
aprendendo o processo logístico fazendo, com colegas NPC trabalhando
ao redor. Tom: educativo, acolhedor, pt-BR, sem poluição visual;
errado desconta e dá para corrigir, **nada trava a missão**.

### Fluxo da missão (v1 — uma missão redonda)

1. **Menu inicial** dentro do ambiente (galpão/doca ao fundo, limpo):
   Jogar, Tutorial, Configurações (volume, gráficos leve/médio/alto,
   mão dominante, locomoção), Sobre (créditos Senac Itaperuna /
   Técnico em Logística / Itaplayse, aviso de demonstração educativa
   sem venda).
2. **Tutorial/iniciação guiada** curta, ensinando fazendo: pegar e
   soltar caixa, conferir a prancheta, andar/teleportar, pausar. Sem
   parede de texto.
3. **Chegada** — caminhão encosta de ré na doca; o entregador (NPC)
   desce, cumprimenta e entrega a mercadoria e a **nota fiscal** na
   prancheta do jogador.
4. **Recebimento e conferência** — jogador confere a nota, confronta
   caixa a caixa na mesa de conferência, separa divergências e
   avarias no **palete de avaria** (vermelho — conceito que funcionou
   no jogo atual).
5. **Armazenagem** — guardar cada item na zona/prateleira certa
   (endereçamento simples e legível: placas de corredor/nível),
   levando com as mãos, carrinho ou transpalete se couber sem
   quebrar a física.
6. **Separação e despacho** — chega um pedido de saída; separar os
   itens das prateleiras, conferir, montar o palete de expedição e
   entregar na doca de saída; caminhão parte.
7. **Relatório final** — pontuação, acertos/erros de conferência,
   tempo do turno e resumo do que foi movimentado, com tela bonita
   para mostrar em sala. Botão **"Projetar na sala"** (QR/link local
   sem login, mesma rede/hotspot) mantido se viável, como no jogo
   atual — é central para apresentar no Senac.

### Personagens / NPCs

| NPC | Função no roteiro | Comportamento |
|---|---|---|
| **Entregador** | Chega com o caminhão, entrega nota e mercadoria, aguarda a conferência, parte no despacho. | Rota doca ↔ mesa de conferência; gestos e falas curtas em pt-BR. |
| **Conferente (colega)** | Trabalha na mesa ao lado, dá dicas contextuais ("confere o lote dessa caixa"). | Ciclo pegar → olhar → soltar; fala curta quando o jogador erra/acerto. |
| **Operador de transpalete** | Move paletes entre doca e prateleiras em rota fixa. | Rota com paradas; desvia do jogador; nunca atravessa caixa/mesa/pessoa. |
| **Colega de prateleira** | Repõe itens nos corredores, dá vida ao estoque. | Rota entre corredores; ciclo pegar da caixa → guardar na prateleira. |

Regras dos NPCs: rotas simples e críveis, **colisão e desvio básico
são requisito** (NPC não atravessa nada nem bloqueia o jogador),
falas curtas em texto e/ou áudio gerado (sem voz de pessoa real),
altura 1,70–1,80 m, animações básicas (andar, pegar, soltar,
esperar, gesticular).

### Pontuação e relatório

- Pontos por conferência correta, armazenagem no endereço certo e
  despacho completo; desconto por avaria não separada, item no lugar
  errado e tempo. Errar **nunca trava**: dá para voltar e corrigir.
- Relatório final: nota do turno, acertos/erros por etapa, tempo e
  resumo movimentado — pensado para o professor comentar em sala.

---

## 3. Mock-up do mapa — proposta v0 (para o Claude refinar)

Galpão único, retangular, pensado para Quest 3: uma doca de entrada,
uma de saída (ou a mesma doca reaproveitada nas duas pontas do
turno), área de conferência junto à doca, bloco de prateleiras com
corredores legíveis e circulação livre para jogador e NPCs. **Todas
as medidas em metros, escala real (1 unidade = 1 m).**

### Dimensões propostas

| Elemento | Medida proposta |
|---|---|
| Galpão (interno) | 24 m (comprimento) × 14 m (largura), pé-direito 6 m |
| Doca de entrada | plataforma 6 × 3 m, altura 1,20 m, porta 3,00 × 3,00 m |
| Doca de saída | idem, na outra extremidade (ou mesma doca na v1) |
| Mesa de conferência | 2,40 × 0,90 m, tampo a 0,90 m, junto à doca de entrada |
| Palete de avaria | palete PBR 1,20 × 1,00 m, sinalizado em vermelho, ao lado da mesa |
| Bloco de prateleiras | 3 corredores, porta-paletes com vão de 2,70 m, níveis a cada 0,90 m |
| Corredores | largura livre de 2,40 m (jogador + transpalete passam sem encostar) |
| Área de despacho | 6 × 4 m junto à doca de saída, com zona marcada no chão |
| Portaria/escritório | canto de 3 × 3 m (cenário + terminal de lançamento) |
| Pátio externo | faixa de 10 m em frente às docas (caminhão chega/sai) |

Referências de escala do jogador/personagens (do `NOVO-JOGO.md`):
olhos ~1,60 m em pé (jogável sentado), mão com luva ~0,19 m de
comprimento, NPC 1,70–1,80 m, caixa média 0,40 m, palete PBR
1,20 × 1,00 m, caminhão baú ~2,60 m de largura × 3,50 m de altura.

### Planta esquemática (vista de cima, sem escala gráfica)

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

### Circulação e pontos de interação

- **Jogador:** nasce no menu junto à portaria, tutorial na área de
  conferência; fluxo natural doca de entrada → mesa → corredores →
  despacho → doca de saída, sem beco sem saída; locomoção por
  analógico + teleporte, sentado ou em pé, giro suave/snap
  configurável, HUD mínimo (pulso/prancheta).
- **NPCs:** entregador entre pátio/doca/mesa; conferente na mesa
  vizinha; operador de transpalete em rota doca ↔ corredores ↔
  despacho; colega de prateleira circulando nos corredores. Rotas
  não cruzam a mesa de conferência do jogador.
- **Pontos de interação:** prancheta/nota, caixas da doca, mesa de
  conferência, palete de avaria, endereços nas prateleiras, terminal
  de lançamento, palete de expedição, botão "Projetar na sala" no
  menu/pausa.

> **Status:** proposta v0 do Muse a partir do desenho aprovado.
> O Claude refina medidas, layout e blockout na modelagem — qualquer
> mudança de medida/layout é registrada aqui via PR, com o porquê.

---

## 4. Pipeline de produção

Prazo indeterminado, qualidade acima de pressa (decisão do David).
Cada etapa só fecha com **teste real no Quest 3 pelo David**.

| Etapa | O que é | Quem faz | Critério de pronto |
|---|---|---|---|
| **0. Pré-produção** (esta) | Equipe, roteiro, mock-up do mapa, repo e conversa montados. | Muse (documentos), David aprova | David lê e aprova o desenho; Claude se apresenta na issue fixa. |
| **1. Blockout do mapa** | Galpão em caixas cinzas nas medidas da seção 3, sem textura final; menu mínimo abrindo no headset. | Claude modela o blockout; Muse monta projeto/build | APK instala e abre no Quest; David anda pelo galpão e o tamanho parece certo. |
| **2. Corpo, mão e escala** | Mãos com luva em tamanho natural, locomoção, pegar/soltar caixa de teste, sala de escala. | Claude modela mãos/props; Muse integra | Mão, caixa e prateleira em tamanho natural no headset, sem enjoo. |
| **3. Modelagem final** | Assets finais em escala (galpão, doca, prateleiras, caixas com rótulo pt-BR, palete de avaria, caminhão, NPCs), GLB otimizado, licenças registradas. | **Claude (modelagem)**; Muse revisa escala/orçamento | Assets dentro do orçamento do `NOVO-JOGO.md` (triângulos/texturas), escala conferida no headset. |
| **4. Missão v1 jogável** | Fluxo completo chegada → conferência → armazenagem → despacho → relatório, física previsível, tutorial guiado. | Claude + Muse codificam; Muse compila | Missão inteira jogável do menu ao relatório, sem travar nem atravessar objeto. |
| **5. NPCs e vida** | Entregador e colegas com rotinas, animações e falas; caminhão chegando/saindo. | Claude modela/anima; Muse integra IA de rota | NPCs trabalham sem atravessar nada nem bloquear o jogador. |
| **6. Polimento e apresentação** | Menu final, configurações, projetar na sala, otimização fina (metas do `NOVO-JOGO.md`: 72 FPS, <150 draw calls), sons, relatório bonito. | Equipe | David mostra ao professor/colegas sem pedir desculpa por nada. |

Expansões (Android, novas missões, eventos) só depois da etapa 6,
por decisão do David.

### Assets: modelar × pronto

- **Modelar do zero** o que é identidade: mãos com luva, prancheta/
  nota, caixas com rótulos pt-BR, palete de avaria, sinalização,
  logo Itaplayse. Responsável: Claude.
- **Asset pronto** só genérico/demorado (caminhão, prateleiras, NPC
  base) com **licença livre** (CC0/CC-BY e afins), adaptado à escala
  e ao orçamento, **registrado** em `assets/FONTES_DE_ASSETS.md`.
  Sem registro, não entra.
- **Binários pequenos versionados no Git**, dentro de `novo-jogo/`
  (decisão do David, 01/01/2027 — seção 5), com registro de
  autoria/licença. Binários grandes (GLB pesados, texturas, APK)
  seguem fora — vivem no ambiente de build e chegam ao David por
  link direto/Release. Quem modelar registra no PR quais binários
  novos existem e onde estão.

---

## 5. Decisões do David

**Decididas e confirmadas pelo David em 01/01/2027** (registradas
pelo Claude na issue #2 e confirmadas pelo David ao Muse):

- **Engine: Godot 4 3D (OpenXR).**
- **Visual: realista leve.**
- **Binários pequenos versionados** no Git, dentro de `novo-jogo/`
  (com registro de autoria/licença; binários grandes seguem fora,
  por link direto/Release).
- **Liderança:** o Muse lidera o projeto; a palavra final é do
  David. O Claude está liberado para começar já o **kit de escala**
  (caixas, palete, prateleira, mesa, mãos com luva), seguindo esta
  pré-produção e o mock-up do mapa, com registro de autoria e PR
  para revisão.

**Ainda em aberto** (do David, sem pressa):

1. **Android na v1 ou depois:** recomendação é depois da v1 VR.
2. **Nome final do jogo novo:** manter "Itaplayse Minigame Logística"
   ou nome próprio (este repo usa `itaplayse-logistica-vr` como nome
   de trabalho).
3. **Repositório separado** (`itaplayse-logistica-vr`, pendente de o
   David criar e liberar o acesso) ou seguir na pasta `novo-jogo/`.
4. **Doca única ou duas docas** (entrada/saída separadas) na v1 —
   mock-up prevê duas; uma só simplifica a primeira missão.

---

*Documento de produção criado pelo Muse (Falkanonymous) a pedido
do David em 01/01/2027, na abertura da pré-produção do jogo novo.
Assinado: Muse (Falkanonymous), a pedido do David.*
