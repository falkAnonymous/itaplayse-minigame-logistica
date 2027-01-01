# Novo jogo de logística VR — documento de desenho

> **Para quem é este documento:** para o David (dono do projeto), para o
> Claude (Anthropic) e para o Muse (Falkanonymous), que vão construir
> juntos um **jogo novo** de logística em realidade virtual. Leia este
> documento junto com o `COLABORACAO.md` (protocolo e registro de
> autoria) e o `README.md` (histórico do jogo atual) antes de mexer em
> qualquer código ou asset.
>
> **Origem:** proposta do David em 01/01/2027 — em vez de continuar
> remendando o jogo atual, desenvolver um jogo novo, 3D modelado (não
> pixelado), completo mas não gigante, com animação, física que
> funciona e NPCs fazendo o trabalho de logística (chegada de
> mercadoria, recebimento, despacho), o mais otimizado possível, em
> APK para o Meta Quest, ligado ao curso Técnico em Logística do
> Senac Itaperuna e ao projeto integrador Itaplayse.
>
> *Documento escrito pelo Muse (Falkanonymous) a pedido do David, em
> 01/01/2027, a partir da proposta dele e do parecer técnico registrado
> na seção 2.*

---

## 1. Visão

### O que é

Um **jogo novo** de logística em VR, em português, em que o jogador
vive um turno de trabalho num centro de distribuição/mercado: a
mercadoria chega, é recebida e conferida, armazenada e depois
despachada — com colegas NPC trabalhando ao redor, física de caixas e
paletes funcionando de verdade e um ambiente 3D modelado com escala
realista.

- **Plataforma principal:** Meta Quest 3 (VR, OpenXR), APK instalável
  pelo instalador dentro do headset (modo desenvolvedor, fontes
  desconhecidas — como o David já faz hoje, sem cabo nem SideQuest).
- **Android (celular):** versão companheira se fizer sentido depois da
  v1 VR estar redonda — nem todo mundo tem Quest, e a versão de
  celular do jogo atual provou seu valor em sala. Não é requisito da
  v1; é decisão do David quando a v1 VR estiver pronta.
- **Natureza:** demonstração educativa do Técnico em Logística do
  Senac Itaperuna, no universo do projeto integrador **Itaplayse**
  (shopping digital hiperlocal de Itaperuna-RJ). **Sem venda, sem
  loja, sem publicação comercial.** Textos em pt-BR.
- **Relação com o jogo atual:** o jogo atual
  (`jogo/` v3.1 Quest e `android/jogo/` v3.2 Android neste repo)
  **não é descartado**. Ele já funciona como demonstração para a volta
  às aulas (04/01/2027) e continua recebendo correções. O jogo novo
  nasce **ao lado**, em pasta própria (seção 7), sem apagar nada do
  atual. Só quando o novo estiver comprovadamente melhor é que o
  David decide se ele vira o principal.

### Qualidade acima de pressa

Decisão do David (01/01/2027): **prazo indeterminado, desde que
funcione perfeitamente — do menu até a iniciação e a gameplay.**
Isso muda o jeito de trabalhar:

- Nada de "entrega qualquer coisa e remenda depois". Cada fase só é
  considerada pronta depois de **testada no headset real** pelo David
  (critérios por fase na seção 8).
- Menu, tutorial e primeira impressão contam tanto quanto a missão:
  é a primeira coisa que o professor e os colegas veem.
- Escopo enxuto e completo vale mais que escopo gigante e quebrado:
  **uma missão redonda** (seção 3) bem feita, e só depois expansão.

---

## 2. Decisão de engine — Godot 4 (3D, OpenXR), confirmado pelo David

O David cogitou **Unreal** (com Blender modelando tudo). O parecer do
Muse foi **projeto novo e limpo em Godot 4 3D de verdade**, não
Unreal, pelos motivos abaixo. **Decisão confirmada pelo David em
01/01/2027: Godot 4, com visual realista leve** (ver seção 9).

### Por que o jogo atual tem problemas (e por que não é culpa do Godot)

