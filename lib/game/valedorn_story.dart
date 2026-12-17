/// Crônicas de Valedorn — narrativa da campanha solo do Turmora.
///
/// Arco "A Brasa que Não Apaga": o Sino Maior de Valedorn, cujas badaladas
/// costuravam as estradas na névoa, calou há sete dias. Sem o sino, a névoa
/// de cinzas apaga caminhos — e, devagar, as memórias de quem os percorria.
/// Você atravessa cinco lugares levando a carta selada da Irmã Sálvia até a
/// Fortaleza do Eclipse, onde Aldric, o antigo sineiro, guarda a Brasa: o
/// coração incandescente do sino, roubado para queimar a névoa à força, ao
/// preço das lembranças de todo o reino.
///
/// Este arquivo é só narrativa e estado serializável: capítulos, elenco,
/// escolhas com consequências duradouras (flags, virtudes, aliados) e
/// finais. O combate balanceado (classes, golpe pesado telegrafado, esquiva
/// do Batedor, XP/nível, ouro/poções) continua na tela e entra na história
/// nos nós de combate, com contexto próprio por inimigo.
library;

/// Pontos de chamada para a frente de som: a tela emite estes cues nos
/// momentos certos; sem hook ligado, nada acontece. A frente de som pode
/// atribuir [valedornSoundHook] sem depender desta frente.
enum ValedornCue {
  scene,
  choice,
  combatStart,
  heavyTelegraph,
  victory,
  defeat,
  ending,
}

typedef ValedornSoundHook = void Function(ValedornCue cue, String nodeId);

/// Hook opcional de ambientação sonora (ver [ValedornCue]).
ValedornSoundHook? valedornSoundHook;

void emitValedornCue(ValedornCue cue, String nodeId) {
  try {
    valedornSoundHook?.call(cue, nodeId);
  } catch (_) {
    // Som nunca pode quebrar a história.
  }
}

enum ValedornNodeKind { choice, combat, ending }

/// Efeitos numéricos de uma escolha, aplicados pela tela sobre os recursos
/// do combate (vida/energia são limitadas aos máximos da classe).
class ValedornEffects {
  const ValedornEffects({
    this.gold = 0,
    this.potions = 0,
    this.heal = 0,
    this.energy = 0,
    this.xp = 0,
  });

  final int gold;
  final int potions;
  final int heal;
  final int energy;
  final int xp;

  bool get isEmpty =>
      gold == 0 && potions == 0 && heal == 0 && energy == 0 && xp == 0;

  /// Resumo curto e honesto do custo/benefício, exibido sob a escolha.
  String get summary {
    final parts = <String>[];
    if (heal > 0) parts.add('+$heal de vida');
    if (heal < 0) parts.add('$heal de vida');
    if (energy > 0) parts.add('+$energy de energia');
    if (energy < 0) parts.add('$energy de energia');
    if (potions > 0) parts.add(potions == 1 ? '+1 poção' : '+$potions poções');
    if (gold > 0) parts.add('+$gold moedas');
    if (gold < 0) parts.add('$gold moedas');
    if (xp > 0) parts.add('+$xp XP');
    return parts.join(' · ');
  }
}

class ValedornChoice {
  const ValedornChoice({
    required this.id,
    required this.label,
    required this.detail,
    required this.consequence,
    required this.next,
    this.effects = const ValedornEffects(),
    this.flags = const [],
    this.compaixao = 0,
    this.coragem = 0,
    this.astucia = 0,
    this.requiresFlag,
    this.lockedDetail,
  });

  final String id;
  final String label;

  /// Intenção da escolha, sem entregar o desfecho.
  final String detail;

  /// Texto mostrado logo depois de escolher — a consequência imediata.
  final String consequence;
  final String next;
  final ValedornEffects effects;

  /// Marcas duradouras: aliados, caminhos, reputação, segredos.
  final List<String> flags;
  final int compaixao;
  final int coragem;
  final int astucia;

  /// Se definido, a escolha só abre com esta flag (ex.: saber um nome).
  final String? requiresFlag;
  final String? lockedDetail;
}

class ValedornNode {
  const ValedornNode({
    required this.id,
    required this.chapter,
    required this.kind,
    required this.title,
    required this.place,
    required this.image,
    required this.text,
    this.speaker,
    this.choices = const [],
    this.enemyIndex,
    this.nextOnVictory,
  });

  final String id;

  /// 1 a 5.
  final int chapter;
  final ValedornNodeKind kind;
  final String title;
  final String place;

  /// Cena ilustrada do lugar (assets/images/valedorn/).
  final String image;
  final String text;

  /// Quem fala nesta cena, quando há diálogo em destaque.
  final String? speaker;
  final List<ValedornChoice> choices;

  /// Índice do inimigo balanceado da tela (nós de combate).
  final int? enemyIndex;
  final String? nextOnVictory;
}

/// Personagem recorrente do elenco.
class ValedornCharacter {
  const ValedornCharacter(this.name, this.role, this.voice);
  final String name;
  final String role;

  /// Uma fala típica — a voz própria de cada um.
  final String voice;
}

