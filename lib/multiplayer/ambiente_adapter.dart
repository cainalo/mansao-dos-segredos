/// Adaptador do **ambiente da noite** para a sala multiplayer.
///
/// A mesma sala/QR dura a noite inteira: este adaptador guarda o
/// modelo [AmbienteNoite] (lobby, votação de jogos, fila,
/// configuração compartilhada, placar da noite) e, quando o
/// anfitrião começa um jogo da fila, cria o adaptador real daquele
/// jogo já configurado pela votação da turma e delega a partida a
/// ele. No fim, o resultado volta para o placar da noite e a sala
/// reabre para a votação do próximo passo — sem trocar de sala,
/// sem novo QR, com reconexão pelo mesmo token.
///
/// Anonimato/segredos: durante um jogo, a visão de cada jogador é
/// exatamente a do adaptador daquele jogo (só enriquecida com os
/// perfis pela sala, como sempre); o estado do ambiente que viaja
/// em `ambiente_estado` não contém resposta, palavra secreta nem
/// identidade de ninguém — só jogadores, votos do ambiente, fila
/// e placar da noite.
library;

import 'dart:math' as math;

import '../data/complete_frase_phrases.dart';
import '../data/stop_categories.dart';
import '../game/ambiente_noite.dart';
import '../game/complete_frase_engine.dart';
import '../game/devaneio_engine.dart';
import '../game/golpe_engine.dart';
import '../game/desenho_engine.dart';
import '../game/impostor_engine.dart';
import '../game/mimica_engine.dart';
import '../game/quem_sou_eu_engine.dart';
import '../game/stop_engine.dart';
import 'complete_frase_adapter.dart';
import 'devaneio_adapter.dart';
import 'golpe_adapter.dart';
import 'desenho_adapter.dart';
import 'impostor_adapter.dart';
import 'mimica_adapter.dart';
import 'quem_sou_eu_adapter.dart';
import 'room.dart';
import 'stop_adapter.dart';

/// Slug do ambiente → id do adaptador/sala daquele jogo.
String adapterIdDoJogoAmbiente(String jogoId) => switch (jogoId) {
  'ultima-palavra' => 'complete-a-frase',
  _ => jogoId,
};

int _maisPerto(int valor, List<int> opcoes) {
  var melhor = opcoes.first;
  for (final opcao in opcoes) {
    if ((opcao - valor).abs() < (melhor - valor).abs()) melhor = opcao;
  }
  return melhor;
}

/// Configuração de cada jogo traduzida da votação da noite
/// (geral do anfitrião + itens mais votados). É a MESMA tradução
/// no multiplayer e no solo com bots: iniciar na noite começa a
/// partida direto com isto, sem cair no setup do jogo isolado.
FraseConfig configRemateNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) => FraseConfig(
  modo: FraseConfig.modoIds.contains(geral.modo)
      ? geral.modo
      : FraseConfig.modoClassico,
  rounds: geral.rodadas.clamp(1, 20),
  writeSeconds: geral.tempoSegundos.clamp(15, 300),
  categorias: itens,
);

StopConfig configStopNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) {
  final tempo = geral.tempoSegundos.clamp(15, 300);
  // Modo família não deixa categoria polêmica votada entrar; a
  // conta por rodada é sobre a lista já filtrada, para o início
  // não ser recusado por categoria que nem vai jogar.
  final escolhidas = geral.modo == 'familia'
      ? [
          for (final id in itens)
            if (!stopCategorias
                .where((c) => c.id == id)
                .any((c) => c.temas.contains('polemica')))
              id,
        ]
      : itens;
  return StopConfig(
    rodadas: geral.rodadas.clamp(1, 20),
    segundosEscrita: tempo.clamp(30, 300),
    // As votadas são o conjunto da partida (ex.: 8); por rodada
    // jogam até 6, sorteadas sem repetir enquanto houver novas.
    categoriasPorRodada: escolhidas.isEmpty
        ? 6
        : math.min(6, escolhidas.length),
    tema: switch (geral.modo) {
      'familia' => StopConfig.temaFamilia,
      'polemica' => StopConfig.temaPolemica,
      _ => StopConfig.temaClassico,
    },
    categoriasEscolhidasIds: escolhidas,
    incluirCategoriasDoBanco: escolhidas.isEmpty,
  );
}

