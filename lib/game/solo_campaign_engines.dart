/// Regras determinísticas dos jogos de campanha individuais da Turmora.
library;

enum CampaignStatus { active, won, lost }

class CaseEvidence {
  const CaseEvidence({
    required this.id,
    required this.title,
    required this.location,
    required this.description,
    required this.relevance,
  });

  final String id;
  final String title;
  final String location;
  final String description;
  final String relevance;
}

class CaseInterview {
  const CaseInterview({
    required this.suspectId,
    required this.title,
    required this.statement,
    required this.contradiction,
  });

  final String suspectId;
  final String title;
  final String statement;
  final String contradiction;
}

class CaseVerdict {
  const CaseVerdict({
    required this.correct,
    required this.score,
    required this.summary,
    required this.missedEvidence,
  });

  final bool correct;
  final int score;
  final String summary;
  final List<String> missedEvidence;

  /// Leitura qualitativa do índice, para o desfecho ficar claro sem
  /// depender só do número.
  String get grade {
    if (!correct) return 'Conclusão inconclusiva';
    if (score >= 90) return 'Investigação exemplar';
    if (score >= 78) return 'Investigação sólida';
    return 'Caso resolvido';
  }
}

class DossierCaseEngine {
  DossierCaseEngine();

  static const String correctSuspect = 'helena';
  static const String correctMotive = 'fraude';
  static const String correctMethod = 'painel';

  static const Map<String, List<String>> _sceneEvidence = {
    'portaria': ['access', 'footage'],
    'arquivo': ['ledger', 'fiber', 'note', 'cup'],
    'seguranca': ['lock', 'maintenance'],
    'oficina': ['relay', 'toolmark'],
  };

  /// Mínimos para apresentar a acusação (a interface mostra os mesmos
  /// números, lidos daqui, para nunca divergirem das regras).
  static const int minEvidenceToAccuse = 4;
  static const int minInterviewsToAccuse = 2;
  static const int minConnectionsToAccuse = 2;

  static const Set<String> _validConnections = {
    'access|fiber',
    'access|cup',
    'access|lock',
    'fiber|lock',
    'footage|maintenance',
    'ledger|note',
    'lock|relay',
  };

  static int get totalEvidence => _evidence.length;
  static int get totalConnections => _validConnections.length;

  static const Map<String, CaseEvidence> _evidence = {
    'access': CaseEvidence(
      id: 'access',
      title: 'Registro de credenciais',
      location: 'Portaria',
      description: 'A credencial de Helena Vilar abriu o arquivo às 22h14. A diretora declarou que deixou a ala administrativa antes das 21h.',
      relevance: 'Contradiz o primeiro depoimento da diretora e situa sua credencial no local do crime.',
    ),
    'footage': CaseEvidence(
      id: 'footage',
      title: 'Intervalo na vigilância',
      location: 'Portaria',
      description: 'A câmera do corredor não foi desligada. O relógio do sistema foi atrasado manualmente em onze minutos, sem interromper o registro da portaria.',
      relevance: 'O horário exibido na gravação não é confiável; o log de credenciais tem relógio independente.',
    ),
    'cup': CaseEvidence(
      id: 'cup',
      title: 'Laudo da xícara',
      location: 'Arquivo',
      description: 'A bebida da vítima continha um sedativo de uso restrito. O armário médico foi aberto pouco antes do bloqueio da sala.',
      relevance: 'A substância explica a incapacitação da vítima; o registro do armário deve ser cruzado com a chave de serviço.',
    ),
    'ledger': CaseEvidence(
      id: 'ledger',
      title: 'Livro contábil original',
      location: 'Arquivo',
      description: 'Sob o fundo falso de uma caixa havia um livro com pagamentos para uma empresa intermediária. As autorizações levam a rubrica H.V.',
      relevance: 'Estabelece um motivo financeiro ligado à diretoria.',
    ),
    'fiber': CaseEvidence(
      id: 'fiber',
      title: 'Fibra no fecho interno',
      location: 'Arquivo',
      description: 'Uma fibra de lã azul-escura ficou presa no fecho do painel interno. O tecido coincide com o casaco institucional da diretoria.',
      relevance: 'Liga uma peça da roupa de Helena ao mecanismo usado para simular o fechamento da sala.',
    ),
    'note': CaseEvidence(
      id: 'note',
      title: 'Bilhete incompleto',
      location: 'Arquivo',
      description: 'A vítima escreveu: “A auditoria precisa ver o livro original. H. pediu que eu alterasse a última página.”',
      relevance: 'Indica pressão direta sobre a vítima e antecipa a adulteração do livro.',
    ),
    'lock': CaseEvidence(
      id: 'lock',
      title: 'Memória da fechadura',
      location: 'Segurança',
      description: 'O arquivo foi fechado pelo comando de manutenção às 22h19. O sistema registra abertura do painel interno, não acionamento remoto da portaria. A passagem de serviço foi liberada às 22h26 com a chave reserva da diretoria.',
      relevance: 'O mecanismo foi operado por alguém que entrou na sala; não houve arrombamento externo.',
    ),
    'maintenance': CaseEvidence(
      id: 'maintenance',
      title: 'Ordem de manutenção',
      location: 'Segurança',
      description: 'A ordem de manutenção que justificaria o procedimento foi criada às 23h02, quarenta e três minutos depois do bloqueio.',
      relevance: 'A documentação foi produzida depois do fato para justificar o acesso.',
    ),
    'relay': CaseEvidence(
      id: 'relay',
      title: 'Relé de serviço',
      location: 'Oficina',
      description: 'O relé que controla o fecho pode ser acionado pelo painel do arquivo. A chave de serviço fica guardada no gabinete da diretoria.',
      relevance:
          'Identifica o método e quem tinha acesso privilegiado à chave.',
    ),
    'toolmark': CaseEvidence(
      id: 'toolmark',
      title: 'Marca de ferramenta',
      location: 'Oficina',
      description: 'A marca no parafuso do painel foi feita por uma chave de ponta fina, diferente das ferramentas usadas pela equipe de manutenção.',
      relevance: 'O painel foi manipulado com uma ferramenta portátil, não por falha elétrica espontânea.',
    ),
  };

