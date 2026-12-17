/// Roteiros do Turi, o apresentador do **Complete a frase**.
///
/// Direção de 2026-12-17: o Complete a frase é o único jogo e define o
/// padrão da Turmora. Ele funciona como um programa de TV de auditório
/// com cartazes tipográficos: o Turi recebe a turma, faz a vinheta,
/// ensina cada regra no momento certo, chama a escrita e a votação,
/// segura o suspense antes de revelar os autores e celebra o pódio —
/// sempre em falas curtas (uma ou duas frases), puláveis e sem deixar
/// o fluxo lento. Quem conduz é o apresentador; quem decide é o jogador.
///
/// Este arquivo é só texto e escolha de fala (sem Flutter), para poder
/// ser testado sozinho e reutilizado por qualquer tela. A camada visual
/// mora em `lib/ui/host_presenter.dart` e o som em
/// `lib/services/sound_service.dart`.
///
/// O que mudou nesta remodelação (integração, atenção):
/// * os roteiros dos outros jogos foram removidos: [HostLines.familyBySlug],
///   [HostLines.openingHookBySlug] e [HostLines.recommendedCuesBySlug] só
///   expõem o Complete a frase, nos dois slugs dele — `complete-a-frase`
///   (gameId do adaptador) e `ultima-palavra` (slug do catálogo/guia);
/// * [HostFamily] e [HostMoment] mantêm todos os valores por
///   compatibilidade de API, mas qualquer família cai no mesmo tom
///   cartaz/auditório do Complete a frase;
/// * a API nova e recomendada é [CompleteFrasePhase] +
///   [CompleteFraseLines] + [CompleteFraseCue]: uma fala, uma regra de
///   ensino e um ponto de ligação para cada fase real do jogo.
library;

/// Família de estilo do apresentador.
///
/// Legado: o Complete a frase usa [HostFamily.cartaz] (com energia de
/// [HostFamily.auditorio]). Os demais valores continuam existindo só
/// para não quebrar chamadas antigas; todos resolvem para o mesmo tom.
enum HostFamily {
  misterio,
  auditorio,
  palco,
  papel,
  cartaz,
  estrategia,
  solo,
  geral,
}

/// Momento genérico da apresentação. Cada momento tem falas próprias no
/// tom do Complete a frase; para as fases reais do jogo prefira
/// [CompleteFrasePhase], que é mais preciso.
enum HostMoment {
  boasVindas,
  abertura,
  espera,
  quaseLa,
  todosProntos,
  comecou,
  regra,
  suaVez,
  votacao,
  ultimaRodada,
  suspense,
  revelacao,
  celebracao,
  placar,
  fimDeJogo,
  despedida,
}

/// Uma fala pronta para exibir: chamada curta, título e texto de apoio.
class HostLine {
  const HostLine({required this.eyebrow, required this.title, this.body});

  /// Rótulo curto acima do título (ex.: "HORA DE VOTAR").
  final String eyebrow;

  /// A frase de palco, grande e direta.
  final String title;

  /// Apoio de uma frase: o que fazer agora, sem rodeio.
  final String? body;

  @override
  String toString() => 'HostLine($eyebrow | $title | $body)';
}

/// Ponto recomendado de ligação do apresentador: em qual fase chamar
/// qual momento. Mantido por compatibilidade; o mapa detalhado do
/// Complete a frase é [CompleteFraseLines.recommendedCues].
class HostCue {
  const HostCue(this.moment, this.when);

  final HostMoment moment;

  /// Descrição da fase em que a chamada entra (ex.: "abrir a votação").
  final String when;
}

/// Identidade do apresentador.
abstract final class HostCharacter {
  static const name = 'Turi';
  static const role = 'Apresentador da Turmora';

  /// Bordões oficiais: curtos, repetíveis, engraçados e sem clichê
  /// meio adulto. Gire com [catchphrase] para não repetir sempre o mesmo.
  static const catchphrases = <String>[
    'Luz na turma!',
    'Quem decide é você.',
    'Segura essa emoção…',
    'Valendo!',
    'E a turma vai à loucura!',
    'Essa frase promete!',
    'Caneta imaginária na mão!',
    'Sem spoiler, hein?',
    'O auditório está de olho!',
    'Capricha no final!',
    'Isso vai para a parede!',
    'Respira… e vota!',
  ];

  static const signature = 'Luz na turma!';

  /// Bordão girado por [seed] (a camada visual passa um contador de
  /// sessão, então chamadas seguidas não repetem o mesmo bordão).
  static String catchphrase(int seed) =>
      catchphrases[seed.abs() % catchphrases.length];
}

/// Fases reais do Complete a frase, na ordem em que acontecem numa
/// partida. É o vocabulário que a tela do jogo deve usar para chamar o
/// apresentador e o som — sem inventar texto nem efeito na tela.
enum CompleteFrasePhase {
  /// Vinheta de abertura do programa, antes da primeira rodada.
  abertura,

  /// Ensino da regra de escrita, logo antes da primeira frase.
  regraEscrita,

  /// Chamada da fase de escrita de cada rodada.
  escrita,

  /// Aviso de que o tempo de escrever está acabando (balão).
  escritaQuaseFim,

  /// Confirmação de que a resposta do jogador foi enviada (balão).
  respostaEnviada,

  /// Todo mundo respondeu; a votação está prestes a abrir.
  todosResponderam,

  /// Ensino da regra de votação, logo antes da primeira votação.
  regraVotacao,

  /// Chamada da votação nas respostas anônimas.
  votacao,

  /// Confirmação de que o voto do jogador foi registrado (balão).
  votoRegistrado,

  /// Todo mundo votou; a revelação está prestes a começar.
  todosVotaram,

  /// Suspense curto imediatamente antes de revelar os autores.
  suspenseRevelacao,

  /// Revelação dos autores e dos votos de cada resposta.
  revelacaoAutores,

  /// Celebração da resposta mais votada da rodada.
  celebracaoRodada,

  /// Placar de auditório entre rodadas.
  placar,

  /// Aviso da rodada final, com pontos em dobro.
  ultimaRodada,

  /// Pódio final da partida.
  podio,

  /// Celebração de quem venceu a partida.
  vitoria,

  /// O Robô da Mansão venceu: vergonha coletiva, com carinho.
  roboVenceu,

  /// Empate no topo do placar final.
  empate,

  /// Despedida e convite para a revanche.
  despedida,
}

/// Como uma fase deve aparecer na tela, para não travar o fluxo:
/// vinheta e chamada são em tela cheia e puláveis; balão flutua sem
/// bloquear; embutido é o placar dentro da própria tela.
enum CompleteFrasePresentation { vinheta, chamada, balao, embutido }

/// Ponto de ligação recomendado de uma fase: o que mostrar, como,
/// por quanto tempo e em que instante do fluxo a tela deve chamar.
class CompleteFraseCue {
  const CompleteFraseCue({
    required this.phase,
    required this.moment,
    required this.presentation,
    required this.when,
    required this.duration,
  });

  final CompleteFrasePhase phase;

  /// Momento genérico equivalente (humor e som de reserva).
  final HostMoment moment;

  final CompleteFrasePresentation presentation;

  /// Instante exato em que a tela deve disparar a chamada.
  final String when;

  /// Duração sugerida; balões somem sozinhos e chamadas são puláveis.
  final Duration duration;
}

/// Preenche os marcadores aceitos nos roteiros: `{jogo}`, `{nome}`,
/// `{rodada}`, `{total}`, `{pontos}` e `{resposta}`. Sem valor, cada
/// marcador cai para um padrão natural, nunca sobra chave na tela.
String _fill(
  String text, {
  String? gameTitle,
  String? playerName,
  int? round,
  int? totalRounds,
  int? points,
  String? answerText,
}) => text
    .replaceAll('{jogo}', gameTitle ?? 'Complete a frase')
    .replaceAll('{nome}', playerName ?? 'turma')
    .replaceAll('{rodada}', round?.toString() ?? 'final')
    .replaceAll('{total}', totalRounds?.toString() ?? '')
    .replaceAll('{pontos}', points?.toString() ?? 'muitos')
    .replaceAll('{resposta}', answerText ?? 'essa obra-prima');