const valedornCast = <ValedornCharacter>[
  ValedornCharacter(
    'Mira Vell',
    'cartógrafa das estradas que mudam',
    'Mapa bom é o que admite que está errado. O meu erra com estilo.',
  ),
  ValedornCharacter(
    'Vess',
    'o Saqueador das Cinzas, ex-mensageiro',
    'Eu não roubo de gente. Roubo do que a névoa já levou.',
  ),
  ValedornCharacter(
    'Capitã Yara Brum',
    'patrulha da estrada',
    'Estrada sem lei vira névoa também. Só demora mais.',
  ),
  ValedornCharacter(
    'Irmã Sálvia',
    'guardiã da Cripta de Marfim',
    'Meu irmão não é um monstro. É um homem que cansou de se perder.',
  ),
  ValedornCharacter(
    'Tobin',
    'ferreiro e sineiro aposentado de Pedra-Sino',
    'Sino não se conserta com força, criança. Se conserta escutando.',
  ),
  ValedornCharacter(
    'Aldric, o Cavaleiro da Brasa',
    'antigo sineiro de Valedorn',
    'Queimo a névoa, nem que junto queimem os nomes das ruas.',
  ),
];

const _estrada = 'assets/images/valedorn/estrada-cinzas.webp';
const _bosque = 'assets/images/valedorn/bosque-sussurros.webp';
const _cripta = 'assets/images/valedorn/cripta-marfim.webp';
const _fortaleza = 'assets/images/valedorn/fortaleza-eclipse.webp';

/// Os cinco capítulos: estrada, bosque, vila (respiro sem combate), cripta
/// e fortaleza. Os quatro combates balanceados acontecem nos capítulos
/// 1, 2, 4 e 5; o capítulo 3 é conselho, oficina e reputação.
const valedornChapters = <String>[
  'A estrada que esquece',
  'O bosque que sussurra',
  'Pedra-Sino, a vila que espera',
  'A cripta de marfim',
  'A fortaleza do eclipse',
];

