# Echoes of Aethel: O Véu Partido

**Um jogo de Fabrício — FSV Studio**

Action RPG lateral em arte toon desenhada à mão, feito em **Godot 4.7.2** para Android e PC.

## A história

Há séculos, o reino de Aethel foi dividido em dois planos para conter uma calamidade:
o **Reino da Luz**, vivo e dourado, e o **Vale das Cinzas**, um reflexo onde o tempo
parou e as ruínas sussurram.

**Lior**, aprendiz de cartógrafo de capuz e capa verdes, encontra uma **bússola de
vidro rachada** capaz de abrir fendas entre os dois planos. Em busca do mestre
desaparecido, **Mestre Eldan**, ele atravessa florestas, montanhas, ruínas, lago e
deserto — trocando de plano no meio da batalha para enfrentar o que só existe do
outro lado do véu — até encarar **Malakhor, o Arquiteto das Fendas**, o **Palácio de
Aethel**, onde o trono está vazio e os guardas ainda cumprem ordens de alguém
ausente, e a **Cidade das Fendas**: um Aethel futuro onde a calamidade virou
tecnologia de fendas e o **Guardião do Relógio** costura passado e futuro.

## Versão atual: 0.9.8-beta

- **Portal lateral (0.9.7)**: o portal de saída virou a parede de
  pedra de lado da arte do Fabrício, colada no final de cada fase,
  mais fina que o frontal antigo, abertura estreita com vórtice
  roxo, correntes e cadeado quando selado e runas douradas na Luz.
  Só abre com a fase limpa e não cobre os botões. Instala sobre a
  0.9.6/0.9.5/0.9.4 mantendo o save.
- **Fundos das extras refeitos (0.9.6)**: as 9 fases extras ganharam
  fundos novos 2560×1440 em acabamento toon combinando com os
  personagens, chão integrado na cena (sem tile genérico), máscaras
  de animação refeitas e título/introdução em HD com "O VÉU PARTIDO"
  acentuado. Portal clareia atrás dos botões com indicador, números
  e nomes de elite em multidão não empilham. Instala sobre a
  0.9.5/0.9.4 mantendo o save.
- **Vistoria completa de bugs (0.9.5)**: auditoria de código e
  assets — extra em perfil novo, invencibilidade pós-morte, pausa
  sem saída, invocações de chefe sem teto, save corrompido,
  fragmentos de quadro vizinho em sprites e peso morto no pacote
  corrigidos; instala sobre a 0.9.4 mantendo o save.
- **9 fases extras opcionais (0.9.4)**: cenários novos do Fabrício em
  pares Luz/Cinzas (2560px, animados pelo método de máscaras dele) —
  Floresta das Lanternas (Ato 1), Torre da Cachoeira (Ato 2), Portão
  Selado e Terraço das Ruínas (Ato 3), Lago do Santuário e
  Desfiladeiro do Sol (Ato 4), Escadaria Real (Ato 5), Terraço dos
  Portais (Ato 6) e a especial **Defesa da Vila** na praça do menu.
  Cada extra abre ao vencer o chefe do ato, não trava a campanha,
  tem 6 ondas temáticas nos dois planos, slime presente, elite na
  onda final, estrelas próprias (total 81) e recompensa um pouco
  maior. Seleção redesenhada em grade 6×5 com extras marcadas
  EXTRA/ESPECIAL e total de estrelas no topo. Instala sobre a 0.9.3
  mantendo save, ajustes e estrelas (quem já venceu os chefes entra
  com as extras abertas)
- **Clima gótico no Vale das Cinzas (0.9.3)**: atmosfera aprovada em
  prévia aplicada só ao plano das Cinzas em todos os atos — grade
  índigo/abismo sobre fundo e chão (roxo/neon esfriam, dessatura e
  escurece com a distância), névoa índigo em camadas com parallax
  leve, poeira luminosa marfim/âmbar esparsa, silhueta escura no
  primeiro plano e vinheta suave; lanternas e luzes âmbar existentes
  protegidas como pontos quentes raros. Força cheia nos atos 1-5 e
  0,9 na Cidade das Fendas (neon legível); a troca com a bússola
  interpola o clima no pico do brilho. Personagens, portal, HUD e
  botões fora do tratamento, com cores e leitura intactas; Reino da
  Luz e vila-menu intocados, fundos HD aprovados sem regenerar nada
  (grade por shader, reversível). Gameplay intacto; instala sobre a
  0.9.2 mantendo save e estrelas