HostLine _filled(
  HostLine raw, {
  String? gameTitle,
  String? playerName,
  int? round,
  int? totalRounds,
  int? points,
  String? answerText,
}) => HostLine(
  eyebrow: _fill(
    raw.eyebrow,
    gameTitle: gameTitle,
    playerName: playerName,
    round: round,
    totalRounds: totalRounds,
    points: points,
    answerText: answerText,
  ),
  title: _fill(
    raw.title,
    gameTitle: gameTitle,
    playerName: playerName,
    round: round,
    totalRounds: totalRounds,
    points: points,
    answerText: answerText,
  ),
  body: raw.body == null
      ? null
      : _fill(
          raw.body!,
          gameTitle: gameTitle,
          playerName: playerName,
          round: round,
          totalRounds: totalRounds,
          points: points,
          answerText: answerText,
        ),
);

/// Roteiros específicos do Complete a frase, fase a fase.
///
/// Cada fase tem de 3 a 5 variantes: a camada visual gira o [seed] e
/// garante que a mesma fase não repita a fala anterior, então a turma
/// não ouve sempre a mesma frase. As falas ensinam a regra no momento
/// certo e nunca revelam autor, voto ou resultado antes da hora.
abstract final class CompleteFraseLines {
  /// Slugs do jogo: gameId do adaptador e slug do catálogo/guia.
  static const slugs = <String>{'complete-a-frase', 'ultima-palavra'};

  static bool isCompleteFraseSlug(String? slug) => slugs.contains(slug);

  /// Chamadas da vinheta de abertura, giradas a cada partida.
  static const openingHooks = <String>[
    'Uma frase incompleta, várias cabeças perigosas.',
    'O começo é meu. O final… é problema de vocês!',
    'Hoje quem escreve o roteiro é a turma.',
    'Frase na parede, imaginação solta e voto na mão!',
    'Preparem o final mais absurdo que a dignidade permitir.',
  ];

  /// Pontos de ligação recomendados, na ordem do fluxo da partida.
  /// A tela dispara cada um no instante descrito em
  /// [CompleteFraseCue.when]; durações já são as sugeridas.
  static const recommendedCues = <CompleteFraseCue>[
    CompleteFraseCue(
      phase: CompleteFrasePhase.abertura,
      moment: HostMoment.abertura,
      presentation: CompleteFrasePresentation.vinheta,
      when: 'ao abrir o jogo, antes de criar/entrar na sala',
      duration: Duration(milliseconds: 2600),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.regraEscrita,
      moment: HostMoment.regra,
      presentation: CompleteFrasePresentation.balao,
      when: 'na primeira escrita, junto da primeira frase (uma vez)',
      duration: Duration(milliseconds: 5200),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.escrita,
      moment: HostMoment.comecou,
      presentation: CompleteFrasePresentation.chamada,
      when: 'ao entrar na escrita de cada rodada (rodada 1 pode ser balão)',
      duration: Duration(milliseconds: 1700),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.escritaQuaseFim,
      moment: HostMoment.suspense,
      presentation: CompleteFrasePresentation.balao,
      when: 'faltando ~10s para fechar a escrita, só para quem não enviou',
      duration: Duration(milliseconds: 2600),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.respostaEnviada,
      moment: HostMoment.celebracao,
      presentation: CompleteFrasePresentation.balao,
      when: 'logo após o jogador enviar (ou trocar) a resposta',
      duration: Duration(milliseconds: 2400),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.todosResponderam,
      moment: HostMoment.todosProntos,
      presentation: CompleteFrasePresentation.balao,
      when: 'quando a última resposta chega, antes de abrir a votação',
      duration: Duration(milliseconds: 2000),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.regraVotacao,
      moment: HostMoment.regra,
      presentation: CompleteFrasePresentation.balao,
      when: 'na primeira votação, junto das respostas anônimas (uma vez)',
      duration: Duration(milliseconds: 5200),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.votacao,
      moment: HostMoment.votacao,
      presentation: CompleteFrasePresentation.chamada,
      when: 'ao entrar na votação de cada rodada',
      duration: Duration(milliseconds: 1700),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.votoRegistrado,
      moment: HostMoment.votacao,
      presentation: CompleteFrasePresentation.balao,
      when: 'logo após o jogador votar (ou trocar o voto)',
      duration: Duration(milliseconds: 2400),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.todosVotaram,
      moment: HostMoment.todosProntos,
      presentation: CompleteFrasePresentation.balao,
      when: 'quando o último voto chega, antes da revelação',
      duration: Duration(milliseconds: 2000),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.suspenseRevelacao,
      moment: HostMoment.suspense,
      presentation: CompleteFrasePresentation.chamada,
      when: 'imediatamente antes de mostrar autores e votos',
      duration: Duration(milliseconds: 1800),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.revelacaoAutores,
      moment: HostMoment.revelacao,
      presentation: CompleteFrasePresentation.chamada,
      when: 'ao entrar nos resultados da rodada',
      duration: Duration(milliseconds: 2000),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.celebracaoRodada,
      moment: HostMoment.celebracao,
      presentation: CompleteFrasePresentation.balao,
      when: 'nos resultados, destacando a resposta mais votada',
      duration: Duration(milliseconds: 3200),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.placar,
      moment: HostMoment.placar,
      presentation: CompleteFrasePresentation.embutido,
      when: 'entre rodadas, com o placar de auditório na própria tela',
      duration: Duration.zero,
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.ultimaRodada,
      moment: HostMoment.ultimaRodada,
      presentation: CompleteFrasePresentation.chamada,
      when: 'ao entrar na escrita da rodada final (pontos em dobro)',
      duration: Duration(milliseconds: 2000),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.podio,
      moment: HostMoment.fimDeJogo,
      presentation: CompleteFrasePresentation.chamada,
      when: 'ao entrar no pódio final, com o placar de auditório',
      duration: Duration(milliseconds: 4600),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.vitoria,
      moment: HostMoment.celebracao,
      presentation: CompleteFrasePresentation.balao,
      when: 'no pódio, celebrando quem venceu (nome em {nome})',
      duration: Duration(milliseconds: 3400),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.roboVenceu,
      moment: HostMoment.fimDeJogo,
      presentation: CompleteFrasePresentation.balao,
      when: 'no pódio, se o Robô da Mansão terminar na frente',
      duration: Duration(milliseconds: 3400),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.empate,
      moment: HostMoment.celebracao,
      presentation: CompleteFrasePresentation.balao,
      when: 'no pódio, se houver empate no topo',
      duration: Duration(milliseconds: 3200),
    ),
    CompleteFraseCue(
      phase: CompleteFrasePhase.despedida,
      moment: HostMoment.despedida,
      presentation: CompleteFrasePresentation.balao,
      when: 'ao sair do pódio ou voltar ao início, convidando à revanche',
      duration: Duration(milliseconds: 3600),
    ),
  ];

  static CompleteFraseCue cueFor(CompleteFrasePhase phase) =>
      recommendedCues.firstWhere((cue) => cue.phase == phase);

  /// Quantas variantes de fala a fase tem (para girar sem repetir).
  static int variantCount(CompleteFrasePhase phase) =>
      _lines[phase]?.length ?? 1;

  /// Fala da fase, girada por [seed]. Marcadores: `{nome}` (autor,
  /// vencedor ou jogador), `{rodada}`, `{total}`, `{pontos}` e
  /// `{resposta}` (texto da resposta em destaque, quando já revelada).
  static HostLine forPhase(
    CompleteFrasePhase phase, {
    int seed = 0,
    String? playerName,
    int? round,
    int? totalRounds,
    int? points,
    String? answerText,
  }) {
    final variants = _lines[phase] ?? const <HostLine>[];
    final raw = variants.isEmpty
        ? const HostLine(eyebrow: 'COMPLETE A FRASE', title: 'Luz na turma!')
        : variants[seed.abs() % variants.length];
    return _filled(
      raw,
      playerName: playerName,
      round: round,
      totalRounds: totalRounds,
      points: points,
      answerText: answerText,
    );
  }