const valedornNodes = <String, ValedornNode>{
  // ---------------------------------------------------------- Capítulo 1
  'c1_abertura': ValedornNode(
    id: 'c1_abertura',
    chapter: 1,
    kind: ValedornNodeKind.choice,
    title: 'A estrada que esquece',
    place: 'Estrada de Valedorn',
    image: _estrada,
    speaker: 'Mira Vell, cartógrafa',
    text:
        'Há sete dias o Sino Maior calou, e a névoa de cinzas começou a '
        'apagar as estradas — primeiro as placas, depois os caminhos, por '
        'fim as lembranças de quem passava. Você leva a carta selada da '
        'Irmã Sálvia até a Fortaleza do Eclipse. Na curva, uma carroça '
        'virada: mapas espalhados na lama e uma jovem de lamparina tentando '
        'salvar o que a névoa ainda não levou.\n\n'
        '“Não pisa no mapa”, ela diz, sem olhar para cima. “É o único que '
        'ainda sabe onde fica o bosque. Ou sabia ontem.”',
    choices: [
      ValedornChoice(
        id: 'ajudar_mira',
        label: 'Ajudar Mira a erguer a carroça',
        detail:
            'Perde tempo e fôlego, ganha uma aliada que conhece os caminhos.',
        consequence:
            'Vocês erguem a carroça juntos. Mira amarra os mapas, olha a '
            'carta selada na sua mão e decide por você: “Fortaleza? Então '
            'eu vou junto. Alguém precisa desenhar o caminho de volta.”',
        next: 'c1_combate',
        effects: ValedornEffects(energy: -1),
        flags: ['mira_aliada', 'tem_aliados'],
        compaixao: 1,
      ),
      ValedornChoice(
        id: 'seguir_sino',
        label: 'Seguir o som que não vem',
        detail: 'A carta não pode esperar. A estrada recompensa quem não para.',
        consequence:
            'Você contorna a carroça. Mira não chama de volta — só anota '
            'algo no mapa. Adiante, entre carroças abandonadas, uma bolsa '
            'de moedas esquecida brilha na cinza.',
        next: 'c1_combate',
        effects: ValedornEffects(gold: 10),
        flags: ['mira_distante'],
        coragem: 1,
      ),
    ],
  ),
  'c1_combate': ValedornNode(
    id: 'c1_combate',
    chapter: 1,
    kind: ValedornNodeKind.combat,
    title: 'O Saqueador das Cinzas',
    place: 'Estrada de Valedorn',
    image: _estrada,
    speaker: 'Vess',
    text:
        'Um homem de capa cinzenta recolhe pertences das carroças vazias: '
        'um lenço, um retrato, um par de botas pequenas. Ele levanta a '
        'foice curta quando percebe você.\n\n'
        '“Eu não roubo de gente”, Vess rosna. “Roubo do que a névoa já '
        'levou. E essa carta aí... vale mais que tudo nesta estrada.”',
    enemyIndex: 0,
    nextOnVictory: 'c1_desfecho',
  ),
  'c1_desfecho': ValedornNode(
    id: 'c1_desfecho',
    chapter: 1,
    kind: ValedornNodeKind.choice,
    title: 'O que fazer com Vess',
    place: 'Estrada de Valedorn',
    image: _estrada,
    speaker: 'Capitã Yara Brum',
    text:
        'Vess cai de joelhos, a foice longe da mão. “Eu era mensageiro, '
        'igual a você”, ele cospe. “Até a névoa levar o caminho de casa. '
        'Se me deixar ir, ensino o atalho do bosque — o que não está em '
        'mapa nenhum.”\n\n'
        'Atrás de você, cascos: a Capitã Yara Brum e sua patrulha surgem '
        'da névoa. “Entrega ele para mim”, diz ela. “A estrada agradece. '
        'E paga.”',
    choices: [
      ValedornChoice(
        id: 'poupar_vess',
        label: 'Deixar Vess ir, em troca do atalho',
        detail: 'Misericórdia com preço: um aliado improvável e um caminho secreto.',
        consequence:
            'Vess desenha o atalho na cinza com a ponta da foice e some '
            'antes que Yara desmonte. Ela observa você por um longo '
            'momento. “Espero que saiba o que está fazendo, mensageiro.”',
        next: 'c2_abertura',
        effects: ValedornEffects(energy: 2),
        flags: ['vess_poupado', 'tem_aliados'],
        compaixao: 1,
        astucia: 1,
      ),
      ValedornChoice(
        id: 'entregar_vess',
        label: 'Entregar Vess à patrulha',
        detail: 'A lei da estrada, e a recompensa dela.',
        consequence:
            'Yara amarra Vess sem brutalidade e lhe entrega a recompensa. '
            '“Valedorn lembra quem mantém a estrada limpa”, diz ela. Vess, '
            'levado, murmura: “A névoa também lembra.”',
        next: 'c2_abertura',
        effects: ValedornEffects(gold: 15),
        flags: ['vess_entregue', 'yara_respeito'],
        coragem: 1,
      ),
    ],
  ),

  // ---------------------------------------------------------- Capítulo 2
  'c2_abertura': ValedornNode(
    id: 'c2_abertura',
    chapter: 2,
    kind: ValedornNodeKind.choice,
    title: 'O bosque que sussurra',
    place: 'Bosque dos Sussurros',
    image: _bosque,
    text:
        'No Bosque dos Sussurros, os galhos se movem sem vento e as folhas '
        'repetem nomes de quem já passou — alguns você reconhece, e isso é '
        'pior. A trilha se divide: de um lado, o rio de águas paradas; do '
        'outro, a mata fechada onde os sussurros ficam quase palavras.',
    choices: [
      ValedornChoice(
        id: 'seguir_sussurros',
        label: 'Escutar os sussurros e seguir a mata',
        detail: 'Quem escuta o bosque aprende o que ele guarda.',
        consequence:
            'Os sussurros contam de um lobo feito das estradas perdidas, '
            'que testa quem atravessa: não por fome, mas para saber se '
            'ainda há quem lembre o caminho. Você chega à clareira '
            'preparado.',
        next: 'c2_combate',
        effects: ValedornEffects(energy: 2, xp: 10),
        flags: ['ouviu_bosque'],
        astucia: 1,
      ),
      ValedornChoice(
        id: 'atravessar_rio',
        label: 'Atravessar o rio de águas paradas',
        detail: 'Mais rápido e mais frio. O bosque cobra em fôlego.',
        consequence:
            'A água gelada morde até os ossos, mas você cruza antes que a '
            'névoa feche a trilha. Na margem, olhos de vidro se abrem '
            'entre as árvores.',
        next: 'c2_combate',
        effects: ValedornEffects(heal: -8, gold: 8),
        flags: ['cruzou_rio'],
        coragem: 1,
      ),
    ],
  ),
  'c2_combate': ValedornNode(
    id: 'c2_combate',
    chapter: 2,
    kind: ValedornNodeKind.combat,
    title: 'O Lobo de Vidro',
    place: 'Bosque dos Sussurros',
    image: _bosque,
    text:
        'O Lobo de Vidro é maior que um cavalo e transparente como gelo '
        'de rio: dentro dele, estradas em miniatura brilham e se apagam. '
        'Ele não rosna. Ele espera — como quem guarda uma porta e quer '
        'saber se você merece passar.',
    enemyIndex: 1,
    nextOnVictory: 'c2_desfecho',
  ),
  'c2_desfecho': ValedornNode(
    id: 'c2_desfecho',
    chapter: 2,
    kind: ValedornNodeKind.choice,
    title: 'Vidro no chão da clareira',
    place: 'Bosque dos Sussurros',
    image: _bosque,
    text:
        'O lobo se desfaz em cacos que tilintam como sinos pequenos. Num '
        'deles, por um instante, você vê Pedra-Sino: a vila adiante, com '
        'gente esperando notícias que não chegam há sete dias. A noite cai '
        'sobre o bosque, e os sussurros, pela primeira vez, soam cansados.',
    choices: [
      ValedornChoice(
        id: 'acampar_bosque',
        label: 'Acampar e cuidar das feridas',
        detail: 'Descanso de verdade, sob as árvores que guardam nomes.',
        consequence:
            'Você dorme ouvindo os nomes nas folhas — e acorda lembrando '
            'de todos. O corpo agradece; a estrada, pela manhã, está onde '
            'deveria estar.',
        next: 'c3_abertura',
        effects: ValedornEffects(heal: 18),
        flags: ['descansou_bosque'],
        compaixao: 1,
      ),
      ValedornChoice(
        id: 'seguir_uivo',
        label: 'Seguir o último uivo, sem parar',
        detail: 'A vila espera. Chegar antes da névoa vale o cansaço.',
        consequence:
            'Você caminha a noite inteira guiado pelo tilintar dos cacos '
            'no bolso. Ao amanhecer, Pedra-Sino surge — e alguém na torre '
            'já viu você chegando.',
        next: 'c3_abertura',
        effects: ValedornEffects(xp: 15, gold: 6),
        flags: ['chegou_cedo'],
        coragem: 1,
      ),
    ],
  ),

  // ---------------------------------------------------------- Capítulo 3
  'c3_abertura': ValedornNode(
    id: 'c3_abertura',
    chapter: 3,
    kind: ValedornNodeKind.choice,
    title: 'Pedra-Sino, a vila que espera',
    place: 'Vila de Pedra-Sino',
    image: _estrada,
    speaker: 'Irmã Sálvia',
    text:
        'Pedra-Sino vive à sombra da torre muda. Na praça, o conselho da '
        'vila cerca você: querem saber da carta, da estrada, do sino. '
        'Entre eles, uma mulher de véu marfim observa em silêncio — a '
        'Irmã Sálvia, guardiã da cripta, autora da carta que você carrega.\n\n'
        '“A carta é para meu irmão”, ela diz baixo, só para você. “O que '
        'está nela pode salvar Valedorn ou partir esta vila ao meio. '
        'Escolha bem o que conta.”',
    choices: [
      ValedornChoice(
        id: 'revelar_carta',
        label: 'Contar a verdade ao conselho',
        detail: 'A vila merece saber: Aldric roubou a Brasa do sino.',
        consequence:
            'O silêncio na praça é pesado, mas ninguém foge. “Então a '
            'gente se prepara”, diz o ferreiro Tobin. “E quem for até a '
            'fortaleza não vai sozinho.” A vila inteira vira aliada.',
        next: 'c3_oficina',
        effects: ValedornEffects(potions: 1),
        flags: ['vila_aliada', 'tem_aliados', 'verdade_revelada'],
        coragem: 1,
        compaixao: 1,
      ),
      ValedornChoice(
        id: 'guardar_segredo',
        label: 'Guardar o segredo de Sálvia',
        detail: 'Proteger a vila do pânico — e Sálvia, da vergonha.',
        consequence:
            'Você fala de estradas e névoa, nada de irmãos. Depois, '
            'Sálvia aperta sua mão: “Você carregou meu segredo como '
            'carrega a carta. Na cripta, isso será lembrado.”',
        next: 'c3_oficina',
        effects: ValedornEffects(xp: 15),
        flags: ['segredo_guardado', 'salvia_confianca'],
        astucia: 1,
        compaixao: 1,
      ),
    ],
  ),
  'c3_oficina': ValedornNode(
    id: 'c3_oficina',
    chapter: 3,
    kind: ValedornNodeKind.choice,
    title: 'A oficina de Tobin',
    place: 'Vila de Pedra-Sino',
    image: _estrada,
    speaker: 'Tobin, sineiro aposentado',
    text:
        'Tobin, o ferreiro que um dia afinou o Sino Maior, examina sua '
        'arma e balança a cabeça. “Posso reforçar isso aí. Mas antes: a '
        'roda do moinho quebrou e a vila está sem farinha. Minhas mãos '
        'são umas só, criança. Você escolhe onde elas trabalham hoje.”\n\n'
        'Ele baixa a voz: “E quem ajuda a vila, a vila ajuda de volta. '
        'Inclusive com o nome do Guardião da cripta, que eu ainda lembro.”',
    choices: [
      ValedornChoice(
        id: 'ajudar_vila',
        label: 'Ajudar a consertar a roda do moinho',
        detail: 'Trabalho braçal hoje; o nome do Guardião e a gratidão da vila amanhã.',
        consequence:
            'Ao entardecer a roda gira e a praça cheira a pão. Tobin '
            'sussurra o nome antigo do Guardião Oco no seu ouvido: '
            '“Ele não reconhece os vivos. Mas reconhece quem o chamava '
            'pelo nome.”',
        next: 'c4_abertura',
        effects: ValedornEffects(heal: 10),
        flags: ['nome_guardiao', 'vila_grata'],
        compaixao: 1,
      ),
      ValedornChoice(
        id: 'equipar_se',
        label: 'Pedir o reforço e as poções de Tobin',
        detail: 'A fortaleza não perdoa despreparo. A vila que espere.',
        consequence:
            'Tobin reforça sua arma em silêncio e enche sua bolsa de '
            'poções. “Que te sirva melhor do que serviu a Aldric”, ele '
            'diz, sem olhar para você.',
        next: 'c4_abertura',
        effects: ValedornEffects(potions: 2, gold: -10),
        flags: ['equipado_tobin'],
        astucia: 1,
      ),
    ],
  ),

  // ---------------------------------------------------------- Capítulo 4
  'c4_abertura': ValedornNode(
    id: 'c4_abertura',
    chapter: 4,
    kind: ValedornNodeKind.choice,
    title: 'A cripta de marfim',
    place: 'Cripta de Marfim',
    image: _cripta,
    speaker: 'Irmã Sálvia',
    text:
        'Sob a vila, a Cripta de Marfim guarda os sineiros de Valedorn — '
        'e a passagem antiga até a fortaleza. Sálvia acende as velas uma '
        'a uma. “O Guardião Oco vigia a porta. Ele foi o primeiro sineiro; '
        'hoje é só a armadura e o dever.”\n\n'
        'No fundo do salão, uma figura de marfim se ergue, lança em '
        'punho, olhos vazios voltados para você.',
    choices: [
      ValedornChoice(
        id: 'pronunciar_nome',
        label: 'Chamar o Guardião pelo nome antigo',
        detail: 'O nome que Tobin guardava. A armadura talvez ainda escute.',
        consequence:
            'Você pronuncia o nome e o salão inteiro prende o fôlego. A '
            'lança hesita — por um instante, há alguém dentro da armadura. '
            'Depois o dever vence, mas você entra na luta com a guarda dele aberta.',
        next: 'c4_combate',
        effects: ValedornEffects(energy: 3),
        flags: ['nome_usado'],
        astucia: 1,
        compaixao: 1,
        requiresFlag: 'nome_guardiao',
        lockedDetail: 'Você não sabe o nome antigo do Guardião.',
      ),
      ValedornChoice(
        id: 'ler_inscricoes',
        label: 'Ler as inscrições dos sineiros',
        detail: 'As paredes contam como os antigos passavam.',
        consequence:
            'As inscrições falam de paciência: o Guardião golpeia em '
            'ritmo de sino, sempre no mesmo compasso. Você memoriza o '
            'ritmo antes de avançar.',
        next: 'c4_combate',
        effects: ValedornEffects(xp: 15),
        flags: ['leu_inscricoes'],
        astucia: 1,
      ),
      ValedornChoice(
        id: 'avancar_frente',
        label: 'Avançar de frente, sem rodeios',
        detail: 'Sálvia assiste. Que ela veja coragem, não hesitação.',
        consequence:
            'Você atravessa o salão de cabeça erguida. Atrás, Sálvia '
            'murmura uma prece antiga — e, de algum modo, suas pernas '
            'ficam mais firmes.',
        next: 'c4_combate',
        effects: ValedornEffects(energy: 2, heal: 6),
        flags: ['avancou_frente'],
        coragem: 1,
      ),
    ],
  ),
  'c4_combate': ValedornNode(
    id: 'c4_combate',
    chapter: 4,
    kind: ValedornNodeKind.combat,
    title: 'O Guardião Oco',
    place: 'Cripta de Marfim',
    image: _cripta,
    text:
        'A porta se fecha atrás de você. O Guardião Oco avança em passos '
        'de sino: um, dois, e o golpe que vem no terceiro tempo, sempre. '
        'Dentro da armadura de marfim, nada — nem medo, nem misericórdia. '
        'Só o dever de não deixar ninguém passar.',
    enemyIndex: 2,
    nextOnVictory: 'c4_desfecho',
  ),
  'c4_desfecho': ValedornNode(
    id: 'c4_desfecho',
    chapter: 4,
    kind: ValedornNodeKind.choice,
    title: 'O fragmento da Brasa',
    place: 'Cripta de Marfim',
    image: _cripta,
    speaker: 'Irmã Sálvia',
    text:
        'A armadura desaba em peças de marfim. No peito dela, um fragmento '
        'da Brasa pulsa, quente como coração de pássaro — foi assim que '
        'Aldric a partiu: um pedaço para cada porta que queria fechar.\n\n'
        '“Leve e ele te dará força”, diz Sálvia. “Mas a Brasa cobra em '
        'memória. Ou sele o fragmento aqui, com os mortos, e chegue à '
        'fortaleza só com o que você é.”',
    choices: [
      ValedornChoice(
        id: 'levar_fragmento',
        label: 'Levar o fragmento da Brasa',
        detail: 'Força para a fortaleza, ao preço de uma lembrança.',
        consequence:
            'O fragmento aquece sua mão e, por um segundo, você não lembra '
            'o nome da rua onde cresceu. Depois lembra. Quase tudo. A '
            'força que entra em você é real — e o preço também.',
        next: 'c5_abertura',
        effects: ValedornEffects(xp: 25, energy: 2),
        flags: ['fragmento_brasa'],
        coragem: 1,
      ),
      ValedornChoice(
        id: 'selar_fragmento',
        label: 'Selar o fragmento com os sineiros',
        detail: 'Chegar inteiro à fortaleza vale mais que força emprestada.',
        consequence:
            'Sálvia fecha o fragmento num nicho de marfim e canta baixinho '
            'a nota que o sino fazia. A cripta responde com um eco morno. '
            'Você sai mais leve — e mais você.',
        next: 'c5_abertura',
        effects: ValedornEffects(heal: 20),
        flags: ['fragmento_selado', 'salvia_confianca'],
        compaixao: 1,
      ),
    ],
  ),

  // ---------------------------------------------------------- Capítulo 5
  'c5_abertura': ValedornNode(
    id: 'c5_abertura',
    chapter: 5,
    kind: ValedornNodeKind.choice,
    title: 'A fortaleza do eclipse',
    place: 'Fortaleza do Eclipse',
    image: _fortaleza,
    speaker: 'Aldric, o Cavaleiro da Brasa',
    text:
        'A Fortaleza do Eclipse arde sem queimar: cada janela é uma brasa, '
        'e sobre a torre o sino mudo pende como uma pergunta. No portão, '
        'Aldric espera, armadura rachada de luz.\n\n'
        '“Você trouxe a carta da minha irmã”, ele diz. “Leia para mim '
        'depois, se ainda lembrar como se lê. Primeiro, decida: vem '
        'sozinho, como eu vim — ou trouxe Valedorn com você?”',
    choices: [
      ValedornChoice(
        id: 'chamar_aliados',
        label: 'Chamar quem a estrada te deu',
        detail: 'Aliados conquistados nas escolhas do caminho aparecem agora.',
        consequence:
            'Da névoa surgem as vozes que você não deixou para trás. '
            'Aldric olha para elas e, pela primeira vez, a espada dele '
            'desce um palmo. “Então ainda há estradas”, ele murmura.',
        next: 'c5_combate',
        effects: ValedornEffects(heal: 15, potions: 1),
        flags: ['aliados_presentes'],
        compaixao: 1,
        requiresFlag: 'tem_aliados',
        lockedDetail: 'Ninguém veio com você até aqui.',
      ),
      ValedornChoice(
        id: 'subir_sozinho',
        label: 'Subir sozinho, como Aldric subiu',
        detail: 'Um duelo de sineiros: você, ele e a Brasa.',
        consequence:
            '“Sozinho”, Aldric repete, e há respeito na voz dele. “Foi '
            'assim que eu me perdi. Veja se você se encontra.” Você sobe '
            'os degraus com o coração no ritmo do sino que não toca.',
        next: 'c5_combate',
        effects: ValedornEffects(xp: 20, energy: 2),
        flags: ['duelo_solitario'],
        coragem: 1,
      ),
    ],
  ),
  'c5_combate': ValedornNode(
    id: 'c5_combate',
    chapter: 5,
    kind: ValedornNodeKind.combat,
    title: 'O Cavaleiro da Brasa',
    place: 'Fortaleza do Eclipse',
    image: _fortaleza,
    speaker: 'Aldric',
    text:
        'Aldric ergue a espada em chamas. “Eu queimo a névoa nem que '
        'junto queimem os nomes das ruas! Ninguém mais vai se perder, '
        'mensageiro. Ninguém.”\n\n'
        'A carta de Sálvia pesa no seu bolso. A Brasa, no peito dele, '
        'pulsa no ritmo de um sino que quer voltar a tocar.',
    enemyIndex: 3,
    nextOnVictory: 'c5_final',
  ),
  'c5_final': ValedornNode(
    id: 'c5_final',
    chapter: 5,
    kind: ValedornNodeKind.choice,
    title: 'A carta, a Brasa, o sino',
    place: 'Fortaleza do Eclipse',
    image: _fortaleza,
    speaker: 'Aldric',
    text:
        'Aldric cai de joelhos e a espada apaga. Você lê a carta de '
        'Sálvia em voz alta: não é uma ordem, é um convite para voltar '
        'para casa. Ele chora sem som, como quem lembra um nome.\n\n'
        'A Brasa flutua entre vocês, esperando uma decisão. O sino, lá '
        'em cima, espera junto. O que Valedorn será amanhã depende do '
        'que você fizer agora.',
    choices: [
      ValedornChoice(
        id: 'reacender_sino',
        label: 'Devolver a Brasa ao Sino Maior',
        detail: 'As estradas voltam, com a névoa — e com as memórias.',
        consequence: 'Você sobe à torre com a Brasa nas mãos.',
        next: 'fim',
        flags: ['final_sino'],
        compaixao: 1,
        coragem: 1,
      ),
      ValedornChoice(
        id: 'apagar_brasa',
        label: 'Apagar a Brasa para sempre',
        detail: 'Sem sino e sem fogo: Valedorn aprende a se guiar sozinha.',
        consequence:
            'Você fecha as mãos sobre a Brasa até ela virar cinza morna.',
        next: 'fim',
        flags: ['final_cinzas'],
        coragem: 1,
        astucia: 1,
      ),
      ValedornChoice(
        id: 'entregar_salvia',
        label: 'Entregar a Brasa a Sálvia e Aldric',
        detail: 'Quem partiu o sino que decida, juntos, como consertá-lo.',
        consequence:
            'Você desce da torre e coloca a Brasa entre os dois irmãos.',
        next: 'fim',
        flags: ['final_irmaos'],
        compaixao: 1,
        astucia: 1,
      ),
    ],
  ),
  'fim': ValedornNode(
    id: 'fim',
    chapter: 5,
    kind: ValedornNodeKind.ending,
    title: 'Fim da crônica',
    place: 'Valedorn',
    image: _fortaleza,
    text: 'A névoa, pela primeira vez em sete dias, espera.',
  ),
};