DesenhoConfig configRabiscoNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) {
  final tempo = geral.tempoSegundos.clamp(15, 300);
  return DesenhoConfig(
    comprimento: switch (geral.modo) {
      'relampago' => 'curta',
      'maratona' => 'completa',
      _ => 'media',
    },
    tempoDesenho: tempo.clamp(30, 180),
    tempoPalpite: (tempo / 2).round().clamp(15, 120),
    tempoTema: (tempo / 2).round().clamp(15, 120),
    categorias: itens,
  );
}

ImpostorConfig configFarsanteNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) => ImpostorConfig(
  rodadas: geral.rodadas.clamp(1, 10),
  categoriasIds: itens,
  tempoPista: _maisPerto(geral.tempoSegundos.clamp(15, 300), const [
    30,
    45,
    60,
  ]),
  duasVoltas: geral.modo == 'maratona',
);

MimicaConfig configCorpoFalaNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) => MimicaConfig(
  voltas: geral.rodadas.clamp(1, 3),
  segundosPorVez: _maisPerto(geral.tempoSegundos.clamp(15, 300), const [
    60,
    90,
    120,
  ]),
  dificuldade: switch (geral.modo) {
    'familia' => 'facil',
    'maratona' => 'dificil',
    _ => 'misto',
  },
  categorias: itens,
);

QuemSouEuConfig configCodinomeNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) => QuemSouEuConfig(
  rodadas: geral.rodadas.clamp(1, 3),
  categorias: itens,
  segundosVez: geral.tempoSegundos.clamp(15, 300),
  tetoPerguntas: switch (geral.modo) {
    'relampago' => 10,
    'maratona' => 20,
    _ => 15,
  },
);

DevaneioConfig configDevaneioNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) => DevaneioConfig(
  metaPontos: switch (geral.modo) {
    'relampago' => 20,
    'maratona' => 40,
    _ => 30,
  },
  rodadasMaximas: geral.rodadas.clamp(4, 24),
  segundosResposta: _maisPerto(geral.tempoSegundos.clamp(15, 300), const [
    45,
    60,
    90,
  ]),
  mundos: itens,
  modoDica: switch (geral.modo) {
    'familia' => 'uma_palavra',
    'polemica' => 'frase',
    _ => 'livre',
  },
);

/// Expansões votadas da noite viram a configuração do GOLPE:
/// `reforma` liga A Reforma; Especulador/Burocrata substituem o
/// Duque e Inquisidor/Bobo da Corte/Socialista substituem o
/// Embaixador (se dois do mesmo slot forem votados, vale o
/// primeiro da lista de itens votados).
GolpeConfig configGolpeNoite(
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) {
  String slot(List<String> opcoes, String padrao) {
    for (final item in itens) {
      if (opcoes.contains(item)) return item;
    }
    return padrao;
  }

  return GolpeConfig(
    segundosResposta: _maisPerto(geral.tempoSegundos.clamp(10, 300), const [
      15,
      25,
      40,
    ]),
    slotDuque: slot(const ['especulador', 'burocrata'], 'duque'),
    slotEmbaixador: slot(
      const ['inquisidor', 'bobo', 'socialista'],
      'embaixador',
    ),
    reforma: itens.contains('reforma'),
  );
}

/// Adaptador real de cada jogo já configurado pela votação.
GameAdapter criarAdaptadorJogoNoite(
  String jogoId,
  ConfiguracaoGeralAmbiente geral,
  List<String> itens, {
  List<FrasePrompt> frasesGuardadas = const [],
  void Function(String texto, String quadroId)? onFraseCriada,
}) => switch (jogoId) {
  'ultima-palavra' => CompleteFraseAdapter(
    config: configRemateNoite(geral, itens),
    frasesGuardadas: frasesGuardadas,
    onFraseCriada: onFraseCriada,
  ),
  'stop' => StopAdapter(config: configStopNoite(geral, itens)),
  'desenho' => DesenhoAdapter(config: configRabiscoNoite(geral, itens)),
  'impostor' => ImpostorAdapter(config: configFarsanteNoite(geral, itens)),
  'mimica' => MimicaAdapter(config: configCorpoFalaNoite(geral, itens)),
  'quem-sou-eu' => QuemSouEuAdapter(config: configCodinomeNoite(geral, itens)),
  'devaneio' => DevaneioAdapter(config: configDevaneioNoite(geral, itens)),
  'golpe' => GolpeAdapter(config: configGolpeNoite(geral, itens)),
  _ => throw ArgumentError('Jogo desconhecido no ambiente: $jogoId'),
};

