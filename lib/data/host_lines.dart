/// Roteiros do Turi, o apresentador da Turmora.
///
/// A Turmora funciona como um programa de TV: o Turi recebe a turma,
/// anuncia cada etapa, ensina a regra no momento certo, segura o
/// suspense antes da revelação e celebra o resultado — sempre em falas
/// curtas (uma ou duas frases), puláveis e sem roubar a decisão de
/// ninguém. Quem conduz é o apresentador; quem decide é o jogador.
///
/// Este arquivo é só texto e escolha de fala (sem Flutter), para poder
/// ser testado sozinho e reutilizado por qualquer tela. A camada visual
/// mora em `lib/ui/host_presenter.dart`.
///
/// Tom por família de jogo:
/// * [HostFamily.misterio] — sussurro de detetive, luz baixa;
/// * [HostFamily.auditorio] — programa de auditório, energia alta;
/// * [HostFamily.palco] — palco e improviso, corpo e ritmo;
/// * [HostFamily.papel] — caderno, lápis e corrida contra o relógio;
/// * [HostFamily.cartaz] — cartaz tipográfico, humor de frase pronta;
/// * [HostFamily.estrategia] — mesa de comando, decisões com peso;
/// * [HostFamily.solo] — companhia calma para jogar sozinho;
/// * [HostFamily.geral] — a voz padrão da casa.
library;

/// Família de estilo do jogo; muda tom, cor e adereço do apresentador.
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

/// Momento da apresentação. Cada momento tem falas próprias; a tela só
/// diz "agora é hora de votar" e o roteiro escolhe a frase.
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

/// Ponto recomendado de ligação do apresentador num jogo: em qual fase
/// chamar qual momento. É o mapa que a integração usa para ligar o Turi
/// nas telas internas de cada jogo sem inventar texto novo.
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

  /// Bordões oficiais. Curtos, repetíveis e sem clichê meio adulto.
  static const catchphrases = <String>[
    'Luz na turma!',
    'Quem decide é você.',
    'Segura essa emoção…',
    'Valendo!',
    'E a turma vai à loucura!',
  ];

  static const signature = 'Luz na turma!';
}

/// Roteiros e escolha de falas do apresentador.
abstract final class HostLines {
  /// Família de estilo de cada jogo do catálogo (slug do guia/adaptador).
  static const familyBySlug = <String, HostFamily>{
    'cidade-dorme': HostFamily.misterio,
    'infiltrado': HostFamily.misterio,
    'mansao-13': HostFamily.misterio,
    'dossie-vespera': HostFamily.misterio,
    'quiz-em-equipe': HostFamily.auditorio,
    'quiz-classico': HostFamily.auditorio,
    'perfil-secreto': HostFamily.auditorio,
    'duelo-de-pistas': HostFamily.auditorio,
    'mimica-relampago': HostFamily.palco,
    'contagem-silenciosa': HostFamily.palco,
    'sintonia': HostFamily.palco,
    'forca-cooperativa': HostFamily.papel,
    'stop-da-turma': HostFamily.papel,
    'desenho-relampago': HostFamily.papel,
    'telefone-desenhado': HostFamily.papel,
    'ultima-palavra': HostFamily.cartaz,
    'complete-a-frase': HostFamily.cartaz,
    'historia-em-cadeia': HostFamily.cartaz,
    'rastro-sombrio': HostFamily.estrategia,
    'territorios': HostFamily.estrategia,
    'imperio-urbano': HostFamily.estrategia,
    'grande-expedicao': HostFamily.estrategia,
    'conselho-de-ferro': HostFamily.estrategia,
    'linha-de-ruptura': HostFamily.estrategia,
    'cronicas-valedorn': HostFamily.solo,
    'memoria': HostFamily.solo,
    'demonstracao': HostFamily.auditorio,
  };

  static HostFamily familyForSlug(String? slug) =>
      familyBySlug[slug] ?? HostFamily.geral;