  static const List<String> sceneOrder = [
    'portaria',
    'arquivo',
    'seguranca',
    'oficina',
  ];

  static const Map<String, String> sceneTitles = {
    'portaria': 'Portaria e controle de acesso',
    'arquivo': 'Arquivo central',
    'seguranca': 'Sala de segurança',
    'oficina': 'Oficina técnica',
  };

  static const Map<String, String> suspectNames = {
    'helena': 'Helena Vilar',
    'mauro': 'Mauro Reis',
    'livia': 'Lívia Nogueira',
    'nuno': 'Nuno Arantes',
  };

  static const Map<String, String> suspectRoles = {
    'helena': 'Diretora da estação',
    'mauro': 'Chefe de segurança',
    'livia': 'Arquivista-chefe',
    'nuno': 'Engenheiro de sistemas',
  };

  static const Map<String, String> _motiveNames = {
    'fraude': 'Encobrir a fraude contábil e a adulteração do projeto',
    'vinganca': 'Vingança por uma decisão profissional',
    'chantagem': 'Impedir a divulgação de um segredo pessoal',
    'furto': 'Roubar os dados científicos da estação',
  };

  static const Map<String, String> _methodNames = {
    'painel': 'Usar a chave da diretoria e manipular o painel interno',
    'veneno': 'Administrar uma substância antes da reunião',
    'invasao': 'Entrar pela passagem externa durante o apagão',
    'remoto': 'Acionar a fechadura remotamente da portaria',
  };

  final Set<String> _inspectedScenes = {};
  final Set<String> _foundEvidence = {};
  final Set<String> _interviewed = {};
  final Set<String> _connections = {};
  final List<CaseInterview> _interviews = [];
  CaseVerdict? verdict;

  Set<String> get inspectedScenes => Set.unmodifiable(_inspectedScenes);
  Set<String> get foundEvidence => Set.unmodifiable(_foundEvidence);
  Set<String> get interviewed => Set.unmodifiable(_interviewed);
  Set<String> get connections => Set.unmodifiable(_connections);
  int get connectionCount => _connections.length;
  List<CaseEvidence> get evidence => [
    for (final id in _foundEvidence) _evidence[id]!,
  ];
  List<CaseInterview> get interviews => List.unmodifiable(_interviews);
  bool get canAccuse =>
      _foundEvidence.length >= minEvidenceToAccuse &&
      _interviewed.length >= minInterviewsToAccuse &&
      _connections.length >= minConnectionsToAccuse;
  bool get completed => verdict != null;

  List<CaseEvidence> inspectScene(String sceneId) {
    if (!_sceneEvidence.containsKey(sceneId)) {
      throw ArgumentError.value(sceneId, 'sceneId', 'Local desconhecido');
    }
    _inspectedScenes.add(sceneId);
    final newlyFound = <CaseEvidence>[];
    for (final id in _sceneEvidence[sceneId]!) {
      if (_foundEvidence.add(id)) newlyFound.add(_evidence[id]!);
    }
    return newlyFound;
  }

  /// A relação entre as duas provas já foi registrada?
  bool isConnected(String firstId, String secondId) {
    final pair = [firstId, secondId]..sort();
    return _connections.contains(pair.join('|'));
  }

  bool connectEvidence(String firstId, String secondId) {
    if (firstId == secondId) {
      throw ArgumentError('Escolha duas evidências diferentes.');
    }
    if (!_foundEvidence.contains(firstId) ||
        !_foundEvidence.contains(secondId)) {
      throw StateError('As duas evidências precisam estar no dossiê.');
    }
    final pair = [firstId, secondId]..sort();
    final key = pair.join('|');
    if (!_validConnections.contains(key)) return false;
    return _connections.add(key);
  }

  CaseInterview interrogate(String suspectId, {String topic = 'versao'}) {
    if (!suspectNames.containsKey(suspectId)) {
      throw ArgumentError.value(
        suspectId,
        'suspectId',
        'Suspeito desconhecido',
      );
    }
    final id = '$suspectId:$topic';
    final alreadyInterviewed = _interviewed.contains(id);

    late String title;
    late String statement;
    late String contradiction;

    switch (suspectId) {
      case 'helena':
        title = 'A última passagem pela diretoria';
        statement = '“Saí antes das nove. Não voltei ao arquivo e não toquei na chave de serviço.”';
        contradiction = _foundEvidence.contains('access')
            ? 'A credencial de Helena abriu o arquivo às 22h14. Ela omitiu uma passagem decisiva.'
            : 'A declaração precisa ser confrontada com o registro da portaria.';
        break;
      case 'mauro':
        title = 'A cadeia de custódia';
        statement = '“A porta foi bloqueada pelo protocolo automático. Nenhum agente recebeu ordem para abrir a sala.”';
        contradiction = _foundEvidence.contains('lock')
            ? 'O log registra comando manual no painel interno, não bloqueio automático.'
            : 'A memória da fechadura ainda precisa ser recolhida na sala de segurança.';
        break;
      case 'livia':
        title = 'O livro desaparecido';
        statement = '“O livro oficial foi arquivado normalmente. Eu não tinha autorização para alterar os lançamentos.”';
        contradiction = _foundEvidence.contains('ledger')
            ? 'O livro original estava escondido e contém autorizações com a rubrica da diretoria.'
            : 'A busca no arquivo ainda não revelou qual livro foi ocultado.';
        break;
      case 'nuno':
        title = 'A manutenção noturna';
        statement = '“O painel é antigo, mas não poderia fechar a sala sozinho. Só a chave de serviço permite o acionamento manual.”';
        contradiction = _foundEvidence.contains('relay')
            ? 'O relé confirma a existência do comando interno e a localização da chave no gabinete da diretoria.'
            : 'A oficina pode confirmar como o painel foi manipulado.';
        break;
    }

    final interview = CaseInterview(
      suspectId: id,
      title: title,
      statement: statement,
      contradiction: contradiction,
    );
    if (alreadyInterviewed) {
      // Rever um depoimento depois de recolher novas provas atualiza o
      // confronto, em vez de repetir a leitura antiga.
      final index = _interviews.indexWhere((entry) => entry.suspectId == id);
      if (index >= 0) _interviews[index] = interview;
    } else {
      _interviewed.add(id);
      _interviews.add(interview);
    }
    return interview;
  }