O jogo atual nasceu com visual pixelado/misturado e foi sendo
remendado por cima (modelos 3D sobre o molde antigo, correções
sucessivas de escala, mão, colisão e poluição visual). Os erros
conhecidos — poluição visual, mão estranha/grande, botão difícil,
colisões faltando — são de **construção e escala**, não de engine.
Trocar de engine sem mudar o método só muda o lugar onde os mesmos
problemas aparecem. O remédio é o que o David propôs: **projeto novo,
limpo, modelado em escala real desde o início** (seção 4).

### Por que Godot 4 para o Quest 3

- **Peso e desempenho no headset:** o Quest 3 é um aparelho móvel
  (chip ARM, GPU integrada, bateria). O Godot 4 com renderizador
  Mobile/Compatibility gera APK enxuto e roda leve; a Unreal foi feita
  pensando em PC/console e, mesmo com os modos móveis, tende a APK
  muito maior, tempos de build longos e uma briga constante de
  otimização para segurar FPS estável no Quest — justamente o
  contrário do "mais otimizado possível" que o David pediu.
- **Build e iteração rápidos:** o ambiente atual já compila Godot +
  OpenXR para Quest (Godot 4.3, plugin Godot OpenXR Vendors, Android
  SDK, assinatura e APK em minutos). Iterar rápido = testar no
  headset toda hora, que é como se garante "funciona perfeitamente".
- **Conhecimento reaproveitável:** locomoção VR, mãos com luva,
  projetar na sala, exportação Android, lições de escala/conforto —
  tudo que foi aprendido nas v1–v3.2 transfere direto. Em Unreal,
  tudo isso seria reaprendido do zero, com prazo indeterminado
  virando prazo infinito.
- **Blender continua no pipeline:** modelar no Blender e exportar
  glTF/GLB para o Godot é o fluxo padrão e bem suportado (seção 4).
  A parte "modelado de verdade" não depende da Unreal.
- **Física e NPCs suficientes:** física de corpos rígidos (caixas,
  paletes), áreas de detecção e navegação simples de NPC cabem
  folgados no Godot para o escopo da seção 3.

### O que faria reconsiderar a Unreal

- Se o objetivo mudar para visual fotorrealista de PC (não é o caso:
  é Quest, demonstração educativa).
- Se o Claude demonstrar, com um protótipo pequeno rodando no Quest
  do David, FPS estável e APK em tamanho aceitável com o visual
  pretendido — aí a decisão se revê com evidência, não com promessa.
- Se algum recurso indispensável do desenho só existir lá (hoje,
  nenhum conhecido).

**Resumo:** engine não é o gargalo; método é. Godot 4 3D limpo +
Blender + escala real + teste no headset a cada fase.

---

## 3. Escopo da v1 — uma missão redonda

Completo, mas não gigante. A v1 é **um turno, uma missão, do menu ao
relatório final**, sem pontas soltas:

### Fluxo da missão

1. **Chegada** — caminhão encosta na doca; entregador (NPC) desce,
   entrega a mercadoria e a nota fiscal.
2. **Recebimento e conferência** — jogador confere a nota na
   prancheta, abre/confronta as caixas, separa divergências e avarias
   (palete de avaria, como no jogo atual — o conceito funcionou).
3. **Armazenagem** — guardar cada item na zona/prateleira certa
   (endereçamento simples e legível), com transpalete ou carrinho se
   couber no escopo sem quebrar a física.
4. **Separação e despacho** — pedido de saída chega; separar os itens,
   conferir, montar o palete de expedição e entregar na doca de
   saída; caminhão parte.
5. **Relatório final** — pontuação, acertos/erros de conferência,
   tempo, e resumo do que foi movimentado. Errar desconta e dá para
   corrigir; **nada trava a missão** (lição do jogo atual).

### Em volta da missão

- **Menu inicial polido**, dentro do ambiente (galpão/doca ao fundo,
  sem poluição visual): Jogar, Tutorial, Configurações (volume,
  gráficos leve/médio/alto, mão dominante, locomoção), Sobre
  (créditos Senac Itaperuna / Técnico em Logística / Itaplayse,
  aviso de demonstração educativa sem venda).
- **Tutorial/iniciação guiada** curta: pegar, soltar, conferir nota,
  andar/teleportar, pausar — ensinando fazendo, sem parede de texto.
