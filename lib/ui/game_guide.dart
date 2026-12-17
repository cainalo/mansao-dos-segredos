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
    objective:
        'Descobrir quem são os lobos antes que a cidade durma para sempre.',
    steps: [
      'Cada pessoa recebe um papel secreto no próprio celular.',
      'À noite, cada papel age em segredo: lobos escolhem uma vítima, vidente investiga, médico protege.',
      'De manhã, a cidade conversa e vota em quem parece suspeito.',
      'Quem recebe mais votos sai do jogo e o papel é revelado.',
    ],
    win: 'A cidade vence eliminando todos os lobos; os lobos vencem quando igualam o número de moradores.',
    tip: 'Observe quem muda de história entre uma votação e outra.',
  ),
  GameGuide(
    slug: 'ultima-palavra',
    title: 'Última palavra da frase',
    objective: 'Escrever o final de frase mais engraçado e conquistar os votos da turma.',
    steps: [
      'Todos recebem o mesmo começo de frase.',
      'Cada pessoa escreve um final inesperado no próprio celular, contra o relógio.',
      'As respostas aparecem embaralhadas e anônimas.',
      'Todos votam na mais engraçada, sem votar na própria.',
    ],
    win: 'Vence quem somar mais pontos ao fim das rodadas; empates dividem o bônus.',
    tip: 'Respostas curtas e absurdas costumam ganhar da explicação longa.',
  ),
  GameGuide(
    slug: 'sintonia',
    title: 'Sintonia',
    objective: 'Responder igual ao parceiro sem combinar antes.',
    steps: [
      'A dupla recebe a mesma pergunta ao mesmo tempo.',
      'Cada pessoa escolhe a resposta em segredo, no próprio celular.',
      'As escolhas são reveladas juntas.',
      'Cada combinação igual soma um ponto para a dupla.',
    ],
    win: 'É cooperativo: o placar final mostra o nível de sintonia da dupla.',
    tip: 'Pense no que a outra pessoa escolheria, não só no que você prefere.',
  ),
  GameGuide(
    slug: 'duelo-de-pistas',
    title: 'Duelo de Pistas',
    objective: 'Fazer o grupo descobrir a palavra secreta com uma boa pista.',
    steps: [
      'Uma pessoa recebe a palavra secreta e escreve uma pista.',
      'Os demais tentam adivinhar no próprio celular.',
      'Quem acerta com menos tentativas pontua mais.',
      'Os papéis alternam a cada rodada.',
    ],
    win: 'Vence quem acumular mais pontos entre dar pistas e adivinhar.',
    tip: 'Pista boa é a que só faz sentido para quem conhece a palavra.',
  ),
  GameGuide(
    slug: 'quiz-em-equipe',
    title: 'Quiz em Equipe',
    objective: 'Responder certo e rápido para a sua equipe pontuar.',
    steps: [
      'O grupo se divide em duas equipes.',
      'Todos recebem a mesma pergunta ao mesmo tempo.',
      'Cada pessoa responde no próprio celular.',
      'O primeiro acerto de cada equipe garante o ponto da rodada.',
    ],
    win: 'Vence a equipe com mais pontos ao fim das perguntas.',
    tip: 'Velocidade conta, mas chutar errado entrega a rodada.',
  ),
  GameGuide(
    slug: 'quiz-classico',
    title: 'Quiz Clássico',
    objective: 'Acertar mais perguntas que todo mundo.',
    steps: [
      'Dez perguntas aparecem para todos ao mesmo tempo.',
      'Cada pessoa responde no próprio celular.',
      'A correção aparece quando a sala inteira já votou.',
      'Acertos rápidos valem mais pontos.',
    ],
    win: 'Vence quem somar mais pontos nas dez perguntas.',
    tip: 'Se não sabe, elimine as alternativas impossíveis antes de chutar.',
  ),
  GameGuide(
    slug: 'forca-cooperativa',
    title: 'Forca Cooperativa',
    objective:
        'Descobrir a palavra secreta antes de acabar as tentativas da equipe.',
    steps: [
      'A palavra aparece escondida, com o número de letras.',
      'A equipe divide as letras: cada pessoa sugere no seu celular.',
      'Letra certa revela todas as ocorrências; errada gasta uma tentativa.',
      'São oito tentativas para a equipe inteira.',
    ],
    win: 'Todos vencem juntos se completarem a palavra; perdem se as tentativas acabarem.',
    tip: 'Comece pelas vogais e pelas consoantes mais comuns.',
  ),
  GameGuide(
    slug: 'mimica-relampago',
    title: 'Mímica Relâmpago',
    objective: 'Fazer o grupo adivinhar a palavra sem falar nada.',
    steps: [
      'Só o ator da rodada vê a palavra secreta no celular.',
      'Ele interpreta com gestos, sem falar nem escrever.',
      'Os demais digitam palpites nos próprios celulares.',
      'Acertar rápido vale mais pontos para ator e palpiteiro.',
    ],
    win: 'Vence quem somar mais pontos entre atuar e adivinhar.',
    tip: 'Quebre a palavra em partes e mime uma de cada vez.',
  ),
  GameGuide(
    slug: 'stop-da-turma',
    title: 'Stop da Turma',
    objective: 'Preencher as categorias com a letra sorteada antes de alguém gritar stop.',
    steps: [
      'Uma letra é sorteada para todos.',
      'Cada pessoa preenche as cinco categorias no próprio celular.',
      'Quem terminar aperta STOP e encerra as respostas de todos.',
      'Respostas válidas e diferentes valem mais.',
    ],
    win: 'Vence quem somar mais pontos nas rodadas.',
    tip: 'Resposta rara vale mais que resposta óbvia repetida.',
  ),
  GameGuide(
    slug: 'desenho-relampago',
    title: 'Desenho Relâmpago',
    objective: 'Desenhar a palavra secreta para o grupo adivinhar.',
    steps: [
      'Uma pessoa recebe a palavra secreta e desenha no celular.',
      'O desenho aparece para todos em tempo real.',
      'Os demais digitam palpites enquanto o desenho surge.',
      'Acertar cedo vale mais pontos.',
    ],
    win: 'Vence quem somar mais pontos entre desenhar e adivinhar.',
    tip: 'Desenhe o contorno principal primeiro; detalhe depois.',
  ),
  GameGuide(
    slug: 'telefone-desenhado',
    title: 'Telefone Desenhado',
    objective:
        'Ver a frase virar desenho, virar frase, até ficar irreconhecível.',
    steps: [
      'Cada pessoa escreve uma frase inicial.',
      'A frase passa para o próximo, que desenha o que entendeu.',
      'O desenho passa adiante e vira uma nova frase.',
      'No fim, a cadeia inteira é revelada para todo mundo rir.',
    ],
    win: 'Não há vencedor: o prêmio é a transformação mais absurda.',
    tip: 'Frases com ação e personagens rendem as melhores cadeias.',
  ),
  GameGuide(
    slug: 'infiltrado',
    title: 'Infiltrado',
    objective: 'Descobrir quem recebeu uma palavra diferente da turma.',
    steps: [
      'Quase todos recebem a mesma palavra secreta.',
      'Uma pessoa, o infiltrado, recebe uma palavra próxima.',
      'Cada um dá uma pista curta sobre a sua palavra.',
      'O grupo vota em quem parece infiltrado; ele tem uma chance final de adivinhar a palavra.',
    ],
    win: 'A turma vence desmascarando o infiltrado; ele vence se passar despercebido ou acertar a palavra.',
    tip: 'Pista vaga demais entrega; específica demais ensina o infiltrado.',
  ),
  GameGuide(
    slug: 'contagem-silenciosa',
    title: 'Contagem Silenciosa',
    objective: 'Contar em sequência sem combinar quem fala o próximo número.',
    steps: [
      'O grupo precisa alcançar a contagem-alvo.',
      'Qualquer pessoa pode enviar o próximo número, sem combinar.',
      'A mesma pessoa não pode enviar dois números seguidos.',
      'Se duas pessoas enviarem ao mesmo tempo, a contagem recomeça.',
    ],
    win: 'Todos vencem juntos ao completar a contagem sem colidir.',
    tip: 'Espere um ritmo natural surgir em vez de correr.',
  ),
  GameGuide(
    slug: 'historia-em-cadeia',
    title: 'História em Cadeia',
    objective: 'Criar uma história coletiva, um trecho de cada vez.',
    steps: [
      'Cada pessoa acrescenta um trecho na sua vez.',
      'Você vê o fim do trecho anterior para continuar.',
      'A ordem circula até completar as voltas combinadas.',
      'No final, a turma lê a história completa.',
    ],
    win: 'Não há vencedor: a história final é o resultado.',
    tip: 'Deixe um gancho no fim do seu trecho para o próximo continuar.',
  ),
  GameGuide(
    slug: 'rastro-sombrio',
    title: 'Rastro Sombrio',
    objective: 'Cercar o fugitivo escondido na cidade, ou escapar da caçada.',
    steps: [
      'Um fugitivo se move em segredo pelo mapa da cidade.',
      'Os investigadores coordenam posições e rotas nos próprios celulares.',
      'Pistas periódicas revelam por onde o fugitivo passou.',
      'A caçada aperta o cerco a cada rodada.',
    ],
    win: 'Investigadores vencem capturando o fugitivo; ele vence escapando até o fim.',
    tip: 'Investigadores: cubram saídas em vez de perseguir o mesmo ponto.',
  ),
  GameGuide(
    slug: 'territorios',
    title: 'Territórios',
    objective: 'Conquistar territórios e redesenhar as fronteiras do mapa.',
    steps: [
      'Cada jogador mobiliza tropas nos seus territórios.',
      'Ataque fronteiras adjacentes quando tiver vantagem.',
      'Decida quando encerrar a ofensiva e reforçar a defesa.',
      'Os turnos alternam entre os jogadores.',
    ],
    win: 'Vence quem dominar o mapa ou terminar com mais territórios.',
    tip: 'Não espalhe tropas demais: fronteira fina cai fácil.',
  ),
  GameGuide(
    slug: 'mansao-13',
    title: 'Mansão 13',
    objective: 'Resolver o caso: quem fez, onde e com o quê.',
    steps: [
      'Os jogadores percorrem as salas da mansão.',
      'Em cada sala, faça uma sugestão de suspeito, local e objeto.',
      'Quem tiver uma dessas cartas responde em segredo.',
      'Anote o que foi descartado e monte a solução.',
    ],
    win: 'Vence quem fizer a acusação correta; acusar errado tira você da disputa.',
    tip: 'Sugira cartas que você mesmo tem para confundir os outros.',
  ),
  GameGuide(
    slug: 'perfil-secreto',
    title: 'Perfil Secreto',
    objective: 'Descobrir quem ou o que está por trás das pistas.',
    steps: [
      'Pistas são reveladas uma a uma.',
      'Cada pessoa pode arriscar um palpite no próprio celular.',
      'Palpite com poucas pistas vale mais pontos.',
      'Errar cedo custa caro; esperar demais rende pouco.',
    ],
    win: 'Vence quem somar mais pontos ao fim das rodadas.',
    tip: 'A primeira pista costuma ser a mais reveladora disfarçada.',
  ),
  GameGuide(
    slug: 'imperio-urbano',
    title: 'Império Urbano',
    objective: 'Construir o maior império de propriedades da cidade.',
    steps: [
      'Avance pelo tabuleiro e compre propriedades.',
      'Quem parar na sua propriedade paga aluguel.',
      'Construa melhorias para cobrar mais caro.',
      'A partida termina após oito voltas de cada jogador.',
    ],
    win: 'Vence quem terminar com maior patrimônio.',
    tip: 'Propriedades da mesma cor juntas rendem muito mais.',
  ),
  GameGuide(
    slug: 'grande-expedicao',
    title: 'A Grande Expedição',
    objective: 'Atravessar o desconhecido e voltar com a equipe inteira.',
    steps: [
      'A equipe compartilha vida, provisões e bússolas.',
      'São oito etapas de exploração e decisões.',
      'Cada escolha consome recursos ou abre caminho.',
      'Todos decidem juntos nos próprios celulares.',
    ],
    win: 'Todos vencem ou perdem juntos ao fim da expedição.',
    tip: 'Guarde provisões para as etapas finais, que são as mais duras.',
  ),
  GameGuide(
    slug: 'cronicas-valedorn',
    title: 'Crônicas de Valedorn',
    objective: 'Avançar por quatro capítulos como herói de Valedorn.',
    steps: [
      'Escolha sua classe e suas habilidades.',
      'Explore, lute e tome decisões em cada capítulo.',
      'Suas escolhas mudam o caminho da história.',
      'Jogo individual, direto no aparelho.',
    ],
    win: 'Complete os quatro capítulos e feche a crônica do seu herói.',
    tip: 'Leia as opções com calma: nem toda luta é o melhor caminho.',
  ),
  GameGuide(
    slug: 'memoria',
    title: 'Memória',
    objective: 'Encontrar todos os pares no menor número de tentativas.',
    steps: [
      'Vire duas cartas por vez.',
      'Par igual fica aberto; diferente, vira de volta.',
      'Memorize as posições que já viu.',
      'Jogo individual, direto no aparelho.',
    ],
    win: 'Complete o tabuleiro e tente superar seu recorde.',
    tip: 'Varra o tabuleiro em ordem para não se perder.',
  ),
  GameGuide(
    slug: 'dossie-vespera',
    title: 'Dossiê Véspera',
    objective: 'Cruzar depoimentos e evidências para resolver o caso.',
    steps: [
      'Leia depoimentos e examine as evidências.',
      'Cruze horários, lugares e contradições.',
      'Aponte o culpado quando tiver certeza.',
      'Campanha individual, direto no aparelho.',
    ],
    win: 'Resolva o caso com a acusação correta.',
    tip: 'Quem mente costuma acertar os detalhes errados.',
  ),
  GameGuide(
    slug: 'linha-de-ruptura',
    title: 'Linha de Ruptura',
    objective: 'Gerenciar recursos e resistir numa região remota.',
    steps: [
      'Administre comida, energia e moral do grupo.',
      'Cada decisão consome ou rende recursos.',
      'Eventos inesperados testam seu planejamento.',
      'Campanha individual, direto no aparelho.',
    ],
    win: 'Sobreviva até o fim da campanha com o grupo de pé.',
    tip: 'Nunca deixe um recurso zerar: a crise vem em cadeia.',
  ),
  GameGuide(
    slug: 'conselho-de-ferro',
    title: 'Conselho de Ferro',
    objective: 'Governar uma Coroa em crise sem perder o trono.',
    steps: [
      'Ouça o conselho e decida sobre cada crise.',
      'Suas decisões movem tesouro, povo, exército e fé.',
      'Indicadores no limite derrubam o reinado.',
      'Campanha individual, direto no aparelho.',
    ],
    win: 'Atravesse a crise mantendo a Coroa de pé.',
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
