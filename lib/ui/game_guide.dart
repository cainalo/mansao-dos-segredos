/// Guia visual "Como jogar" dos jogos do Turmora (**Complete a
/// frase** e **Stop!**).
///
/// Direção do Cainã: profundidade por dentro, fácil entendimento por
/// fora — e apresentação cinematográfica, como o resto do programa.
/// O guia é visual e por etapas: objetivo em uma frase, passos
/// numerados em cartazes,
/// seções sobre modos, configurações do anfitrião, personalização,
/// quadros, climas, robô e rodada final, como vence e uma dica — no
/// mesmo estilo de cartazes tipográficos coloridos do jogo: papel
/// creme, borda grossa de tinta, sombra dura e leve rotação.
///
/// A API pública é a mesma de antes ([GameGuide], [turmoraGameGuides],
/// [gameGuideBySlug] e [showGameGuide]); a lista tem os guias do
/// Complete a frase e do Stop, e a busca aceita os dois slugs do
/// Complete a frase (`ultima-palavra`, usado pelo catálogo, e
/// `complete-a-frase`, o identificador da sala) e o slug `stop`.
library;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Guia curto de um jogo.
class GameGuide {
  const GameGuide({
    required this.slug,
    required this.title,
    required this.objective,
    required this.steps,
    required this.win,
    required this.tip,
    this.sections = const [],
    this.capa = 'assets/images/complete-frase/capa.webp',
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

  /// Seções extras do guia (modos, configurações, personalização…),
  /// exibidas depois dos passos, cada uma em seu cartaz.
  final List<({String title, String body, IconData icon})> sections;

  /// Capa do jogo exibida no topo da folha do guia.
  final String capa;
}

/// Guia do Complete a frase, coerente com as regras atuais do motor e
/// da tela: sem apresentador, uma tela de explicação por rodada,
/// votação cinematográfica confronto por confronto, 5 modos de partida (clássico, polêmica, família, relâmpago e
/// maratona) com climas próprios, configurações completas do anfitrião
/// por etapas, personalização com avatar e cor visível nas revelações
/// e no pódio, 3 a 12 jogadores, pontos por voto e bônus configuráveis
/// (padrão 100/+50), rodada final em dobro opcional e o Robô da Mansão
/// opcional substituindo quem não responde a tempo.
const GameGuide completeFraseGuide = GameGuide(
  slug: 'ultima-palavra',
  title: 'Complete a frase',
  objective: 'Vencer confrontos um contra um com o final mais engraçado e conquistar os votos da turma.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular, na mesma rede Wi-Fi. '
        'Antes de entrar, escolha seu personagem e sua cor: é o seu '
        'avatar que aparece nas revelações, no placar e no pódio!',
    'O anfitrião monta a partida por etapas: modo '
        'da noite (clássico de clima misto, família sem polêmica, '
        'polêmico, relâmpago ou maratona), ritmo (rodadas e relógios), '
        'temas e regras da casa '
        'e um resumo final — ou toca em Jogar rápido e começa já. '
        'Depois mostra os QR codes para a turma entrar.',
    'Cada rodada é um quadro diferente, explicado numa tela só '
        'antes de começar: a regra em uma frase, sem pressa para ler '
        '— o relógio só corre depois do seu toque. Os quadros vão '
        'ficando mais divertidos!',
    'Etapa Escreva: cada jogador recebe DUAS frases secretas e '
        'pode trocar entre elas quando quiser — travou numa, vai '
        'para a outra e volta depois. Outra pessoa recebeu a mesma '
        'frase que você, mas ninguém sabe quem. Travou de vez? Use '
        'a resposta pronta, escrita para aquela frase, valendo '
        'metade dos pontos. Quem não responder pode ser substituído '
        'pelo Robô da Mansão, se ele estiver ligado.',
    'Etapa Vote: um contra um, em cena de programa! Primeiro '
        'aparece a frase, depois a resposta de cada jogador com o '
        'nome dele — e aí a turma vota na mais engraçada. Os dois '
        'autores não votam no próprio confronto. No padrão, cada '
        'voto vale 100 pontos e quem vence o confronto ganha um '
        'bônus de 50. Perdeu mas recebeu votos? Pontua também.',
    'Etapa Revele: logo depois de votar, a cena mostra quem votou '
        'em quem, um a um, e a distribuição de pontos do confronto. '
        'Só então entra o próximo confronto — tudo é mostrado na '
        'hora, sem ficar para depois.',
    'Na rodada tripla, cada frase pede TRÊS itens — tipo três '
        'coisas que você diria para um assaltante não te assaltar. '
        'A final também é tripla e, se o dobro estiver ligado, vale '
        'o dobro: virada possível até o fim. Depois vem o pódio!',
  ],
  sections: [
    (
      title: 'Modos de partida',
      icon: Icons.live_tv_rounded,
      body:
          'Clássico: o programa completo, clima misto, 5 rodadas. '
          'Polêmica: opiniões leves em destaque, para debater e rir. '
          'Família: sem polêmica, para todas as idades. '
          'Relâmpago: 3 rodadas e relógio apertado. '
          'Maratona: 12 rodadas, passando por todos os quadros. '
          'Escolher o modo já acerta clima, rodadas e tempos.',
    ),
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Depois do modo, o anfitrião ajusta o ritmo (rodadas, tempo '
          'de escrita e de votação), os temas das frases (tudo ligado '
          'é o padrão), o robô ligado ou desligado, a rodada final em '
          'dobro e a pontuação (pontos por voto e bônus da mais '
          'votada). No fim, um resumo mostra o programa da noite '
          'antes de criar a sala.',
    ),
    (
      title: 'Seu avatar no palco',
      icon: Icons.emoji_emotions_rounded,
      body:
          'Personagem, cor e apelido ficam salvos no seu celular e '
          'valem para todas as partidas. Na apresentação de cada '
          'confronto, na revelação, no placar e no pódio, seu avatar '
          'aparece com destaque. Capriche!',
    ),
    (
      title: 'Quadros e climas',
      icon: Icons.auto_awesome_rounded,
      body:
          'Cada rodada é um quadro: completar a frase, rodada tripla '
          '(três itens), uma palavra só, a pior desculpa, título de '
          'filme, legenda, slogan absurdo e muito mais, sem repetir '
          'em sequência. Algumas frases citam o nome de quem está '
          'jogando — aí a brincadeira é com a própria turma! O clima filtra o tom: '
          'família barra as polêmicas leves, polêmica as coloca em '
          'destaque e misto libera tudo.',
    ),
    (
      title: 'Robô e rodada final',
      icon: Icons.smart_toy_rounded,
      body:
          'Com o Robô da Mansão ligado, quem não responde a tempo '
          'entra com a resposta dele — mas só a melhor resposta do '
          'robô pontua, e pela metade, para ele não dominar. '
          'Desligado, quem não responde fica sem resposta. E a '
          'rodada final em dobro multiplica tudo, bônus incluído.',
    ),
  ],
  win:
      'Vence quem somar mais pontos ao fim das rodadas — e cuidado: '
      'se o Robô da Mansão estiver ligado e pontuar mais que todo '
      'mundo, ele vence a noite.',
  tip:
      'Respostas curtas e absurdas costumam ganhar da explicação longa. '
      'E guarde uma ideia boa para a rodada final!',
);

/// Guia do Stop, coerente com as regras e as telas do jogo: letra
/// sorteada com suspense na explicação da rodada (só avança no
/// toque, relógio pausado), escrita simultânea cada um no seu
/// celular, botão STOP com graça curta para os outros terminarem,
/// validação pela turma categoria por categoria, pontos por
/// resposta única/repetida/inválida e bônus de quem deu STOP, modos
/// clássico/família/polêmico leve/relâmpago/maratona, configurações
/// do anfitrião por etapas e solo simulado com bots.
const GameGuide stopGuide = GameGuide(
  slug: 'stop',
  title: 'Stop!',
  capa: 'assets/images/stop/capa.webp',
  objective:
      'Preencher todas as categorias com a letra sorteada antes da '
      'turma, apertar STOP e somar mais pontos que todo mundo.',
  steps: [
    'De 1 a 12 pessoas: sozinho contra a turma simulada ou cada um '
        'no seu celular, na mesma rede Wi-Fi. Antes de entrar, '
        'escolha seu personagem e sua cor: é o seu avatar que '
        'aparece na validação, no placar e no pódio!',
    'O anfitrião monta a partida por etapas: modo (clássico, '
        'família, polêmico leve, relâmpago ou maratona), as '
        'categorias (ele marca as que entram a partir das '
        'sugestões do jogo e das categorias da turma — nada entra '
        'imposto), ritmo (rodadas, tempo de escrita e categorias '
        'por rodada) e regras (letras difíceis ou não). No lobby, '
        'cada jogador pode sugerir uma categoria para o anfitrião '
        'incluir ou não, e a partida só começa com categorias '
        'suficientes escolhidas.',
    'Cada rodada começa com uma tela só de explicação: a roleta '
        'sorteia a letra com suspense e mostra as categorias da '
        'rodada, sem pressa para ler — o relógio só corre depois '
        'do seu toque.',
    'Escreva uma resposta começando com a letra sorteada para cada '
        'categoria, contra o relógio. Pode trocar de categoria '
        'quando quiser: travou numa, vai para outra e volta depois.',
    'Preencheu tudo? Aperte o botão STOP! A rodada entra numa graça '
        'curta para os outros terminarem o que der — e quem deu '
        'STOP ganha bônus — e enviar é enviar: suas respostas '
        'travam na tela, sem editar depois. Se o tempo acabar '
        'antes, a rodada fecha do mesmo jeito.',
    'Na validação, a turma confere categoria por categoria, com '
        'o celular deitado: toda resposta respondida já nasce '
        'valendo (só a letra sozinha nasce inválida, e quem não '
        'respondeu nem aparece). Toque numa resposta para derrubar '
        'ou recuperar — a maioria decide — e toque em Confirmar. '
        'Sem relógio empurrando: só avança quando todo mundo '
        'confirmar.',
    'Pontos: resposta válida que só você deu vale mais; se outra '
        'pessoa deu a mesma, vale menos; inválida não pontua. '
        'Depois vem o placar da rodada, que também só avança '
        'quando todos confirmarem — e, no fim das rodadas, o '
        'pódio!',
  ],
  sections: [
    (
      title: 'Modos de partida',
      icon: Icons.edit_note_rounded,
      body:
          'Clássico: a adedonha de sempre, categorias variadas. '
          'Família: categorias leves para todas as idades. Polêmico '
          'leve: categorias de opinião boba para a validação virar '
          'debate. Relâmpago: poucas rodadas e relógio apertado. '
          'Maratona: muitas rodadas e cartela cheia. Escolher o '
          'modo já acerta rodadas, tempo e categorias.',
    ),
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Depois do modo, o anfitrião monta a lista de categorias '
          'marcando as sugestões do jogo e as categorias da turma '
          'guardadas no aparelho (dá para criar e apagar), ajusta '
          'o ritmo (rodadas, tempo de escrita e categorias por '
          'rodada) e decide se as letras difíceis (K, W, X, Y, Z) '
          'entram no sorteio. No lobby, cada jogador sugere uma '
          'categoria e o anfitrião inclui ou não; o sorteio das '
          'rodadas fica dentro da lista escolhida, sem repetir '
          'enquanto houver categorias novas.',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Sem turma por perto, jogue contra jogadores simulados: '
          'eles sugerem categorias antes da partida (você escolhe '
          'quais entram), escrevem, apertam STOP e clicam na '
          'validação como gente de verdade. Escolha quantos bots '
          'entram e o ritmo da partida.',
    ),
    (
      title: 'Seu avatar na cartela',
      icon: Icons.emoji_emotions_rounded,
      body:
          'Personagem, cor e apelido ficam salvos no seu celular e '
          'valem para todas as partidas. Na validação, no placar e '
          'no pódio, seu avatar aparece junto das suas respostas.',
    ),
  ],
  win:
      'Vence quem somar mais pontos ao fim das rodadas — respostas '
      'únicas e STOPs bem dados fazem a diferença.',
  tip:
      'Resposta óbvia todo mundo dá: pense na segunda ideia, a que '
      'ninguém vai repetir. E não enrole na última categoria: '
      'alguém pode dar STOP antes de você!',
);