- **Correções de interface (0.9.2)**: o jogo abre direto no menu da
  Vila de Aethel, sem toque para iniciar (música da vila desde a
  abertura; arte do título segue nos painéis de história do Novo
  Jogo). Todo o texto na fonte Vila de Aethel sai em MAIÚSCULAS —
  as minúsculas da fonte são desenhadas altas e pareciam maiúscula
  solta no meio da palavra. Ícone dos itens da Loja/Ferreiro em
  espaço próprio, sem sobrepor a primeira letra, e sombra/placa
  escura removida de trás de todos os botões (menus, resultado,
  seleção, pausa e botões touch/pausa/joystick durante a fase);
  selecionado marcado só com contorno dourado no formato do botão.
  Gameplay intacto; instala sobre a 0.9.1 mantendo save e estrelas
- **UI nova da Vila de Aethel (0.9.1)**: vila-menu refeita com o material
  do Fabrício — fundo limpo da praça (fonte, casas, ferreiro com forja,
  barraca, moinho, cachoeira e castelo ao pôr do sol) separado em camadas
  pelo método de máscaras dele (nuvens derivando atrás do moinho/castelo,
  cachoeira e jatos do chafariz descendo, bacia ondulando, copas balançando,
  fumaça roxa da chaminé, pétalas da árvore florida, lanternas e forja
  pulsando), placa VILA DE AETHEL, botões grandes de madeira com ícone
  (FASES/NOVO JOGO/LOJA/FERREIRO + AJUSTES/COMO JOGAR/SAIR) com estados
  normal/selecionado/pressionado e foco por toque, mouse, teclado e
  gamepad (direcional + A/B nos menus), HUD do topo com retrato pixel do
  Lior e valores reais do save (NV, EXP, moedas, poções) e engrenagem
  abrindo Ajustes. Seleção de fases, Loja, Ferreiro, Ajustes, Como Jogar,
  confirmação de Novo Jogo e pausa nos painéis/botões de madeira com a
  fonte Vila de Aethel do pacote dele. O retrato do Lior também virou o
  ícone do jogo (Android launcher/adaptive e executável Windows).
  Gameplay, atos 1-6, balanceamento, portal e botões de combate intactos;
  save, ajustes e estrelas preservados instalando sobre a 0.9.0
- **Ato 6 — Cidade das Fendas (0.9.0)**: 6-1 Rua das Ruínas, 6-2 Torres do
  Amanhã (os feixes de luz arrancam a torre para o Vale das Cinzas no meio,
  sincronizado) e 6-3 O Relógio da Cidade contra o **Guardião do Relógio**
  (~5200 HP, estocada de lança-ponteiro com rastro, salto com zona de pouso
  telegrafada, chamado de drones/autômatos e, na fase 2 nas Cinzas, pulso de
  tempo que inverte movimento e direção de ataque por 3s com aviso e placa —
  pausa e poção não invertem). Inimigos novos: autômato de engrenagem (corte
  de energia + pisão em área), drone de fenda (plasma roxo, recua
  encurralado), temponauta (flecha de tempo que desacelera 2s + teleporte em
  engrenagens) e slime neon nas 6-1/6-2. Fundos da cidade animados (nuvens,
  ilhas flutuantes, portais pulsando, telas neon, circuitos, cachoeira;
  relâmpago e feixes nas Cinzas), chão de pedra/circuitos e seleção para
  6 atos/18 fases. Quem completou a 5-3 entra com a 6-1 desbloqueada e selo
  PRÓXIMA, save e estrelas preservados; a vitória sobre Rurik vira transição
  para a cidade
- **Recorte da introdução (0.8.10)**: Lior e bússola dos painéis 2/3 e
  3/3 recortados de novo, sem franja nem halo branco e sem cunhas
  brancas nos raios (brilho roxo translúcido), com borda escura
  uniforme ao redor do personagem e da caixa dourada. Nada mais mudou
- **Artes da introdução (0.8.9)**: fundo novo de título/introdução,
  bússola rachada e Lior refeitos em alta qualidade nos painéis da
  introdução. Nada mais mudou no jogo da 0.8.8
- **Ato 5 — Palácio de Aethel (0.8.8)**: 5-1 Salão de Entrada, 5-2 Galeria
  dos Vitrais (os vitrais quebram no meio e a luta termina no Vale das
  Cinzas) e 5-3 Sala do Trono contra o **Capitão Rurik**, guarda do trono
  vazio (combo de 3 cortes, salto com pouso telegrafado, chamado de guardas,
  fase 2 nas Cinzas). Inimigos novos: guarda de lança, mago do palácio
  (projétil de luz + teleporte por fenda) e guarda de elite (bloqueia de
  frente; Giro e Fenda Cortante quebram a guarda). Fundos do palácio
  animados (luz dos vitrais, estandartes ao vento, relâmpago nas Cinzas),
  chão de mármore com tapete, seleção redesenhada para 5 atos/15 fases e
  Ato 3 renomeado para Ruínas do Véu. Sombra de contato suave nova (opção
  SOMBRA SUAVE/DESLIGADA nos Ajustes) e a slime redonda sem pernas em
  14 das 15 fases (verde na Luz, roxa nas Cinzas, dourada no palácio).
  Quem completou a 4-3 entra com a 5-1 desbloqueada, save e estrelas
  preservados; a vitória sobre Malakhor vira transição para o palácio.