const valedornStartNode = 'c1_abertura';

/// Contexto narrativo de cada combate balanceado (mesma ordem dos
/// inimigos da tela): entrada, nome do golpe pesado telegrafado, vitória
/// e derrota com a voz da história.
class ValedornCombatContext {
  const ValedornCombatContext({
    required this.intro,
    required this.heavyName,
    required this.heavyWarning,
    required this.victory,
    required this.defeat,
  });
  final String intro;
  final String heavyName;
  final String heavyWarning;
  final String victory;
  final String defeat;
}

const valedornCombatContexts = <ValedornCombatContext>[
  ValedornCombatContext(
    intro: 'Vess gira a foice curta e bloqueia a estrada.',
    heavyName: 'foice de cinzas',
    heavyWarning: 'Vess abaixa o corpo: vem a foice de cinzas. Defender reduz o dano pela metade.',
    victory: 'A foice cai na cinza. Vess, ofegante, levanta as mãos.',
    defeat:
        'A névoa fecha sobre a estrada, e seu nome vira sussurro no bosque.',
  ),
  ValedornCombatContext(
    intro: 'O Lobo de Vidro desce da pedra sem fazer som.',
    heavyName: 'salto de vidro',
    heavyWarning: 'O lobo se encolhe, trincando: vem o salto de vidro. Defender reduz o dano pela metade.',
    victory: 'O lobo se desfaz em cacos que tilintam como sinos pequenos.',
    defeat:
        'Os cacos se juntam outra vez. O bosque guarda mais um nome: o seu.',
  ),
  ValedornCombatContext(
    intro: 'O Guardião Oco ergue a lança em ritmo de sino: um, dois...',
    heavyName: 'lança do silêncio',
    heavyWarning: 'Terceiro tempo do sino: vem a lança do silêncio. Defender reduz o dano pela metade.',
    victory: 'A armadura de marfim desaba peça por peça, enfim descansando.',
    defeat: 'A cripta ganha mais um sineiro silencioso.',
  ),
  ValedornCombatContext(
    intro: 'Aldric avança com a espada em chamas e a Brasa no peito.',
    heavyName: 'lâmina da brasa',
    heavyWarning: 'A Brasa pulsa forte: vem a lâmina da brasa. Defender reduz o dano pela metade.',
    victory:
        'A espada de Aldric apaga. Ele cai de joelhos diante do sino mudo.',
    defeat: 'A Brasa queima sozinha sobre a torre, e Valedorn esquece o caminho de casa.',
  ),
];