  CaseVerdict accuse({
    required String suspectId,
    required String motiveId,
    required String methodId,
  }) {
    if (!canAccuse) {
      throw StateError(
        'Recolha ao menos $minEvidenceToAccuse evidências, interrogue $minInterviewsToAccuse pessoas e confirme $minConnectionsToAccuse relações entre provas.',
      );
    }
    if (verdict != null) return verdict!;

    final correctSuspectChoice = suspectId == correctSuspect;
    final correctMotiveChoice = motiveId == correctMotive;
    final correctMethodChoice = methodId == correctMethod;
    final correct =
        correctSuspectChoice && correctMotiveChoice && correctMethodChoice;

    var score =
        (_foundEvidence.length * 4 +
                _interviewed.length * 3 +
                _connections.length * 5 +
                (correctSuspectChoice ? 15 : 0) +
                (correctMotiveChoice ? 10 : 0) +
                (correctMethodChoice ? 10 : 0))
            .clamp(0, 100)
            .toInt();
    // Coletar tudo e acusar errado não pode pontuar acima de resolver o
    // caso com a coleta mínima.
    if (!correct && score > 59) score = 59;

    final missed = <String>[];
    if (!correctSuspectChoice) missed.add('Identificação do responsável');
    if (!correctMotiveChoice) missed.add('Motivo');
    if (!correctMethodChoice) missed.add('Método');
    if (_connections.length < 2) missed.add('Relações entre evidências');
    if (_foundEvidence.length < _evidence.length) {
      missed.add('Nem todas as provas foram examinadas');
    }

    verdict = CaseVerdict(
      correct: correct,
      score: score,
      summary: correct
          ? 'Helena administrou o sedativo, entrou com sua credencial, acionou o painel interno e saiu pela passagem de serviço. O motivo foi impedir que a auditoria revelasse a fraude contábil.'
          : 'A acusação não fecha com o conjunto de evidências. O registro de acesso, o livro original e a memória da fechadura apontam para a diretoria e para a fraude contábil.',
      missedEvidence: missed,
    );
    return verdict!;
  }

  String motiveName(String id) => _motiveNames[id] ?? id;
  String methodName(String id) => _methodNames[id] ?? id;

  void reset() {
    _inspectedScenes.clear();
    _foundEvidence.clear();
    _interviewed.clear();
    _connections.clear();
    _interviews.clear();
    verdict = null;
  }

  /// Progresso salvável no aparelho (retomar o caso depois).
  Map<String, Object?> toJson() => {
    'inspectedScenes': _inspectedScenes.toList(),
    'foundEvidence': _foundEvidence.toList(),
    'interviewed': _interviewed.toList(),
    'connections': _connections.toList(),
    'verdict': verdict == null
        ? null
        : {
            'correct': verdict!.correct,
            'score': verdict!.score,
            'summary': verdict!.summary,
            'missedEvidence': verdict!.missedEvidence,
          },
  };

  factory DossierCaseEngine.fromJson(Map<String, dynamic> json) {
    final engine = DossierCaseEngine();
    List<String> strings(String key) => [
      for (final value in (json[key] as List? ?? const []))
        if (value is String) value,
    ];
    engine._inspectedScenes.addAll(
      strings('inspectedScenes').where(_sceneEvidence.containsKey),
    );
    engine._foundEvidence.addAll(
      strings('foundEvidence').where(_evidence.containsKey),
    );
    engine._connections.addAll(
      strings('connections').where(_validConnections.contains),
    );
    for (final id in strings('interviewed')) {
      final parts = id.split(':');
      if (parts.length == 2 && suspectNames.containsKey(parts[0])) {
        engine.interrogate(parts[0], topic: parts[1]);
      }
    }
    final savedVerdict = json['verdict'];
    if (savedVerdict is Map) {
      engine.verdict = CaseVerdict(
        correct: savedVerdict['correct'] == true,
        score: (savedVerdict['score'] as num?)?.toInt() ?? 0,
        summary: savedVerdict['summary'] as String? ?? '',
        missedEvidence: [
          for (final value
              in (savedVerdict['missedEvidence'] as List? ?? const []))
            if (value is String) value,
        ],
      );
    }
    return engine;
  }
}