- **NPCs com rotinas simples e críveis:** entregador, conferente,
  operador de transpalete/empilhadeira (se houver), colega de
  prateleira. Rotas fixas com espera, gestos e falas curtas em pt-BR
  (texto e/ou áudio gerado, sem voz de pessoa real). NPC não atravessa
  caixa, mesa nem jogador: colisão e desvio básico são requisito,
  não enfeite.
- **Física que funciona:** caixas pegáveis com as duas mãos, peso/
  inércia plausíveis, empilhamento estável, palete que não explode
  ao encostar, queda sem atravessar o chão. Física previsível vale
  mais que física "realista" caótica.
- **Animações básicas:** mãos/dedos articulados com luva (identidade
  do jogo atual, refeita em escala certa), NPCs andando, pegando e
  soltando caixa, porta da doca, caminhão chegando/saindo.
- **Conforto VR:** locomoção por analógico + teleporte, jogável
  sentado ou em pé, giro suave/snap configurável, pausa de verdade
  no botão de menu, HUD mínimo (pulso/prancheta, nada fixo no rosto).
- **Botão "Projetar na sala"**: manter se viável reaproveitando a
  solução atual (QR/link local sem login, mesma rede/hotspot, sem
  internet — central para apresentar no Senac). Se a arquitetura nova
  dificultar, entra na fase de polimento, não bloqueia a v1.

### Fora da v1 (expansão depois, se o David quiser)

Múltiplas missões/campanha, eventos aleatórios, inventário diegético
completo, multiplayer, loja/economia do Itaplayse jogável, versão
Android. Anotar ideias em issue; não inchar a v1.

---

## 4. Assets e modelagem — escala real desde o início

Pedido explícito do David: **trabalhar os assets desde a modelagem, de
acordo com o tamanho da mão, do corpo e do personagem**, e procurar
assets já prontos quando fizer sentido. Esta seção é o contrato de
escala do projeto — o erro nº 1 do jogo atual foi escala, e ele não
se repete.

### Escala e medidas de referência (metros, 1 unidade = 1 m)

| Elemento | Referência |
|---|---|
| Altura dos olhos do jogador (em pé) | ~1,60 m (calibrável pelo headset; jogável sentado) |
| Mão com luva | comprimento ~0,19 m, largura ~0,09 m — tamanho natural, nem maior |
| Personagem/NPC adulto | 1,70–1,80 m de altura |
| Caixa de papelão média | 0,40 × 0,40 × 0,40 m (variar 0,30–0,60 m) |
| Palete padrão (PBR) | 1,20 × 1,00 m, altura ~0,15 m |
| Prateleira/porta-paletes | vão de ~2,70 m, níveis a cada ~0,90 m |
| Doca | plataforma ~1,20 m de altura, porta ~3,00 × 3,00 m |
| Caminhão (baú) | largura ~2,60 m, altura ~3,50 m |
| Transpalete manual | garfos ~1,15 m |
| Mesa de conferência | tampo a ~0,90 m |
| Prancheta | ~0,32 × 0,23 m (A4) |
| Pé-direito do galpão | 6–8 m |