/// Estado narrativo serializável: onde você está, o que escolheu e o que
/// o caminho fez de você (flags e virtudes).
class ValedornStoryState {
  ValedornStoryState({
    this.nodeId = valedornStartNode,
    Set<String>? flags,
    List<String>? choices,
    this.compaixao = 0,
    this.coragem = 0,
    this.astucia = 0,
    this.lastConsequence,
  }) : flags = flags ?? <String>{},
       choices = choices ?? <String>[];

  String nodeId;
  final Set<String> flags;
  final List<String> choices;
  int compaixao;
  int coragem;
  int astucia;
  String? lastConsequence;

  ValedornNode get node =>
      valedornNodes[nodeId] ?? valedornNodes[valedornStartNode]!;
  bool has(String flag) => flags.contains(flag);

  String get dominantVirtue {
    if (compaixao >= coragem && compaixao >= astucia) return 'compaixão';
    if (coragem >= astucia) return 'coragem';
    return 'astúcia';
  }

  int get virtueTotal => compaixao + coragem + astucia;

  /// Aliados conquistados, para a história (e o final) reconhecerem.
  List<String> get allies => [
    if (has('mira_aliada')) 'Mira Vell',
    if (has('vess_poupado')) 'Vess',
    if (has('vila_aliada')) 'o povo de Pedra-Sino',
    if (has('yara_respeito')) 'a Capitã Yara',
    if (has('salvia_confianca')) 'a Irmã Sálvia',
  ];