class ExpeditionEventChoice {
  const ExpeditionEventChoice({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;
}

class ExpeditionEvent {
  const ExpeditionEvent({
    required this.day,
    required this.title,
    required this.description,
    required this.choices,
  });

  final int day;
  final String title;
  final String description;
  final List<ExpeditionEventChoice> choices;
}

class ExpeditionGameEngine {
  ExpeditionGameEngine();

  /// Constantes de balanceamento lidas também pela interface, para os
  /// textos de custo/efeito nunca divergirem das regras.
  static const int maxDay = 10;
  static const int actionsPerDay = 3;
  static const int dailyWaterUse = 2;
  static const int dailyFoodUse = 1;
  static const int salvageScrapGain = 2;
  static const int repairScrapCost = 4;
  static const int repairSignalGain = 15;
  static const int dailyMoraleLoss = 3;

  int day = 1;
  int actionsLeft = 3;
  int water = 7;
  int food = 5;
  int health = 100;
  int energy = 82;
  int morale = 64;
  int scrap = 0;
  int signal = 0;
  int salvageCount = 0;
  bool batteryFound = false;
  ExpeditionEvent? pendingEvent;
  CampaignStatus status = CampaignStatus.active;
  final List<String> log = [
    'A tempestade destruiu o transporte. O rádio de emergência está incompleto.',
    'O abrigo improvisado protege contra o vento, mas os suprimentos não durarão.',
  ];

  bool get isActive => status == CampaignStatus.active;
  bool get canAct => isActive && pendingEvent == null && actionsLeft > 0;
  String get statusLabel => switch (status) {
    CampaignStatus.active => 'Em andamento',
    CampaignStatus.won => 'Resgate confirmado',
    CampaignStatus.lost => 'Expedição encerrada',
  };

  void perform(String action) {
    if (!canAct) throw StateError('Aguarde o início do próximo turno.');
    switch (action) {
      case 'water':
        if (energy < 5) {
          throw StateError(
            'Energia insuficiente. Descanse antes de coletar água.',
          );
        }
        water = _clamp(water + 5, 0, 20);
        energy = _clamp(energy - 5, 0, 100);
        _append(
          'Coleta de água: +5 unidades. O reservatório foi reabastecido.',
        );
        break;
      case 'food':
        if (energy < 8) {
          throw StateError(
            'Energia insuficiente. Descanse antes de procurar alimento.',
          );
        }
        food = _clamp(food + 3, 0, 18);
        energy = _clamp(energy - 8, 0, 100);
        _append('Busca por alimento: +3 rações. O esforço reduziu a energia.');
        break;
      case 'salvage':
        if (energy < 10) {
          throw StateError(
            'Energia insuficiente. Descanse antes de vasculhar os destroços.',
          );
        }
        scrap = _clamp(scrap + salvageScrapGain, 0, 30);
        salvageCount++;
        energy = _clamp(energy - 10, 0, 100);
        if (!batteryFound && salvageCount >= 2) {
          batteryFound = true;
          _append(
            'Entre os destroços, você encontrou a bateria de rádio ainda selada.',
          );
        } else {
          _append('Duas peças aproveitáveis foram separadas dos destroços.');
        }
        break;
      case 'repair':
        if (energy < 8) {
          throw StateError(
            'Energia insuficiente para trabalhar no transmissor.',
          );
        }
        if (!batteryFound) {
          throw StateError('Encontre primeiro a bateria de emergência.');
        }
        if (scrap < repairScrapCost) {
          throw StateError(
            'São necessárias $repairScrapCost peças para reparar o transmissor.',
          );
        }
        scrap -= repairScrapCost;
        signal = _clamp(signal + repairSignalGain, 0, 100);
        energy = _clamp(energy - 8, 0, 100);
        _append('Módulo do transmissor reparado: sinal em $signal%.');
        break;
      case 'rest':
        energy = _clamp(energy + 24, 0, 100);
        health = _clamp(health + 3, 0, 100);
        morale = _clamp(morale + 3, 0, 100);
        _append('Descanso no abrigo: energia e condição física recuperadas.');
        break;
      case 'scout':
        if (energy < 7) {
          throw StateError('Energia insuficiente para reconhecer a encosta.');
        }
        morale = _clamp(morale + 7, 0, 100);
        energy = _clamp(energy - 7, 0, 100);
        _append(
          'Reconhecimento da encosta: uma rota elevada pode melhorar o alcance do rádio.',
        );
        break;
      default:
        throw ArgumentError.value(action, 'action', 'Ação desconhecida');
    }

    actionsLeft--;
    _checkStatus();
    if (isActive && actionsLeft == 0) _finishDay();
  }

  void chooseEvent(String choiceId) {
    final event = pendingEvent;
    if (!isActive || event == null) {
      throw StateError('Não há evento aguardando decisão.');
    }
    switch (event.day) {
      case 2:
        if (choiceId == 'rain') {
          water = _clamp(water + 5, 0, 20);
          morale = _clamp(morale - 2, 0, 100);
          _append('Você direcionou a chuva para o reservatório: +5 água.');
        } else if (choiceId == 'supplies') {
          food = _clamp(food + 2, 0, 18);
          energy = _clamp(energy - 4, 0, 100);
          _append('Você protegeu os alimentos da umidade: +2 rações.');
        } else {
          throw ArgumentError.value(choiceId, 'choiceId');
        }
        break;
      case 4:
        if (choiceId == 'follow') {
          scrap = _clamp(scrap + 3, 0, 30);
          energy = _clamp(energy - 12, 0, 100);
          health = _clamp(health - 4, 0, 100);
          _append(
            'A trilha levou a um painel auxiliar: +3 peças, mas houve uma queda.',
          );
        } else if (choiceId == 'shelter') {
          morale = _clamp(morale - 3, 0, 100);
          health = _clamp(health + 4, 0, 100);
          _append('Você permaneceu no abrigo e evitou riscos desnecessários.');
        } else {
          throw ArgumentError.value(choiceId, 'choiceId');
        }
        break;
      case 6:
        if (choiceId == 'focus') {
          if (!batteryFound) {
            throw StateError(
              'Sem a bateria localizada, não há como amplificar o sinal.',
            );
          }
          signal = _clamp(signal + 15, 0, 100);
          energy = _clamp(energy - 12, 0, 100);
          _append(
            'Você conseguiu amplificar o sinal com uma sequência de testes: +15%.',
          );
        } else if (choiceId == 'reserve') {
          scrap = _clamp(scrap + 3, 0, 30);
          morale = _clamp(morale + 3, 0, 100);
          _append(
            'Você desmontou equipamentos secundários para guardar peças: +3 peças.',
          );
        } else {
          throw ArgumentError.value(choiceId, 'choiceId');
        }
        break;
      case 8:
        if (choiceId == 'transmit' && !batteryFound) {
          throw StateError('Sem a bateria localizada, o transmissor não liga.');
        }
        if (choiceId == 'secure') {
          health = _clamp(health + 8, 0, 100);
          morale = _clamp(morale + 5, 0, 100);
          _append(
            'O abrigo foi reforçado. A equipe improvisada recuperou confiança.',
          );
        } else if (choiceId == 'transmit') {
          signal = _clamp(signal + 12, 0, 100);
          energy = _clamp(energy - 14, 0, 100);
          _append(
            'Você manteve o transmissor ativo durante a tempestade: +12%.',
          );
        } else {
          throw ArgumentError.value(choiceId, 'choiceId');
        }
        break;
      default:
        throw ArgumentError.value(event.day, 'day', 'Evento desconhecido');
    }
    pendingEvent = null;
    _checkStatus();
  }

  void _finishDay() {
    if (water >= dailyWaterUse) {
      water -= dailyWaterUse;
    } else {
      water = 0;
      health = _clamp(health - 14, 0, 100);
      morale = _clamp(morale - 7, 0, 100);
      _append(
        'Racionamento de água insuficiente: a desidratação prejudicou a equipe.',
      );
    }

    if (food >= dailyFoodUse) {
      food -= dailyFoodUse;
    } else {
      health = _clamp(health - 10, 0, 100);
      morale = _clamp(morale - 6, 0, 100);
      _append('Sem alimento suficiente, a condição física piorou.');
    }

    morale = _clamp(morale - dailyMoraleLoss, 0, 100);
    if (morale > 0 && morale < 35) {
      _append(
        'A moral está baixa. Reconhecer a encosta ou descansar ajuda a equipe a seguir.',
      );
    }
    energy = _clamp(energy + 9, 0, 100);
    day++;
    actionsLeft = actionsPerDay;
    _checkStatus();
    if (!isActive) return;

    pendingEvent = eventForDay(day);
    if (pendingEvent != null) _append(pendingEvent!.title);
  }

  /// Evento narrativo de cada dia (também usado ao retomar um save).
  static ExpeditionEvent? eventForDay(int day) => switch (day) {
    2 => const ExpeditionEvent(
      day: 2,
      title: 'Chuva sobre o acampamento',
      description: 'A chuva pode abastecer o reservatório, mas também ameaça os alimentos expostos.',
      choices: [
        ExpeditionEventChoice(
          id: 'rain',
          label: 'Captar água',
          description: '+5 água; pequena perda de moral.',
        ),
        ExpeditionEventChoice(
          id: 'supplies',
          label: 'Proteger as rações',
          description: '+2 alimentos; pequeno custo de energia.',
        ),
      ],
    ),
    4 => const ExpeditionEvent(
      day: 4,
      title: 'Sinal vindo da encosta',
      description: 'Um ruído metálico se repete no alto da encosta. Pode ser equipamento aproveitável — ou um risco.',
      choices: [
        ExpeditionEventChoice(
          id: 'follow',
          label: 'Investigar a trilha',
          description: '+3 peças; perde energia e um pouco de saúde.',
        ),
        ExpeditionEventChoice(
          id: 'shelter',
          label: 'Permanecer no abrigo',
          description: 'Recupera saúde, mas a moral cai ligeiramente.',
        ),
      ],
    ),
    6 => const ExpeditionEvent(
      day: 6,
      title: 'Pulso no rádio',
      description: 'O receptor capta um pulso curto. Um esforço agora pode aumentar o alcance, mas as peças ainda são valiosas.',
      choices: [
        ExpeditionEventChoice(
          id: 'focus',
          label: 'Concentrar energia no sinal',
          description: '+15% de sinal; consome energia.',
        ),
        ExpeditionEventChoice(
          id: 'reserve',
          label: 'Guardar componentes',
          description: '+3 peças e pequena recuperação de moral.',
        ),
      ],
    ),
    8 => const ExpeditionEvent(
      day: 8,
      title: 'Frente de tempestade',
      description: 'O vento voltou a crescer. Você pode reforçar o abrigo ou arriscar manter o transmissor ligado.',
      choices: [
        ExpeditionEventChoice(
          id: 'secure',
          label: 'Reforçar o abrigo',
          description: '+8 saúde e +5 moral.',
        ),
        ExpeditionEventChoice(
          id: 'transmit',
          label: 'Manter a transmissão',
          description: '+12% de sinal; consome bastante energia.',
        ),
      ],
    ),
    _ => null,
  };

  void _checkStatus() {
    if (health <= 0) {
      status = CampaignStatus.lost;
      _append(
        'A expedição não conseguiu manter condições mínimas de sobrevivência.',
      );
    } else if (morale <= 0) {
      status = CampaignStatus.lost;
      _append(
        'A moral desabou e a equipe abandonou o abrigo antes do resgate.',
      );
    } else if (signal >= 100 && batteryFound) {
      status = CampaignStatus.won;
      _append(
        'O transmissor alcançou a rede de resgate. Uma equipe confirmou a localização.',
      );
    } else if (day > maxDay) {
      status = CampaignStatus.lost;
      _append(
        'A janela de resgate terminou antes que o transmissor estivesse pronto.',
      );
    }
  }

  void _append(String line) {
    log.insert(0, line);
    if (log.length > 14) log.removeLast();
  }

  int _clamp(int value, int min, int max) => value.clamp(min, max).toInt();

  void reset() {
    day = 1;
    actionsLeft = actionsPerDay;
    water = 7;
    food = 5;
    health = 100;
    energy = 82;
    morale = 64;
    scrap = 0;
    signal = 0;
    salvageCount = 0;
    batteryFound = false;
    pendingEvent = null;
    status = CampaignStatus.active;
    log
      ..clear()
      ..addAll(const [
        'A tempestade destruiu o transporte. O rádio de emergência está incompleto.',
        'O abrigo improvisado protege contra o vento, mas os suprimentos não durarão.',
      ]);
  }

  /// Progresso salvável no aparelho (retomar a expedição depois).
  Map<String, Object?> toJson() => {
    'day': day,
    'actionsLeft': actionsLeft,
    'water': water,
    'food': food,
    'health': health,
    'energy': energy,
    'morale': morale,
    'scrap': scrap,
    'signal': signal,
    'salvageCount': salvageCount,
    'batteryFound': batteryFound,
    'pendingEventDay': pendingEvent?.day,
    'status': status.name,
    'log': log,
  };

  factory ExpeditionGameEngine.fromJson(Map<String, dynamic> json) {
    final engine = ExpeditionGameEngine();
    int readInt(String key, int fallback, int min, int max) =>
        ((json[key] as num?)?.toInt() ?? fallback).clamp(min, max).toInt();
    engine
      ..day = readInt('day', 1, 1, maxDay + 1)
      ..actionsLeft = readInt('actionsLeft', actionsPerDay, 0, actionsPerDay)
      ..water = readInt('water', 7, 0, 20)
      ..food = readInt('food', 5, 0, 18)
      ..health = readInt('health', 100, 0, 100)
      ..energy = readInt('energy', 82, 0, 100)
      ..morale = readInt('morale', 64, 0, 100)
      ..scrap = readInt('scrap', 0, 0, 30)
      ..signal = readInt('signal', 0, 0, 100)
      ..salvageCount = readInt('salvageCount', 0, 0, 99)
      ..batteryFound = json['batteryFound'] == true
      ..status = CampaignStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => CampaignStatus.active,
      );
    final pendingDay = (json['pendingEventDay'] as num?)?.toInt();
    engine.pendingEvent = pendingDay == null ? null : eventForDay(pendingDay);
    final savedLog = json['log'];
    if (savedLog is List) {
      engine.log
        ..clear()
        ..addAll([
          for (final value in savedLog)
            if (value is String) value,
        ]);
    }
    return engine;
  }
}

class CouncilChoice {
  const CouncilChoice({
    required this.id,
    required this.title,
    required this.description,
    required this.effects,
  });