/// Guias exibidos no app, na ordem do catálogo.
const List<GameGuide> turmoraGameGuides = [completeFraseGuide, stopGuide];

/// Busca o guia pelo slug; retorna null se o jogo não tiver guia.
/// Aceita `ultima-palavra` (catálogo), `complete-a-frase` (sala) e
/// `stop`.
GameGuide? gameGuideBySlug(String slug) {
  if (slug == 'complete-a-frase') return completeFraseGuide;
  for (final guide in turmoraGameGuides) {
    if (guide.slug == slug) return guide;
  }
  return null;
}

/// Paleta do cartaz do guia (a mesma do jogo, sem depender da tela dele).
abstract final class _GuideColors {
  static const fundo = Color(0xFF2B1055);
  static const fundoClaro = Color(0xFF3D1A78);
  static const papel = Color(0xFFFFF6E5);
  static const tinta = Color(0xFF1D1440);
  static const amarelo = Color(0xFFFFC400);
  static const rosa = Color(0xFFFF2E88);
  static const turquesa = Color(0xFF00C2C7);
  static const laranja = Color(0xFFFF7A1A);
  static const verde = Color(0xFF7ED957);
  static const azul = Color(0xFF3E7BFA);

  static const acentos = [rosa, turquesa, laranja, verde, azul, amarelo];