  /// Ensino curto da regra da fase: a frase que a tela dispara no
  /// momento certo para quem está jogando pela primeira vez, sem
  /// virar manual. Fases sem regra própria caem num lembrete geral.
  static HostLine ruleForPhase(CompleteFrasePhase phase, {int seed = 0}) {
    final variants =
        _ruleLines[phase] ?? _ruleLines[CompleteFrasePhase.escrita]!;
    return variants[seed.abs() % variants.length];
  }

  static int ruleVariantCount(CompleteFrasePhase phase) =>
      (_ruleLines[phase] ?? _ruleLines[CompleteFrasePhase.escrita]!).length;

  /// Regras ensinadas no momento certo, uma por fase que precisa.
  static const _ruleLines = <CompleteFrasePhase, List<HostLine>>{
    CompleteFrasePhase.abertura: [
      HostLine(
        eyebrow: 'COMO FUNCIONA',
        title: 'Eu dou o começo, vocês dão o final',
        body: 'Cada um recebe duas frases secretas. Outra pessoa tem a mesma frase que você — na votação, é um contra um!',
      ),
      HostLine(
        eyebrow: 'REGRA DA CASA',
        title: 'Sem resposta certa, só resposta engraçada',
        body: 'Quem decide o que é bom é a turma, no voto. Eu só apresento.',
      ),
    ],
    CompleteFrasePhase.regraEscrita: [
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Complete do seu jeito',
        body: 'Escreva um final inesperado no seu celular. Dá para trocar até o tempo acabar.',
      ),
      HostLine(
        eyebrow: 'COMO ESCREVER',
        title: 'Curto e certeiro ganha voto',
        body: 'Um final rápido de ler costuma arrancar mais risada que um textão.',
      ),
    ],
    CompleteFrasePhase.escrita: [
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Pensou, escreveu',
        body: 'Não precisa ser perfeito: precisa ser seu. E dá para trocar antes do fim.',
      ),
      HostLine(
        eyebrow: 'OLHO NO RELÓGIO',
        title: 'Quem não envia, o robô completa',
        body: 'Se o tempo acabar sem resposta, o Robô da Mansão escreve por você. E ele pontua!',
      ),
    ],
    CompleteFrasePhase.regraVotacao: [
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Vote na que te fez rir',
        body: 'As respostas são anônimas e não dá para votar na própria. Dá para trocar o voto até o fim.',
      ),
      HostLine(
        eyebrow: 'COMO VOTAR',
        title: 'Autor escondido, voto sincero',
        body: 'Você só descobre quem escreveu depois. Vote na frase, não na amizade!',
      ),
    ],
    CompleteFrasePhase.votacao: [
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Cada voto vale 100 pontos',
        body: 'Quem vence o confronto leva bônus — e quem perde com votos pontua também.',
      ),
      HostLine(
        eyebrow: 'SEM COMBINAR',
        title: 'Nada de espiar o vizinho',
        body: 'Vote no seu celular, no seu gosto. O auditório confia em você.',
      ),
    ],
    CompleteFrasePhase.revelacaoAutores: [
      HostLine(
        eyebrow: 'COMO PONTUA',
        title: '100 por voto, bônus para quem vence o confronto',
        body: 'Empate no confronto divide o bônus. E o robô só pontua com a melhor resposta dele.',
      ),
    ],
    CompleteFrasePhase.placar: [
      HostLine(
        eyebrow: 'DE OLHO NO PLACAR',
        title: 'Ainda dá para virar',
        body:
            'Na rodada final os pontos valem o dobro. Quem está atrás, acorda!',
      ),
    ],
    CompleteFrasePhase.ultimaRodada: [
      HostLine(
        eyebrow: 'REGRA DA FINAL',
        title: 'Tudo em dobro!',
        body: 'Votos e bônus valem o dobro nesta rodada. É a chance da virada.',
      ),
    ],
    CompleteFrasePhase.podio: [
      HostLine(
        eyebrow: 'FIM DE PROGRAMA',
        title: 'Quem levou a noite?',
        body: 'Se o robô aparecer no topo, a gente finge que foi de propósito.',
      ),
    ],
  };

  /// Falas por fase (3–5 variantes nas que mais se repetem).
  static const _lines = <CompleteFrasePhase, List<HostLine>>{
    CompleteFrasePhase.abertura: [
      HostLine(
        eyebrow: 'COMEÇA O PROGRAMA',
        title: 'Complete a frase!',
        body: 'Uma frase incompleta, várias cabeças perigosas.',
      ),
      HostLine(
        eyebrow: 'LUZ NA TURMA',
        title: 'Complete a frase!',
        body: 'O começo é meu. O final… é problema de vocês!',
      ),
      HostLine(
        eyebrow: 'DIRETO DO ESTÚDIO',
        title: 'Complete a frase!',
        body: 'Frase na parede, imaginação solta e voto na mão!',
      ),
      HostLine(
        eyebrow: 'NO AR',
        title: 'Complete a frase!',
        body: 'Hoje quem escreve o roteiro é a turma. Valendo!',
      ),
    ],
    CompleteFrasePhase.regraEscrita: [
      HostLine(
        eyebrow: 'ANTES DE VALER',
        title: 'Eu dou o começo…',
        body: '…e cada um escreve o final mais engraçado no próprio celular.',
      ),
      HostLine(
        eyebrow: 'COMO FUNCIONA',
        title: 'Mesma frase para todo mundo',
        body: 'O que muda é a cabeça de cada um. Caprichem no final!',
      ),
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Sem medo de ser absurdo',
        body: 'Aqui, o final mais inesperado costuma levar os votos.',
      ),
    ],
    CompleteFrasePhase.escrita: [
      HostLine(
        eyebrow: 'RODADA {rodada} DE {total}',
        title: 'Escrevam!',
        body: 'Caneta imaginária na mão: completem a frase do seu jeito.',
      ),
      HostLine(
        eyebrow: 'VALENDO',
        title: 'Soltem esse final!',
        body: 'A frase está na tela. O resto é com a imaginação de vocês.',
      ),
      HostLine(
        eyebrow: 'FRASE NA PAREDE',
        title: 'Quem tem o melhor final?',
        body: 'Escrevam no próprio celular, sem mostrar para o vizinho.',
      ),
      HostLine(
        eyebrow: 'RODADA {rodada}',
        title: 'Cabeças trabalhando…',
        body: 'Um final curto e certeiro costuma roubar a cena.',
      ),
      HostLine(
        eyebrow: 'É COM VOCÊS',
        title: 'Completem!',
        body: 'Vale trocadilho, vale absurdo, vale aquela referência que só a turma entende.',
      ),
    ],
    CompleteFrasePhase.escritaQuaseFim: [
      HostLine(
        eyebrow: 'QUASE LÁ',
        title: 'Últimos segundos!',
        body: 'Envia esse final antes que o robô escreva por você.',
      ),
      HostLine(
        eyebrow: 'OLHO NO RELÓGIO',
        title: 'Fecha a frase, turma!',
        body: 'Melhor um final seu do que um final do Robô da Mansão.',
      ),
      HostLine(
        eyebrow: 'CONTAGEM FINAL',
        title: 'Segura essa emoção…',
        body: 'Quem ainda não enviou, aperta o botão agora!',
      ),
    ],
    CompleteFrasePhase.respostaEnviada: [
      HostLine(
        eyebrow: 'RESPOSTA ENVIADA',
        title: 'Essa promete!',
        body: 'Guardada a sete chaves. Dá para trocar até o tempo acabar.',
      ),
      HostLine(
        eyebrow: 'RECEBIDA',
        title: 'Anotado, {nome}!',
        body: 'Agora é esperar a turma. Sem spoiler, hein?',
      ),
      HostLine(
        eyebrow: 'NO ENVELOPE',
        title: 'Final lacrado!',
        body: 'Se bater uma ideia melhor, troca antes do relógio zerar.',
      ),
      HostLine(
        eyebrow: 'MUITO BEM',
        title: 'Entrou para a disputa!',
        body: 'O auditório decide daqui a pouco. Respira.',
      ),
    ],
    CompleteFrasePhase.todosResponderam: [
      HostLine(
        eyebrow: 'TUDO PRONTO',
        title: 'Todo mundo escreveu!',
        body: 'Envelopes fechados. Preparem o dedo do voto.',
      ),
      HostLine(
        eyebrow: 'SILÊNCIO NO ESTÚDIO',
        title: 'Respostas na mesa!',
        body: 'Agora a turma vira júri. Quem leva essa rodada?',
      ),
      HostLine(
        eyebrow: 'QUASE LÁ',
        title: 'A frase ganhou finais!',
        body: 'Segura essa emoção: a votação já vai abrir.',
      ),
    ],
    CompleteFrasePhase.regraVotacao: [
      HostLine(
        eyebrow: 'ANTES DE VOTAR',
        title: 'Autores escondidos!',
        body: 'Um contra um: votem na resposta que fez vocês rirem de verdade.',
      ),
      HostLine(
        eyebrow: 'COMO FUNCIONA',
        title: 'Vote na frase, não na amizade',
        body: 'Ninguém sabe quem escreveu — e não vale votar na própria.',
      ),
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'O riso é o critério',
        body: 'Quem vence o confronto leva bônus. Seu voto vale 100 pontos para alguém.',
      ),
    ],
    CompleteFrasePhase.votacao: [
      HostLine(
        eyebrow: 'HORA DE VOTAR',
        title: 'Qual final leva?',
        body: 'Respostas anônimas na tela. O auditório decide!',
      ),
      HostLine(
        eyebrow: 'A TURMA ESCOLHE',
        title: 'Hora de votar!',
        body: 'Sem espiar o vizinho: cada um com o próprio gosto.',
      ),
      HostLine(
        eyebrow: 'VOTAÇÃO ABERTA',
        title: 'Quem arrancou a risada?',
        body: 'Leiam com calma, votem com o coração.',
      ),
      HostLine(
        eyebrow: 'DECISÃO DA TURMA',
        title: 'Votem!',
        body: 'Dá para trocar o voto até o tempo acabar. Quem decide é você.',
      ),
      HostLine(
        eyebrow: 'JÚRI POPULAR',
        title: 'E aí, turma?',
        body: 'Um voto pode mudar o placar inteiro. Escolham bem!',
      ),
    ],
    CompleteFrasePhase.votoRegistrado: [
      HostLine(
        eyebrow: 'VOTO REGISTRADO',
        title: 'Anotado!',
        body: 'Dá para trocar até o tempo acabar. Sem pressão.',
      ),
      HostLine(
        eyebrow: 'NA URNA',
        title: 'Voto guardado, {nome}!',
        body: 'Agora é esperar o resto do júri decidir.',
      ),
      HostLine(
        eyebrow: 'DECIDIDO',
        title: 'Boa escolha… será?',
        body: 'O resultado aparece quando todo mundo votar.',
      ),
      HostLine(
        eyebrow: 'RECEBIDO',
        title: 'O auditório agradece!',
        body: 'Segura essa emoção: a revelação vem aí.',
      ),
    ],
    CompleteFrasePhase.todosVotaram: [
      HostLine(
        eyebrow: 'VOTAÇÃO ENCERRADA',
        title: 'Todo mundo votou!',
        body: 'Urna fechada. Quem será que escreveu o quê?',
      ),
      HostLine(
        eyebrow: 'SILÊNCIO NO ESTÚDIO',
        title: 'Votos contados!',
        body: 'O resultado já está aqui comigo. Segura essa emoção…',
      ),
      HostLine(
        eyebrow: 'QUASE LÁ',
        title: 'A turma decidiu!',
        body: 'Preparem as caras de surpresa: vem revelação.',
      ),
    ],
    CompleteFrasePhase.suspenseRevelacao: [
      HostLine(
        eyebrow: 'SUSPENSE',
        title: 'E os autores são…',
        body: 'Segura essa emoção. Ninguém pisca agora.',
      ),
      HostLine(
        eyebrow: 'SILÊNCIO…',
        title: 'Quem escreveu o quê?',
        body: 'Respira, turma. Já vai aparecer.',
      ),
      HostLine(
        eyebrow: 'AGUENTA, TURMA',
        title: 'Quase lá…',
        body: 'O envelope está abrindo. E a turma vai à loucura!',
      ),
      HostLine(
        eyebrow: 'MOMENTO DA VERDADE',
        title: 'Segura essa emoção…',
        body: 'Alguém aqui vai ficar famoso na rodada.',
      ),
    ],
    CompleteFrasePhase.revelacaoAutores: [
      HostLine(
        eyebrow: 'REVELAÇÃO',
        title: 'Olha só quem escreveu!',
        body: 'Autores e votos na tela. Comentem sem dó!',
      ),
      HostLine(
        eyebrow: 'E A VERDADE É…',
        title: 'Revelado!',
        body: 'A turma não esperava por essa, esperava?',
      ),
      HostLine(
        eyebrow: 'ENVELOPES ABERTOS',
        title: 'Quem era quem!',
        body: 'Confiram os votos de cada final. Que rodada!',
      ),
      HostLine(
        eyebrow: 'DIRETO DO ESTÚDIO',
        title: 'Saiu o resultado!',
        body: 'Palmas para quem fez a turma rir — e consolo para o resto.',
      ),
    ],
    CompleteFrasePhase.celebracaoRodada: [
      HostLine(
        eyebrow: 'FRASE CAMPEÃ DA RODADA',
        title: 'Essa vai para a parede!',
        body: 'Autoria de {nome}, com {pontos} pontos na rodada. Palmas!',
      ),
      HostLine(
        eyebrow: 'A TURMA ESCOLHEU',
        title: 'Que final, {nome}!',
        body: '“{resposta}” — isso entra para a história da noite.',
      ),
      HostLine(
        eyebrow: 'APLAUSOS',
        title: 'E a turma vai à loucura!',
        body: 'Quem brilhou foi {nome}. O placar que se cuide!',
      ),
      HostLine(
        eyebrow: 'DESTAQUE DA RODADA',
        title: 'Bravo, {nome}!',
        body: 'O auditório falou: esse foi o final da rodada.',
      ),
    ],
    CompleteFrasePhase.placar: [
      HostLine(
        eyebrow: 'PLACAR DO ESTÚDIO',
        title: 'Como está a disputa?',
        body: 'Olhem o placar: ainda dá para virar.',
      ),
      HostLine(
        eyebrow: 'DE OLHO NO PLACAR',
        title: 'A corrida continua',
        body: 'Quem está na frente que se cuide. A próxima frase vem aí!',
      ),
      HostLine(
        eyebrow: 'PLACAR',
        title: 'Olha esse placar!',
        body: 'Cada voto vale 100. Uma rodada boa muda tudo.',
      ),
      HostLine(
        eyebrow: 'INTERVALO COMERCIAL… SQN',
        title: 'Respira e confere',
        body: 'Placar na tela. Já voltamos com outra frase!',
      ),
    ],
    CompleteFrasePhase.ultimaRodada: [
      HostLine(
        eyebrow: 'ÚLTIMA RODADA',
        title: 'Pontos em dobro!',
        body: 'É agora ou nunca: o melhor final da noite, por favor.',
      ),
      HostLine(
        eyebrow: 'RETA FINAL',
        title: 'Rodada {rodada} de {total}: a última!',
        body: 'Tudo em dobro. Quem estava guardando a melhor ideia, a hora é essa.',
      ),
      HostLine(
        eyebrow: 'VALE O DOBRO',
        title: 'A virada mora aqui!',
        body: 'Um final certeiro pode mudar o campeão. Caprichem!',
      ),
    ],
    CompleteFrasePhase.podio: [
      HostLine(
        eyebrow: 'PÓDIO FINAL',
        title: 'Temos um vencedor!',
        body: 'Confiram o pódio: que noite foi essa, turma?',
      ),
      HostLine(
        eyebrow: 'FIM DE PROGRAMA',
        title: 'E o pódio é…',
        body: 'Luz na turma — e um destaque especial para o topo!',
      ),
      HostLine(
        eyebrow: 'RESULTADO FINAL',
        title: 'Que partida foi essa!',
        body: 'Placar final na tela. Quem pede revanche?',
      ),
    ],
    CompleteFrasePhase.vitoria: [
      HostLine(
        eyebrow: 'CAMPEÃO DA NOITE',
        title: 'E a turma vai à loucura!',
        body: 'Confete para {nome}, com {pontos} pontos! Que desempenho!',
      ),
      HostLine(
        eyebrow: 'TEMOS UM DESTAQUE',
        title: 'Bravo, {nome}!',
        body: 'O final mais afiado da noite tem dono. Palmas!',
      ),
      HostLine(
        eyebrow: 'CELEBRAÇÃO',
        title: 'Que noite, {nome}!',
        body: 'Isso vai para a parede — e para a história da turma.',
      ),
    ],
    CompleteFrasePhase.roboVenceu: [
      HostLine(
        eyebrow: 'PLOT TWIST',
        title: 'O robô venceu?!',
        body: 'O Robô da Mansão levou a noite. Vergonha coletiva, com carinho.',
      ),
      HostLine(
        eyebrow: 'NÃO ACREDITO',
        title: 'Perdemos para o robô!',
        body: 'Ele nem tem senso de humor. Revanche urgente, turma!',
      ),
      HostLine(
        eyebrow: 'FIM DE PROGRAMA',
        title: 'O robô agradece…',
        body: 'Da próxima vez, respondam a tempo e votem com o coração.',
      ),
    ],
    CompleteFrasePhase.empate: [
      HostLine(
        eyebrow: 'EMPATE NO TOPO',
        title: 'Dois campeões!',
        body: 'A turma não conseguiu separar vocês. Título dividido!',
      ),
      HostLine(
        eyebrow: 'QUE FINAL',
        title: 'Empatou, turma!',
        body: 'Mesma pontuação, mesmo brilho. Só a revanche resolve.',
      ),
      HostLine(
        eyebrow: 'RESULTADO FINAL',
        title: 'Ninguém cedeu!',
        body: 'Empate com gosto de vitória para todo mundo.',
      ),
    ],
    CompleteFrasePhase.despedida: [
      HostLine(
        eyebrow: 'ATÉ A PRÓXIMA',
        title: 'Luz na turma, sempre!',
        body: 'Eu fico por aqui. Vocês foram ótimos — jogamos outra?',
      ),
      HostLine(
        eyebrow: 'FIM DE PROGRAMA',
        title: 'Obrigado, turma!',
        body: 'A frase acabou, mas a revanche está logo ali.',
      ),
      HostLine(
        eyebrow: 'DESPEDIDA DO TURI',
        title: 'Que noite!',
        body: 'Guardem os melhores finais. Na próxima, eu trago outra frase.',
      ),
    ],
  };
}