  final String id;
  final String title;
  final String description;
  final Map<String, int> effects;
}

class CouncilCrisis {
  const CouncilCrisis({
    required this.year,
    required this.title,
    required this.briefing,
    required this.choices,
  });

  final int year;
  final String title;
  final String briefing;
  final List<CouncilChoice> choices;
}

class CouncilGameEngine {
  CouncilGameEngine();

  static const List<CouncilCrisis> crises = [
    CouncilCrisis(
      year: 1,
      title: 'A fronteira em chamas',
      briefing: 'Escaramuças interromperam a rota do norte. Os comandantes exigem recursos, enquanto os mercadores pedem uma negociação.',
      choices: [
        CouncilChoice(
          id: 'negotiate',
          title: 'Enviar emissários',
          description:
              'Reduz a tensão diplomática, mas o exército perde prontidão.',
          effects: {'gold': -8, 'authority': 10, 'army': -4, 'unrest': 4},
        ),
        CouncilChoice(
          id: 'troops',
          title: 'Reforçar a fronteira',
          description:
              'Aumenta a força militar com alto custo de abastecimento.',
          effects: {'gold': -16, 'grain': -8, 'army': 18, 'unrest': -3},
        ),
        CouncilChoice(
          id: 'tribute',
          title: 'Pagar tributo temporário',
          description:
              'Compra uma trégua, mas enfraquece a autoridade da Coroa.',
          effects: {'gold': -20, 'authority': -6, 'army': 4, 'unrest': 7},
        ),
      ],
    ),
    CouncilCrisis(
      year: 2,
      title: 'Os armazéns vazios',
      briefing: 'A colheita foi menor que o esperado. A capital tem reservas para poucas semanas e os distritos exigem uma resposta.',
      choices: [
        CouncilChoice(
          id: 'import',
          title: 'Importar grãos',
          description:
              'Compra segurança alimentar com forte pressão sobre o tesouro.',
          effects: {'gold': -18, 'grain': 25, 'authority': -4, 'unrest': -2},
        ),
        CouncilChoice(
          id: 'ration',
          title: 'Instituir racionamento',
          description:
              'Preserva reservas e reduz a insatisfação, mas limita o consumo.',
          effects: {'grain': -12, 'unrest': -14, 'authority': 3},
        ),
        CouncilChoice(
          id: 'seize',
          title: 'Confiscar reservas nobres',
          description:
              'Abastece a capital imediatamente e compra uma crise política.',
          effects: {'grain': 16, 'unrest': 14, 'authority': -10},
        ),
      ],
    ),
    CouncilCrisis(
      year: 3,
      title: 'A conspiração dos estandartes',
      briefing: 'Mensagens interceptadas sugerem que dois senhores planejam retirar apoio ao conselho. Não há prova suficiente para uma condenação pública.',
      choices: [
        CouncilChoice(
          id: 'investigate',
          title: 'Abrir investigação formal',
          description: 'Fortalece a legitimidade, mas expõe o governo a uma disputa pública.',
          effects: {'gold': -10, 'authority': 12, 'unrest': 3},
        ),
        CouncilChoice(
          id: 'pardon',
          title: 'Oferecer anistia',
          description: 'Reduz a tensão imediata em troca de concessões.',
          effects: {'authority': -5, 'unrest': -10, 'army': -5},
        ),
        CouncilChoice(
          id: 'arrest',
          title: 'Prender os comandantes',
          description: 'Aumenta o controle militar, mas pode transformar suspeitas em revolta.',
          effects: {'army': 14, 'authority': -10, 'unrest': 14},
        ),
      ],
    ),
    CouncilCrisis(
      year: 4,
      title: 'O embargo do porto',
      briefing: 'Uma liga de cidades mercantis suspendeu o comércio. Sem passagem segura, o preço dos alimentos ameaça subir.',
      choices: [
        CouncilChoice(
          id: 'convoy',
          title: 'Escoltar os comboios',
          description:
              'Recupera abastecimento, mas desloca tropas e consome o tesouro.',
          effects: {'gold': -12, 'grain': 18, 'army': -8},
        ),
        CouncilChoice(
          id: 'tariffs',
          title: 'Elevar tarifas internas',
          description: 'Gera receita rapidamente, mas transfere o custo para a população.',
          effects: {'gold': 20, 'unrest': 9, 'authority': -4},
        ),
        CouncilChoice(
          id: 'treaty',
          title: 'Negociar novo tratado',
          description: 'Recupera influência e parte do comércio, com concessões financeiras.',
          effects: {'gold': -5, 'authority': 15, 'grain': 4},
        ),
      ],
    ),
    CouncilCrisis(
      year: 5,
      title: 'A dívida da Coroa',
      briefing: 'Os credores exigem garantias. O conselho precisa escolher entre renegociar, desvalorizar a moeda ou suspender obras.',
      choices: [
        CouncilChoice(
          id: 'repay',
          title: 'Renegociar os vencimentos',
          description: 'Preserva a confiança institucional, mas exige um pagamento inicial.',
          effects: {'gold': -15, 'authority': 12},
        ),
        CouncilChoice(
          id: 'debase',
          title: 'Desvalorizar a moeda',
          description:
              'Alivia o caixa no curto prazo, mas reduz o poder de compra.',
          effects: {'gold': 24, 'grain': -15, 'unrest': 14},
        ),
        CouncilChoice(
          id: 'freeze',
          title: 'Suspender obras públicas',
          description: 'Economiza recursos e reduz a pressão social, mas atrasa melhorias.',
          effects: {'gold': 10, 'army': -5, 'unrest': -8},
        ),
      ],
    ),
    CouncilCrisis(
      year: 6,
      title: 'A cidade exige reparos',
      briefing: 'Pontes e aquedutos estão deteriorados. A população cobra obras, enquanto os tesoureiros alertam para o custo.',
      choices: [
        CouncilChoice(
          id: 'works',
          title: 'Financiar as obras',
          description:
              'Recupera a confiança pública e exige investimento elevado.',
          effects: {'gold': -18, 'grain': -8, 'unrest': -17, 'authority': 8},
        ),
        CouncilChoice(
          id: 'levies',
          title: 'Cobrar contribuição extraordinária',
          description: 'Reforça o tesouro à custa de maior insatisfação.',
          effects: {'gold': 14, 'unrest': 12, 'authority': -5},
        ),
        CouncilChoice(
          id: 'guilds',
          title: 'Convocar as guildas',
          description: 'Mobiliza mão de obra e preserva parte dos cofres.',
          effects: {'grain': -8, 'authority': 10, 'army': -3},
        ),
      ],
    ),
    CouncilCrisis(
      year: 7,
      title: 'As províncias se rebelam',
      briefing: 'Três províncias suspenderam tributos. O conselho debate conciliação, repressão ou concessões locais.',
      choices: [
        CouncilChoice(
          id: 'mediate',
          title: 'Enviar mediadores',
          description:
              'Reduz a tensão e fortalece a autoridade, mas custa caro.',
          effects: {'gold': -9, 'authority': 15, 'army': -5, 'unrest': -12},
        ),
        CouncilChoice(
          id: 'crackdown',
          title: 'Impor lei marcial',
          description:
              'Fortalece as forças do governo, com grande risco de revolta.',
          effects: {'gold': -12, 'army': 15, 'authority': -10, 'unrest': 18},
        ),
        CouncilChoice(
          id: 'concede',
          title: 'Conceder autonomia fiscal',
          description:
              'Reduz a tensão, mas diminui receitas e abastecimento central.',
          effects: {'gold': -20, 'authority': 9, 'unrest': -15, 'grain': -6},
        ),
      ],
    ),
    CouncilCrisis(
      year: 8,
      title: 'O pretendente ao trono',
      briefing: 'Um rival reuniu apoiadores e reivindica a sucessão. A última decisão definirá se o reino permanece unido.',
      choices: [
        CouncilChoice(
          id: 'trial',
          title: 'Convocar julgamento público',
          description: 'Submete a disputa à lei e reforça a legitimidade, com risco de manifestações.',
          effects: {'authority': 15, 'unrest': 8},
        ),
        CouncilChoice(
          id: 'nobles',
          title: 'Firmar pacto com os nobres',
          description: 'Garante apoio militar, mas exige concessões políticas.',
          effects: {'gold': -15, 'authority': -8, 'army': 10, 'unrest': -10},
        ),
        CouncilChoice(
          id: 'battle',
          title: 'Marchar contra o pretendente',
          description: 'Pode encerrar a disputa pela força, com grande custo humano e material.',
          effects: {'gold': -20, 'grain': -12, 'army': 20, 'unrest': 10},
        ),
      ],
    ),
  ];