  /// Chamada de abertura própria de cada jogo: a frase que o Turi diz
  /// na vinheta, antes de a partida começar.
  static const openingHookBySlug = <String, String>{
    'cidade-dorme': 'A cidade apaga as luzes… e alguém aqui não é quem parece.',
    'ultima-palavra': 'Uma frase incompleta, várias cabeças perigosas.',
    'complete-a-frase': 'Uma frase incompleta, várias cabeças perigosas.',
    'sintonia': 'Sem combinar, sem piscar: pensem como uma turma só.',
    'duelo-de-pistas': 'Uma pista certeira vale mais que mil palpites.',
    'quiz-em-equipe': 'Sol contra Lua: quem acende primeiro, pontua.',
    'quiz-classico': 'Pergunta na tela, dedo no botão. Sem medo de errar.',
    'forca-cooperativa': 'A palavra está escondida. A turma, unida, revela.',
    'mimica-relampago': 'Sem falar uma palavra. O corpo conta a história.',
    'stop-da-turma': 'Letra sorteada, lápis na mão… e nada de enrolar!',
    'desenho-relampago': 'Desenhe rápido, palpite mais rápido ainda.',
    'telefone-desenhado': 'Um desenho passa de mão em mão e vira outra coisa.',
    'infiltrado': 'Todo mundo sabe a palavra. Menos uma pessoa. Descubram!',
    'contagem-silenciosa': 'Contem juntos, sem falar. O ritmo é o segredo.',
    'historia-em-cadeia': 'Cada um escreve um pedaço. O final, ninguém prevê.',
    'rastro-sombrio': 'Alguém foge pela cidade. O cerco está se fechando.',
    'territorios': 'Mapa aberto, fronteiras em disputa. Avancem com juízo.',
    'mansao-13': 'Treze cômodos, um mistério. Tragam suas melhores teorias.',
    'perfil-secreto': 'Pistas na mesa: quem é a figura escondida?',
    'imperio-urbano': 'Comprem, construam, negociem. A cidade é de vocês.',
    'grande-expedicao': 'A trilha é longa e a turma vai junta até o fim.',
    'cronicas-valedorn': 'Valedorn chama. Sua história começa agora.',
    'memoria': 'Olhos atentos: cada carta virada conta uma história.',
    'dossie-vespera': 'Um dossiê, vários suspeitos. Leiam nas entrelinhas.',
    'linha-de-ruptura': 'Recursos curtos, decisões grandes. Segurem a linha.',
    'conselho-de-ferro': 'O conselho se reúne. Cada voto muda o reino.',
    'demonstracao': 'Um teste rápido para ver todo mundo conectado.',
  };

