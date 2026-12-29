# Equipe e assets — Itaplayse Minigame Logística v2 (28/12/2026)

Pedido do David: começar do zero, jogo original, nada de cópia, nada comprado —
e organizar a produção como um estúdio grande, com equipes divididas por
departamento. Este documento registra quem fez o quê nesta v2.

**Ideia e liderança:** David Martins Santos, aluno do Senac Itaperuna
(Técnico em Logística).
**Produção:** Muse e suas equipes/departamentos, sob a direção do David.

## Como a produção se organiza

Cada departamento tem uma responsabilidade clara e entrega para os outros,
como num estúdio: a direção criativa segura a identidade, o design visual e a
modelagem constroem o mundo, a programação faz tudo funcionar, o enredo dá
sentido à missão, o áudio dá vida à cena e a equipe de teste confere o
resultado antes de chegar ao headset do David.

---

## 1. Referência / Direção Criativa

O agente de referência do projeto: guarda a identidade do Itaplayse e orienta
todas as outras equipes para o jogo inteiro parecer uma coisa só.

- Definiu a identidade visual própria: logo de caixa isométrica e a paleta
  azul-marinho / verde-azulado / âmbar, repetida em menu, cenário, caixas e
  placas.
- Manteve a regra de ouro da v2: **100% original** — nenhum asset externo
  comprado, baixado ou copiado; tudo gerado ou modelado pela própria equipe.
- Revisou a consistência entre departamentos (cores das zonas, nomes em
  português, créditos do Senac Itaperuna na abertura e no menu).
- Serviu de referência para as demais equipes quando surgiam dúvidas de
  estilo, escala ou tom (didático, direto, em pt-BR).

## 2. Design Visual — PNGs, Texturas e Modelagem de Itens

Responsável pela cara do jogo: imagens, texturas e os objetos que o jogador
pega e lê.

- **Texturas originais geradas por código (Pillow)**, em `jogo/texturas/`:
  `logo.png`, `papelao.png`, `concreto.png`, `parede.png`, `madeira.png` e
  `bau_caminhao.png` — todas criadas para este projeto, de uso livre pelo
  David/Senac no contexto do projeto integrador.
- Logo e ícone do jogo (`design/icon.png`) na identidade Itaplayse.
- Rótulos das caixas, nota fiscal na prancheta e placas das zonas legíveis em
  VR, sempre em português e com contraste alto.
- **Mãos de funcionário com luva** para o jogador se sentir dentro do turno
  de trabalho ao pegar as caixas.
- **Menu interativo feito com objetos do próprio cenário** (a doca do
  mercado como fundo vivo), em vez de uma tela solta e genérica.

## 3. Modelagem do Ambiente (incl. escala)

Responsável pelo espaço onde a missão acontece e por ele ter tamanho de
verdade em VR.

- Cena 3D imersiva da doca/estoque do mercado montada com primitivas do
  Godot pela equipe: caminhão com baú, cancela da portaria, doca, mesa de
  conferência, terminal do sistema, prateleiras do estoque, paletes, cones e
  os personagens em blocos pixelados (entregador e técnico de logística).
- **Escala pensada em metros reais** (ver `design/DESIGN.md`): mesa a ~0,90 m,
  prateleiras até ~1,80 m, caixas pegáveis com uma mão, placas suspensas
  legíveis — para funcionar jogando sentado ou em pé, sem o jogador se sentir
  gigante nem anão.
- Zonas com cor-assinatura (conferência, divergências em vermelho, sistema,
  estoque) para o jogador aprender o mapa só de olhar.
- Nenhum modelo externo: cada objeto foi montado pela equipe dentro do
  projeto.

## 4. Programação

Responsável por fazer a cena virar jogo: Godot 4.3 + OpenXR para Meta Quest.

- **Fluxo completo da missão em cena 3D imersiva:** o entregador chega
  andando e entrega a nota fiscal → conferência da nota → autorização na
  portaria → a cancela abre → o caminhão entra **de ré** na doca (com sinal
  sonoro) → descarga das caixas → **conferência caixa por caixa** (certa vai
  para a mesa; divergência/avaria vai para o palete vermelho) → **lançamento
  item a item** no terminal do sistema → confirmação da verificação →
  **guardar cada caixa no vão certo da prateleira** do estoque.