  int year = 1;
  int gold = 55;
  int grain = 65;
  int authority = 55;
  int army = 45;
  int unrest = 25;
  CampaignStatus status = CampaignStatus.active;
  final List<String> chronicle = [
    'O conselho assume o reino após uma sucessão contestada.',
    'As reservas estão estáveis, mas a autoridade ainda precisa ser consolidada.',
  ];
  CouncilChoice? lastChoice;

  bool get isActive => status == CampaignStatus.active;
  CouncilCrisis get crisis => crises[year - 1];
  int get stability =>
      ((authority + army + (100 - unrest) + _grainIndex + _goldIndex) / 5)
          .round()
          .clamp(0, 100)
          .toInt();
  int get _grainIndex => grain.clamp(0, 100).toInt();
  int get _goldIndex => ((gold + 20) * 1.25).round().clamp(0, 100).toInt();
  String get statusLabel => switch (status) {
    CampaignStatus.active => 'Conselho em sessão',
    CampaignStatus.won => 'Reino estabilizado',
    CampaignStatus.lost => 'Governo em colapso',
  };

  void choose(String choiceId) {
    if (!isActive) throw StateError('A campanha já foi encerrada.');
    final crisisNow = crisis;
    final choice = crisisNow.choices.firstWhere(
      (entry) => entry.id == choiceId,
      orElse: () => throw ArgumentError.value(
        choiceId,
        'choiceId',
        'Decreto desconhecido',
      ),
    );
    lastChoice = choice;
    gold += choice.effects['gold'] ?? 0;
    grain += choice.effects['grain'] ?? 0;
    authority = (authority + (choice.effects['authority'] ?? 0))
        .clamp(0, 100)
        .toInt();
    army = (army + (choice.effects['army'] ?? 0)).clamp(0, 100).toInt();
    unrest = (unrest + (choice.effects['unrest'] ?? 0)).clamp(0, 100).toInt();
    _log('${crisisNow.title}: ${choice.title}. ${choice.description}');
    _checkStatus();
    if (!isActive) return;

    if (year == crises.length) {
      status = _isStableEnding() ? CampaignStatus.won : CampaignStatus.lost;
      _log(
        status == CampaignStatus.won
            ? 'A sucessão foi reconhecida e as instituições permaneceram de pé.'
            : 'O conselho encerrou seus trabalhos sem recuperar a estabilidade do reino.',
      );
      return;
    }
    year++;
  }

