# Roadmap — Turmora

Direção atual (Cainã, 2026-12-17): **um jogo de cada vez**, cada um
completo no padrão do Complete a frase. O catálogo de 25 jogos foi
excluído; a fila aprovada por ele (Complete a frase → Stop → Desenho →
Impostor → Mímica → Quem sou eu? → Quiz da turma → Cidade Dorme) foi
executada até o Quem sou eu? na **noite de jogos de 2026-12-17→18**
(versões 3.6.2 a 4.0.0), a pedido dele, para acordar com pelo menos
6 jogos completos. Na **4.1.0+36** os 4 jogos novos ganharam o
redesign com estilo próprio integrado: telas e capas refeitas
(Desenho ateliê verde-petróleo/guache, Impostor noir
preto/vermelho/dourado, Mímica teatro bordô/dourado, Quem sou eu?
arquivo verde-gaveta #177E70), cards limpos da home e guia "Como
jogar" nas cores de cada jogo, trilhas regeneradas com identidade
sonora própria (lápis/papel, coração/vinil, orquestra/aplausos,
carimbos/gaveta) em canal de mídia, e tour de atualização da 4.1.0. Na
**4.6.0+47** (2026-12-22, pedido direto do Cainã, que supera a fila
nesta frente) entrou o sétimo jogo, **DEVANEIO** (dica, carta e
sonho): narrador dá dica para uma carta ilustrada, os
outros põem carta isca, a mesa embaralha e todos votam na carta do
narrador, com a pontuação clássica adaptada (alguns acham: narrador
e acertadores +3; todos/ninguém: narrador 0 e demais +2; voto na
isca +1). Baralho original de 192 cartas com imagens geradas por IA concretas/surrealistas, cada uma com cena e estilo próprios (6 mundos votáveis), sem arte de terceiros; exceção registrada à preferência geral por vetor. Próximos da fila: Quiz
da turma e Cidade Dorme, um de cada vez, após ele testar e aprovar
os atuais. O histórico do
git preserva o removido; a auditoria dos 25 jogos fica registrada em
`AUDITORIA_JOGOS.md`, `BALANCEAMENTO.md` e `GUIAS_REVISAO.md`.

Cada participante usa o próprio celular: uma pessoa cria a sala, os
demais entram por QR/código na mesma rede Wi-Fi. O aparelho anfitrião
mantém o estado autoritativo e cada celular recebe apenas a informação
autorizada para aquele participante.

Regras permanentes (Cainã, 2026-12-19): (1) toda entrega inclui
conferência visual com prints das telas principais de cada jogo
(home, setup, explicação, partida, votação/validação, revelação,
placar/pódio) em tamanhos reais em pé e deitado, examinando as
imagens e corrigindo corte/sobreposição/desalinhamento/espaço mal
distribuído, com recaptura após a correção; (2) design com menos
imagens de IA e mais vetor/elementos gráficos desenhados em código,
igual ao Stop — fundos, texturas, ícones, molduras, carimbos,
cortinas e fichas em CustomPaint/gradientes/formas sempre que
possível, imagem gerada só onde realmente necessária (ex.: capa da
home) e sem a tela depender dela.

## Nomes criativos dos jogos (decisão do Cainã, 2026-12-19)

O Cainã pediu nomes simples de uma ou duas palavras, não literais e
criativos (como STOP/Turmora), sempre com um **subtítulo descritivo
pequeno junto** do nome. Mapa nome antigo → nome exibido (subtítulo):

| Antes | Agora | Subtítulo |
|---|---|---|
| Complete a frase | **REMATE** | complete a frase |
| Stop | **STOP** (mantém) | categorias com a letra |
| Desenho | **RABISCO** | desenho em cadeia |
| Impostor | **FARSANTE** | quem está blefando? |
| Mímica | **CORPO FALA** | mímica e palpite |
| Quem sou eu? | **CODINOME** | descubra quem você é |
| (novo, 2026-12-22) | **DEVANEIO** | dica, carta e sonho |

Regras para quem mexer daqui em diante:

- **Só o nome exibido muda.** Ids internos, slugs, `gameId`, rotas,
  protocolo da sala e sincronização continuam os antigos
  (`complete-a-frase`/`ultima-palavra`, `stop`, `desenho`,
  `impostor`, `mimica`, `quem-sou-eu`) — não renomear classes,
  arquivos nem chaves por causa disso.
- Fonte única do nome+subtítulo: `GameGuide.title`/`subtitle` em
  `lib/ui/game_guide.dart`. Home, guia "Como jogar" e a tela de
  escolha de modo (`EscolhaModoDeJogo`, com `subtituloJogo` opcional
  e busca pelo nome nos guias) leem daí; os adaptadores multiplayer
  expõem o nome novo em `title` (vai no `gameTitle` da sala).
- Substantivos comuns/papéis continuam naturais no texto corrido:
  "o impostor" (papel), "desenho" (o desenho da pessoa), "mímica"
  no subtítulo, nome do quadro "Complete a Frase" e o passo
  "DESENHO" da corrente do RABISCO não são o nome do jogo.
- Tour de novidades da próxima versão (4.4.0) já está em
  `lib/ui/update_modal.dart` anunciando os nomes; quem publicar
  sobe a versão no `pubspec.yaml`. Tours de versões passadas ficam
  como registro da época, com os nomes antigos.
- Jogo novo na fila já nasce com nome criativo curto + subtítulo
  descritivo, no mesmo padrão.


## Agora: Complete a frase (3.4.0+27)

- [x] **Feedback visual + frases da turma (3.4.0)**: partida em
      tela inteira e muito mais simples (sem moldura/card externo,
      sem cardzinhos de etapas/confronto/apresentação nem selo no
      topo, no máximo numerinho discreto), transição de tela
      inteira "Confronto N" entre votações (só sai no toque,
      relógio pausado), revelação de votos com avatar+nome de cada
      votante junto da resposta escolhida (sem lista "fulano votou
      em ciclano"), card da home menor e limpo (imagem ocupando o
      card, só nome + quantidade de jogadores + botão como jogar) e
      frases criadas pelos jogadores antes da partida (opcional,
      sempre usadas na partida, autor não responde a própria,
      guardadas no banco local para partidas futuras).
- [x] **Feedback do teste real (3.3.0)**: sem apresentador (uma
      única tela de explicação por rodada, sem balão na partida),
      escrita livre entre as duas frases com botão de resposta
      pronta (metade dos pontos), respostas de bots/prontas
      específicas para cada frase, votação cinematográfica
      confronto por confronto (frase → respostas com autores →
      voto → quem votou em quem → pontos) e home como catálogo da
      Turmora, com as ações dentro de cada jogo.

- [x] **Um contra um (3.2.0)**: cada jogador responde 2 frases
      secretas por rodada, cada frase tem exatamente 2 autores,
      confrontos revelados só na votação um contra um, pontos por
      voto + bônus de vitória (empate divide), rodada tripla de
      3 itens (3ª rodada e final) e banco novo de 889 frases, com
      163 citando o nome de quem está jogando.

- [x] **Jogar sozinho (simulado)**: partida completa contra bots com
      personalidade, sem Wi-Fi, com histórico anti-reprise (3.1.0).
- [x] Único jogo do app; home é o catálogo da Turmora e as ações
      (criar partida, jogar sozinho, entrar, como jogar) ficam
      dentro da tela do jogo.
- [x] Sala por QR code, página própria de instalação servida pelo
      anfitrião, lobby com prontidão e reconexão com token.
- [x] Plataforma enxugada: despachante genérico removido, `Room` exige
      um `GameAdapter` (contrato limpo para o próximo jogo aprovado).
- [ ] Aprofundar o jogo até o padrão: regras/equilíbrio, tempos e
      anti-travamento (quem desconecta não trava a partida), jogar de
      novo na mesma sala, guia coerente com as regras reais.
- [ ] **Muito divertido**: frases engraçadas e polêmicas leves (sem
      ofensa) em banco grande por categoria, sorteio sem repetição na
      partida; **climas/modos** escolhidos pelo anfitrião — família
      (leve, todas as idades), polêmico (opiniões leves para debater e
      rir) e misto.
- [ ] **Cada rodada um quadro/desafio diferente**: partida como
      programa de TV, quadros com regra própria em uma frase, em ordem
      crescente de diversão, quadro final em dobro e pódio com
      celebração.
- [x] ~~Apresentador guiando por etapas~~ — removido a pedido do
      Cainã (2026-12-17): uma tela de explicação por rodada e a
      partida limpa, sem balão.
- [ ] **Cinematográfico**: cenas por fase, luz de palco/auditório,
      parallax/profundidade, vídeos de transição e motion graphics nas
      fases (escrita, votação, resultados, pódio), sempre puláveis.
- [x] Som completo em todas as fases (3.5.0): canal de mídia no
      Android (não toque), trilha própria do app e de cada jogo por
      momento (escrita, votação, revelação, pódio), efeito próprio
      por evento, ducking, crossfade, pausa em segundo plano,
      volume e mudo persistentes.
- [ ] **Personalização do jogador**: nome e identidade própria
      (avatar/cor/personagem) visíveis no lobby, na revelação, no
      placar e no pódio; preferências persistem no aparelho.
- [ ] **Configurações do anfitrião**: clima da noite, número de
      rodadas, tempos de escrita/votação e ajustes da partida, com
      padrões bons para começar sem configurar nada.
- [ ] Testes com aparelhos reais: sala, QR de instalação, reconexão,
      abandono no meio da partida, roteador com isolamento de clientes
      (saída: hotspot do anfitrião).

## Plataforma

- [x] Marca geral Turmora, identidade moderna com motion compartilhado.
- [x] QR de instalação `/install` e QR de entrada `/join` separados;
      página `/install` e APK `/download` servidos pelo anfitrião na
      rede local, sem internet nem domínio público.
- [x] Atualização dentro do app: consulta a release oficial, baixa o
      APK com progresso e abre o instalador do Android.
- [ ] Corrigir assinatura Android para keystore permanente e idêntica
      em todas as releases (applicationId e assinatura estáveis).
- [ ] Validar instalação local pelo QR numa rede doméstica real.
- [ ] Testar instalação da atualização pelo app em dispositivos
      Android com diferentes versões do sistema.

## Regra geral de ritmo (Cainã, 2026-12-17)

**Tempo só na hora de responder.** Todas as outras etapas avançam pela
confirmação das pessoas, sem relógio empurrando: criação de frase no
começo, apresentação, votação, visualização do resultado, placar e
transições. A apresentação pode ter ritmo temporizado, mas ao terminar
de mostrar o resultado a tela fica parada esperando todo mundo clicar
para passar para frente; só quando todos confirmarem avança. No solo,
o humano confirma e os bots confirmam nos ritmos deles, sem travar.
Na sala, mostrar quem já confirmou (avatares); desconectado não trava.
Vale para o Stop e todos os próximos jogos; o Complete a frase será
ajustado em frente própria.

**Enviar é enviar (Cainã, 2026-12-17).** Na hora de responder, nada
de confirmar uma resposta, confirmar outra e depois confirmar geral,
nem editar depois de enviar. Enviou, está travado; enviou tudo que
tinha para responder, a participação na rodada encerra
automaticamente, sem botão extra de confirmar/passar para frente.
No Stop, STOP/enviar encerra de vez. No Complete a frase, enviar cada
frase trava aquela frase e enviar as duas encerra (ajuste em frente
própria).

**Visual colorido, poucos elementos (Cainã, 2026-12-17).**
Simplificar é tirar elementos simultâneos da tela, não tirar as
cores: cards coloridos com borda/efeito, títulos com letras
diferenciadas e identidade divertida, sem muita coisa competindo ao
mesmo tempo. Nada de visual apagado/branco genérico. Vale para o
Stop e, no próximo ajuste, para o Complete a frase.

**Orientação do celular (ideia para testar, Cainã, 2026-12-17).**
Em pé (vertical) para explicar a rodada e responder/digitar; deitado
(horizontal) para apresentar e votar nos confrontos, frase em cima e
resposta de cada jogador uma de cada lado. Transição suave, sem
perder estado, aviso discreto para girar. No Stop: escrita vertical,
validação/resultados horizontal. Teste principal no Complete a frase.

**Atualização bloqueante com tour (regra geral, Cainã, 2026-12-17).**
Havendo atualização, o app mostra modal bonito com imagem indicando a
atualização e fica bloqueado até baixar/atualizar; depois de
atualizar, tour de novidades mostrando o que mudou e como usar as
novas funções, na primeira abertura da versão nova.

## Próximos jogos (só após aprovação do Cainã)

Um de cada vez, no mesmo padrão do Complete a frase: regras que cabem
numa explicação curta, pouco tempo parado, decisões simultâneas quando
possível, visão privada por participante, motor testável, direção
artística própria com imagens/vídeos/motion, som e apresentador no
estilo do jogo, guia "Como jogar" coerente com as regras reais e
"jogar de novo" na mesma sala. Fora por direção do Cainã: Eu nunca,
Verdade ou desafio e clichês meio adultos.

Fila decidida pelo Cainã em 2026-12-17 (um por vez, cada um só entra
após o anterior estar redondo e aprovado):

1. **Complete a frase** — jogo atual, refinando.
2. **Stop** (inspirado no Stopots) — primeiro modelo jogável pronto
   na 3.6.0 (aguardando envio/teste do Cainã): letra sorteada,
   categorias prontas e da turma, escrita simultânea, botão STOP com
   respostas travadas, validação pela turma com confirmação de
   todos, personalização ampla, solo simulado, sala via QR,
   visual colorido, orientação por fase, trilha/sons próprios.
3. **Desenho estilo Gartic Phone** — pronto na 3.7.0, redesign ateliê na 4.1.0 (noite de
   2026-12-17): correntes tema→desenho→palpite, canvas com cores/
   borracha/desfazer, 252 temas, revelação deitada passo a passo,
   votação no mais engraçado, solo com bots que desenham procedural.
4. **Impostor** — pronto na 3.8.0, redesign noir na 4.1.0: palavra secreta, pistas de uma
   palavra, discussão, votação, chute do impostor pego, 252 palavras
   em 14 categorias, solo com bots que julgam suspeita.
5. **Mímica e adivinhar a palavra** — pronto na 3.9.0, redesign teatro na 4.1.0: ator secreto,
   palpites digitados no feed, 320 palavras com pistas visuais para
   o solo, passar/desistir, bônus de velocidade.
6. **Quem sou eu?** — pronto na 4.0.0, redesign arquivo na 4.1.0: identidade na testa virtual,
   perguntas prontas respondidas pelos atributos + pergunta livre
   votada pela turma, 223 identidades, bots deduzindo por eliminação.
7. **Quiz da turma** — perguntas rápidas, pontos por velocidade.
8. **Cidade Dorme** — papéis secretos, noite/dia, votação.

## Frente de design — neo-brutalismo refinado (plano, 2026-12-19)

Sistematizar o neo-brutalismo já presente (borda grossa, sombra dura
sem blur, cores saturadas, tipografia pesada) com tokens por jogo,
contraste ≥4,5:1, alvos de toque ≥48dp, tipografia display por jogo
+ corpo comum (fontes livres OFL/Apache a avaliar: Fredoka, Titan
One, Luckiest Guy, Bungee, Caveat pontual, datilografada no
Impostor), profundidade gráfica vetorial em 3 planos, movimento com
física e juice hierárquico, feedback visual + sonoro + háptico.
Complete a frase: fundo-imagem trocado por vetor em 2026-12-19
(lâmpadas/confetes/meio-tom em CustomPaint). Evitar: fundo de IA,
gradiente roxo-azul genérico, glassmorphism, sombra borrada, emoji
como ícone, mesmo molde mudando só a cor. Checklist de prints de
toda entrega: nada cortado, hierarquia legível em 1s, contraste e
escala de cinza, alvos ≥48dp, tokens consistentes, identidade
reconhecível tapando o nome do jogo, pior caso de texto e 12
jogadores, movimento proporcional ao momento.

## Integração 4.4.0 (2026-12-19, local, sem push)

Ligado: home sem rolagem com Criar noite de jogos em destaque +
Jogar sozinho + Entrar com QR, grade dos 6 jogos, Ranking/Loja/
Coleção/Missões visíveis; capa por jogo antes da escolha de modo +
guia de primeira vez; guia paginado; registro de resultado no fim
dos 6 jogos (ranking + missões, uma vez por partida, folha de
ganhos); itens equipados no avatar local e título junto do nome;
missões do dia com resgate e títulos; ambiente da noite solo com
bots abrindo os jogos reais da fila e resultado real no placar da
noite; versão 4.4.0+42 com tour.

Próxima etapa imediata: ambiente da noite multiplayer por QR
(protocolo especificado em `lib/game/ambiente_noite.dart`:
`ambiente_acao`, `ambiente_estado`, `ambiente_iniciar_jogo`;
anfitrião autoridade) + tradução da configuração votada para cada
jogo. Depois: resto da auditoria de rolagem (escrita STOP, pistas
Impostor, feed Mímica e demais pontos), filtros horizontais do
ranking/loja paginados, cadeado/preço no editor nas opções de
loja, limpeza de arquivos antigos do repositório.

## Ambiente multiplayer 4.5.0 (2026-12-19, local, sem push)

Ambiente da noite ligado ao multiplayer por QR: uma sala/QR dura a
noite inteira (`AmbienteNoiteAdapter` em
`lib/multiplayer/ambiente_adapter.dart`); anfitrião autoridade,
convidado manda `ambiente_acao`, anfitrião distribui
`ambiente_estado` e `ambiente_iniciar_jogo`. Turma entra pelo QR,
monta personagem dentro do ambiente, navega capas/regras, vota
jogos, fila pelos mais votados, configuração compartilhada votada
traduzida para o setup real de cada jogo (ex.: 8 categorias do
STOP), placar da noite, revanche/próximo por votação, reconexão
com o mesmo token sem perder votos/pontos, entrada entre jogos e
cliente antigo sem quebrar a sala. Solo com bots continua.
Versão 4.5.0+43 com tour.

Próximos: resto da auditoria de rolagem, filtros horizontais do
ranking/loja paginados, cadeado/preço no editor, limpeza de
arquivos antigos, Quiz da turma e Cidade Dorme um de cada vez
após o teste dele.

## GOLPE 4.8.0 (2026-12-22, local, aguardando aprovação)

Oitavo jogo refeito exatamente como Coup com os nomes da edição
brasileira (Duque, Assassino, Capitão, Embaixador, Condessa;
Renda, Ajuda Externa, Taxar, Assassinar, Extorquir, Trocar,
Golpe de Estado), sem twist de reputação e sem papel inventado,
mais expansões configuráveis antes da partida (solo, sala QR e
votação/configuração da noite): slot do Duque pode ser
Especulador (Apostar) ou Burocrata (Cooperar); slot do
Embaixador pode ser Inquisidor (Trocar 1/1 ou Examinar), Bobo
da Corte (Desordem) ou Socialista (Compartilhar); e A Reforma
liga/desliga (Católico/Protestante alternando, Asilo, Conversão,
Corrupção). 3-10 jogadores, Corte com 3 cópias por papel até 6,
4 com 7-8 e 5 com 9-10; imagens geradas dos 10 personagens e da
capa, trilhas próprias. Junto, a Turmora geral ganhou a casca na
linguagem do Dabar (fundo caverna fixo, topo flutuante
perfil/logo/som, barra inferior flutuante só de ícones, páginas
arrastando para o lado com som, cards de vidro com borda fina na
cor do jogo/seção, folhas escuras flutuantes), preservando a
identidade colorida de cada jogo e o DEVANEIO só vertical. Fila de jogos de
cartas aprovada pelo Cainã na ordem pesquisada, um por vez completo,
sempre gerando imagens necessárias e na vertical: ESTOURO, BANQUETE,
MAIS UMA, RECADO, PAVIO, ESPINHO, PASSO, BICHO SOLTO, FOGOS, TÚNEL,
MISSÃO. DEVANEIO só vertical com carrossel de cartas grandes na mão
e na votação (pedido de 2026-12-22).