/// API genérica do apresentador, mantida para as telas que já a usam
/// (catálogo, sala, lobby). Todas as falas são do Complete a frase, no
/// tom cartaz/auditório; os roteiros dos outros jogos foram removidos.
abstract final class HostLines {
  /// Família de estilo do jogo. Só o Complete a frase existe, nos dois
  /// slugs dele; qualquer outro slug cai em [HostFamily.geral], que
  /// hoje fala no mesmo tom.
  static const familyBySlug = <String, HostFamily>{
    'complete-a-frase': HostFamily.cartaz,
    'ultima-palavra': HostFamily.cartaz,
  };

  static HostFamily familyForSlug(String? slug) =>
      familyBySlug[slug] ?? HostFamily.geral;

  /// Chamada de abertura do jogo (a primeira de
  /// [CompleteFraseLines.openingHooks]; a vinheta gira entre todas).
  static const openingHookBySlug = <String, String>{
    'complete-a-frase': 'Uma frase incompleta, várias cabeças perigosas.',
    'ultima-palavra': 'Uma frase incompleta, várias cabeças perigosas.',
  };

  /// Pontos de ligação por slug, derivados de
  /// [CompleteFraseLines.recommendedCues].
  static final recommendedCuesBySlug = <String, List<HostCue>>{
    for (final slug in CompleteFraseLines.slugs)
      slug: [
        for (final cue in CompleteFraseLines.recommendedCues)
          HostCue(cue.moment, cue.when),
      ],
  };