  /// Pontos recomendados de ligação por jogo, para a integração chamar
  /// a API pública do apresentador nas fases certas de cada tela.
  static const recommendedCuesBySlug = <String, List<HostCue>>{
    'cidade-dorme': [
      HostCue(HostMoment.regra, 'ao revelar o papel secreto de cada um'),
      HostCue(HostMoment.suspense, 'antes de anunciar quem saiu à noite'),
      HostCue(HostMoment.votacao, 'ao abrir a votação da manhã'),
      HostCue(HostMoment.revelacao, 'ao revelar o papel do eliminado'),
      HostCue(HostMoment.celebracao, 'na vitória da cidade ou dos ladrões'),
    ],
    'ultima-palavra': [
      HostCue(HostMoment.regra, 'na primeira frase, antes de escrever'),
      HostCue(HostMoment.votacao, 'ao mostrar as respostas anônimas'),
      HostCue(HostMoment.ultimaRodada, 'na rodada de pontos em dobro'),
      HostCue(HostMoment.placar, 'entre rodadas, com o placar de auditório'),
      HostCue(HostMoment.celebracao, 'ao anunciar a resposta vencedora'),
    ],
    'sintonia': [
      HostCue(HostMoment.regra, 'antes da primeira pergunta'),
      HostCue(HostMoment.suspense, 'antes de revelar as escolhas juntas'),
      HostCue(HostMoment.celebracao, 'quando o grupo entra em sintonia'),
      HostCue(HostMoment.placar, 'no placar cooperativo final'),
    ],
    'duelo-de-pistas': [
      HostCue(HostMoment.suaVez, 'ao passar a vez de dar a pista'),
      HostCue(HostMoment.suspense, 'no último palpite de alguém'),
      HostCue(HostMoment.placar, 'entre rodadas'),
    ],
    'quiz-em-equipe': [
      HostCue(HostMoment.regra, 'antes da primeira pergunta'),
      HostCue(HostMoment.suspense, 'antes de revelar a resposta certa'),
      HostCue(HostMoment.ultimaRodada, 'na última pergunta'),
      HostCue(HostMoment.placar, 'no placar Sol x Lua entre perguntas'),
      HostCue(HostMoment.celebracao, 'na equipe vencedora'),
    ],
    'quiz-classico': [
      HostCue(HostMoment.suspense, 'antes de revelar a resposta certa'),
      HostCue(HostMoment.ultimaRodada, 'na última pergunta'),
      HostCue(HostMoment.placar, 'entre perguntas'),
      HostCue(HostMoment.celebracao, 'no campeão do quiz'),
    ],
    'forca-cooperativa': [
      HostCue(HostMoment.regra, 'antes da primeira letra'),
      HostCue(HostMoment.suspense, 'com uma vida restante'),
      HostCue(HostMoment.celebracao, 'ao completar a palavra'),
    ],
    'mimica-relampago': [
      HostCue(HostMoment.suaVez, 'ao chamar quem vai mimicar'),
      HostCue(HostMoment.regra, 'antes da primeira mímica'),
      HostCue(HostMoment.placar, 'entre rodadas'),
      HostCue(HostMoment.celebracao, 'no fim da partida'),
    ],
    'stop-da-turma': [
      HostCue(HostMoment.comecou, 'ao sortear a letra'),
      HostCue(HostMoment.votacao, 'na conferência das respostas'),
      HostCue(HostMoment.ultimaRodada, 'na última letra'),
      HostCue(HostMoment.placar, 'entre rodadas'),
    ],
    'desenho-relampago': [
      HostCue(HostMoment.suaVez, 'ao chamar quem vai desenhar'),
      HostCue(HostMoment.suspense, 'nos segundos finais do desenho'),
      HostCue(HostMoment.placar, 'entre rodadas'),
    ],
    'telefone-desenhado': [
      HostCue(HostMoment.regra, 'antes do primeiro desenho'),
      HostCue(HostMoment.revelacao, 'ao revelar a cadeia completa'),
      HostCue(HostMoment.celebracao, 'no desenho mais transformado'),
    ],
    'infiltrado': [
      HostCue(HostMoment.regra, 'ao mostrar a palavra (ou a falta dela)'),
      HostCue(HostMoment.votacao, 'ao abrir a votação do infiltrado'),
      HostCue(HostMoment.suspense, 'antes de revelar quem era o infiltrado'),
      HostCue(HostMoment.revelacao, 'na revelação final'),
    ],
    'contagem-silenciosa': [
      HostCue(HostMoment.regra, 'antes de começar a contar'),
      HostCue(HostMoment.suspense, 'perto do número final'),
      HostCue(HostMoment.celebracao, 'ao fechar a contagem sem colisão'),
    ],
    'historia-em-cadeia': [
      HostCue(HostMoment.suaVez, 'ao passar a história para o próximo'),
      HostCue(HostMoment.revelacao, 'na leitura da história completa'),
      HostCue(HostMoment.celebracao, 'no encerramento da história'),
    ],
    'rastro-sombrio': [
      HostCue(HostMoment.regra, 'ao explicar os movimentos secretos'),
      HostCue(HostMoment.suspense, 'nas revelações periódicas do fugitivo'),
      HostCue(HostMoment.ultimaRodada, 'nos movimentos finais do cerco'),
      HostCue(HostMoment.celebracao, 'na captura ou na fuga'),
    ],
    'territorios': [
      HostCue(HostMoment.suaVez, 'ao passar o turno'),
      HostCue(HostMoment.suspense, 'antes de resolver um ataque decisivo'),
      HostCue(HostMoment.placar, 'no mapa de forças entre rodadas'),
      HostCue(HostMoment.celebracao, 'no domínio final'),
    ],
    'mansao-13': [
      HostCue(HostMoment.regra, 'ao distribuir as primeiras pistas'),
      HostCue(HostMoment.suspense, 'antes de uma acusação formal'),
      HostCue(HostMoment.revelacao, 'na solução do mistério'),
      HostCue(HostMoment.celebracao, 'para quem desvendou a mansão'),
    ],
    'perfil-secreto': [
      HostCue(HostMoment.suspense, 'antes de abrir a pista decisiva'),
      HostCue(HostMoment.celebracao, 'ao acertar a figura secreta'),
      HostCue(HostMoment.placar, 'entre perfis'),
    ],
    'imperio-urbano': [
      HostCue(HostMoment.suaVez, 'ao passar o turno de negócios'),
      HostCue(HostMoment.suspense, 'antes de fechar um leilão ou compra'),
      HostCue(HostMoment.placar, 'no patrimônio entre rodadas'),
      HostCue(HostMoment.celebracao, 'no maior império da noite'),
    ],
    'grande-expedicao': [
      HostCue(HostMoment.regra, 'antes de sair do acampamento'),
      HostCue(HostMoment.suspense, 'num evento de trilha decisivo'),
      HostCue(HostMoment.celebracao, 'ao chegar ao destino'),
    ],
    'cronicas-valedorn': [
      HostCue(HostMoment.regra, 'na primeira escolha da aventura'),
      HostCue(HostMoment.suspense, 'antes de uma consequência grande'),
      HostCue(HostMoment.celebracao, 'ao fechar um capítulo'),
    ],
    'memoria': [
      HostCue(HostMoment.regra, 'antes de virar a primeira carta'),
      HostCue(HostMoment.suspense, 'no último par da mesa'),
      HostCue(HostMoment.celebracao, 'ao limpar o tabuleiro'),
    ],
    'dossie-vespera': [
      HostCue(HostMoment.regra, 'ao abrir o primeiro documento'),
      HostCue(HostMoment.suspense, 'antes de apontar um suspeito'),
      HostCue(HostMoment.revelacao, 'na verdade do dossiê'),
    ],
    'linha-de-ruptura': [
      HostCue(HostMoment.regra, 'antes da primeira decisão de recursos'),
      HostCue(HostMoment.suspense, 'quando um indicador entra no vermelho'),
      HostCue(HostMoment.ultimaRodada, 'no ciclo final'),
      HostCue(HostMoment.celebracao, 'ao atravessar a crise'),
    ],
    'conselho-de-ferro': [
      HostCue(HostMoment.votacao, 'ao abrir uma votação do conselho'),
      HostCue(HostMoment.suspense, 'antes de contar os votos'),
      HostCue(HostMoment.placar, 'na influência entre sessões'),
      HostCue(HostMoment.celebracao, 'na decisão que muda o reino'),
    ],
  };

