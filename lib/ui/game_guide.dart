/// Guias visuais "Como jogar" de todos os jogos do catálogo Turmora.
///
/// Direção do Cainã: jogos complexos por dentro, mas de fácil entendimento.
/// Cada jogo tem um guia curto e visual — objetivo em uma frase, passos
/// numerados, como vence e uma dica — acessível pelo botão "Como jogar"
/// no pôster do catálogo, sem precisar decorar manual.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// Guia curto de um jogo do catálogo.
class GameGuide {
  const GameGuide({
    required this.slug,
    required this.title,
    required this.objective,
    required this.steps,
    required this.win,
    required this.tip,
  });

  /// Identificador estável, usado também nos testes de cobertura.
  final String slug;
  final String title;

  /// Objetivo em uma frase.
  final String objective;

  /// Passos numerados de como a partida acontece.
  final List<String> steps;

  /// Como se vence (ou como termina bem).
  final String win;

  /// Dica rápida para a primeira partida.
  final String tip;
}

/// Guias de todos os jogos exibidos no catálogo, na ordem do catálogo.
const List<GameGuide> turmoraGameGuides = [
  GameGuide(
    slug: 'cidade-dorme',
    title: 'Cidade Dorme',
    objective: 'Descobrir quem são os ladrões escondidos entre os moradores.',
    steps: [
      'De 4 a 12 pessoas: cada uma recebe um papel secreto no próprio celular.',
      'À noite, em segredo: os ladrões escolhem uma vítima, o detetive investiga e o guardião protege alguém.',
      'Com 6 ou mais jogadores entra a vidente, que uma vez na partida descobre o papel exato de alguém; com 8 ou mais, o caçador leva outra pessoa junto se for eliminado.',
      'De manhã, a cidade conversa e vota: o mais votado sai e o papel dele é revelado. Empate não elimina ninguém.',
    ],
    win: 'A cidade vence eliminando todos os ladrões; os ladrões vencem quando igualam o número dos outros moradores.',
    tip: 'Observe quem muda de história entre uma votação e outra.',
  ),
  GameGuide(
    slug: 'ultima-palavra',
    title: 'Última palavra da frase',
    objective: 'Escrever o final de frase mais engraçado e conquistar os votos da turma.',
    steps: [
      'Todos recebem o mesmo começo de frase. O anfitrião escolhe o número de rodadas e os tempos (o padrão é 5 rodadas).',
      'Cada pessoa escreve um final inesperado no próprio celular, contra o relógio. Quem não responde é substituído pelo Robô da Mansão.',
      'As respostas aparecem embaralhadas e anônimas.',
      'Todos votam na mais engraçada, sem votar na própria: cada voto vale 100 pontos e a resposta mais votada ganha um bônus de 50.',
    ],
    win: 'Vence quem somar mais pontos ao fim das rodadas. Na última rodada, os pontos valem o dobro.',
    tip: 'Respostas curtas e absurdas costumam ganhar da explicação longa.',
  ),
  GameGuide(
    slug: 'sintonia',
    title: 'Sintonia',
    objective:
        'Escolher a mesma resposta que as outras pessoas, sem combinar antes.',
    steps: [
      'De 2 a 8 pessoas respondem às mesmas 6 perguntas, uma de cada vez.',
      'Cada pessoa escolhe uma das opções em segredo, no próprio celular.',
      'Quando todos respondem, as escolhas são reveladas juntas.',
      'Quem escolhe igual a outra pessoa pontua: um par vale 1 ponto para cada um, um trio vale 2, e assim por diante.',
    ],
    win: 'É cooperativo: no fim, o placar mostra em quantas das 6 perguntas o grupo entrou em sintonia.',
    tip: 'Pense no que a turma escolheria, não só no que você prefere.',
  ),
  GameGuide(
    slug: 'duelo-de-pistas',
    title: 'Duelo de Pistas',
    objective: 'Fazer o grupo descobrir a palavra secreta com uma boa pista.',
    steps: [
      'Em cada rodada, uma pessoa vê a palavra secreta e escreve uma pista, sem entregar a palavra. Todos dão pista o mesmo número de vezes.',
      'Os demais têm até 3 palpites cada um, no próprio celular, sem corrida: a rodada só fecha quando todos acertam ou esgotam os palpites.',
      'Quem acerta ganha 3, 2 ou 1 ponto, conforme a tentativa em que descobriu.',
      'Quem deu a pista ganha 2 pontos se pelo menos uma pessoa descobrir — e nada se ninguém descobrir.',
    ],
    win: 'Vence quem acumular mais pontos ao fim das rodadas.',
    tip: 'Pista boa é a que só faz sentido para quem conhece a palavra.',
  ),
  GameGuide(
    slug: 'quiz-em-equipe',
    title: 'Quiz em Equipe',
    objective: 'Responder certo para a sua equipe pontuar.',
    steps: [
      'O jogo divide a turma automaticamente em duas equipes: Sol e Lua.',
      'São 8 perguntas, iguais para todos ao mesmo tempo. Cada pessoa responde uma vez, no próprio celular.',
      'São 20 segundos por pergunta. O primeiro acerto de cada equipe garante os pontos da pergunta (100 a 150), com +25 para quem marcar antes da equipe rival.',
      'Errar desvaloriza a pergunta para a sua equipe em 25 pontos — chute em turma sai caro.',
    ],
    win: 'Vence a equipe com mais pontos ao fim das 8 perguntas.',
    tip: 'Combinem antes de chutar: erro da equipe desvaloriza a pergunta.',
  ),
  GameGuide(
    slug: 'quiz-classico',
    title: 'Quiz Clássico',
    objective: 'Acertar mais perguntas que todo mundo.',
    steps: [
      'São 10 perguntas, iguais para todos ao mesmo tempo, com 20 segundos para responder cada uma.',
      'Cada pessoa responde no próprio celular, uma única vez por pergunta.',
      'A resposta certa aparece quando a sala inteira já respondeu; o anfitrião avança para a próxima.',
      'Cada acerto vale de 100 a 150 pontos conforme a dificuldade, mais até 50 de bônus por rapidez e até 30 por sequência de acertos.',
    ],
    win: 'Vence quem somar mais pontos nas 10 perguntas. As últimas valem mais, então dá para virar no fim.',
    tip: 'Se não sabe, elimine as alternativas impossíveis antes de chutar.',
  ),
  GameGuide(
    slug: 'forca-cooperativa',
    title: 'Forca Cooperativa',
    objective:
        'Descobrir a palavra secreta antes de acabar os erros da equipe.',
    steps: [
      'A palavra aparece escondida, com a categoria, uma dica e o número de letras.',
      'Um de cada vez, na ordem dos turnos, escolhe uma letra no próprio celular.',
      'Letra certa revela todas as ocorrências e dá 2 pontos por ocorrência a quem chutou. Letra errada gasta um dos 8 erros da equipe.',
      'Na sua vez, você também pode arriscar a palavra inteira: acertar fecha a rodada, errar custa 2 erros.',
    ],
    win: 'Todos vencem juntos se completarem a palavra; perdem se os 8 erros acabarem antes. Dá para jogar outra rodada com uma palavra nova, mantendo o placar.',
    tip: 'Comece pelas vogais e pelas consoantes mais comuns.',
  ),
  GameGuide(
    slug: 'mimica-relampago',
    title: 'Mímica Relâmpago',
    objective: 'Fazer o grupo adivinhar a palavra sem falar nada.',
    steps: [
      'Só o ator da rodada vê a palavra secreta e aperta para começar. Com até 6 pessoas, todos atuam duas vezes.',
      'Ele interpreta com gestos, sem falar nem escrever, enquanto o relógio de 60 segundos corre.',
      'Os demais têm até 2 palpites cada um (3 em grupos de até 3 pessoas), digitados nos próprios celulares.',
      'O primeiro a acertar ganha 3 pontos se for nos primeiros 20 segundos, ou 2 depois disso; o ator ganha 2. Se ninguém acertar, ninguém pontua.',
    ],
    win: 'Vence quem somar mais pontos entre atuar e adivinhar, ao fim das rodadas.',
    tip: 'Quebre a palavra em partes e mime uma de cada vez.',
  ),
  GameGuide(
    slug: 'stop-da-turma',
    title: 'Stop da Turma',
    objective: 'Preencher as categorias com a letra sorteada antes de alguém gritar stop.',
    steps: [
      'São 5 rodadas. Em cada uma, uma letra nova é sorteada e as cinco categorias mudam.',
      'Cada pessoa preenche as categorias no próprio celular, com respostas começando com a letra.',
      'Só pode apertar STOP quem completou tudo com respostas válidas; isso encerra a rodada para todos.',
      'Resposta única vale 10 pontos, repetida vale 5, e vazia ou fora da letra vale 0.',
    ],
    win: 'Vence quem somar mais pontos nas 5 rodadas.',
    tip: 'Resposta rara vale mais que resposta óbvia repetida.',
  ),
  GameGuide(
    slug: 'desenho-relampago',
    title: 'Desenho Relâmpago',
    objective: 'Desenhar a palavra secreta para o grupo adivinhar.',
    steps: [
      'Só o desenhista da rodada vê a palavra secreta. Com até 6 pessoas, todos desenham duas vezes.',
      'Ele desenha no celular, sem cronômetro, e envia; só então o desenho aparece para todos e o relógio de 60 segundos começa.',
      'Os demais têm até 3 palpites cada um, digitados nos próprios celulares.',
      'O primeiro a acertar ganha 3 pontos se for nos primeiros 20 segundos, ou 2 depois disso; o desenhista ganha 2. Se ninguém acertar, ninguém pontua.',
    ],
    win: 'Vence quem somar mais pontos entre desenhar e adivinhar, ao fim das rodadas.',
    tip: 'Desenhe o contorno principal primeiro; detalhe depois.',
  ),
  GameGuide(
    slug: 'telefone-desenhado',
    title: 'Telefone Desenhado',
    objective:
        'Ver a frase virar desenho, virar frase, até ficar irreconhecível.',
    steps: [
      'Cada pessoa abre a própria cadeia escrevendo uma frase curta — todos jogam ao mesmo tempo.',
      'As cadeias giram de celular: quem recebe uma frase desenha o que entendeu.',
      'Quem recebe um desenho escreve o que acha que é. E assim vai, alternando frase e desenho, vendo só a etapa anterior.',
      'No fim, cada cadeia vira um álbum revelado para todo mundo rir da transformação.',
    ],
    win: 'Não há vencedor: o prêmio é a transformação mais absurda.',
    tip: 'Frases com ação e personagens rendem as melhores cadeias.',
  ),
  GameGuide(
    slug: 'infiltrado',
    title: 'Infiltrado',
    objective: 'Descobrir quem recebeu uma palavra diferente da turma.',
    steps: [
      'Quase todos recebem a mesma palavra secreta; uma pessoa, o infiltrado, recebe uma palavra parecida — sem saber que é ela.',
      'Cada um escreve uma pista curta sobre a sua palavra, sem escrever a palavra. As pistas só aparecem quando todos enviaram.',
      'O grupo vota em quem parece infiltrado: o mais votado sai. Empate não elimina ninguém e começa outra rodada de pistas.',
      'Se o grupo pegar o infiltrado, ele ainda tem uma chance final de adivinhar a palavra do grupo.',
    ],
    win: 'A turma vence se o infiltrado for pego e errar a palavra. Ele vence acertando a palavra ou sobrevivendo até restarem só 2 pessoas.',
    tip: 'Pista vaga demais entrega; específica demais ensina o infiltrado.',
  ),
  GameGuide(
    slug: 'contagem-silenciosa',
    title: 'Contagem Silenciosa',
    objective: 'Contar em sequência sem combinar quem fala o próximo número.',
    steps: [
      'A meta aparece na tela e cresce com o tamanho da turma, de 10 a 24 no primeiro nível.',
      'Qualquer pessoa pode enviar o próximo número, sem combinar a ordem.',
      'A mesma pessoa não pode enviar dois números seguidos.',
      'Se alguém errar o número ou duas pessoas enviarem ao mesmo tempo, a contagem volta ao zero.',
    ],
    win: 'Todos vencem juntos ao completar a contagem e sobem de nível, com uma meta maior na próxima. Não há limite de tentativas.',
    tip: 'Espere um ritmo natural surgir em vez de correr.',
  ),
  GameGuide(
    slug: 'historia-em-cadeia',
    title: 'História em Cadeia',
    objective: 'Criar uma história coletiva, um trecho de cada vez.',
    steps: [
      'A história começa com uma abertura sorteada pelo jogo; o título só é revelado no fim.',
      'Um de cada vez, cada pessoa acrescenta um trecho curto, vendo tudo o que já foi escrito.',
      'No meio do caminho, quem está escrevendo recebe uma reviravolta secreta para incluir no trecho.',
      'A ordem circula por duas voltas completas, e o último trecho tem a missão de fechar a história.',
    ],
    win: 'Não há vencedor: a história final é o resultado.',
    tip: 'Deixe um gancho no fim do seu trecho para o próximo continuar.',
  ),
  GameGuide(
    slug: 'rastro-sombrio',
    title: 'Rastro Sombrio',
    objective: 'Cercar o fugitivo escondido na cidade, ou escapar da caçada.',
    steps: [
      'Uma pessoa é o fugitivo: todos sabem quem é, mas só ele sabe onde está no mapa de 20 estações.',
      'Nos turnos, cada um se move para uma estação vizinha ligada à sua — ou fica parado guardando a posição.',
      'A cada 3 movimentos do fugitivo, a estação dele é revelada para os investigadores.',
      'O fugitivo precisa sobreviver ao limite de rodadas mostrado na tela, que diminui quando há mais investigadores.',
    ],
    win: 'Investigadores vencem terminando o movimento na mesma estação do fugitivo; ele vence sobrevivendo até o fim das rodadas.',
    tip: 'Investigadores: cubram saídas em vez de perseguir o mesmo ponto.',
  ),
  GameGuide(
    slug: 'territorios',
    title: 'Territórios',
    objective: 'Conquistar territórios e redesenhar as fronteiras do mapa.',
    steps: [
      'O mapa tem 12 territórios. No seu turno, você primeiro recebe reforços e distribui entre os seus territórios.',
      'Depois ataca territórios vizinhos: dado contra dado, e o empate favorece quem defende. Exércitos maiores ganham bônus no dado.',
      'Para fechar o turno, você pode reposicionar tropas uma vez entre territórios seus vizinhos.',
      'Dominar uma região inteira, com os 4 territórios dela, rende 2 reforços extras por turno.',
    ],
    win: 'Vence quem controlar 10 dos 12 territórios, ou quem tiver mais territórios ao fim de 20 rodadas.',
    tip: 'Não espalhe tropas demais: fronteira fina cai fácil.',
  ),
  GameGuide(
    slug: 'mansao-13',
    title: 'Mansão 13',
    objective: 'Resolver o caso: quem fez, onde e com o quê.',
    steps: [
      'São 5 suspeitos, 5 salas e 5 objetos. Uma combinação secreta fica escondida e o resto das cartas é dividido entre os jogadores.',
      'No seu turno, mova-se para uma sala vizinha e sugira um suspeito e um objeto — a sala da sugestão é onde você está.',
      'O próximo jogador que tiver uma dessas cartas mostra uma delas só para você, em segredo. Se ninguém tiver, todos ficam sabendo.',
      'Quando tiver certeza, faça a acusação completa no seu turno, em vez de sugerir.',
    ],
    win: 'Vence quem fizer a acusação correta. Acusar errado tira você da disputa, mas você continua mostrando cartas nas sugestões dos outros.',
    tip: 'Sugira cartas que você mesmo tem para confundir os outros.',
  ),
  GameGuide(
    slug: 'perfil-secreto',
    title: 'Perfil Secreto',
    objective: 'Descobrir quem ou o que está por trás das pistas.',
    steps: [
      'Em cada rodada, uma pessoa é o mediador: ela sabe a resposta e não palpita. Todos serão mediadores uma vez.',
      'Na sua vez, escolha um número de pista, de 1 a 20. Números maiores são pistas mais diretas.',
      'Depois de ver a pista, você dá um palpite. Errando, a vez passa para o próximo.',
      'Quem acerta ganha 20 pontos menos o número de pistas já reveladas; o mediador ganha 1 ponto por pista revelada.',
    ],
    win: 'Vence quem somar mais pontos depois que todos forem mediadores. Se as 20 pistas acabarem sem acerto, o mediador ganha 20 pontos.',
    tip: 'Comece pelas pistas de número baixo: elas rendem mais pontos se você acertar cedo.',
  ),
  GameGuide(
    slug: 'imperio-urbano',
    title: 'Império Urbano',
    objective: 'Construir o maior império de propriedades da cidade.',
    steps: [
      'Todos começam com 1.500 moedas. No seu turno, lance os dois dados e avance pelo tabuleiro.',
      'Parou numa propriedade livre? Você pode comprar ou passar. Parou na de outro jogador? Pague o aluguel.',
      'No fim do turno, construa melhorias nas suas propriedades, até 3 em cada uma, para cobrar aluguel maior. Completar um grupo de propriedades da mesma cor dobra o aluguel.',
      'Casas de taxa, bônus e sorte mexem no seu dinheiro. Sem caixa para pagar uma dívida, o jogo vende seus bens ao banco antes de declarar falência.',
    ],
    win: 'A partida termina após 8 turnos de cada jogador, ou quando sobrar um só. Vence o maior patrimônio: dinheiro, propriedades e melhorias.',
    tip: 'Guarde uma reserva para os aluguéis: falir entrega tudo a quem você deve.',
  ),
  GameGuide(
    slug: 'grande-expedicao',
    title: 'A Grande Expedição',
    objective: 'Atravessar o desconhecido e voltar com a equipe inteira.',
    steps: [
      'A equipe compartilha vida, provisões e bússolas, e enfrenta 8 etapas. Um de cada vez decide pela equipe — conversem antes.',
      'Explorar gasta 1 provisão e rola um dado contra a dificuldade da etapa: o atalho arriscado aumenta a dificuldade em 1, mas rende 2 relíquias em vez de 1.',
      'Usar uma bússola dá +2 no próximo dado. Descansar gasta 2 provisões e recupera 2 de vida.',
      'Falhar numa etapa custa 1 de vida e a equipe tenta a mesma etapa de novo.',
    ],
    win: 'Todos vencem juntos completando as 8 etapas; perdem se a vida ou as provisões acabarem.',
    tip: 'Guarde as bússolas para as etapas de dificuldade alta.',
  ),
  GameGuide(
    slug: 'cronicas-valedorn',
    title: 'Crônicas de Valedorn',
    objective: 'Levar a carta da Irmã Sálvia pela névoa de cinzas e decidir o destino da Brasa.',
    steps: [
      'Escolha sua classe e viva uma história em 5 capítulos, com personagens, lugares e aliados.',
      'Em cada capítulo você decide caminhos e alianças; suas escolhas voltam depois, inclusive no final.',
      'Nas batalhas, ataque, use o especial, defenda do golpe pesado anunciado ou tome uma poção.',
      'XP vira nível e título, ouro compra poções e o progresso fica salvo com suas escolhas.',
    ],
    win: 'Chegue à Fortaleza do Eclipse e decida o destino da Brasa: são 3 finais, e sua classificação reflete o caminho.',
    tip: 'Ajudar quem cruza seu caminho costuma voltar na hora mais difícil.',
  ),
  GameGuide(
    slug: 'memoria',
    title: 'Memória',
    objective: 'Encontrar os 6 pares de cartas no menor número de movimentos.',
    steps: [
      'Vire duas cartas por vez: isso conta como um movimento.',
      'Par igual fica aberto; diferente, vira de volta depois de um instante.',
      'Memorize as posições que já viu para não repetir erros.',
      'Jogo individual, direto no aparelho, e seu recorde fica salvo.',
    ],
    win: 'Complete os 6 pares e tente superar seu recorde de movimentos.',
    tip: 'Varra o tabuleiro em ordem para não se perder.',
  ),
  GameGuide(
    slug: 'dossie-vespera',
    title: 'Dossiê Véspera',
    objective: 'Cruzar depoimentos e evidências para resolver o caso.',
    steps: [
      'Investigue os 4 locais do caso e recolha as evidências escondidas neles.',
      'Interrogue os suspeitos e compare o que dizem com as provas.',
      'Conecte evidências que se relacionam para montar a linha do caso.',
      'Com pelo menos 4 evidências, 2 interrogatórios e 2 conexões, você pode acusar: culpado, motivo e método.',
    ],
    win: 'Você tem uma única acusação. Acertar os três itens resolve o caso, e investigar mais antes de acusar aumenta sua pontuação.',
    tip: 'Quem mente costuma acertar os detalhes errados.',
  ),
  GameGuide(
    slug: 'linha-de-ruptura',
    title: 'Linha de Ruptura',
    objective: 'Sobreviver 10 dias e consertar o rádio para pedir resgate.',
    steps: [
      'Cada dia você tem 3 ações: coletar água, buscar comida, vasculhar destroços, descansar e mais.',
      'Cuide de água, comida, saúde, energia e moral: todo dia a equipe consome água e comida.',
      'Vasculhe os destroços para achar a bateria e peças, e use as peças para consertar o transmissor.',
      'Eventos inesperados aparecem em alguns dias e pedem uma decisão.',
    ],
    win: 'Vence quem levar o sinal do rádio a 100% até o fim do dia 10. Se a saúde zerar, a expedição termina.',
    tip: 'Não deixe água e comida zerarem: a crise vem em cadeia.',
  ),
  GameGuide(
    slug: 'conselho-de-ferro',
    title: 'Conselho de Ferro',
    objective: 'Governar o reino por 8 anos de crises sem derrubar o governo.',
    steps: [
      'A cada ano surge uma crise com 3 decretos possíveis. Escolha um.',
      'Cada decreto mexe em ouro, grãos, autoridade, exército e revolta do povo.',
      'Se os grãos, a autoridade ou o exército zerarem, a revolta explodir ou a dívida passar do limite, o governo cai na hora.',
      'Jogo individual, direto no aparelho.',
    ],
    win: 'Atravesse os 8 anos e termine com o reino estável: sem dívida, com comida, autoridade e exército de pé e a revolta sob controle.',
    tip: 'Equilíbrio vence: nenhum indicador pode ficar no vermelho.',
  ),
];