  static List<HostCue> recommendedCuesFor(String? slug) =>
      recommendedCuesBySlug[slug] ?? const [];

  /// Quantas variantes de fala o momento tem (para girar sem repetir).
  static int variantCount(HostMoment moment) => _lines[moment]?.length ?? 1;

  /// Fala para um momento, girada por [seed]. [family] é aceita por
  /// compatibilidade e não muda mais o tom: é tudo cartaz/auditório.
  /// Marcadores: `{jogo}`, `{nome}`, `{rodada}`, `{total}`, `{pontos}`
  /// e `{resposta}` — sem valor, caem para um padrão natural.
  static HostLine forMoment(
    HostMoment moment, {
    HostFamily family = HostFamily.geral,
    int seed = 0,
    String? gameTitle,
    String? playerName,
    int? round,
    int? totalRounds,
    int? points,
    String? answerText,
  }) {
    final variants = _lines[moment] ?? const <HostLine>[];
    final raw = variants.isEmpty
        ? const HostLine(eyebrow: 'TURMORA', title: 'Luz na turma!')
        : variants[seed.abs() % variants.length];
    return _filled(
      raw,
      gameTitle: gameTitle,
      playerName: playerName,
      round: round,
      totalRounds: totalRounds,
      points: points,
      answerText: answerText,
    );
  }

  /// Fala da vinheta de abertura. A chamada gira entre
  /// [CompleteFraseLines.openingHooks]; ao repetir o jogo na mesma
  /// sessão, [returning] mostra a versão curta de "de volta ao
  /// programa", também girada, para não atrasar quem rejoga.
  static HostLine openingFor({
    String? slug,
    required String gameTitle,
    int seed = 0,
    bool returning = false,
  }) {
    final hooks = CompleteFraseLines.openingHooks;
    final hook = hooks[seed.abs() % hooks.length];
    if (returning) {
      const eyebrows = ['DE VOLTA AO PROGRAMA', 'BIS, TURMA!', 'DE NOVO NO AR'];
      return HostLine(
        eyebrow: eyebrows[seed.abs() % eyebrows.length],
        title: gameTitle,
        body: hook,
      );
    }
    final base = forMoment(
      HostMoment.abertura,
      seed: seed,
      gameTitle: gameTitle,
    );
    return HostLine(eyebrow: base.eyebrow, title: gameTitle, body: hook);
  }

  /// Dica de regra no momento certo: a tela passa a dica e o Turi
  /// apresenta sem virar manual. Para o ensino por fase do jogo,
  /// prefira [CompleteFraseLines.ruleForPhase].
  static HostLine ruleTip({
    required String tip,
    HostFamily family = HostFamily.geral,
    int seed = 0,
  }) {
    final intro = forMoment(HostMoment.regra, seed: seed);
    return HostLine(eyebrow: intro.eyebrow, title: intro.title, body: tip);
  }

