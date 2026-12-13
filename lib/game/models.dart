/// Modelos centrais do jogo.
library;

enum Role {
  ladrao('Ladrão', 'Você roubou o objeto. Mova-se em segredo pelo mapa, '
      'plante pistas falsas, silencie quem chegar perto demais e sobreviva '
      'até o amanhecer da última noite — ou escape na perseguição final.'),
  cumplice('Cúmplice', 'Você ajuda o ladrão sem saber quem ele é. Uma vez '
      'por partida pode desviar uma investigação; nas outras noites, '
      'comporte-se como um convidado comum para não levantar suspeita.'),
  detetive('Detetive', 'A cada noite, investigue um jogador (descobre se '
      'ele é suspeito ou inocente — mas o cúmplice parece inocente) ou um '
      'cômodo (descobre se o ladrão passou por lá).'),
  guardiao('Guardião', 'A cada noite, proteja um jogador. Se o ladrão '
      'tentar silenciá-lo, a proteção impede o ataque.'),
  mordomo('Mordomo', 'Você conhece o local como ninguém. A cada noite, '
      'escolha um cômodo e descubra quais convidados estiveram lá.'),
  testemunha('Testemunha', 'Você viu algo na noite do roubo. A cada noite '
      'recebe um fragmento de pista verdadeiro; decida com quem compartilhar.'),
  jornalista('Jornalista', 'A cada noite pode publicar uma pista para todos '
      'e ganhar pontos — mas o ladrão também fica sabendo o que você sabe.'),
  vidente('Vidente', 'Uma vez por partida, escolha alguém vivo e veja em '
      'segredo uma carta de sua mão. A carta não muda de dono.'),
  herdeiro('Herdeiro', 'Uma vez por partida, examine um objeto candidato e '
      'descubra em segredo se ele é o objeto roubado.'),
  colecionador('Colecionador', 'Você ajuda o ladrão sem saber quem ele é. Uma '
      'vez por partida, furte uma carta da mão de alguém e guarde-a.'),
  convidado('Convidado', 'Vasculhe cômodos, siga suspeitos ou fique em '
      'segurança. Suas cartas de pista e suas anotações valem ouro.');

  const Role(this.label, this.description);
  final String label;
  final String description;
}

enum CardType { personagem, comodo, objeto }

class ClueCard {
  const ClueCard(this.type, this.label);
  final CardType type;
  final String label;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'label': label,
      };

  factory ClueCard.fromJson(Map<String, dynamic> json) => ClueCard(
        CardType.values.byName(json['type'] as String),
        json['label'] as String,
      );

  String get typeLabel => switch (type) {
        CardType.personagem => 'Personagem',
        CardType.comodo => 'Cômodo',
        CardType.objeto => 'Objeto',
      };
}

enum ObjectiveType {
  sobreviver,
  reputacaoAlta,
  publicarPista,
  vasculhar,
  seguir,
  naoSerExpulso,
  ladraoRoubar,
  ladraoSilenciar,
  cumpliceVencer,
  investigar,
  proteger,
  vigiar,
  videnteEspiar,
  herdeiroExaminar,
  colecionadorFurtar,
}

class Objective {
  const Objective(this.type, this.text);
  final ObjectiveType type;
  final String text;
}

class Player {
  Player({
    required this.id,
    required this.name,
    required this.character,
    required this.female,
    required this.profession,
    required this.secret,
    required this.motive,
    required this.role,
    required this.objective,
  });

  final String id; // identificador estável na partida
  final String name; // nome real do jogador
  final String character; // personagem na história
  final bool female;
  final String profession;
  final String secret;
  final String motive;
  final Role role;
  final Objective objective;

  final List<ClueCard> cards = [];
  final List<String> inbox = []; // notícias privadas para ler ao pegar o celular
  int reputation = 3;
  int points = 0;
  bool ghost = false; // expulso na votação: continua jogando como fantasma
  bool silenced = false; // perde a ação da próxima noite
  int searches = 0;
  int follows = 0;
  bool published = false;
  int investigations = 0;
  int protections = 0;
  int watchedRooms = 0;
  int successfulSilences = 0;
  bool usedVision = false;
  bool usedHeirloom = false;
  bool usedCollection = false;