/// Busca o guia pelo slug; retorna null se o jogo não tiver guia.
GameGuide? gameGuideBySlug(String slug) {
  for (final guide in turmoraGameGuides) {
    if (guide.slug == slug) return guide;
  }
  return null;
}

/// Abre a folha visual "Como jogar" do jogo, com passos em cascata.
Future<void> showGameGuide(
  BuildContext context,
  GameGuide guide, {
  required List<Color> colors,
  required Color accent,
  VoidCallback? onPlay,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _GameGuideSheet(
      guide: guide,
      colors: colors,
      accent: accent,
      onPlay: onPlay == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              onPlay();
            },
    ),
  );
}

class _GameGuideSheet extends StatelessWidget {
  const _GameGuideSheet({
    required this.guide,
    required this.colors,
    required this.accent,
    required this.onPlay,
  });

  final GameGuide guide;
  final List<Color> colors;
  final Color accent;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'COMO JOGAR',
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              guide.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                height: 1.02,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              guide.objective,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.92),
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < guide.steps.length; i++)
              _CascadeIn(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            guide.steps[i],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            _GuideNote(
              icon: Icons.emoji_events_rounded,
              label: 'Como vence',
              text: guide.win,
              accent: accent,
            ),
            const SizedBox(height: 10),
            _GuideNote(
              icon: Icons.lightbulb_rounded,
              label: 'Dica',
              text: guide.tip,
              accent: accent,
            ),
            if (onPlay != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onPlay,
                  style: FilledButton.styleFrom(
                    backgroundColor: TurmoraColors.paper,
                    foregroundColor: TurmoraColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Jogar agora',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideNote extends StatelessWidget {
  const _GuideNote({
    required this.icon,
    required this.label,
    required this.text,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  height: 1.4,
                ),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Entrada em cascata: sobe e aparece com atraso proporcional ao índice.
class _CascadeIn extends StatelessWidget {
  const _CascadeIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final visible = ((value * (index + 2)) - index).clamp(0.0, 1.0);
        return Opacity(
          opacity: visible,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - visible)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