  /// Falas por momento, no tom do Complete a frase (3–5 variantes nos
  /// momentos que mais se repetem).
  static const _lines = <HostMoment, List<HostLine>>{
    HostMoment.boasVindas: [
      HostLine(
        eyebrow: 'BEM-VINDA, TURMA',
        title: 'Luz na turma!',
        body: 'Eu sou o Turi e conduzo o programa. Vocês completam a frase — e decidem tudo.',
      ),
      HostLine(
        eyebrow: 'NO AR',
        title: 'Que bom ver vocês!',
        body:
            'Hoje tem frase incompleta e final absurdo. Preparem os celulares!',
      ),
      HostLine(
        eyebrow: 'PROGRAMA DA NOITE',
        title: 'A turma chegou!',
        body: 'Uma frase, vários finais, um campeão. Quem topa?',
      ),
      HostLine(
        eyebrow: 'DIRETO DO ESTÚDIO',
        title: 'Auditório animado!',
        body: 'Eu apresento, vocês escrevem e votam. Quem decide é você.',
      ),
    ],
    HostMoment.abertura: [
      HostLine(
        eyebrow: 'COMEÇA O PROGRAMA',
        title: '{jogo}',
        body: 'Preparem os celulares. Quem decide é você.',
      ),
      HostLine(
        eyebrow: 'LUZ NA TURMA',
        title: '{jogo}',
        body: 'A vinheta acabou. Agora é com vocês.',
      ),
      HostLine(
        eyebrow: 'FRASE NA PAREDE',
        title: '{jogo}',
        body: 'Cartaz grande, ideia maior ainda. Soltem a imaginação!',
      ),
    ],
    HostMoment.espera: [
      HostLine(
        eyebrow: 'SALA DE ESPERA',
        title: 'A turma está chegando…',
        body: 'Mostrem o QR code para quem ainda não entrou.',
      ),
      HostLine(
        eyebrow: 'BASTIDORES',
        title: 'Quase todo mundo aqui',
        body: 'Enquanto isso, vão aquecendo o senso de humor.',
      ),
      HostLine(
        eyebrow: 'AQUECIMENTO',
        title: 'Segura essa emoção…',
        body: 'Quando todos confirmarem presença, eu chamo o começo.',
      ),
      HostLine(
        eyebrow: 'NO ESTÚDIO',
        title: 'Auditório se ajeitando',
        body: 'Celular na mão e cabeça cheia de finais absurdos, por favor.',
      ),
    ],
    HostMoment.quaseLa: [
      HostLine(
        eyebrow: 'QUASE LÁ',
        title: 'Falta pouquinho!',
        body: 'Quem ainda não confirmou presença, toque em “Estou pronto”.',
      ),
      HostLine(
        eyebrow: 'ÚLTIMA CHAMADA',
        title: 'A turma está se ajeitando',
        body: 'Olhos na tela: a primeira frase já vai aparecer.',
      ),
      HostLine(
        eyebrow: 'QUASE LÁ',
        title: 'Só mais um instante!',
        body: 'O programa começa assim que todo mundo estiver pronto.',
      ),
    ],
    HostMoment.todosProntos: [
      HostLine(
        eyebrow: 'TUDO PRONTO',
        title: 'A turma está completa!',
        body: 'Anfitrião, quando quiser: aperte o play e eu faço a chamada.',
      ),
      HostLine(
        eyebrow: 'SILÊNCIO NO ESTÚDIO',
        title: 'Todos prontos!',
        body: 'É só o anfitrião começar. Luz na turma!',
      ),
      HostLine(
        eyebrow: 'AUDITÓRIO CHEIO',
        title: 'Casa cheia!',
        body: 'Todo mundo dentro. Que comece o Complete a frase!',
      ),
    ],
    HostMoment.comecou: [
      HostLine(
        eyebrow: 'VALENDO',
        title: 'Que comece o jogo!',
        body: 'Olhos no próprio celular. Quem decide é você.',
      ),
      HostLine(
        eyebrow: 'NO AR',
        title: 'Começou!',
        body: 'A primeira frase já está na tela de cada um.',
      ),
      HostLine(
        eyebrow: 'VALENDO',
        title: 'Escrevam!',
        body: 'Contra o relógio: pensou, completou, enviou.',
      ),
    ],
    HostMoment.regra: [
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Rapidinho, antes de valer',
        body: 'Uma regra de cada vez, no momento certo.',
      ),
      HostLine(
        eyebrow: 'COMO FUNCIONA',
        title: 'Presta atenção nessa',
        body: 'É simples: eu anuncio, vocês completam e votam.',
      ),
      HostLine(
        eyebrow: 'DICA DO TURI',
        title: 'Sem resposta certa aqui',
        body: 'Quem decide o melhor final é a turma, no voto.',
      ),
    ],
    HostMoment.suaVez: [
      HostLine(
        eyebrow: 'SUA VEZ',
        title: 'É com você, {nome}!',
        body: 'A turma toda está olhando. Sem pressa — mas sem dormir.',
      ),
      HostLine(
        eyebrow: 'PASSA A VEZ',
        title: '{nome}, o palco é seu',
        body: 'Faça sua jogada e passe a vez.',
      ),
      HostLine(
        eyebrow: 'ENTRA EM CENA',
        title: 'Vai, {nome}!',
        body: 'O auditório confia nesse final.',
      ),
    ],
    HostMoment.votacao: [
      HostLine(
        eyebrow: 'HORA DE VOTAR',
        title: 'Hora de votar!',
        body: 'Cada um no próprio celular. Sem espiar o vizinho.',
      ),
      HostLine(
        eyebrow: 'A TURMA ESCOLHE',
        title: 'Qual frase leva?',
        body: 'Votem na que fez vocês rirem de verdade.',
      ),
      HostLine(
        eyebrow: 'DECISÃO DA TURMA',
        title: 'Votem!',
        body: 'O resultado aparece quando todo mundo decidir.',
      ),
      HostLine(
        eyebrow: 'O AUDITÓRIO DECIDE',
        title: 'Quem leva essa?',
        body: 'Escolham com o coração — e com a cabeça também.',
      ),
    ],
    HostMoment.ultimaRodada: [
      HostLine(
        eyebrow: 'ÚLTIMA RODADA',
        title: 'Pontos em dobro!',
        body: 'É agora ou nunca: caprichem no final.',
      ),
      HostLine(
        eyebrow: 'RETA FINAL',
        title: 'Rodada {rodada} de {total}: a última!',
        body: 'Quem estava guardando a melhor ideia, a hora é essa.',
      ),
      HostLine(
        eyebrow: 'VALE O DOBRO',
        title: 'A virada mora aqui!',
        body: 'Um final certeiro pode mudar o campeão.',
      ),
    ],
    HostMoment.suspense: [
      HostLine(
        eyebrow: 'SUSPENSE',
        title: 'Segura essa emoção…',
        body: 'O resultado já está aqui comigo.',
      ),
      HostLine(
        eyebrow: 'SILÊNCIO…',
        title: 'E o resultado é…',
        body: 'Respira. Já vai aparecer.',
      ),
      HostLine(
        eyebrow: 'AGUENTA, TURMA',
        title: 'Quase lá…',
        body: 'Ninguém pisca agora.',
      ),
      HostLine(
        eyebrow: 'MOMENTO DA VERDADE',
        title: 'Quem escreveu o quê?',
        body: 'O envelope está abrindo…',
      ),
    ],
    HostMoment.revelacao: [
      HostLine(
        eyebrow: 'REVELAÇÃO',
        title: 'Olha só isso!',
        body: 'A turma não esperava por essa.',
      ),
      HostLine(
        eyebrow: 'E A VERDADE É…',
        title: 'Revelado!',
        body: 'Comentem, riam, e preparem a próxima frase.',
      ),
      HostLine(
        eyebrow: 'ENVELOPES ABERTOS',
        title: 'Quem era quem!',
        body: 'Autores e votos na tela. Que rodada!',
      ),
    ],
    HostMoment.celebracao: [
      HostLine(
        eyebrow: 'TEMOS UM DESTAQUE',
        title: 'E a turma vai à loucura!',
        body: 'Palmas para {nome}!',
      ),
      HostLine(
        eyebrow: 'FRASE CAMPEÃ',
        title: 'Essa vai para a parede!',
        body: 'Autoria de {nome}. Palmas!',
      ),
      HostLine(
        eyebrow: 'CELEBRAÇÃO',
        title: 'Que momento, {nome}!',
        body: 'Isso entra para a história da noite.',
      ),
      HostLine(
        eyebrow: 'APLAUSOS',
        title: 'Bravo, turma!',
        body: 'Quem brilhou foi {nome}.',
      ),
    ],
    HostMoment.placar: [
      HostLine(
        eyebrow: 'PLACAR DO ESTÚDIO',
        title: 'Como está a disputa?',
        body: 'Olhem o placar: ainda dá para virar.',
      ),
      HostLine(
        eyebrow: 'DE OLHO NO PLACAR',
        title: 'A corrida continua',
        body: 'Quem está na frente que se cuide.',
      ),
      HostLine(
        eyebrow: 'PLACAR',
        title: 'Olha esse placar!',
        body: 'Cada voto vale 100. Uma rodada boa muda tudo.',
      ),
    ],
    HostMoment.fimDeJogo: [
      HostLine(
        eyebrow: 'FIM DE JOGO',
        title: 'E assim termina {jogo}!',
        body: 'Obrigado pela companhia, turma. Jogamos outra?',
      ),
      HostLine(
        eyebrow: 'ENCERRAMENTO',
        title: 'Que partida foi essa!',
        body: 'Placar final na tela. Quem pede revanche?',
      ),
      HostLine(
        eyebrow: 'PÓDIO FINAL',
        title: 'Temos um vencedor!',
        body: 'Confiram o pódio: que noite foi essa?',
      ),
    ],
    HostMoment.despedida: [
      HostLine(
        eyebrow: 'ATÉ A PRÓXIMA',
        title: 'Luz na turma, sempre!',
        body: 'Eu fico por aqui. Vocês foram ótimos.',
      ),
      HostLine(
        eyebrow: 'FIM DE PROGRAMA',
        title: 'Obrigado, turma!',
        body: 'A frase acabou, mas a revanche está logo ali.',
      ),
    ],
  };
}