  /// Aplica uma escolha e avança para o próximo nó. Devolve a escolha
  /// aplicada, ou null se ela estiver bloqueada/fora do nó atual.
  ValedornChoice? choose(String choiceId) {
    for (final choice in node.choices) {
      if (choice.id != choiceId) continue;
      if (choice.requiresFlag != null && !has(choice.requiresFlag!)) {
        return null;
      }
      flags.addAll(choice.flags);
      choices.add(choice.id);
      compaixao += choice.compaixao;
      coragem += choice.coragem;
      astucia += choice.astucia;
      lastConsequence = choice.consequence;
      nodeId = choice.next;
      return choice;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'nodeId': nodeId,
    'flags': flags.toList(),
    'choices': choices,
    'compaixao': compaixao,
    'coragem': coragem,
    'astucia': astucia,
    'lastConsequence': lastConsequence,
  };

  factory ValedornStoryState.fromJson(Map<String, dynamic> json) {
    final nodeId = json['nodeId'] as String?;
    return ValedornStoryState(
      nodeId: valedornNodes.containsKey(nodeId) ? nodeId! : valedornStartNode,
      flags: ((json['flags'] as List?) ?? const []).whereType<String>().toSet(),
      choices: ((json['choices'] as List?) ?? const [])
          .whereType<String>()
          .toList(),
      compaixao: (json['compaixao'] as num?)?.toInt() ?? 0,
      coragem: (json['coragem'] as num?)?.toInt() ?? 0,
      astucia: (json['astucia'] as num?)?.toInt() ?? 0,
      lastConsequence: json['lastConsequence'] as String?,
    );
  }
}

/// Texto da cena com as marcas do caminho: aliados, reputação e nível
/// aparecem na história, não só nos números.
String valedornNodeText(
  ValedornNode node,
  ValedornStoryState state, {
  int level = 1,
}) {
  final extra = <String>[];
  switch (node.id) {
    case 'c2_abertura':
      if (state.has('mira_aliada')) {
        extra.add(
          'Mira caminha ao seu lado desenhando sem parar: “O bosque muda '
          'de lugar quando ninguém olha. Eu olho.”',
        );
      } else if (state.has('mira_distante')) {
        extra.add(
          'Sem mapa, você entra no bosque só com a carta e a teimosia. '
          'Em algum lugar atrás, uma lamparina segue outro caminho.',
        );
      }
      if (state.has('vess_poupado')) {
        extra.add(
          'O atalho de Vess corta a mata mais densa — marcas de foice '
          'nos troncos, recentes e precisas.',
        );
      }
    case 'c3_abertura':
      if (state.has('chegou_cedo')) {
        extra.add(
          'A vigia da torre conta que você chegou antes da névoa. A vila escuta.',
        );
      }
      if (level >= 2) {
        extra.add(
          'Na praça, já corre a história do mensageiro que enfrentou o '
          'Lobo de Vidro. As crianças querem ver suas mãos; os velhos, '
          'seus olhos.',
        );
      }
    case 'c4_abertura':
      if (state.has('segredo_guardado')) {
        extra.add(
          'Sálvia confia em você o bastante para descer junto, vela na mão.',
        );
      }
      if (state.has('verdade_revelada')) {
        extra.add(
          'Metade da vila desceu com velas. A cripta nunca esteve tão clara.',
        );
      }
    case 'c5_abertura':
      final allies = state.allies;
      if (allies.isNotEmpty) {
        extra.add('Atrás de você, a estrada trouxe: ${allies.join(', ')}.');
      }
      if (state.has('fragmento_brasa')) {
        extra.add(
          'O fragmento no seu bolso pulsa em resposta à Brasa de Aldric.',
        );
      }
      if (level >= 4) {
        extra.add(
          'Você não é mais o mensageiro que saiu na névoa. Valedorn '
          'inteira sabe disso — inclusive Aldric.',
        );
      }
  }
  if (extra.isEmpty) return node.text;
  return '${node.text}\n\n${extra.join('\n\n')}';
}

/// Título de progressão por classe e nível: subir de nível muda como o
/// mundo te chama, não só o dano.
String valedornLevelTitle(String heroClass, int level) {
  final titles = switch (heroClass) {
    'Guardião' => [
      'Escudeiro da estrada',
      'Guardião jurado',
      'Muralha de Pedra-Sino',
      'Guardião do Sino',
      'Lenda de marfim',
    ],
    'Arcanista' => [
      'Aprendiz de selos',
      'Leitor de inscrições',
      'Voz dos sussurros',
      'Arcanista da Brasa',
      'Selo vivo de Valedorn',
    ],
    _ => [
      'Mensageiro da névoa',
      'Pés de atalho',
      'Olhos do bosque',
      'Batedor do eclipse',
      'O que sempre volta',
    ],
  };
  return titles[(level - 1).clamp(0, titles.length - 1).toInt()];
}

/// Linha narrativa ao subir de nível, por classe.
String valedornGrowthLine(String heroClass, int level) {
  final title = valedornLevelTitle(heroClass, level);
  return switch (heroClass) {
    'Guardião' =>
      'Seu escudo pesa menos e protege mais. Em Valedorn, já te chamam de $title.',
    'Arcanista' =>
      'Os selos respondem antes de você terminar o desenho. Você se tornou $title.',
    _ =>
      'Seus passos aprendem os atalhos antes dos olhos. Você se tornou $title.',
  };
}

/// Epíteto final conforme a virtude que guiou o caminho.
String valedornEpithet(ValedornStoryState state) =>
    switch (state.dominantVirtue) {
      'compaixão' => 'a Mão que Não Solta',
      'coragem' => 'o Passo que Não Volta',
      _ => 'o Olho que Escuta',
    };

class ValedornEnding {
  const ValedornEnding({
    required this.title,
    required this.paragraphs,
    required this.rank,
  });
  final String title;
  final List<String> paragraphs;