- **Correções + balanceamento (0.8.7)**: combo único sem sobrepor, inimigos
  com separação de verdade e spawn deslocado, nome/barra do chefe no topo
  com fantasma de dano, Lior entrando no portal na frente do arco até o
  vórtice, plano sincronizado na troca forçada do chefe, portal só abre com
  a fase limpa (objetivo conta os restantes) e números de dano em faixas.
  Inimigos e chefes com bem mais vida por ato, fases normais com 5 ondas,
  onda de apoio em cada chefe, recompensas/drops de poção acompanhando e
  tempo da 3ª estrela recalibrado

- **Fundos animados (0.8.6-beta-teste)**: método de máscaras + shader
  (`fundo.gdshader`) sobre os fundos HD — nuvens, vento, cachoeira, lago,
  estrelas, relâmpago, calor do deserto e luzes pulsantes; roupa do Lior
  corrigida (sem pedaço transparente ao atacar/andar)
- **Fundos HD e chão novo (0.8.5)**: cenários refeitos em 2560px nos dois
  planos e faixa de terra/areia pintada em alta resolução por bioma,
  integrada ao fundo, rolando com a câmera sem emenda
- **Vila-menu inicial**: título, vila desenhada e placas de madeira — Fases, Novo
  Jogo, Loja, Ferreiro, Ajustes, Como Jogar e Sair, sem ícones
- **6 atos, 18 fases principais e 9 extras opcionais**: Floresta dos Sinos, Montanha do Norte, Ruínas do Véu,
  Lago/Deserto, Palácio de Aethel e Cidade das Fendas, cada fase nos dois
  planos, com cadeados, estrelas e botão Próxima Fase
- **Bússola entre planos**: troque entre Reino da Luz e Vale das Cinzas no mesmo
  ponto da fase — cenário, inimigos e recompensas mudam
- **Combate fluido**: combo de 3 golpes avançando (o terceiro é salto com corte
  vertical), Giro de Lâmina em área, Fenda Cortante que atravessa a fileira,
  rolar com invencibilidade, crítico, hitstop e contador de combo
- **Elenco toon completo**: Lior com andar, correr, combo, giro, rolar, dano,
  queda e morte nos dois lados; 8 inimigos (geleia, saqueador, arqueiro, lobo,
  planta carnívora, aparição, fogo-fátuo e gárgula), escaravelho do deserto e os
  chefes **Vigília de Pedra**, **Gárgula Anciã**, **Soldado de Pedra**,
  **Malakhor** nas formas da Luz e das Cinzas, o **Capitão Rurik** do palácio
  e o **Guardião do Relógio** da Cidade das Fendas
- **Portal de pedra com runas**: selado com correntes e cadeado durante as ondas,
  aberto com vórtice girando — runas acesas em dourado na Luz, roxo nas Cinzas
- Fundos desenhados completos em tela cheia, chão com profundidade em cada ato,
  parallax, poeira nos pés e sombra de contato
- Progressão com nível, EXP, moedas, poções, loja e ferreiro na vila
- **Slime redonda sem pernas em 16 das 18 principais e em todas as 9
  extras**: verde na Luz, roxa nas Cinzas, dourada no palácio e neon
  roxo/ciano na Cidade das Fendas e na Defesa da Vila
- **Android**: joystick e botões touch desenhados sem texto (Atacar, Giro,
  Corte, Bússola, Rolar, Poção e Pausa), telas 20:9 e 18.5:9
- **PC**: tela cheia direto, teclas editáveis e suporte a gamepad

## Como baixar

Baixe na aba [Releases](https://github.com/fsv95/echoes-of-aethel/releases):

- **Android**: `EchoesOfAethel 0.9.8-beta.apk` — instale por cima da versão
  anterior para manter o progresso
- **Windows**: `EchoesOfAethel 0.9.8-beta-windows.zip` — extraia e abra o
  executável
- **Código-fonte completo**: `EchoesOfAethel-0.9.8-beta-codigo-fonte.zip` —
  projeto inteiro para abrir no Godot 4.7.2, com todos os assets e as
  instruções no `LEIAME-CODIGO.txt`

## Sobre o código neste repositório

O jogo é uma cena única orientada a código (`main.gd`) em Godot 4.7.2, com o
shader de fundos animados em `fundo.gdshader`. Os arquivos de arte, música e
fonte não estão neste repositório — eles vão no ZIP de código-fonte completo
da aba Releases, junto com os binários jogáveis.

---

*Echoes of Aethel: O Véu Partido — um jogo de Fabrício, FSV Studio.*