  /// Limiares do desfecho estável (a interface mostra os mesmos números).
  static const int stableGold = 0;
  static const int stableGrain = 10;
  static const int stableAuthority = 35;
  static const int stableArmy = 25;
  static const int stableUnrestBelow = 75;

  bool _isStableEnding() =>
      gold >= stableGold &&
      grain >= stableGrain &&
      authority >= stableAuthority &&
      army >= stableArmy &&
      unrest < stableUnrestBelow;

  void _checkStatus() {
    if (gold < -25 ||
        grain <= 0 ||
        authority <= 0 ||
        army <= 0 ||
        unrest >= 100) {
      status = CampaignStatus.lost;
      _log(
        'A combinação de crise fiscal, desabastecimento e perda de autoridade derrubou o governo.',
      );
    }
  }

  void _log(String line) {
    chronicle.insert(0, line);
    if (chronicle.length > 12) chronicle.removeLast();
  }

  void reset() {
    year = 1;
    gold = 55;
    grain = 65;
    authority = 55;
    army = 45;
    unrest = 25;
    status = CampaignStatus.active;
    lastChoice = null;
    chronicle
      ..clear()
      ..addAll(const [
        'O conselho assume o reino após uma sucessão contestada.',
        'As reservas estão estáveis, mas a autoridade ainda precisa ser consolidada.',
      ]);
  }