  /// Classificação da crônica: desempenho no combate + caminho percorrido.
  final String rank;
}

/// Final e classificação refletindo o caminho: a decisão sobre a Brasa,
/// os aliados presentes, a virtude dominante e como você chegou ao fim
/// (vida e poções restantes, como na classificação original).
ValedornEnding valedornEnding(
  ValedornStoryState state, {
  required String heroClass,
  required int level,
  required double hpRatio,
  required int potions,
}) {
  final (title, body) = switch (true) {
    _ when state.has('final_cinzas') => (
      'O silêncio escolhido',
      'Sem sino e sem Brasa, Valedorn aprende devagar a se guiar: '
          'mapas novos, placas de madeira, gente esperando gente nas '
          'encruzilhadas. A névoa continua vindo — mas agora encontra um '
          'reino que sabe o próprio nome.',
    ),
    _ when state.has('final_irmaos') => (
      'O sino de duas mãos',
      'Sálvia e Aldric sobem juntos à torre. O que eles fazem com a '
          'Brasa leva uma noite inteira de conversa — e, ao amanhecer, o '
          'Sino Maior toca uma nota nova, imperfeita e humana, que as '
          'estradas reconhecem do mesmo jeito.',
    ),
    _ => (
      'O sino volta a tocar',
      'A Brasa encaixa no coração do sino como se nunca tivesse saído. '
          'A primeira badalada atravessa a névoa e as estradas reaparecem '
          'uma a uma, costuradas de volta ao mapa — com as memórias de '
          'quem as percorreu.',
    ),
  };

  final paragraphs = <String>[body];
  final allies = state.allies;
  if (state.has('aliados_presentes') && allies.isNotEmpty) {
    paragraphs.add(
      'Na praça da fortaleza, ${allies.join(', ')} testemunham o fim da '
      'névoa. Ninguém ali vai esquecer quem os trouxe até aqui.',
    );
  } else if (state.has('duelo_solitario')) {
    paragraphs.add(
      'Você desce da torre sozinho, como subiu. A diferença é que, '
      'desta vez, a estrada de volta está lá.',
    );
  }
  if (state.has('vess_poupado')) {
    paragraphs.add(
      'Semanas depois, um ex-saqueador vira guia oficial do atalho do '
      'bosque. Vess cobra caro, mas nunca perde ninguém.',
    );
  }
  if (state.has('mira_aliada')) {
    paragraphs.add(
      'Mira Vell publica o primeiro mapa completo de Valedorn em sete '
      'anos. Na margem, desenhada à mão, uma figura pequena atravessa a '
      'névoa: você.',
    );
  }
  if (state.has('fragmento_brasa')) {
    paragraphs.add(
      'Do fragmento que você carregou, fica uma lembrança a menos — e '
      'uma história a mais para contar no lugar dela.',
    );
  }
  paragraphs.add(
    'E assim termina a crônica de ${valedornEpithet(state)}, '
    '${valedornLevelTitle(heroClass, level).toLowerCase()} de Valedorn, '
    'que guiou o caminho com ${state.dominantVirtue}.',
  );

  // Classificação: base do desempenho (vida/poções) + caminho (virtudes e
  // aliados), para o final reconhecer como você jogou, não só quanto sobrou.
  var score =
      hpRatio * 55 +
      (potions.clamp(0, 3)) * 5 +
      state.virtueTotal * 2.5 +
      allies.length * 3;
  if (score > 100) score = 100;
  final rank = switch (score) {
    >= 82 => 'S — lenda de Valedorn',
    >= 64 => 'A — herói consagrado',
    >= 44 => 'B — vitória suada',
    _ => 'C — por um fio',
  };

  return ValedornEnding(title: title, paragraphs: paragraphs, rank: rank);
}