  static Color acento(int index) => acentos[index % acentos.length];
}

/// Abre a folha visual "Como jogar" em estilo cartaz, com a capa do
/// jogo, passos em cascata e, se houver, o botão de jogar agora.
///
/// [colors] pinta o fundo da folha (gradiente) e [accent] destaca o
/// rótulo e o botão; os passos usam a paleta colorida do jogo.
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
    final background = colors.length >= 2
        ? colors
        : const [_GuideColors.fundoClaro, _GuideColors.fundo];
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: background,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: const Border(
          top: BorderSide(color: _GuideColors.tinta, width: 3),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Lâmpadas de marquise do palco, como na tela do jogo.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < 12; i++)
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _GuideColors.acento(i),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _GuideColors.acento(i).withValues(alpha: 0.7),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Capa do jogo como cartaz colado, com o título por cima.
            Transform.rotate(
              angle: -0.012,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(color: _GuideColors.rosa, offset: Offset(6, 6)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _GuideColors.tinta, width: 3),
                    ),
                    child: Stack(
                      children: [
                        Image.asset(
                          guide.capa,
                          height: 148,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  _GuideColors.fundo.withValues(alpha: 0.88),
                                ],
                                stops: const [0.35, 1],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _GuideColors.tinta,
                                    width: 2,
                                  ),
                                ),
                                child: const Text(
                                  'COMO JOGAR',
                                  style: TextStyle(
                                    color: _GuideColors.tinta,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                guide.title.toUpperCase(),
                                style: const TextStyle(
                                  color: _GuideColors.amarelo,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  height: 1.02,
                                  letterSpacing: 0.4,
                                  shadows: [
                                    Shadow(
                                      color: _GuideColors.tinta,
                                      offset: Offset(3, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              guide.objective,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < guide.steps.length; i++) ...[
              TurmoraEntrance(
                index: i,
                child: _StepPoster(
                  number: i + 1,
                  text: guide.steps[i],
                  color: _GuideColors.acento(i),
                  rotation: i.isEven ? -0.01 : 0.01,
                ),
              ),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < guide.sections.length; i++) ...[
              TurmoraEntrance(
                index: guide.steps.length + i,
                child: _GuideNote(
                  icon: guide.sections[i].icon,
                  label: guide.sections[i].title,
                  text: guide.sections[i].body,
                  color: _GuideColors.acento(i + 2),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TurmoraEntrance(
              index: guide.steps.length + guide.sections.length,
              child: _GuideNote(
                icon: Icons.emoji_events_rounded,
                label: 'Como vence',
                text: guide.win,
                color: _GuideColors.amarelo,
              ),
            ),
            const SizedBox(height: 12),
            TurmoraEntrance(
              index: guide.steps.length + guide.sections.length + 1,
              child: _GuideNote(
                icon: Icons.lightbulb_rounded,
                label: 'Dica',
                text: guide.tip,
                color: _GuideColors.turquesa,
              ),
            ),
            if (onPlay != null) ...[
              const SizedBox(height: 20),
              TurmoraPressable(
                scale: 0.965,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: _GuideColors.tinta,
                        offset: Offset(4, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: _GuideColors.rosa,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onPlay,
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _GuideColors.tinta,
                            width: 3,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              size: 22,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Jogar agora',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

/// Passo numerado como cartaz de papel creme.
class _StepPoster extends StatelessWidget {
  const _StepPoster({
    required this.number,
    required this.text,
    required this.color,
    required this.rotation,
  });

  final int number;
  final String text;
  final Color color;
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color, offset: const Offset(5, 5))],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
          decoration: BoxDecoration(
            color: _GuideColors.papel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _GuideColors.tinta, width: 3),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: _GuideColors.tinta, width: 2.5),
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: _GuideColors.tinta,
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
    );
  }
}

/// Nota final do guia (como vence / dica), também em cartaz.
class _GuideNote extends StatelessWidget {
  const _GuideNote({
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: color, offset: const Offset(5, 5))],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        decoration: BoxDecoration(
          color: _GuideColors.fundoClaro.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color, width: 2.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 11),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.42,
                  ),
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    TextSpan(text: text),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