  static List<HostCue> recommendedCuesFor(String? slug) =>
      recommendedCuesBySlug[slug] ?? const [];

  /// Fala para um momento, no tom da família.
  ///
  /// [seed] gira entre as variantes da mesma fala (a camada visual passa
  /// um contador de sessão, para a turma não ouvir sempre a mesma frase).
  /// Marcadores aceitos nos textos: `{jogo}`, `{nome}`, `{rodada}` e
  /// `{total}` — sem valor, caem para um padrão natural.
  static HostLine forMoment(
    HostMoment moment, {
    HostFamily family = HostFamily.geral,
    int seed = 0,
    String? gameTitle,
    String? playerName,
    int? round,
    int? totalRounds,
  }) {
    final variants =
        _familyLines[family]?[moment] ?? _baseLines[moment] ?? const [];
    final raw = variants.isEmpty
        ? const HostLine(eyebrow: 'TURMORA', title: 'Luz na turma!')
        : variants[seed.abs() % variants.length];
    String fill(String text) => text
        .replaceAll('{jogo}', gameTitle ?? 'o jogo')
        .replaceAll('{nome}', playerName ?? 'turma')
        .replaceAll('{rodada}', round?.toString() ?? 'final')
        .replaceAll('{total}', totalRounds?.toString() ?? '');
    return HostLine(
      eyebrow: fill(raw.eyebrow),
      title: fill(raw.title),
      body: raw.body == null ? null : fill(raw.body!),
    );
  }