  /// Progresso salvável no aparelho (retomar o reinado depois).
  Map<String, Object?> toJson() => {
    'year': year,
    'gold': gold,
    'grain': grain,
    'authority': authority,
    'army': army,
    'unrest': unrest,
    'status': status.name,
    'chronicle': chronicle,
    'lastChoiceId': lastChoice?.id,
  };

  factory CouncilGameEngine.fromJson(Map<String, dynamic> json) {
    final engine = CouncilGameEngine();
    int readInt(String key, int fallback, int min, int max) =>
        ((json[key] as num?)?.toInt() ?? fallback).clamp(min, max).toInt();
    engine
      ..year = readInt('year', 1, 1, crises.length)
      ..gold = readInt('gold', 55, -999, 999)
      ..grain = readInt('grain', 65, -999, 999)
      ..authority = readInt('authority', 55, 0, 100)
      ..army = readInt('army', 45, 0, 100)
      ..unrest = readInt('unrest', 25, 0, 100)
      ..status = CampaignStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => CampaignStatus.active,
      );
    final savedChronicle = json['chronicle'];
    if (savedChronicle is List) {
      engine.chronicle
        ..clear()
        ..addAll([
          for (final value in savedChronicle)
            if (value is String) value,
        ]);
    }
    final lastChoiceId = json['lastChoiceId'];
    if (lastChoiceId is String) {
      for (final crisis in crises) {
        for (final choice in crisis.choices) {
          if (choice.id == lastChoiceId) engine.lastChoice = choice;
        }
      }
    }
    return engine;
  }
}