/// Clima da partida, escolhido antes de começar: muda o tom das
/// chamadas e o tipo de frase que a turma espera. Mesmo no clima
/// polêmico, a regra da casa é debate bobo e risada — sem ofensa,
/// sem alvo, sem constrangimento.
enum ClimaPartida {
  /// Leve para todas as idades: humor de família, zero constrangimento.
  familia,

  /// Opiniões bobas e debates absurdos, sempre com carinho.
  polemico,

  /// Um pouco de cada: o programa completo, para turma adulta leve.
  misto,
}

/// Quadros do programa: cada rodada é um desafio diferente, anunciado
/// pelo Turi como quadro de TV ("Agora o quadro: A Pior Desculpa!"),
/// com a regra ensinada em uma frase antes de escrever.
enum DesafioFrase {
  completarFrase,
  umaPalavraSo,
  piorDesculpa,
  tituloDeFilme,
  legenda,
  sloganAbsurdo,
  ultimaPalavra,
  responderComoPersonagem,
  opiniaoPolemica,
  letraInventada,
  bilheteDeGeladeira,
  mensagemQueNuncaMandaria,
}

/// Roteiros dos quadros e dos climas da partida.
///
/// A tela dispara, a cada rodada: [anuncioDoQuadro] na chamada em tela
/// cheia, [regraDoQuadro] no balão de ensino (uma frase), a escrita e
/// a votação das fases de [CompleteFraseLines], e o
/// [criterioDeVotacao] como lembrete na votação. Na rodada final,
/// troque o anúncio por [anuncioDaGrandeFinal].
abstract final class QuadrosDoPrograma {
  /// Nome de palco de cada quadro, como aparece no cartaz.
  static const nomeDoQuadro = <DesafioFrase, String>{
    DesafioFrase.completarFrase: 'Complete a Frase',
    DesafioFrase.umaPalavraSo: 'Uma Palavra Só',
    DesafioFrase.piorDesculpa: 'A Pior Desculpa',
    DesafioFrase.tituloDeFilme: 'Título de Filme',
    DesafioFrase.legenda: 'Legenda da Foto',
    DesafioFrase.sloganAbsurdo: 'Slogan Absurdo',
    DesafioFrase.ultimaPalavra: 'A Última Palavra',
    DesafioFrase.responderComoPersonagem: 'Responda Como Personagem',
    DesafioFrase.opiniaoPolemica: 'Opinião Polêmica',
    DesafioFrase.letraInventada: 'Letra Inventada',
    DesafioFrase.bilheteDeGeladeira: 'Bilhete de Geladeira',
    DesafioFrase.mensagemQueNuncaMandaria: 'Mensagem Que Nunca Mandaria',
  };

  /// Regra de cada quadro em uma frase: é o ensino que o Turi faz no
  /// balão logo depois de anunciar o quadro, antes de escrever.
  static const regraDoQuadro = <DesafioFrase, String>{
    DesafioFrase.completarFrase:
        'Eu dou o começo da frase e cada um escreve o final mais engraçado.',
    DesafioFrase.umaPalavraSo:
        'Responda com uma palavra só — uma! A mais certeira leva os votos.',
    DesafioFrase.piorDesculpa:
        'Inventem a desculpa mais furada possível para a situação da tela.',
    DesafioFrase.tituloDeFilme: 'Deem um título de filme para a situação: vale drama, comédia e terror de mentirinha.',
    DesafioFrase.legenda:
        'Escrevam a legenda perfeita para a cena, como quem posta a foto.',
    DesafioFrase.sloganAbsurdo:
        'Criem o slogan mais absurdo para vender o produto da tela.',
    DesafioFrase.ultimaPalavra:
        'A frase termina com vocês: a última palavra é a que fica na cabeça.',
    DesafioFrase.responderComoPersonagem: 'Respondam como o personagem da tela responderia, com a voz dele na cabeça.',
    DesafioFrase.opiniaoPolemica: 'Defendam a opinião mais boba com toda a convicção: debate de brincadeira, sem ofensa.',
    DesafioFrase.letraInventada: 'Inventem a continuação da letra da música como se fosse o refrão oficial.',
    DesafioFrase.bilheteDeGeladeira:
        'Escrevam o bilhete que ficaria grudado na geladeira da casa.',
    DesafioFrase.mensagemQueNuncaMandaria: 'Escrevam a mensagem que vocês digitariam… e apagariam antes de enviar.',
  };

  /// Critério de voto de cada quadro: lembrete curto para a votação,
  /// para a turma votar no espírito do quadro.
  static const criterioDeVotacao = <DesafioFrase, String>{
    DesafioFrase.completarFrase: 'Vote no final que mais te fez rir.',
    DesafioFrase.umaPalavraSo: 'Vote na palavra que disse tudo sozinha.',
    DesafioFrase.piorDesculpa: 'Vote na desculpa que ninguém acreditaria.',
    DesafioFrase.tituloDeFilme: 'Vote no filme que você pagaria para ver.',
    DesafioFrase.legenda: 'Vote na legenda que combina demais com a cena.',
    DesafioFrase.sloganAbsurdo:
        'Vote no slogan que venderia até guarda-chuva no deserto.',
    DesafioFrase.ultimaPalavra: 'Vote na última palavra que ficou ecoando.',
    DesafioFrase.responderComoPersonagem:
        'Vote em quem entrou de verdade no personagem.',
    DesafioFrase.opiniaoPolemica:
        'Vote na opinião boba defendida com mais convicção.',
    DesafioFrase.letraInventada: 'Vote no refrão que grudou na sua cabeça.',
    DesafioFrase.bilheteDeGeladeira:
        'Vote no bilhete que você deixaria na geladeira.',
    DesafioFrase.mensagemQueNuncaMandaria:
        'Vote na mensagem que era melhor ter apagado.',
  };