/// Pontos finais por jogador a partir da visão do pódio de um jogo
/// (`placar` com `id` + `pontos`, como todos os oito expõem).
Map<String, int> pontosFinaisDaVisao(Map<String, Object?> view) {
  final pontos = <String, int>{};
  final placar = view['placar'];
  if (placar is List) {
    for (final entrada in placar) {
      if (entrada is Map) {
        final id = entrada['id'];
        final valor = entrada['pontos'];
        if (id is String && valor is num) pontos[id] = valor.toInt();
      }
    }
  }
  return pontos;
}

/// Ações do ambiente aceitas pela sala (convidado e anfitrião).
const Set<String> acoesAmbiente = {
  'pronto',
  'personagem',
  'abrir_catalogo',
  'votar_jogo',
  'confirmar_jogos',
  'fechar_jogos',
  'ver_fila',
  'iniciar_configuracao',
  'definir_geral',
  'definir_quantidade',
  'avancar_etapa',
  'votar_item',
  'confirmar_itens',
  'fechar_itens',
  'comecar_jogo',
  'votar_proximo',
  'confirmar_proximo',
  'fechar_proximo',
  'encerrar',
  'nova_noite',
  'voltar_ambiente',
  'cancelar_jogo',
};

class AmbienteNoiteAdapter extends GameAdapter {
  AmbienteNoiteAdapter({
    required this.ambiente,
    this.frasesGuardadas = const [],
    this.onFraseCriada,
  });

  final AmbienteNoite ambiente;

  /// Frases guardadas do REMATE (banco local do anfitrião).
  final List<FrasePrompt> frasesGuardadas;
  final void Function(String texto, String quadroId)? onFraseCriada;

  GameAdapter? _jogo;
  void Function()? _onStateChanged;

  /// Adaptador do jogo acontecendo agora (`null` entre jogos).
  GameAdapter? get jogoAtual => _jogo;

  String get _hostId => ambiente.anfitriao?.id ?? '';

  @override
  void Function()? get onStateChanged => _onStateChanged;

  @override
  set onStateChanged(void Function()? callback) {
    _onStateChanged = callback;
    _jogo?.onStateChanged = callback;
  }

  @override
  bool get isAmbienteNoite => true;

  @override
  Map<String, Object?> get ambienteJson => ambiente.toJson();

  @override
  String get gameId => _jogo?.gameId ?? 'ambiente-noite';

  @override
  String get title => _jogo?.title ?? 'Ambiente da noite';

  @override
  int get minPlayers => _jogo?.minPlayers ?? 2;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _jogo?.isFinished ?? false;

  @override
  void definirCodigoSala(String codigo) => ambiente.codigoSala = codigo;

  @override
  bool get jogoAmbienteTerminado =>
      ambiente.fase == FaseAmbiente.jogando && (_jogo?.isFinished ?? false);

  @override
  String? get motivoNaoComecar => _jogo?.motivoNaoComecar;

  @override
  Set<String> get lobbyActionKinds => {
    'ambiente_acao',
    ...?_jogo?.lobbyActionKinds,
  };

  @override
  void definirAnfitriao(String hostId) => _jogo?.definirAnfitriao(hostId);