  /// Fala da vinheta de abertura de um jogo específico.
  static HostLine openingFor({
    String? slug,
    required String gameTitle,
    int seed = 0,
    bool returning = false,
  }) {
    final family = familyForSlug(slug);
    final hook = openingHookBySlug[slug];
    if (returning) {
      return HostLine(
        eyebrow: 'DE VOLTA AO PROGRAMA',
        title: gameTitle,
        body: hook ?? 'A turma pediu bis. Quem decide é você.',
      );
    }
    final base = forMoment(
      HostMoment.abertura,
      family: family,
      seed: seed,
      gameTitle: gameTitle,
    );
    return HostLine(
      eyebrow: base.eyebrow,
      title: gameTitle,
      body: hook ?? base.body,
    );
  }

  /// Dica de regra no momento certo, ligada ao guia do jogo: a tela
  /// passa a dica/objetivo do guia e o Turi apresenta sem virar manual.
  static HostLine ruleTip({
    required String tip,
    HostFamily family = HostFamily.geral,
    int seed = 0,
  }) {
    final intro = forMoment(HostMoment.regra, family: family, seed: seed);
    return HostLine(eyebrow: intro.eyebrow, title: intro.title, body: tip);
  }

  /// Falas padrão da casa, por momento (3 variantes nos momentos que
  /// mais se repetem, para a apresentação não ficar mecânica).
  static const _baseLines = <HostMoment, List<HostLine>>{
    HostMoment.boasVindas: [
      HostLine(
        eyebrow: 'BEM-VINDA, TURMA',
        title: 'Luz na turma!',
        body: 'Eu sou o Turi e conduzo a noite. Vocês escolhem o jogo — e decidem tudo.',
      ),
      HostLine(
        eyebrow: 'NO AR',
        title: 'Que bom ver vocês!',
        body: 'Escolham um jogo do catálogo e eu cuido das chamadas.',
      ),
      HostLine(
        eyebrow: 'PROGRAMA DA NOITE',
        title: 'A turma chegou!',
        body: 'Cada jogo tem seu palco. Toque num pôster para começar.',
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
        body: 'Enquanto isso, combinem quem vai ser o alvo das brincadeiras.',
      ),
      HostLine(
        eyebrow: 'AQUECIMENTO',
        title: 'Segura essa emoção…',
        body: 'Quando todos confirmarem presença, eu chamo o começo.',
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
        body: 'Celulares na mão, olhos na tela: já vai começar.',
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
        body: 'A primeira etapa já está na tela de cada um.',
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
        body: 'É simples: eu anuncio, vocês decidem.',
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
    ],
    HostMoment.votacao: [
      HostLine(
        eyebrow: 'HORA DE VOTAR',
        title: 'Hora de votar!',
        body: 'Cada um no próprio celular. Sem espiar o vizinho.',
      ),
      HostLine(
        eyebrow: 'VOTAÇÃO ABERTA',
        title: 'Quem leva essa?',
        body: 'Escolham com o coração — e com a cabeça também.',
      ),
      HostLine(
        eyebrow: 'DECISÃO DA TURMA',
        title: 'Votem!',
        body: 'O resultado aparece quando todo mundo decidir.',
      ),
    ],
    HostMoment.ultimaRodada: [
      HostLine(
        eyebrow: 'ÚLTIMA RODADA',
        title: 'Última rodada!',
        body: 'É agora ou nunca: caprichem na decisão.',
      ),
      HostLine(
        eyebrow: 'RETA FINAL',
        title: 'Rodada {rodada} de {total}: a última!',
        body: 'Quem estava guardando a melhor jogada, a hora é essa.',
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
        body: 'Comentem, riam, e preparem a próxima.',
      ),
    ],
    HostMoment.celebracao: [
      HostLine(
        eyebrow: 'TEMOS UM DESTAQUE',
        title: 'E a turma vai à loucura!',
        body: 'Palmas para {nome}!',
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
        eyebrow: 'PLACAR',
        title: 'Como está a disputa?',
        body: 'Olhem o placar: ainda dá para virar.',
      ),
      HostLine(
        eyebrow: 'DE OLHO NO PLACAR',
        title: 'A corrida continua',
        body: 'Quem está na frente que se cuide.',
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
    ],
    HostMoment.despedida: [
      HostLine(
        eyebrow: 'ATÉ A PRÓXIMA',
        title: 'Luz na turma, sempre!',
        body: 'Eu fico por aqui. Vocês foram ótimos.',
      ),
    ],
  };

  /// Variações de tom por família nos momentos de maior identidade.
  /// Momento sem variação própria cai para a fala padrão da casa.
  static const _familyLines = <HostFamily, Map<HostMoment, List<HostLine>>>{
    HostFamily.misterio: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'LUZ BAIXA, TURMA',
          title: '{jogo}',
          body: 'Falando baixinho: nem todo mundo aqui é confiável.',
        ),
      ],
      HostMoment.votacao: [
        HostLine(
          eyebrow: 'A CIDADE DECIDE',
          title: 'Hora de votar…',
          body: 'Apontem com cuidado. Acusação errada também conta história.',
        ),
      ],
      HostMoment.suspense: [
        HostLine(
          eyebrow: 'SILÊNCIO NA CIDADE',
          title: 'Quem foi dessa vez?…',
          body: 'Segura essa emoção. A verdade aparece já.',
        ),
      ],
      HostMoment.celebracao: [
        HostLine(
          eyebrow: 'MISTÉRIO RESOLVIDO',
          title: 'A verdade veio à tona!',
          body: 'Palmas contidas para {nome}. Caso encerrado — por hoje.',
        ),
      ],
      HostMoment.regra: [
        HostLine(
          eyebrow: 'PISTA DO TURI',
          title: 'Observe antes de acusar',
          body: 'Quem muda de história entre votações merece atenção.',
        ),
      ],
    },
    HostFamily.auditorio: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'DIRETO DO ESTÚDIO',
          title: '{jogo}',
          body: 'Auditório animado, dedo no botão: valendo!',
        ),
      ],
      HostMoment.votacao: [
        HostLine(
          eyebrow: 'O AUDITÓRIO DECIDE',
          title: 'Hora de votar!',
          body: 'Sem combinar com o vizinho de poltrona!',
        ),
      ],
      HostMoment.suspense: [
        HostLine(
          eyebrow: 'E A RESPOSTA É…',
          title: 'Segura essa emoção…',
          body: 'O estúdio inteiro prendeu a respiração.',
        ),
      ],
      HostMoment.celebracao: [
        HostLine(
          eyebrow: 'CAMPEÃO DO ESTÚDIO',
          title: 'E a turma vai à loucura!',
          body: 'Confete para {nome}! Que desempenho!',
        ),
      ],
      HostMoment.placar: [
        HostLine(
          eyebrow: 'PLACAR DO ESTÚDIO',
          title: 'Olha esse placar!',
          body: 'A liderança pode mudar na próxima pergunta.',
        ),
      ],
    },
    HostFamily.palco: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'ABREM-SE AS CORTINAS',
          title: '{jogo}',
          body: 'Corpo solto, vergonha guardada na plateia.',
        ),
      ],
      HostMoment.suaVez: [
        HostLine(
          eyebrow: 'ENTRA EM CENA',
          title: '{nome}, o palco é seu!',
          body: 'Sem falar: só gesto, ritmo e coragem.',
        ),
      ],
      HostMoment.celebracao: [
        HostLine(
          eyebrow: 'OVACIONADO',
          title: 'Que atuação, {nome}!',
          body: 'A plateia pede bis!',
        ),
      ],
    },
    HostFamily.papel: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'LÁPIS NA MÃO',
          title: '{jogo}',
          body: 'Papel, pressa e aquela letra que nunca ajuda.',
        ),
      ],
      HostMoment.comecou: [
        HostLine(
          eyebrow: 'VALENDO',
          title: 'Escrevam!',
          body: 'Contra o relógio: pensou, escreveu.',
        ),
      ],
      HostMoment.votacao: [
        HostLine(
          eyebrow: 'CONFERÊNCIA',
          title: 'Hora de conferir!',
          body: 'Resposta repetida vale menos. Quem caprichou?',
        ),
      ],
    },
    HostFamily.cartaz: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'FRASE NA PAREDE',
          title: '{jogo}',
          body: 'Cartaz grande, ideia maior ainda. Soltem a imaginação!',
        ),
      ],
      HostMoment.votacao: [
        HostLine(
          eyebrow: 'A TURMA ESCOLHE',
          title: 'Qual frase leva?',
          body: 'Votem na que fez vocês rirem de verdade.',
        ),
      ],
      HostMoment.celebracao: [
        HostLine(
          eyebrow: 'FRASE CAMPEÃ',
          title: 'Essa vai para a parede!',
          body: 'Autoria de {nome}. Palmas!',
        ),
      ],
    },
    HostFamily.estrategia: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'MESA DE COMANDO',
          title: '{jogo}',
          body: 'Cada decisão pesa. Pensem dois passos à frente.',
        ),
      ],
      HostMoment.suaVez: [
        HostLine(
          eyebrow: 'SEU TURNO',
          title: 'Comando com você, {nome}',
          body: 'A turma observa. Faça valer o turno.',
        ),
      ],
      HostMoment.suspense: [
        HostLine(
          eyebrow: 'MOVIMENTO DECISIVO',
          title: 'Segura essa emoção…',
          body: 'O mapa vai mudar depois dessa.',
        ),
      ],
      HostMoment.placar: [
        HostLine(
          eyebrow: 'MAPA DE FORÇAS',
          title: 'Quem manda no tabuleiro?',
          body: 'Alianças de hoje, rivais de amanhã.',
        ),
      ],
    },
    HostFamily.solo: {
      HostMoment.abertura: [
        HostLine(
          eyebrow: 'SÓ VOCÊ E A HISTÓRIA',
          title: '{jogo}',
          body: 'Eu acompanho daqui, sem pressa. Quem decide é você.',
        ),
      ],
      HostMoment.regra: [
        HostLine(
          eyebrow: 'DICA DO TURI',
          title: 'Sem pressa',
          body: 'Leia, pense e escolha no seu ritmo.',
        ),
      ],
      HostMoment.celebracao: [
        HostLine(
          eyebrow: 'MUITO BEM',
          title: 'Que jornada, {nome}!',
          body: 'Isso merece um respiro — e talvez mais um capítulo.',
        ),
      ],
    },
  };
}