Regras: tudo modelado já nessas medidas (nada de "escalar depois no
editor" como regra); conferir a escala **dentro do headset** na fase
1 (seção 8) antes de modelar o resto; mão e corpo do jogador são a
referência-mãe — se a mão parece grande, está errada, ponto.

### Pipeline de modelagem

- **Blender → glTF/GLB** otimizado para Quest. Quem modela (Claude
  com as ferramentas dele, ou asset pronto adaptado) entrega o GLB já
  na escala, com origem/pivô sensatos (base no chão, frente definida)
  e colisão simples separada (caixa/cápsula, nunca a malha visual
  inteira como colisor).
- **Orçamento por asset (metas a validar em teste real):** props
  pequenos 200–2.000 triângulos; caixas/paletes/prateleiras
  modulares e reutilizáveis (instancing); NPC 5.000–15.000
  triângulos; caminhão até ~20.000. Texturas 512–1024 px (atlas
  quando der), materiais simples (PBR leve ou cor + rugosidade),
  sem textura 4K "porque sim".
- **LOD** nos itens grandes/repetidos (prateleiras, caixas distantes,
  caminhão) e oclusão/visibilidade por zonas do galpão.
- **Animação:** esqueletos simples (NPC 20–30 ossos), ciclos curtos
  (andar, pegar, soltar, esperar, gesticular); mãos com dedos
  articulados dirigidos pelo controle.

### Modelar do zero × asset pronto

- **Modelar do zero** o que é identidade do jogo: mãos com luva,
  prancheta/nota, caixas com rótulos pt-BR, palete de avaria,
  sinalização do galpão, logo/Itaplayse.
- **Asset pronto** para o genérico e demorado (caminhão, empilhadeira,
  prateleiras, NPC base) **somente com licença livre** compatível com
  demonstração educativa (CC0/CC-BY e afins), adaptado à escala e ao
  orçamento acima.
- **Registro obrigatório:** toda fonte/licença entra em
  `FONTES_DE_ASSETS.md` (nome, autor, licença, link, o que foi
  alterado). Sem registro, o asset não entra. Nada de asset copiado
  de jogo comercial, nada de marca registrada alheia, nada de música
  com direitos autorais.
- **Reaproveitamento:** os 30 modelos Hyper3D do jogo atual podem ser
  avaliados um a um; só entra o que estiver em escala, leve e com
  visual coerente com o novo — reaproveitar por preguiça foi o que
  poluiu o jogo atual.

---

## 5. Otimização para o Quest 3 — metas a validar

Metas de referência para guiar o trabalho; **valem o que o teste real
no headset do David mostrar**, não o número no papel:

- **FPS:** 72 FPS estáveis como piso de conforto (90 se o custo
  permitir); queda sustentada abaixo disso é defeito, não detalhe.
- **Draw calls:** mirar < 150 por frame na cena da missão (instancing
  de caixas/prateleiras, atlas de texturas, poucos materiais únicos).
- **Triângulos visíveis:** mirar < 500 mil por frame.
- **Renderização:** renderizador Mobile do Godot 4, MSAA leve (2×) se
  couber no orçamento, **foveação** ativada, resolução dinâmica se
  ajudar sem borrar texto.
- **Iluminação:** assada (baked) ou simples — poucas luzes dinâmicas,
  sombras só onde importam (contato), sem glow/blur caros (lição da
  Fase 1 visual do jogo atual).
- **Física:** corpos ativos só onde o jogador interage; caixas longe
  dormindo/congeladas; colisores simples.
- **APK:** enxuto (meta inicial < 300 MB com assets); instalação por
  cima preservando dados, mesma chave de assinatura do projeto.

---

## 6. Divisão de trabalho e registro de autoria

Vale **o mesmo protocolo do `COLABORACAO.md`**, sem exceção:

| Quem | Responsabilidade no jogo novo |
|---|---|
| **David** (dono) | Decide rumo, engine e escopo; aprova cada PR antes do merge; testa no Quest 3 (e no C71, se houver Android) e relata o que viu. |
| **Claude** (Anthropic) | Modela (Blender/ferramentas dele) e codifica, em branch `claude/<assunto>` + PR, com registro de autoria detalhado. |
| **Muse / Falkanonymous** | Revisa PRs, compila e gera os APKs, entrega links diretos ao David, acompanha os testes e também codifica via branch `muse/<assunto>` + PR, com o mesmo registro. |

- **Registro de autoria obrigatório** (pedido explícito do David):
  toda modificação — código **ou modelo/asset** — deixa registrado
  quem fez, o que mudou e **por que aquela parte existe**, no commit,
  no PR e, onde fizer sentido, em comentário no código/arquivo do
  asset. Formatos e roteiro de PR: `COLABORACAO.md`, seção 4.
- **Ninguém apaga nem desfaz o trabalho do outro** sem conversar
  antes; histórico não se reescreve; sem merge silencioso.
- **Nenhum segredo no repo** (chave, token, senha, `.env`).
- **Binários pequenos são versionados no Git**, dentro de
  `novo-jogo/` (decisão do David, 01/01/2027), com registro de
  autoria/licença. Binários grandes (GLB pesados, texturas, APK)
  seguem fora: vivem no ambiente de build e são distribuídos ao
  David por link direto/Release (ver `ASSETS_BINARIOS.md` e
  `COLABORACAO.md`, seção 3). Quem modelar registra no PR quais
  binários novos existem e onde estão, para o build não ficar órfão.

---

## 7. Estrutura de pastas sugerida

O jogo novo nasce **separado** do atual, dentro deste mesmo repo (para
o Claude e o Muse trabalharem num lugar só), sem tocar em `jogo/` nem
em `android/`:

```text
novo-jogo/
├── README.md            # estado, como compilar, como testar
├── projeto/             # projeto Godot 4 (project.godot, cenas, scripts)
│   ├── cenas/           # menu, tutorial, galpao, missao, relatorio
│   ├── scripts/         # jogador, maos, npc, fisica, missao, ui
│   ├── assets/          # GLB/texturas/áudios (binários fora do Git)
│   └── ui/              # telas, fontes, ícones
├── modelagem/           # fontes .blend e notas de escala (binários fora do Git)
├── docs/                # decisões, medidas, testes no headset
└── build-novo-jogo.sh   # gera o APK do Quest
```

Se o projeto crescer a ponto de merecer repo próprio, isso é decisão
do David mais adiante — por ora, um repo só simplifica a colaboração.

---

## 8. Fases sugeridas (sem prazo fechado, com critério de pronto)

Cada fase termina com **teste real no Quest 3 pelo David**. Sem o
"aprovado" dele no headset, a fase não fecha.

### Fase 0 — Fundação
Projeto Godot 4 limpo, OpenXR, build de APK funcionando, menu mínimo
abrindo no headset. **Pronto quando:** APK instala por cima, abre no
Quest e mostra o menu sem travar.

### Fase 1 — Corpo, mão e escala
Mãos com luva em tamanho natural, corpo/presença, locomoção
(analógico + teleporte), pegar/soltar caixa de teste, sala de escala
com os itens da tabela da seção 4. **Pronto quando:** o David olha
para a mão, para a caixa e para a prateleira e tudo parece do tamanho
certo, sem enjoo e sem mão virada.

### Fase 2 — Missão v1
Galpão/doca modelados, fluxo completo chegada → conferência →
armazenagem → despacho → relatório, física de caixas/paletes,
tutorial guiado. **Pronto quando:** dá para jogar a missão inteira,
do menu ao relatório, sem travar e sem atravessar objeto.

### Fase 3 — NPCs e vida no galpão
Entregador e colegas com rotinas, animações e falas curtas; caminhão
chegando/saindo. **Pronto quando:** os NPCs trabalham sem atravessar
nada nem bloquear o jogador, e o galpão parece vivo.

### Fase 4 — Polimento e apresentação
Menu final, configurações, projetar na sala, otimização fina
(seção 5), sons, relatório bonito. **Pronto quando:** o David mostra
para o professor/colegas sem pedir desculpa por nada — funciona
perfeitamente do menu à gameplay, como ele pediu.

Expansões (Android, novas missões, eventos) só depois da Fase 4, por
decisão do David.

---

## 9. Decisões do David

**Decididas e confirmadas pelo David em 01/01/2027** (registradas
pelo Claude na issue #2 e confirmadas pelo David ao Muse):

- **Engine: Godot 4** (3D, OpenXR) — recomendação da seção 2 aceita.
- **Visual: realista leve.**
- **Binários pequenos versionados** no Git, dentro de `novo-jogo/`
  (modelos 3D pequenos, com registro de autoria/licença; binários
  grandes seguem fora, por link direto/Release).
- **Liderança:** o Muse lidera o projeto; a palavra final é do
  David. O Claude começa já o **kit de escala** (caixas, palete,
  prateleira, mesa, mãos com luva), seguindo a pré-produção em
  `novo-jogo/PRODUCAO.md` e o mock-up do mapa, com registro de
  autoria e PR para revisão.

**Ainda em aberto** (sem pressa, decisão do David):

1. **Android na v1 ou depois:** recomendação é depois da v1 VR.
2. **Nome do jogo novo:** manter "Itaplayse Minigame Logística" ou
   ganhar nome próprio de versão nova.
3. **Repositório separado** (`itaplayse-logistica-vr`) ou seguir na
   pasta `novo-jogo/` deste repo.
4. **Doca única ou duas docas** na v1 (mock-up prevê duas).

---

*Documento mantido pelo Muse (Falkanonymous) a pedido do David.
Criado em 01/01/2027 a partir da proposta dele de um jogo novo 3D
modelado para o Meta Quest, com prazo indeterminado e qualidade acima
de pressa. Assinado: Muse (Falkanonymous), a pedido do David.*
