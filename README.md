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
outro lado do véu — até encarar **Malakhor, o Arquiteto das Fendas** — e depois o **Palácio de
Aethel**, onde o trono está vazio e os guardas ainda cumprem ordens de alguém
ausente.

## Versão atual: 0.8.8-beta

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
- **5 atos e 15 fases**: Floresta dos Sinos, Montanha do Norte, Ruínas do Véu,
  Lago/Deserto e Palácio de Aethel, cada fase nos dois planos, com cadeados,
  estrelas e botão Próxima Fase
- **Bússola entre planos**: troque entre Reino da Luz e Vale das Cinzas no mesmo
  ponto da fase — cenário, inimigos e recompensas mudam
- **Combate fluido**: combo de 3 golpes avançando (o terceiro é salto com corte
  vertical), Giro de Lâmina em área, Fenda Cortante que atravessa a fileira,
  rolar com invencibilidade, crítico, hitstop e contador de combo
- **Elenco toon completo**: Lior com andar, correr, combo, giro, rolar, dano,
  queda e morte nos dois lados; 8 inimigos (geleia, saqueador, arqueiro, lobo,
  planta carnívora, aparição, fogo-fátuo e gárgula), escaravelho do deserto e os
  chefes **Vigília de Pedra**, **Gárgula Anciã**, **Soldado de Pedra**,
  **Malakhor** nas formas da Luz e das Cinzas e o **Capitão Rurik** do palácio
- **Portal de pedra com runas**: selado com correntes e cadeado durante as ondas,
  aberto com vórtice girando — runas acesas em dourado na Luz, roxo nas Cinzas
- Fundos desenhados completos em tela cheia, chão com profundidade em cada ato,
  parallax, poeira nos pés e sombra de contato
- Progressão com nível, EXP, moedas, poções, loja e ferreiro na vila
- **Android**: joystick e botões touch desenhados (Atacar, Giro, Corte, Bússola,
  Rolar, Poção e Pausa), telas 20:9 e 18.5:9
- **PC**: tela cheia direto, teclas editáveis e suporte a gamepad

## Como baixar

Baixe na aba [Releases](https://github.com/fsv95/echoes-of-aethel/releases):

- **Android**: `EchoesOfAethel 0.8.8-beta.apk` — instale por cima da versão
  anterior para manter o progresso
- **Windows**: `EchoesOfAethel 0.8.8-beta-windows.zip` — extraia e abra o
  executável
- **Código-fonte completo**: `EchoesOfAethel-0.8.8-beta-codigo-fonte.zip` —
  projeto inteiro para abrir no Godot 4.7.2, com todos os assets e as
  instruções no `LEIAME-CODIGO.txt`

## Sobre o código neste repositório

O jogo é uma cena única orientada a código (`main.gd`) em Godot 4.7.2, com o
shader de fundos animados em `fundo.gdshader`. Os arquivos de arte, música e
fonte não estão neste repositório — eles vão no ZIP de código-fonte completo
da aba Releases, junto com os binários jogáveis.

---

*Echoes of Aethel: O Véu Partido — um jogo de Fabrício, FSV Studio.*