  /// Chamada de abertura de cada clima: o Turi avisa o tom da noite
  /// antes da primeira rodada, para ninguém ser pego de surpresa.
  static const aberturaDoClima = <ClimaPartida, List<HostLine>>{
    ClimaPartida.familia: [
      HostLine(
        eyebrow: 'CLIMA DA NOITE',
        title: 'Programa para a família toda!',
        body: 'Humor leve, frase boba e risada sem constrangimento. Valendo!',
      ),
      HostLine(
        eyebrow: 'CLIMA FAMÍLIA',
        title: 'Pode chamar todo mundo!',
        body: 'Hoje o absurdo é comportado — mas nem por isso menos engraçado.',
      ),
    ],
    ClimaPartida.polemico: [
      HostLine(
        eyebrow: 'CLIMA DA NOITE',
        title: 'Hoje tem debate bobo!',
        body: 'Opiniões absurdas defendidas com convicção — e zero ofensa, combinado?',
      ),
      HostLine(
        eyebrow: 'CLIMA POLÊMICO',
        title: 'Preparem as opiniões!',
        body: 'A polêmica aqui é de brincadeira: quem perde é só o argumento.',
      ),
    ],
    ClimaPartida.misto: [
      HostLine(
        eyebrow: 'CLIMA DA NOITE',
        title: 'Programa completo!',
        body: 'Um pouco de cada quadro: família, polêmica boba e absurdo puro.',
      ),
      HostLine(
        eyebrow: 'CLIMA MISTO',
        title: 'De tudo um pouco!',
        body: 'Cada rodada um quadro novo. A turma que se prepare!',
      ),
    ],
  };

  /// Lembrete de clima para balões no meio da partida (ex.: antes de
  /// um quadro de opinião no clima polêmico).
  static HostLine lembreteDoClima(ClimaPartida clima, {int seed = 0}) {
    final variants = switch (clima) {
      ClimaPartida.familia => const [
        HostLine(
          eyebrow: 'CLIMA FAMÍLIA',
          title: 'Leve e engraçado',
          body: 'Absurdo liberado, constrangimento não. Caprichem no final!',
        ),
        HostLine(
          eyebrow: 'REGRA DA CASA',
          title: 'Risada para todo mundo',
          body: 'Se a vó entender e rir, é voto certo.',
        ),
      ],
      ClimaPartida.polemico => const [
        HostLine(
          eyebrow: 'CLIMA POLÊMICO',
          title: 'Debate bobo, coração leve',
          body: 'Defenda o absurdo sem atacar ninguém. O alvo é a risada.',
        ),
        HostLine(
          eyebrow: 'REGRA DA CASA',
          title: 'Polêmica de brincadeira',
          body: 'Opinião forte, ofensa nenhuma. Combinado, turma?',
        ),
      ],
      ClimaPartida.misto => const [
        HostLine(
          eyebrow: 'CLIMA MISTO',
          title: 'Vale quase tudo',
          body: 'Só não vale ofender nem constranger. O resto é palco!',
        ),
        HostLine(
          eyebrow: 'REGRA DA CASA',
          title: 'Absurdo sim, alvo não',
          body: 'A graça é a frase, nunca uma pessoa da turma.',
        ),
      ],
    };
    return variants[seed.abs() % variants.length];
  }

  static HostLine aberturaParaClima(ClimaPartida clima, {int seed = 0}) {
    final variants = aberturaDoClima[clima]!;
    return variants[seed.abs() % variants.length];
  }

  /// Anúncio do quadro da rodada, girado por [seed] e com um toque do
  /// clima quando ele muda o tom (polêmico/misto). A regra de uma frase
  /// vai no corpo, então a chamada já ensina antes de escrever.
  static HostLine anuncioDoQuadro(
    DesafioFrase desafio, {
    int seed = 0,
    ClimaPartida clima = ClimaPartida.misto,
    int? round,
    int? totalRounds,
  }) {
    final nome = nomeDoQuadro[desafio]!;
    final regra = regraDoQuadro[desafio]!;
    final chamadas = _chamadasDoQuadro[desafio]!;
    final chamada = chamadas[seed.abs() % chamadas.length];
    final eyebrow = round == null
        ? 'AGORA O QUADRO'
        : 'QUADRO DA RODADA $round${totalRounds == null ? '' : ' DE $totalRounds'}';
    final toqueDoClima = switch ((clima, desafio)) {
      (ClimaPartida.polemico, DesafioFrase.opiniaoPolemica) =>
        ' Debate bobo, sem ofensa!',
      (ClimaPartida.familia, _) => ' Leve para todo mundo!',
      _ => '',
    };
    return HostLine(
      eyebrow: eyebrow,
      title: chamada.replaceAll('{quadro}', nome),
      body: '$regra$toqueDoClima',
    );
  }

  static int anuncioVariantCount(DesafioFrase desafio) =>
      _chamadasDoQuadro[desafio]!.length;

  /// Anúncio da grande final: a rodada final é um quadro especial,
  /// valendo mais (pontos em dobro), anunciado com pompa de final.
  static HostLine anuncioDaGrandeFinal(
    DesafioFrase desafio, {
    int seed = 0,
    ClimaPartida clima = ClimaPartida.misto,
  }) {
    final nome = nomeDoQuadro[desafio]!;
    final regra = regraDoQuadro[desafio]!;
    const chamadas = [
      'A grande final: {quadro}!',
      'Finalíssima no quadro {quadro}!',
      'Última rodada, valendo o dobro: {quadro}!',
      'O quadro decisivo é {quadro}!',
    ];
    return HostLine(
      eyebrow: 'GRANDE FINAL · PONTOS EM DOBRO',
      title: chamadas[seed.abs() % chamadas.length].replaceAll(
        '{quadro}',
        nome,
      ),
      body: '$regra Tudo em dobro: é a chance da virada!',
    );
  }

  /// Chamadas de palco de cada quadro (o nome entra em `{quadro}`).
  static const _chamadasDoQuadro = <DesafioFrase, List<String>>{
    DesafioFrase.completarFrase: [
      'Agora o quadro: {quadro}!',
      'De volta ao clássico: {quadro}!',
      'Frase na parede: {quadro}!',
    ],
    DesafioFrase.umaPalavraSo: [
      'Agora o quadro: {quadro}!',
      'Uma palavra. Só uma. {quadro}!',
      'Quem resume melhor? {quadro}!',
    ],
    DesafioFrase.piorDesculpa: [
      'Agora o quadro: {quadro}!',
      'Preparem as desculpas mais furadas: {quadro}!',
      'Ninguém vai acreditar: {quadro}!',
    ],
    DesafioFrase.tituloDeFilme: [
      'Agora o quadro: {quadro}!',
      'Luz, câmera… {quadro}!',
      'Direto do cinema da turma: {quadro}!',
    ],
    DesafioFrase.legenda: [
      'Agora o quadro: {quadro}!',
      'A foto está pronta, falta a legenda: {quadro}!',
      'Quem posta melhor? {quadro}!',
    ],
    DesafioFrase.sloganAbsurdo: [
      'Agora o quadro: {quadro}!',
      'Vendam esse produto impossível: {quadro}!',
      'Publicidade de outro planeta: {quadro}!',
    ],
    DesafioFrase.ultimaPalavra: [
      'Agora o quadro: {quadro}!',
      'Quem fica com a última palavra? {quadro}!',
      'A frase termina com vocês: {quadro}!',
    ],
    DesafioFrase.responderComoPersonagem: [
      'Agora o quadro: {quadro}!',
      'Entrem no personagem: {quadro}!',
      'Quem imita melhor? {quadro}!',
    ],
    DesafioFrase.opiniaoPolemica: [
      'Agora o quadro: {quadro}!',
      'Debate bobo no ar: {quadro}!',
      'Defendam o indefensável: {quadro}!',
    ],
    DesafioFrase.letraInventada: [
      'Agora o quadro: {quadro}!',
      'Soltem o refrão inventado: {quadro}!',
      'Quem compõe o hit da noite? {quadro}!',
    ],
    DesafioFrase.bilheteDeGeladeira: [
      'Agora o quadro: {quadro}!',
      'Direto da porta da geladeira: {quadro}!',
      'Quem escreve o bilhete perfeito? {quadro}!',
    ],
    DesafioFrase.mensagemQueNuncaMandaria: [
      'Agora o quadro: {quadro}!',
      'Digita… e apaga: {quadro}!',
      'A mensagem proibida entra em cena: {quadro}!',
    ],
  };
}