  String get display => '$name (\${character.split(' ').take(2).join(' ')})';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'character': character,
        'female': female,
        'profession': profession,
        'secret': secret,
        'motive': motive,
        'role': role.name,
        'objectiveType': objective.type.name,
        'objectiveText': objective.text,
        'cards': cards.map((card) => card.toJson()).toList(),
        'inbox': List<String>.from(inbox),
        'reputation': reputation,
        'points': points,
        'ghost': ghost,
        'silenced': silenced,
        'searches': searches,
        'follows': follows,
        'published': published,
        'investigations': investigations,
        'protections': protections,
        'watchedRooms': watchedRooms,
        'successfulSilences': successfulSilences,
        'usedVision': usedVision,
        'usedHeirloom': usedHeirloom,
        'usedCollection': usedCollection,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    final player = Player(
      id: json['id'] as String,
      name: json['name'] as String,
      character: json['character'] as String,
      female: json['female'] as bool? ?? false,
      profession: json['profession'] as String? ?? '',
      secret: json['secret'] as String? ?? '',
      motive: json['motive'] as String? ?? '',
      role: Role.values.byName(json['role'] as String),
      objective: Objective(
        ObjectiveType.values.byName(
          json['objectiveType'] as String? ?? 'sobreviver',
        ),
        json['objectiveText'] as String? ?? '',
      ),
    );
    player.cards.addAll(
      (json['cards'] as List? ?? const []).map((item) =>
          ClueCard.fromJson(Map<String, dynamic>.from(item as Map))),
    );
    player.inbox.addAll(
      (json['inbox'] as List? ?? const []).cast<String>(),
    );
    player.reputation = json['reputation'] as int? ?? 3;
    player.points = json['points'] as int? ?? 0;
    player.ghost = json['ghost'] as bool? ?? false;
    player.silenced = json['silenced'] as bool? ?? false;
    player.searches = json['searches'] as int? ?? 0;
    player.follows = json['follows'] as int? ?? 0;
    player.published = json['published'] as bool? ?? false;
    player.investigations = json['investigations'] as int? ?? 0;
    player.protections = json['protections'] as int? ?? 0;
    player.watchedRooms = json['watchedRooms'] as int? ?? 0;
    player.successfulSilences = json['successfulSilences'] as int? ?? 0;
    player.usedVision = json['usedVision'] as bool? ?? false;
    player.usedHeirloom = json['usedHeirloom'] as bool? ?? false;
    player.usedCollection = json['usedCollection'] as bool? ?? false;
    return player;
  }
}

/// Ação escolhida por um jogador durante a noite.
enum ActionType {
  investigarJogador,
  investigarComodo,
  proteger,
  vigiarComodo,
  publicar,
  mover,
  plantarPista,
  silenciar,
  desviar,
  vasculhar,
  seguir,
  espiarCarta,
  examinarObjeto,
  furtarCarta,
  descansar,
  dicaFantasma,
}

class NightAction {
  const NightAction(
    this.type, {
    this.targetPlayer,
    this.targetRoom,
    this.targetObject,
  });
  final ActionType type;
  final int? targetPlayer;
  final int? targetRoom;
  final String? targetObject;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'targetPlayer': targetPlayer,
        'targetRoom': targetRoom,
        'targetObject': targetObject,
      };

  factory NightAction.fromJson(Map<String, dynamic> json) => NightAction(
        ActionType.values.byName(json['type'] as String),
        targetPlayer: (json['targetPlayer'] as num?)?.toInt(),
        targetRoom: (json['targetRoom'] as num?)?.toInt(),
        targetObject: json['targetObject'] as String?,
      );
}

class Contradiction {
  Contradiction(
    this.player,
    this.question,
    this.answer,
    this.truth, {
    required this.createdAtNight,
  });

  final int player;
  final String question;
  final String answer;
  final String truth;
  final int createdAtNight;
  bool revealed = false;

  Map<String, dynamic> toJson() => {
        'player': player,
        'question': question,
        'answer': answer,
        'truth': truth,
        'createdAtNight': createdAtNight,
        'revealed': revealed,
      };

  factory Contradiction.fromJson(Map<String, dynamic> json) {
    final item = Contradiction(
      (json['player'] as num).toInt(),
      json['question'] as String,
      json['answer'] as String,
      json['truth'] as String,
      createdAtNight: (json['createdAtNight'] as num).toInt(),
    );
    item.revealed = json['revealed'] as bool? ?? false;
    return item;
  }
}