- Animações dos personagens e do caminhão por tween (andar, manobrar,
  descarregar), sem depender de animação externa.
- Locomoção dupla: analógico esquerdo para andar e teleporte (botão A),
  giro em passos no analógico direito, alternância sentado/em pé e volta ao
  centro — conforto em VR como prioridade.
- Interação por laser + gatilho: apertar botões, pegar e soltar caixas,
  falar com o entregador.
- Modos Iniciar jogo e Apresentação (missão curta para sala de aula),
  opções (volume, gráficos, passthrough), mini tutorial, pontuação com
  correção de erros sem travar a missão e o botão **Projetar na sala**
  (QR/link local, sem login, na mesma rede).
- Build do APK por rota alternativa verificada (ver nota técnica no
  `README.md`): export Android do Godot + plugin Meta incorporado +
  assinatura de debug.

## 5. Enredo / História

Responsável pela história que o jogador vive dentro da missão — o turno de
trabalho de um técnico de logística recebendo mercadoria.

- Roteiro da missão como um dia real de recebimento: portaria → nota fiscal →
  autorização → caminhão de ré → descarga → conferência → lançamento →
  estoque, na ordem em que o trabalho acontece de verdade.
- Personagens com papel claro: o entregador que chega com a nota e o técnico
  de logística (o jogador) que confere, lança e guarda.
- Divergências plantadas como no trabalho real (ex.: produto que não consta
  na nota e caixa amassada/avariada), para o aluno treinar o olhar de
  conferente e o registro da divergência.
- Textos do jogo, tutorial e instruções em pt-BR, diretos e didáticos,
  pensados para apresentação em sala no Senac.

## 6. Trilha Sonora / Som / Áudio

Responsável por tudo que se ouve no jogo (detalhes em `audio/AUDIO.md`).

- **Dublagem em pt-BR** das falas e instruções da missão (chegada do
  entregador, orientações de conferir, lançar e guardar, parabéns no fim).
- **Efeitos sonoros** gerados pela equipe: sinal de ré do caminhão, clique de
  botão, bip do sistema, som de caixa, acerto e erro.
- **Trilha/loop musical** de fundo em volume discreto, com opção de volume
  no menu.
- Nenhuma música ou efeito comprado/baixado de biblioteca externa.

## 7. Equipe de Teste

Responsável por conferir o jogo antes e depois de ele chegar ao Quest do
David — em duas frentes:

- **Testes na VM (equipe):** capturas de tela da cena para conferir visual,
  escala e legibilidade, e **fluxo simulado da missão até a conferência**
  (entregador, nota fiscal, cancela, caminhão de ré, descarga e início da
  conferência caixa por caixa) para validar a lógica sem headset.
- **Teste no headset real (David):** o retorno dele jogando no próprio
  Meta Quest 3, com **vídeo** do que ele viu, é a palavra final — conforto,
  controles, altura sentado/em pé, desempenho e qualquer travamento só
  aparecem de verdade dentro do óculos.
- Roteiro de teste detalhado em `projeto/TESTES.md` (instalação, controles,
  missão completa, desempenho e critérios de aceite).

**O que ainda falta testar no headset real:** a v2 completa de ponta a ponta
no Quest do David — abrir em VR imersivo, andar/teleportar, pegar e soltar
caixas com as mãos de luva, completar a missão (conferência, lançamento e
estoque), o modo Apresentação em sala e o Projetar na sala na mesma rede.
Até esse retorno, a v2 está validada na VM, não no aparelho.

---

## Assets externos

**Nenhum.** Não foi baixado nem comprado nenhum modelo, textura, música,
efeito ou pacote de terceiros nesta v2. Arte, texturas, logo, modelagem,
dublagem e efeitos são 100% originais, gerados pela equipe para este projeto.

## Créditos

- **Ideia e liderança:** David Martins Santos, aluno do Senac Itaperuna
  (Técnico em Logística).
- **Produção:** Muse e suas equipes/departamentos — direção criativa,
  design visual, modelagem do ambiente, programação, enredo, áudio e testes.
- Projeto integrador do **Senac Itaperuna — Técnico em Logística**.