  @override
  void sincronizarJogadores(List<RoomPlayer> players) {
    final idsSala = {for (final p in players) p.id};
    for (final player in players) {
      final existente = ambiente.jogadorPorId(player.id);
      if (existente == null) {
        ambiente.adicionarJogador(
          JogadorAmbiente(
            id: player.id,
            nome: player.name,
            avatarId: player.avatarId,
            corId: player.corId,
            estilo: player.estilo,
            ehAnfitriao: player.isHost,
            pronto: player.ready,
            conectado: player.connected,
          ),
        );
      } else {
        existente.nome = player.name;
        existente.avatarId = player.avatarId;
        existente.corId = player.corId;
        existente.estilo = player.estilo;
        existente.ehAnfitriao = player.isHost;
        existente.conectado = player.connected;
        // Pronto da sala liga o pronto do ambiente; desligar só
        // pela ação do ambiente (ou queda de conexão).
        if (player.ready) existente.pronto = true;
        if (!player.connected) existente.pronto = false;
      }
    }
    // Quem saiu da sala entre jogos sai do ambiente; durante um
    // jogo, fica marcado desconectado para poder voltar.
    if (ambiente.fase != FaseAmbiente.jogando) {
      for (final jogador in [...ambiente.jogadores]) {
        if (!jogador.ehBot && !idsSala.contains(jogador.id)) {
          ambiente.removerJogador(jogador.id);
        }
      }
    }
  }

  @override
  void setConnected(String playerId, bool connected) {
    ambiente.definirConectado(playerId, connected);
    _jogo?.setConnected(playerId, connected);
  }

  @override
  void start(List<RoomPlayer> players) {
    final jogo = _jogo;
    if (jogo == null) {
      throw StateError('Nenhum jogo da fila preparado para começar.');
    }
    jogo.definirAnfitriao(_hostId);
    jogo.onStateChanged = _onStateChanged;
    jogo.start(players);
  }

  @override
  Map<String, Object?> lobbyViewFor(String playerId) => {
    'isAmbiente': true,
    'ambiente': ambiente.toJson(),
    'faseAmbiente': ambiente.fase.name,
    'jogoAtualId': ambiente.jogoAtualId,
    if (_jogo != null) 'jogo': _jogo!.lobbyViewFor(playerId),
  };

  @override
  Map<String, Object?> viewFor(String playerId) {
    final jogo = _jogo;
    if (jogo == null) {
      return {
        'gameId': 'ambiente-noite',
        'fase': 'ambiente',
        'faseAmbiente': ambiente.fase.name,
        'ambiente': ambiente.toJson(),
        'jogadores': [
          for (final j in ambiente.jogadores)
            {'id': j.id, 'nome': j.nome, 'pontos': 0},
        ],
        'placar': const [],
      };
    }
    // Visão secreta do jogo, intacta; só um resumo público da
    // noite por cima (fase/fila/placar acumulado), sem segredo.
    return {
      ...jogo.viewFor(playerId),
      'ambienteNoite': {
        'fase': ambiente.fase.name,
        'jogoAtualId': ambiente.jogoAtualId,
        'fila': ambiente.fila,
        'pontosNoite': ambiente.pontosNoite,
      },
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final kind = action['kind'];
    if (kind == 'ambiente_acao') {
      return aplicarAmbienteAcao(playerId, action);
    }
    // Na noite, revanche não é decisão só do anfitrião no pódio:
    // ela é votada no ambiente, como o próximo passo.
    if ((kind == 'revanche' || kind == 'jogar_de_novo') &&
        ambiente.fase == FaseAmbiente.jogando) {
      return 'A revanche é votada no ambiente: volte para lá no pódio.';
    }
    final jogo = _jogo;
    if (jogo == null) return 'Nenhum jogo acontecendo agora.';
    return jogo.handleAction(playerId, action);
  }

  @override
  String? aplicarAmbienteAcao(String playerId, Map<String, Object?> action) {
    final acao = action['acao'];
    if (acao is! String || !acoesAmbiente.contains(acao)) {
      return 'Ação do ambiente não reconhecida.';
    }
    String texto(String chave) {
      final valor = action[chave];
      return valor is String ? valor : '';
    }

    int? inteiro(String chave) {
      final valor = action[chave];
      return valor is num ? valor.toInt() : null;
    }

    ResultadoAmbiente resultado;
    switch (acao) {
      case 'pronto':
        resultado = ambiente.marcarPronto(playerId, action['pronto'] != false);
      case 'personagem':
        resultado = ambiente.atualizarPersonagem(
          playerId,
          nome: texto('nome'),
          avatarId: texto('avatarId'),
          corId: texto('corId'),
          estilo: texto('estilo'),
        );
      case 'abrir_catalogo':
        resultado = ambiente.abrirCatalogo(
          playerId,
          votos: inteiro('votos'),
          naFila: inteiro('naFila'),
        );
      case 'votar_jogo':
        resultado = ambiente.votarJogo(playerId, texto('jogoId'));
      case 'confirmar_jogos':
        resultado = ambiente.confirmarVotosJogos(playerId);
      case 'fechar_jogos':
        resultado = ambiente.fecharVotacaoJogos(playerId);
      case 'ver_fila':
        resultado = ambiente.verFila(playerId);
      case 'iniciar_configuracao':
        resultado = ambiente.iniciarConfiguracao(playerId);
      case 'definir_geral':
        resultado = ambiente.definirConfiguracaoGeral(
          playerId,
          ConfiguracaoGeralAmbiente(
            rodadas: inteiro('rodadas') ?? ambiente.configuracaoAtual.rodadas,
            tempoSegundos:
                inteiro('tempoSegundos') ??
                ambiente.configuracaoAtual.tempoSegundos,
            modo: texto('modo').isEmpty
                ? ambiente.configuracaoAtual.modo
                : texto('modo'),
          ),
        );
      case 'definir_quantidade':
        resultado = ambiente.definirQuantidadeItens(
          playerId,
          inteiro('quantidade') ?? ambiente.quantidadeItens,
        );
      case 'avancar_etapa':
        resultado = ambiente.avancarEtapaConfiguracao(
          playerId,
          inteiro('etapa') ?? ambiente.etapaConfiguracao,
        );
      case 'votar_item':
        resultado = ambiente.votarItem(playerId, texto('itemId'));
      case 'confirmar_itens':
        resultado = ambiente.confirmarVotosItens(playerId);
      case 'fechar_itens':
        resultado = ambiente.fecharVotacaoItens(playerId);
      case 'comecar_jogo':
        return _prepararJogo(playerId);
      case 'votar_proximo':
        resultado = ambiente.votarProximo(playerId, texto('passo'));
      case 'confirmar_proximo':
        resultado = ambiente.confirmarVotoProximo(playerId);
      case 'fechar_proximo':
        resultado = ambiente.fecharVotacaoProximo(playerId);
      case 'encerrar':
        resultado = ambiente.encerrarNoite(playerId);
      case 'nova_noite':
        resultado = ambiente.novaNoite(playerId);
      case 'voltar_ambiente':
        return concluirJogoAmbiente();
      case 'cancelar_jogo':
        resultado = ambiente.cancelarJogoAtual(playerId);
        if (resultado.ok) {
          _jogo?.dispose();
          _jogo = null;
        }
      default:
        return 'Ação do ambiente não reconhecida.';
    }
    return resultado.ok ? null : resultado.motivo;
  }

  /// Prepara o jogo configurado (adaptador real) e marca a fase
  /// como jogando. Quem inicia a partida na sala é o servidor,
  /// logo em seguida (`Room.startAmbienteGame`).
  String? _prepararJogo(String playerId) {
    final jogoId = ambiente.jogoAtualId;
    final resultado = ambiente.comecarJogo(playerId);
    if (!resultado.ok) return resultado.motivo;
    _jogo?.dispose();
    _jogo = criarAdaptadorJogoNoite(
      jogoId!,
      ambiente.configuracaoAtual,
      List.of(ambiente.itensSelecionados),
      frasesGuardadas: frasesGuardadas,
      onFraseCriada: onFraseCriada,
    );
    _jogo!.definirAnfitriao(_hostId);
    _jogo!.onStateChanged = _onStateChanged;
    return null;
  }

  @override
  String? concluirJogoAmbiente() {
    final jogo = _jogo;
    if (jogo == null || !jogo.isFinished) {
      return 'O jogo ainda não terminou.';
    }
    final pontos = pontosFinaisDaVisao(jogo.viewFor(_hostId));
    final resultado = ambiente.registrarResultadoJogo(pontos);
    if (!resultado.ok) return resultado.motivo;
    jogo.dispose();
    _jogo = null;
    return null;
  }

  @override
  void dispose() {
    _jogo?.dispose();
    _jogo = null;
    _onStateChanged = null;
  }
}
