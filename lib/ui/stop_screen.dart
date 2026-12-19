/// **Stop!** — telas do jogo, com direção artística própria.
///
/// Arte do jogo: **papel pautado colorido, estilo cartaz**. A cartela
/// clássica da adedonha reinventada: papel creme com pauta azul e
/// margem vermelha, cards com cor viva por categoria/jogador, bordas
/// grossas coloridas, sombra dura deslocada, títulos pesados com
/// sombra de cartaz e a letra sorteada como carimbo forte. Simplificar
/// é tirar elementos simultâneos da tela, NÃO tirar as cores (direção
/// do Cainã, 2026-12-17): partida em tela inteira, sem moldura/card
/// externo, sem cardzinhos de etapas e sem apresentador — mas nada de
/// card branco genérico nem visual apagado.
///
/// Fluxo: antes de cada rodada, UMA tela de explicação com o sorteio
/// da letra (roleta rápida e legível) que só avança no toque, com o
/// relógio pausado (`cena_aberta`/`cena_fechada`); escrita simultânea
/// com um campo por categoria e botão STOP grande (só habilita com
/// tudo preenchido); quem dá STOP abre uma graça curta para os
/// outros terminarem; transição de tela inteira para a validação,
/// categoria por categoria, com a turma votando vale/não vale nas
/// respostas dos outros; placar da rodada simples e pódio com
/// avatares e revanche.
///
/// **Orientação por fase** (ideia do Cainã, 2026-12-17, para testar):
/// celular em pé para explicar a rodada e escrever/digitar; celular
/// deitado para apresentar e votar. Na validação e no placar
/// deitados (correção da captura real, 2026-12-17): título bem
/// pequenininho numa linha só no topo, grade adaptativa com **todas**
/// as respostas visíveis de uma vez (até 12 jogadores, respostas
/// longas, tamanhos reais de celular deitado) **sem rolagem e sem
/// camadas por cima do meio**, botão de confirmar e avatares de
/// quem confirmou menores, embaixo. A troca é por
/// `SystemChrome.setPreferredOrientations` na virada de fase, com
/// aviso discreto para girar só enquanto a tela não girou; girar
/// não perde estado e sair da partida restaura o retrato.
///
/// **Tempo só na hora de responder** (regra geral da Turmora,
/// 2026-12-17): a escrita tem tempo limite e graça do STOP; todas
/// as outras etapas avançam pela confirmação das pessoas, sem
/// relógio empurrando — cada categoria da validação e o placar da
/// rodada só avançam quando todos os jogadores conectados
/// confirmarem (ação `confirmar`; a visão expõe `confirmados` e
/// `todosConfirmaram`), e explicação/transição só saem no toque de
/// cada um. O `avancar` do anfitrião é só saída de emergência.
/// A confirmação de todos nunca vale para a escrita: **enviar é
/// enviar** — preencheu e deu STOP, as respostas travam na tela,
/// sem editar depois e sem botão extra de confirmar.
///
/// **Votação sem botões vale/não vale** (regra do Cainã,
/// 2026-12-17): toda resposta respondida já nasce válida — exceção:
/// só a letra inicial (ex.: só "T") nasce inválida — e quem não
/// respondeu nem aparece na validação. Clicar no card marca a
/// inversão (derrubar/recuperar), clicar de novo desfaz; o estado
/// (VALE/NÃO VALE) aparece no próprio card, com quantas marcas
/// faltam para a maioria inverter. Empate mantém o padrão.
///
/// **Categorias montadas pelo anfitrião** (2026-12-17): nenhuma
/// categoria pronta é imposta. Na configuração por etapas (modo,
/// categorias, ritmo — rodadas, tempo e categorias por rodada —,
/// letras e resumo), o anfitrião marca/desmarca a partir de pelo
/// menos 20 sugestões do jogo visíveis, cria categorias da turma
/// (guardadas no aparelho para partidas futuras, com listar e
/// apagar) e monta a lista final. No lobby da sala, cada jogador
/// pode sugerir uma categoria: ela aparece para o anfitrião, que
/// clica para incluir ou não, com opção de tirar qualquer uma da
/// lista. No solo, os bots sugerem e o humano escolhe. A partida
/// só começa com categorias suficientes escolhidas (pelo menos as
/// de uma rodada; aviso claro enquanto faltar) e o sorteio fica
/// dentro da lista escolhida, sem repetir enquanto houver
/// inéditas. A lista viaja em `StopConfig.categoriasEscolhidasIds`
/// + `categoriasTurma` com `incluirCategoriasDoBanco: false`.
///
/// /// Contratos das outras frentes (programado contra eles):
/// - visão do motor (`StopGame.viewFor`): `fase`
///   (`escrita`/`validacao`/`placar`/`fim`), `rodada`,
///   `totalRodadas`, `letra`, `categorias` (lista de `{id, nome}`),
///   `segundosRestantes`, `relogioPausado`, `minhasRespostas` (mapa
///   categoriaId → texto), `preenchidas`, `possoStop`, `stopPor`,
///   `gracaRestante`, `validacaoCategoria`, `validacaoTotal`,
///   `validacaoRespostas` (validação **anônima e agrupada**: um
///   card por grupo de respostas iguais, sem nome/avatar/cor/id de
///   autor; lista de `{grupoId, texto, quantidade, repetida,
///   padraoValida, validaParcial, minhaMarca, marcasInverter,
///   votantes, precisaParaInverter, possoVotar, minhaResposta}`),
///   `placar` (lista de `{jogadorId, nome,
///   personagem, cor, pontos, pontosRodada}`) e `jogadores`;
/// - ações emitidas por [StopView.onAction] com `kind` e `tipo`
///   iguais: `resposta` (`categoriaId` + `texto`), `stop`,
///   `alternar_validacao` (`grupoId`: clique que marca/desmarca a
///   inversão do grupo inteiro), `confirmar`,
///   `avancar` (emergência do anfitrião),
///   `cena_aberta`, `cena_fechada` e `revanche` — os mesmos tipos da
///   sessão solo (`StopSoloSession.action(tipo, dados, now)`);
/// - sala: [StopAdapter] (`gameId` `stop`) nas telas existentes de
///   anfitrião/convidado; a visão da sala despacha para [StopView]
///   quando `view['gameId'] == 'stop'` (mesma assinatura de
///   `CompleteFraseView`: `view`, `onAction`, `isHost`, `topInset`);
/// - som: trilha por momento com `tocarMomento(..., jogo: 'stop')`
///   (escrita, validação e pódio) e efeitos existentes.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart'
    show DeviceOrientation, HapticFeedback, SystemChrome;
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/stop_categorias_turma.dart' show CategoriasTurmaStore;
import '../data/stop_categories.dart'
    show StopCategoria, stopCategorias, stopCategoriasDoTema;
import '../game/solo_bots.dart' show SoloBot, pickSoloBots;
import '../game/stop_engine.dart' show StopCategoriaTurma, StopConfig;
import '../game/stop_solo.dart'
    show StopSoloConfig, StopSoloSession, stopSugestoesDosBots;
import '../multiplayer/stop_adapter.dart' show StopAdapter;
import '../services/sound_service.dart';
import 'brand.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'game_guide.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'party_common.dart' show EscolhaModoDeJogo, ModoDeJogo, TrocarModoButton;
import 'player_avatar.dart';
import 'sound_control.dart';

/// Paleta própria do Stop: papel pautado, tinta e carimbo.
abstract final class StopColors {
  static const papel = Color(0xFFFFF8EB);
  static const papelEscuro = Color(0xFFF3E8D2);
  static const tinta = Color(0xFF1B2A5C);
  static const tintaSuave = Color(0xFF55618C);
  static const pauta = Color(0xFFA8C4E0);
  static const margem = Color(0xFFE87882);
  static const vermelho = Color(0xFFD62839);
  static const vermelhoEscuro = Color(0xFFA81C2C);
  static const amarelo = Color(0xFFFFC83D);
  static const verde = Color(0xFF2EA471);
  static const branco = Colors.white;
  static const azul = Color(0xFF1976D2);
  static const roxo = Color(0xFF7B2FF7);
  static const rosa = Color(0xFFD81B60);
  static const laranja = Color(0xFFF57C00);
  static const turquesa = Color(0xFF0097A7);
}

/// Par de cores de um card do Stop: [forte] para borda, sombra dura,
/// título e detalhes; [fundo] é o tom claro da mesma cor, para o texto
/// escuro (tinta) continuar legível por cima.
class _CorStop {
  const _CorStop(this.forte, this.fundo);

  final Color forte;
  final Color fundo;
}

/// Paleta que gira por categoria (escrita, chips da explicação, título
/// da validação) e por modo de partida: cada card tem a sua cor.
const List<_CorStop> _paletaStop = [
  _CorStop(StopColors.vermelho, Color(0xFFFFE3E6)),
  _CorStop(StopColors.azul, Color(0xFFDCEEFF)),
  _CorStop(StopColors.verde, Color(0xFFD9F4E5)),
  _CorStop(StopColors.laranja, Color(0xFFFFEAD1)),
  _CorStop(StopColors.roxo, Color(0xFFEBDFFF)),
  _CorStop(StopColors.rosa, Color(0xFFFFDFF0)),
  _CorStop(StopColors.turquesa, Color(0xFFD2F2F5)),
  _CorStop(Color(0xFFC49000), Color(0xFFFFF0BF)),
];

_CorStop _corStop(int indice) => _paletaStop[indice.abs() % _paletaStop.length];

/// Tom claro da cor do jogador, para o fundo dos cards de resposta e
/// do placar (a borda e a sombra usam a cor forte do jogador).
Color _fundoDoJogador(String corId) => Color.alphaBlend(
  corDoJogador(corId).withValues(alpha: 0.22),
  StopColors.papel,
);

/// Sombra dura deslocada de cartaz (sem blur), na cor do card.
List<BoxShadow> _sombraDura(Color cor, [double deslocamento = 4]) => [
  BoxShadow(color: cor, offset: Offset(deslocamento, deslocamento)),
];

/// Título com personalidade de cartaz: peso máximo, cor forte e
/// sombra dura deslocada atrás das letras. Sem fonte nova no app, é o
/// peso + cor + sombra + espaçamento que dão a identidade.
TextStyle _tituloCartaz({
  required Color cor,
  required double tamanho,
  Color sombra = StopColors.amarelo,
  double letterSpacing = 0.2,
}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: letterSpacing,
    height: 1.08,
    shadows: [Shadow(color: sombra, offset: const Offset(2.5, 2.5))],
  );
}

/// O "STOP!" de cartaz: vermelho com sombra amarela e contorno de
/// tinta deslocado, sempre o mesmo nas telas do jogo.
TextStyle _estiloStop(double tamanho) {
  return TextStyle(
    color: StopColors.vermelho,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: 1,
    height: 1,
    shadows: const [
      Shadow(color: StopColors.amarelo, offset: Offset(3, 3)),
      Shadow(color: StopColors.tinta, offset: Offset(6, 6)),
    ],
  );
}

const String _capaStop = 'assets/images/stop/capa.webp';

/// Slug do jogo no registro de trilhas e na sala.
const String stopGameId = 'stop';

/// A fase pede o celular deitado? Explicação e escrita são em pé
/// (digitar); validação, placar e pódio são deitados (apresentar e
/// votar com as respostas espalhadas pela largura).
bool stopFaseDeitada(String fase) =>
    fase == 'validacao' || fase == 'placar' || fase == 'fim';

/// Orientações preferidas da fase, para
/// `SystemChrome.setPreferredOrientations`. Função pura, testável sem
/// aparelho: em pé só retrato; deitado, os dois lados da paisagem.
List<DeviceOrientation> orientacoesPreferidasStop(String fase) =>
    stopFaseDeitada(fase)
    ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
    : const [DeviceOrientation.portraitUp];

// ---------------------------------------------------------------------------
// Leitura tolerante da visão (a rede pode entregar num/String/Map)
// ---------------------------------------------------------------------------

String _str(Object? value, [String fallback = '']) =>
    value is String && value.isNotEmpty ? value : fallback;

int _int(Object? value, [int fallback = 0]) =>
    value is num ? value.round() : fallback;

bool _bool(Object? value) => value == true;

Map<String, Object?> _map(Object? value) =>
    value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : const {};

List<Map<String, Object?>> _mapList(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) _map(item),
      ]
    : const [];

/// Remove acentos e baixa a caixa, para conferir a letra inicial.
String _semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final char in texto.toLowerCase().split('')) {
    final i = de.indexOf(char);
    buffer.write(i >= 0 ? para[i] : char);
  }
  return buffer.toString();
}

bool _comecaComLetra(String texto, String letra) {
  final limpo = _semAcento(texto.trim());
  if (limpo.isEmpty || letra.isEmpty) return false;
  return limpo.startsWith(_semAcento(letra.trim()));
}

/// A visão traz `personagem`/`cor` como índice no catálogo do
/// jogador (contrato do motor); a tela aceita também o id em texto.
String _avatarIdDe(Object? personagem, [Object? avatarId]) {
  if (personagem is num) {
    final i = personagem.round();
    if (i >= 0 && i < playerAvatarOptions.length) {
      return playerAvatarOptions[i].id;
    }
  }
  return _str(personagem, _str(avatarId));
}

String _corIdDe(Object? cor, [Object? corId]) {
  if (cor is num) {
    final i = cor.round();
    if (i >= 0 && i < playerColorOptions.length) {
      return playerColorOptions[i].id;
    }
  }
  return _str(cor, _str(corId));
}

// ---------------------------------------------------------------------------
// Modos e configuração (ponto de integração com o motor)
// ---------------------------------------------------------------------------

/// Modo/tema da partida, como a tela o conhece. O `id` é o valor de
/// `StopConfig.modo`; escolher o modo já acerta rodadas, tempo e
/// categorias por rodada (o anfitrião pode ajustar depois).
class _ModoStop {
  const _ModoStop({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.icon,
    required this.rodadas,
    required this.tempoEscrita,
    required this.categoriasPorRodada,
  });

  final String id;
  final String nome;
  final String descricao;
  final IconData icon;
  final int rodadas;

  /// Tempo de escrita da rodada, em segundos.
  final int tempoEscrita;
  final int categoriasPorRodada;

  String get ritmo =>
      '$rodadas rodadas · ${tempoEscrita}s para escrever · '
      '$categoriasPorRodada categorias';
}

const List<_ModoStop> _modosStop = [
  _ModoStop(
    id: 'classico',
    nome: 'Clássico',
    descricao:
        'A adedonha de sempre: categorias variadas e corrida '
        'pelo STOP.',
    icon: Icons.edit_note_rounded,
    rodadas: 5,
    tempoEscrita: 90,
    categoriasPorRodada: 6,
  ),
  _ModoStop(
    id: 'familia',
    nome: 'Família',
    descricao:
        'Categorias leves para jogar com todo mundo, de '
        'qualquer idade.',
    icon: Icons.family_restroom_rounded,
    rodadas: 5,
    tempoEscrita: 90,
    categoriasPorRodada: 6,
  ),
  _ModoStop(
    id: 'polemica',
    nome: 'Polêmico leve',
    descricao:
        'Categorias de opinião boba para a validação virar '
        'debate e risada.',
    icon: Icons.forum_rounded,
    rodadas: 5,
    tempoEscrita: 90,
    categoriasPorRodada: 6,
  ),
  _ModoStop(
    id: 'relampago',
    nome: 'Relâmpago',
    descricao:
        'Poucas rodadas e relógio apertado: pensou, escreveu, '
        'STOP!',
    icon: Icons.bolt_rounded,
    rodadas: 3,
    tempoEscrita: 45,
    categoriasPorRodada: 5,
  ),
  _ModoStop(
    id: 'maratona',
    nome: 'Maratona',
    descricao: 'Muitas rodadas e cartela cheia, para a noite render.',
    icon: Icons.emoji_events_rounded,
    rodadas: 10,
    tempoEscrita: 90,
    categoriasPorRodada: 8,
  ),
];

/// Uma categoria criada pela turma, guardada no aparelho para
/// partidas futuras ([CategoriasTurmaStore], com migração da
/// chave antiga da tela). Leitura tolerante: registro inválido é
/// ignorado sem quebrar as demais.
class _CategoriaTurma {
  const _CategoriaTurma({
    required this.id,
    required this.nome,
    required this.criadaEm,
  });

  final String id;
  final String nome;
  final DateTime criadaEm;

  /// Para o motor: categoria da turma sem banco de respostas —
  /// quem responde é a turma; no solo, os bots respondem com o
  /// banco parecido/genérico.
  StopCategoriaTurma toCategoriaTurma() =>
      StopCategoriaTurma(id: id, nome: nome);

  static _CategoriaTurma? fromJson(Object? json) {
    if (json is! Map) return null;
    final nome = _str(json['nome']).trim();
    if (nome.isEmpty || nome.length > 40) return null;
    final id = _str(json['id']).trim();
    return _CategoriaTurma(
      id: id.isEmpty ? _idCategoriaTurma(nome) : id,
      nome: nome,
      criadaEm:
          DateTime.tryParse('${json['criadaEm'] ?? ''}') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Id estável de uma categoria da turma, a partir do nome.
String _idCategoriaTurma(String nome) {
  final slug = _semAcento(nome)
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return 'turma_${slug.isEmpty ? 'categoria' : slug}';
}

/// Nome normalizado para dedupe (sem acento, minúsculas, espaços
/// simples): "Desculpa Boa" e "desculpa boa" são a mesma categoria.
String _normalizarNomeCategoria(String nome) =>
    _semAcento(nome).replaceAll(RegExp(r'\s+'), ' ').trim();

/// Chave antiga da tela (antes do [CategoriasTurmaStore]): lida
/// uma vez para migrar, nunca mais gravada.
const String _chaveCategoriasTurmaAntiga = 'turmora_stop_categorias_turma';

/// Sugestões rápidas para inspirar a turma (um toque guarda e usa).
/// Quando a frente do solo entregar sugestões dos bots, elas entram
/// nesta mesma fileira.
const List<String> _sugestoesCategorias = [
  'Desculpa para chegar atrasado',
  'Nome de banda inventada',
  'Coisa que tem na geladeira da vó',
  'Superpoder inútil',
  'Nome de Wi-Fi engraçado',
  'Motivo para faltar na segunda',
  'Apelido de professor',
  'Coisa que sempre some em casa',
];

/// Categorias da turma guardadas no aparelho: store atual +
/// migração da chave antiga (dedupe por nome normalizado).
Future<List<_CategoriaTurma>> _carregarCategoriasTurma() async {
  final guardadas = <_CategoriaTurma>[];
  final vistas = <String>{};
  void adicionar(_CategoriaTurma categoria) {
    if (vistas.add(_normalizarNomeCategoria(categoria.nome))) {
      guardadas.add(categoria);
    }
  }

  try {
    for (final categoria in await const CategoriasTurmaStore().carregar()) {
      adicionar(
        _CategoriaTurma(
          id: categoria.id,
          nome: categoria.nome,
          criadaEm: categoria.criadaEm,
        ),
      );
    }
  } catch (_) {
    // Dado velho/corrompido nunca trava a configuração.
  }
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCategoriasTurmaAntiga);
    if (bruto != null && bruto.isNotEmpty) {
      final lista = jsonDecode(bruto);
      if (lista is List) {
        for (final item in lista) {
          final categoria = _CategoriaTurma.fromJson(item);
          if (categoria != null) adicionar(categoria);
        }
      }
    }
  } catch (_) {
    // Idem: migração é best-effort.
  }
  return guardadas;
}

/// Guarda uma categoria da turma no aparelho (sugestão aprovada,
/// categoria criada, sugestão de bot escolhida no solo).
Future<void> _guardarCategoriaTurma(String nome, {String? autorNome}) async {
  try {
    await const CategoriasTurmaStore().adicionar(nome, autorNome: autorNome);
  } catch (_) {
    // Sem persistência, a categoria vale ao menos nesta partida.
  }
}

Future<void> _apagarCategoriaTurmaGuardada(_CategoriaTurma categoria) async {
  try {
    await const CategoriasTurmaStore().remover(categoria.nome);
    // Some também da chave antiga, para não ressuscitar na migração.
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCategoriasTurmaAntiga);
    if (bruto != null && bruto.isNotEmpty) {
      final lista = jsonDecode(bruto);
      if (lista is List) {
        final restantes = [
          for (final item in lista)
            if (_CategoriaTurma.fromJson(item) case final antiga?)
              if (_normalizarNomeCategoria(antiga.nome) !=
                  _normalizarNomeCategoria(categoria.nome))
                item,
        ];
        await prefs.setString(
          _chaveCategoriasTurmaAntiga,
          jsonEncode(restantes),
        );
      }
    }
  } catch (_) {
    // Apagar é best-effort; a lista da tela já tirou.
  }
}

/// Monta a [StopConfig] da partida a partir das escolhas da tela:
/// a lista final é a que o anfitrião montou (prontas marcadas +
/// turma), sem completar com o banco do tema.
StopConfig _stopConfig({
  required String modo,
  required int rodadas,
  required int tempoEscrita,
  required int categoriasPorRodada,
  required bool letrasDificeis,
  required List<String> categoriasEscolhidasIds,
  required List<StopCategoriaTurma> categoriasTurma,
}) {
  return StopConfig(
    modo: modo,
    rodadas: rodadas,
    tempoEscrita: tempoEscrita,
    categoriasPorRodada: categoriasPorRodada,
    letrasDificeis: letrasDificeis,
    categoriasEscolhidasIds: categoriasEscolhidasIds,
    categoriasTurma: categoriasTurma,
    incluirCategoriasDoBanco: false,
  );
}

/// Cria a sessão solo simulada com a lista final já montada pelo
/// humano (sugestões dos bots escolhidas entram como categorias
/// da turma; as não escolhidas não ficam pendentes na partida).
StopSoloSession _criarSessaoSolo({
  required PlayerProfile profile,
  required StopConfig config,
  required int quantidadeBots,
  required bool ritmoRapido,
  int? seed,
}) {
  final nome = profile.nome.trim();
  return StopSoloSession(
    nome: nome.isEmpty ? 'Você' : nome,
    personagem: profile.avatarId,
    cor: profile.corId,
    estilo: profile.estilo.encode(),
    config: StopSoloConfig(
      stopConfig: config,
      botCount: quantidadeBots,
      fastPace: ritmoRapido,
      botsSugeremCategorias: false,
    ),
    seed: seed,
  );
}

// ---------------------------------------------------------------------------
// Fundo de papel pautado e peças simples
// ---------------------------------------------------------------------------

/// Papel pautado em tela inteira: creme, pauta azul, margem vermelha
/// discreta. Nada se mexe atrás do conteúdo.
class _PapelPautado extends StatelessWidget {
  const _PapelPautado({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Papel quente com degradê suave (creme → rosado): cor e
        // energia sem competir com os cards coloridos por cima.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF3D6), StopColors.papel, Color(0xFFFFE9EC)],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _PautaPainter())),
        child,
      ],
    );
  }
}

class _PautaPainter extends CustomPainter {
  const _PautaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pauta = Paint()
      ..color = StopColors.azul.withValues(alpha: 0.32)
      ..strokeWidth = 1.6;
    for (var y = 44.0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pauta);
    }
    final margem = Paint()
      ..color = StopColors.vermelho.withValues(alpha: 0.5)
      ..strokeWidth = 2.4;
    canvas.drawLine(const Offset(30, 0), Offset(30, size.height), margem);
    // Furos do caderno na margem, em cores da paleta: energia discreta
    // na borda, sem virar elemento competindo com o conteúdo.
    const coresFuro = [
      StopColors.vermelho,
      StopColors.azul,
      StopColors.verde,
      StopColors.laranja,
      StopColors.roxo,
      StopColors.rosa,
    ];
    var i = 0;
    for (var y = 70.0; y < size.height; y += 150, i++) {
      canvas.drawCircle(
        Offset(15, y),
        5,
        Paint()
          ..color = coresFuro[i % coresFuro.length].withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Botão principal do Stop: tinta (ou vermelho) com sombra dura curta,
/// como carimbo no papel.
class _StopButton extends StatelessWidget {
  const _StopButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = StopColors.tinta,
    this.foreground = StopColors.branco,
    this.height = 56,
    this.fontSize = 16,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      duration: TurmoraMotion.micro,
      opacity: enabled ? 1 : 0.45,
      child: TurmoraPressable(
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: enabled ? _sombraDura(StopColors.tinta, 5) : null,
          ),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: height,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: StopColors.tinta, width: 3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: foreground, size: fontSize + 5),
                    SizedBox(width: fontSize > 14 ? 10 : 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          shadows: [
                            Shadow(
                              color: StopColors.tinta.withValues(alpha: 0.35),
                              offset: const Offset(1.5, 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de escolha da configuração (modo, ritmo, bots).
class _StopChip extends StatelessWidget {
  const _StopChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.96,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: _sombraDura(
            selected ? StopColors.tinta : StopColors.amarelo,
            3,
          ),
        ),
        child: Material(
          color: selected ? StopColors.roxo : const Color(0xFFFFF0BF),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              onTap();
            },
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: StopColors.tinta, width: 2.5),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? StopColors.branco : StopColors.tinta,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de seção da configuração, em tinta sobre o papel.
class _SecaoTitulo extends StatelessWidget {
  const _SecaoTitulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: _tituloCartaz(cor: StopColors.tinta, tamanho: 17),
    );
  }
}

void _abrirGuiaStop(BuildContext context) {
  final guide = gameGuideBySlug(stopGameId);
  if (guide == null) return;
  showGameGuide(
    context,
    guide,
    colors: const [TurmoraColors.backgroundLight, TurmoraColors.background],
    accent: StopColors.vermelho,
  );
}

// ---------------------------------------------------------------------------
// Tela do jogo (setup): ações dentro do jogo, como no catálogo
// ---------------------------------------------------------------------------

/// Chip de categoria marcável (banco e sugestões), na cor da vez.
Widget _chipCategoria({
  required String nome,
  required int indice,
  required bool selected,
  required VoidCallback onTap,
  VoidCallback? onRemove,
}) {
  final cor = _corStop(indice);
  return TurmoraPressable(
    scale: 0.96,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: _sombraDura(selected ? StopColors.tinta : cor.forte, 3),
      ),
      child: Material(
        color: selected ? cor.forte : cor.fundo,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            onTap();
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? StopColors.tinta : cor.forte,
                width: 2.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: StopColors.branco,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? StopColors.branco : StopColors.tinta,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tela do **Stop!** dentro do catálogo: primeiro a pessoa decide
/// como quer jogar (sozinho simulado, criar sala ou entrar numa
/// sala) e só depois configura a partida por etapas simples, já
/// adaptada ao modo escolhido. Entrar numa sala não configura
/// nada: vai direto para a leitura do QR code.
class StopSetupScreen extends StatefulWidget {
  const StopSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<StopSetupScreen> createState() => _StopSetupScreenState();
}

class _StopSetupScreenState extends State<StopSetupScreen> {
  static const _etapas = ['Modo', 'Categorias', 'Ritmo', 'Letras', 'Resumo'];

  /// Como a pessoa quer jogar, decidido antes de configurar.
  /// `null` mostra a tela de escolha; trocar de modo volta para ela
  /// sem perder a configuração já feita.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Último modo escolhido, para o card dele aparecer marcado ao
  /// voltar para a tela de escolha.
  late ModoDeJogo? _ultimoModoDeJogo = widget.modoInicial;

  int _etapa = 0;
  _ModoStop _modo = _modosStop.first;
  int _rodadas = _modosStop.first.rodadas;
  int _tempoEscrita = _modosStop.first.tempoEscrita;
  int _categoriasPorRodada = _modosStop.first.categoriasPorRodada;
  bool _letrasDificeis = false;

  // Categorias: a lista é montada pelo anfitrião — prontas
  // marcadas das sugestões do jogo + categorias da turma
  // marcadas. Nada entra imposto: começa vazia.
  List<_CategoriaTurma> _categoriasGuardadas = const [];
  final Set<String> _turmaSelecionadas = {};
  final Set<String> _bancoSelecionadas = {};
  final TextEditingController _novaCategoria = TextEditingController();
  String? _avisoCategoria;

  StopConfig get _config => _stopConfig(
    modo: _modo.id,
    rodadas: _rodadas,
    tempoEscrita: _tempoEscrita,
    categoriasPorRodada: _categoriasPorRodada,
    letrasDificeis: _letrasDificeis,
    categoriasEscolhidasIds: [
      for (final categoria in stopCategorias)
        if (_bancoSelecionadas.contains(categoria.id)) categoria.id,
    ],
    categoriasTurma: [
      for (final categoria in _turmaEscolhidas) categoria.toCategoriaTurma(),
    ],
  );

  int get _minutosEstimados =>
      math.max(1, (_rodadas * (_tempoEscrita + 60) / 60).ceil());

  /// Tema de categorias do modo (relâmpago/maratona são ritmos sobre
  /// o tema clássico, como o motor sanitiza).
  String get _temaEfetivo => switch (_modo.id) {
    'familia' => 'familia',
    'polemica' => 'polemica',
    'criativa' => 'criativa',
    _ => 'classico',
  };

  /// Sugestões do jogo para marcar: as do tema primeiro (sempre
  /// mais de 20), depois o resto do banco.
  List<StopCategoria> get _sugestoesDoJogo {
    final doTema = stopCategoriasDoTema(_temaEfetivo);
    final idsTema = {for (final c in doTema) c.id};
    return [
      ...doTema,
      for (final categoria in stopCategorias)
        if (!idsTema.contains(categoria.id)) categoria,
    ];
  }

  List<_CategoriaTurma> get _turmaEscolhidas => [
    for (final categoria in _categoriasGuardadas)
      if (_turmaSelecionadas.contains(categoria.id)) categoria,
  ];

  int get _totalEscolhidas =>
      _bancoSelecionadas.length + _turmaEscolhidas.length;

  /// Categorias suficientes para começar: pelo menos uma rodada
  /// cheia. (No lobby/solo, sugestões da turma podem completar.)
  bool get _categoriasSuficientes => _totalEscolhidas >= _categoriasPorRodada;

  String get _resumoCategorias => '$_totalEscolhidas escolhidas por você';

  String? get _avisoPool {
    if (_categoriasSuficientes) return null;
    final faltam = _categoriasPorRodada - _totalEscolhidas;
    return 'Falta${faltam == 1 ? '' : 'm'} $faltam '
        'categoria${faltam == 1 ? '' : 's'} para começar: escolha '
        'pelo menos $_categoriasPorRodada (uma rodada cheia). '
        '${_modoDeJogo == ModoDeJogo.solo ? 'As sugestões dos bots também podem completar.' : 'Na sala, as sugestões da turma também podem completar.'}';
  }

  @override
  void initState() {
    super.initState();
    _carregarCategoriasTurma().then((guardadas) {
      if (!mounted) return;
      // Guardadas aparecem para marcar: nada entra imposto.
      setState(() => _categoriasGuardadas = guardadas);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Entrou no jogo: sai a trilha do app, entra a base do Stop
      // (escrita) até a partida começar e os momentos assumirem.
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: stopGameId,
      );
    });
  }

  /// Abre uma tela do jogo e, ao voltar, retoma a trilha base do Stop.
  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: stopGameId,
      );
    }
  }

  @override
  void dispose() {
    _novaCategoria.dispose();
    super.dispose();
  }

  void _criarSala() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    _abrir(HostRoomScreen(adapter: StopAdapter(config: _config)));
  }

  void _jogarSolo() {
    _abrir(StopSoloSetupScreen(config: _config));
  }

  /// Primeira decisão, antes de configurar: entrar numa sala vai
  /// direto para a leitura do QR code; solo e sala seguem para a
  /// configuração por etapas, preservando o que já foi montado.
  void _escolherModoDeJogo(ModoDeJogo modo) {
    if (modo == ModoDeJogo.entrar) {
      _abrir(const JoinRoomScreen());
      return;
    }
    setState(() {
      _modoDeJogo = modo;
      _ultimoModoDeJogo = modo;
    });
  }

  /// Volta à escolha do modo sem perder a configuração já feita.
  void _trocarModoDeJogo() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() => _modoDeJogo = null);
  }

  /// Cria (ou reaproveita) uma categoria da turma: guarda no
  /// aparelho e marca para esta partida (escolha do anfitrião).
  void _adicionarCategoriaTurma(String nomeBruto) {
    final nome = nomeBruto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (nome.isEmpty) return;
    if (nome.length > 40) {
      setState(() => _avisoCategoria = 'Nome muito longo (máx. 40 letras).');
      return;
    }
    final normalizado = _normalizarNomeCategoria(nome);
    final jaGuardada = _categoriasGuardadas.where(
      (c) => _normalizarNomeCategoria(c.nome) == normalizado,
    );
    final doBanco = stopCategorias.where(
      (c) => _normalizarNomeCategoria(c.nome) == normalizado,
    );
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _avisoCategoria = null;
      if (jaGuardada.isNotEmpty) {
        _turmaSelecionadas.add(jaGuardada.first.id);
      } else if (doBanco.isNotEmpty) {
        // Já é sugestão do jogo: marca ela na lista.
        _bancoSelecionadas.add(doBanco.first.id);
        _avisoCategoria = '"$nome" já é sugestão do jogo — marcada!';
      } else {
        final categoria = _CategoriaTurma(
          id: _idCategoriaTurma(nome),
          nome: nome,
          criadaEm: DateTime.now(),
        );
        _categoriasGuardadas = [..._categoriasGuardadas, categoria];
        _turmaSelecionadas.add(categoria.id);
        _guardarCategoriaTurma(nome);
      }
      _novaCategoria.clear();
    });
  }

  void _apagarCategoriaTurma(_CategoriaTurma categoria) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _categoriasGuardadas = [
        for (final c in _categoriasGuardadas)
          if (c.id != categoria.id) c,
      ];
      _turmaSelecionadas.remove(categoria.id);
    });
    _apagarCategoriaTurmaGuardada(categoria);
  }

  /// Atalho explícito do anfitrião: marca as 12 primeiras
  /// sugestões do tema (ele pode desmarcar qualquer uma depois).
  void _marcarSugestoesDoTema() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _bancoSelecionadas.addAll(
        stopCategoriasDoTema(_temaEfetivo).take(12).map((c) => c.id),
      );
    });
  }

  void _limparEscolhas() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _bancoSelecionadas.clear();
      _turmaSelecionadas.clear();
    });
  }

  void _escolherModo(_ModoStop modo) {
    setState(() {
      _modo = modo;
      _rodadas = modo.rodadas;
      _tempoEscrita = modo.tempoEscrita;
      _categoriasPorRodada = modo.categoriasPorRodada;
    });
  }

  Widget _modoCard(_ModoStop modo, int indice) {
    final cor = _corStop(indice);
    final selected = _modo == modo;
    return TurmoraPressable(
      scale: 0.98,
      child: Material(
        color: cor.fundo,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            _escolherModo(modo);
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? StopColors.tinta : cor.forte,
                width: selected ? 3.5 : 2.5,
              ),
              boxShadow: _sombraDura(cor.forte, selected ? 6 : 4),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cor.forte,
                    shape: BoxShape.circle,
                    border: Border.all(color: StopColors.tinta, width: 2.5),
                  ),
                  child: Icon(modo.icon, size: 22, color: StopColors.branco),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        modo.nome,
                        style: _tituloCartaz(
                          cor: StopColors.tinta,
                          tamanho: 17.5,
                          sombra: cor.forte.withValues(alpha: 0.45),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        modo.descricao,
                        style: const TextStyle(
                          color: StopColors.tinta,
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        modo.ritmo,
                        style: TextStyle(
                          color: cor.forte,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 25,
                  color: cor.forte,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _opcoes(
    String titulo,
    List<int> opcoes,
    int valor,
    ValueChanged<int> aoEscolher,
    String Function(int) rotulo,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecaoTitulo(titulo),
        const SizedBox(height: 10),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final opcao in opcoes)
              _StopChip(
                label: rotulo(opcao),
                selected: valor == opcao,
                onTap: () => setState(() => aoEscolher(opcao)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _etapaModo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _modosStop.length; i++) ...[
          _modoCard(_modosStop[i], i),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _opcoes(
          'Rodadas',
          const [3, 5, 7, 10],
          _rodadas,
          (v) => _rodadas = v,
          (v) => '$v rodadas',
        ),
        const SizedBox(height: 22),
        _opcoes(
          'Tempo para escrever',
          const [45, 60, 90, 120],
          _tempoEscrita,
          (v) => _tempoEscrita = v,
          (v) => '${v}s',
        ),
        const SizedBox(height: 22),
        _opcoes(
          'Categorias por rodada',
          const [4, 5, 6, 8, 10],
          _categoriasPorRodada,
          (v) => _categoriasPorRodada = v,
          (v) => '$v categorias',
        ),
        const SizedBox(height: 14),
        Text(
          'Partida de cerca de $_minutosEstimados min, contando a '
          'validação de cada rodada.',
          style: const TextStyle(
            color: StopColors.tintaSuave,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _resumoLinha(IconData icon, String rotulo, String valor, Color cor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 19, color: cor),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              rotulo,
              style: const TextStyle(
                color: StopColors.tintaSuave,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: StopColors.tinta,
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Card de uma opção da configuração (fonte das categorias, letras):
  /// colorido, borda grossa, sombra dura e check quando escolhido.
  Widget _opcaoCard({
    required int indice,
    required IconData icon,
    required String titulo,
    required String descricao,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final cor = _corStop(indice);
    return TurmoraPressable(
      scale: 0.98,
      child: Material(
        color: cor.fundo,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            onTap();
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? StopColors.tinta : cor.forte,
                width: selected ? 3.5 : 2.5,
              ),
              boxShadow: _sombraDura(cor.forte, selected ? 6 : 4),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cor.forte,
                    shape: BoxShape.circle,
                    border: Border.all(color: StopColors.tinta, width: 2.5),
                  ),
                  child: Icon(icon, size: 22, color: StopColors.branco),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: _tituloCartaz(
                          cor: StopColors.tinta,
                          tamanho: 16.5,
                          sombra: cor.forte.withValues(alpha: 0.45),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        descricao,
                        style: const TextStyle(
                          color: StopColors.tinta,
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 25,
                  color: cor.forte,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Etapa das categorias: o anfitrião monta a lista — marca e
  /// desmarca a partir das sugestões do jogo (mais de 20 visíveis),
  /// das categorias da turma guardadas e das que ele criar. Nada
  /// entra imposto; o contador mostra se já dá para começar.
  Widget _etapaCategorias() {
    final sugestoes = _sugestoesDoJogo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SecaoTitulo('Monte a lista de categorias'),
        const SizedBox(height: 6),
        Text(
          _modoDeJogo == ModoDeJogo.solo
              ? 'Toque para marcar e desmarcar. Só entra na partida o '
                    'que você escolher — os bots ainda podem sugerir '
                    'categorias para você incluir ou não.'
              : 'Toque para marcar e desmarcar. Só entra na partida o '
                    'que você escolher — na sala, cada jogador ainda '
                    'pode sugerir uma categoria para você incluir ou '
                    'não.',
          style: const TextStyle(
            color: StopColors.tintaSuave,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _categoriasSuficientes
                ? const Color(0xFFD9F4E5)
                : const Color(0xFFFFF0BF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _categoriasSuficientes
                  ? StopColors.verde
                  : StopColors.laranja,
              width: 2.5,
            ),
            boxShadow: _sombraDura(
              _categoriasSuficientes ? StopColors.verde : StopColors.laranja,
              3,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _categoriasSuficientes
                    ? Icons.check_circle_rounded
                    : Icons.info_rounded,
                color: _categoriasSuficientes
                    ? StopColors.verde
                    : StopColors.laranja,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _categoriasSuficientes
                      ? '$_totalEscolhidas categorias escolhidas — '
                            'já dá para começar!'
                      : '$_totalEscolhidas de $_categoriasPorRodada '
                            'categorias escolhidas para começar.',
                  style: const TextStyle(
                    color: StopColors.tinta,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StopButton(
                label: 'Marcar 12 do tema',
                icon: Icons.playlist_add_check_rounded,
                color: StopColors.azul,
                height: 46,
                fontSize: 13.5,
                onPressed: _marcarSugestoesDoTema,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StopButton(
                label: 'Limpar escolhas',
                icon: Icons.clear_all_rounded,
                color: StopColors.turquesa,
                height: 46,
                fontSize: 13.5,
                onPressed: _totalEscolhidas == 0 ? null : _limparEscolhas,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _SecaoTitulo(
          'Sugestões do jogo (${_bancoSelecionadas.length} marcadas)',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < sugestoes.length; i++)
              _chipCategoria(
                nome: sugestoes[i].nome,
                indice: i,
                selected: _bancoSelecionadas.contains(sugestoes[i].id),
                onTap: () => setState(() {
                  final id = sugestoes[i].id;
                  if (!_bancoSelecionadas.remove(id)) {
                    _bancoSelecionadas.add(id);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const _SecaoTitulo('Categorias da turma'),
        const SizedBox(height: 4),
        const Text(
          'Guardadas neste aparelho para as próximas partidas. '
          'Marque as que entram nesta; apague as que não quiser mais.',
          style: TextStyle(
            color: StopColors.tintaSuave,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        if (_categoriasGuardadas.isEmpty)
          const Text(
            'Nenhuma guardada ainda — crie a primeira aqui embaixo!',
            style: TextStyle(
              color: StopColors.tinta,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          )
        else
          for (var i = 0; i < _categoriasGuardadas.length; i++) ...[
            Builder(
              builder: (context) {
                final categoria = _categoriasGuardadas[i];
                final cor = _corStop(i + 2);
                final marcada = _turmaSelecionadas.contains(categoria.id);
                return Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: cor.fundo,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: marcada ? StopColors.tinta : cor.forte,
                      width: marcada ? 3 : 2.5,
                    ),
                    boxShadow: _sombraDura(cor.forte),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: marcada,
                        activeColor: cor.forte,
                        checkColor: StopColors.branco,
                        side: const BorderSide(
                          color: StopColors.tinta,
                          width: 2,
                        ),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _turmaSelecionadas.add(categoria.id);
                          } else {
                            _turmaSelecionadas.remove(categoria.id);
                          }
                        }),
                      ),
                      Expanded(
                        child: Text(
                          categoria.nome,
                          style: const TextStyle(
                            color: StopColors.tinta,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Apagar categoria guardada',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: StopColors.vermelho,
                        ),
                        onPressed: () => _apagarCategoriaTurma(categoria),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 10),
        const _SecaoTitulo('Criar categoria da turma'),
        const SizedBox(height: 10),
        TextField(
          controller: _novaCategoria,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          style: const TextStyle(
            color: StopColors.tinta,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: 'Ex.: Desculpa para chegar atrasado',
            hintStyle: TextStyle(
              color: StopColors.roxo.withValues(alpha: 0.55),
              fontWeight: FontWeight.w700,
            ),
            counterText: '',
            filled: true,
            fillColor: StopColors.branco,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: StopColors.roxo, width: 2.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: StopColors.roxo, width: 2.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: StopColors.tinta, width: 3.5),
            ),
          ),
          onSubmitted: _adicionarCategoriaTurma,
        ),
        if (_avisoCategoria != null) ...[
          const SizedBox(height: 6),
          Text(
            _avisoCategoria!,
            style: const TextStyle(
              color: StopColors.vermelho,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
        const SizedBox(height: 10),
        _StopButton(
          label: 'Guardar e usar nesta partida',
          icon: Icons.add_circle_rounded,
          color: StopColors.roxo,
          height: 52,
          onPressed: () => _adicionarCategoriaTurma(_novaCategoria.text),
        ),
        const SizedBox(height: 16),
        const _SecaoTitulo('Sugestões para inspirar'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _sugestoesCategorias.length; i++)
              _chipCategoria(
                nome: _sugestoesCategorias[i],
                indice: i + 3,
                selected: _categoriasGuardadas.any(
                  (c) =>
                      _normalizarNomeCategoria(c.nome) ==
                          _normalizarNomeCategoria(_sugestoesCategorias[i]) &&
                      _turmaSelecionadas.contains(c.id),
                ),
                onTap: () => _adicionarCategoriaTurma(_sugestoesCategorias[i]),
              ),
          ],
        ),
        if (_avisoPool != null) ...[
          const SizedBox(height: 16),
          Text(
            _avisoPool!,
            style: const TextStyle(
              color: StopColors.vermelho,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }

  Widget _etapaLetras() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SecaoTitulo('Quais letras entram no sorteio?'),
        const SizedBox(height: 12),
        _opcaoCard(
          indice: 2,
          icon: Icons.abc_rounded,
          titulo: 'Só letras boas',
          descricao:
              'Letras com resposta fácil em quase toda categoria. '
              'Partida rápida e justa para todo mundo.',
          selected: !_letrasDificeis,
          onTap: () => setState(() => _letrasDificeis = false),
        ),
        const SizedBox(height: 12),
        _opcaoCard(
          indice: 0,
          icon: Icons.whatshot_rounded,
          titulo: 'Com letras difíceis',
          descricao:
              'Entram também H, K, Q, W, X, Y e Z no sorteio. '
              'Para quem gosta de sofrer um pouquinho.',
          selected: _letrasDificeis,
          onTap: () => setState(() => _letrasDificeis = true),
        ),
      ],
    );
  }

  Widget _etapaResumo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SecaoTitulo('Resumo da partida'),
        const SizedBox(height: 8),
        _resumoLinha(
          Icons.edit_note_rounded,
          'Modo',
          _modo.nome,
          StopColors.vermelho,
        ),
        _resumoLinha(
          Icons.category_rounded,
          'Categorias',
          '$_categoriasPorRodada por rodada · $_resumoCategorias',
          StopColors.roxo,
        ),
        _resumoLinha(
          Icons.repeat_rounded,
          'Rodadas',
          '$_rodadas · cerca de $_minutosEstimados min',
          StopColors.azul,
        ),
        _resumoLinha(
          Icons.timer_rounded,
          'Tempo de escrita',
          '${_tempoEscrita}s por rodada',
          StopColors.laranja,
        ),
        _resumoLinha(
          Icons.abc_rounded,
          'Letras difíceis',
          _letrasDificeis ? 'Entram no sorteio' : 'Fora do sorteio',
          StopColors.rosa,
        ),
        if (_avisoPool != null) ...[
          const SizedBox(height: 8),
          Text(
            _avisoPool!,
            style: const TextStyle(
              color: StopColors.vermelho,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (_modoDeJogo == ModoDeJogo.solo)
          _StopButton(
            label: 'Jogar sozinho (simulado)',
            icon: Icons.smart_toy_rounded,
            color: StopColors.azul,
            onPressed: _jogarSolo,
          )
        else
          _StopButton(
            label: 'Criar sala e mostrar QR codes',
            icon: Icons.qr_code_2_rounded,
            color: StopColors.vermelho,
            onPressed: _criarSala,
          ),
        const SizedBox(height: 6),
        Center(
          child: TrocarModoButton(
            onPressed: _trocarModoDeJogo,
            cor: StopColors.vermelho,
          ),
        ),
      ],
    );
  }

  Widget _indicadorEtapas() {
    return Row(
      children: [
        for (var i = 0; i < _etapas.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: i <= _etapa
                      ? StopColors.verde
                      : StopColors.azul.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          GestureDetector(
            onTap: i < _etapa
                ? () {
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                    setState(() => _etapa = i);
                  }
                : null,
            child: Container(
              width: i == _etapa ? 34 : 28,
              height: i == _etapa ? 34 : 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i < _etapa
                    ? StopColors.verde
                    : i == _etapa
                    ? StopColors.vermelho
                    : StopColors.amarelo,
                shape: BoxShape.circle,
                border: Border.all(color: StopColors.tinta, width: 2.5),
                boxShadow: _sombraDura(StopColors.tinta, 2.5),
              ),
              child: i < _etapa
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: StopColors.branco,
                    )
                  : Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: i == _etapa
                            ? StopColors.branco
                            : StopColors.tinta,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_modoDeJogo == null) {
      final identidade = stopGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: stopGuide.title,
        subtituloJogo: stopGuide.subtitle,
        capa: stopGuide.capa,
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModoDeJogo,
        onComoJogar: () => _abrirGuiaStop(context),
        selecionado: _modoDeJogo ?? _ultimoModoDeJogo,
      );
    }
    return Scaffold(
      backgroundColor: StopColors.papel,
      body: _PapelPautado(
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Voltar',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: StopColors.tinta,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Text(
                      'CADA UM NO SEU CELULAR',
                      style: TextStyle(
                        color: StopColors.vermelho,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const Spacer(),
                    const BotaoDeSom(tamanho: 36),
                    IconButton(
                      tooltip: 'Como jogar',
                      icon: const Icon(
                        Icons.menu_book_rounded,
                        color: StopColors.tinta,
                      ),
                      onPressed: () => _abrirGuiaStop(context),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TurmoraEntrance(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: StopColors.tinta, width: 3),
                          boxShadow: _sombraDura(StopColors.vermelho, 6),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: Image.asset(
                            _capaStop,
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            cacheWidth: 1000,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'STOP!',
                      textAlign: TextAlign.center,
                      style: _estiloStop(56),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Uma letra, várias categorias e a corrida para '
                      'preencher tudo primeiro. Quem termina aperta '
                      'STOP — e a turma valida resposta por resposta!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: StopColors.tintaSuave,
                        fontSize: 14.5,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _modoDeJogo == ModoDeJogo.solo
                          ? 'Você escolheu jogar sozinho: configure a '
                                'partida e a turma de bots entra com você.'
                          : 'Você é o anfitrião: configure a partida e '
                                'depois mostre os QR codes para a turma.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: StopColors.tintaSuave,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'MONTE A PARTIDA',
                            style: TextStyle(
                              color: StopColors.tinta,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            'ETAPA ${_etapa + 1} DE ${_etapas.length} · '
                            '${_etapas[_etapa].toUpperCase()}',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: StopColors.vermelho,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _indicadorEtapas(),
                    const SizedBox(height: 20),
                    TurmoraAnimatedSwap(
                      child: KeyedSubtree(
                        key: ValueKey('stop-setup-etapa-$_etapa'),
                        child: switch (_etapa) {
                          0 => _etapaModo(),
                          1 => _etapaCategorias(),
                          2 => _etapaRitmo(),
                          3 => _etapaLetras(),
                          _ => _etapaResumo(),
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _StopButton(
                            label: 'Voltar',
                            icon: Icons.arrow_back_rounded,
                            color: StopColors.turquesa,
                            foreground: StopColors.branco,
                            height: 50,
                            onPressed: _etapa == 0
                                ? _trocarModoDeJogo
                                : () => setState(() => _etapa--),
                          ),
                        ),
                        if (_etapa < _etapas.length - 1)
                          const SizedBox(width: 12),
                        if (_etapa < _etapas.length - 1)
                          Expanded(
                            flex: 2,
                            child: _StopButton(
                              label: 'Continuar: ${_etapas[_etapa + 1]}',
                              icon: Icons.arrow_forward_rounded,
                              color: StopColors.roxo,
                              height: 50,
                              onPressed: () => setState(() => _etapa++),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _modoDeJogo == ModoDeJogo.solo
                          ? 'Sem sala nem QR code: é você contra a turma '
                                'de bots, neste celular mesmo.'
                          : 'Todos na mesma rede Wi-Fi. O anfitrião mostra '
                                'os QR codes e a turma entra pelo próprio '
                                'celular.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: StopColors.tintaSuave,
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

// ---------------------------------------------------------------------------
// Categorias no lobby da sala (antes de começar)
// ---------------------------------------------------------------------------

/// Painel das categorias no lobby do Stop: a lista final montada
/// pelo anfitrião, as sugestões dos jogadores esperando a decisão
/// dele e (para o anfitrião) as sugestões do jogo para
/// marcar/desmarcar. Cada jogador pode sugerir uma categoria; o
/// anfitrião clica para incluir ou não, com opção de tirar
/// qualquer uma da lista. A partida só começa com categorias
/// suficientes (aviso no painel e trava na sala).
class StopLobbyCategorias extends StatefulWidget {
  const StopLobbyCategorias({
    super.key,
    required this.view,
    required this.isHost,
    required this.onAction,
  });

  /// Visão do lobby do jogo (`extraJogo` da sala).
  final Map<String, Object?> view;
  final bool isHost;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<StopLobbyCategorias> createState() => _StopLobbyCategoriasState();
}

class _StopLobbyCategoriasState extends State<StopLobbyCategorias> {
  final TextEditingController _sugestao = TextEditingController();

  @override
  void dispose() {
    _sugestao.dispose();
    super.dispose();
  }

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  void _enviarSugestao() {
    final nome = _sugestao.text.trim();
    if (nome.isEmpty) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    _acao('sugerir_categoria', {'nome': nome});
    if (widget.isHost) _guardarCategoriaTurma(nome);
    _sugestao.clear();
  }

  Widget _botaoPequeno({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return _StopButton(
      label: label,
      icon: icon,
      color: color,
      height: 38,
      fontSize: 12.5,
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final listaFinal = _mapList(view['categoriasDaPartida']);
    final sugestoesJogo = _mapList(view['sugestoesDoJogo']);
    final sugestoes = _mapList(view['sugestoes']);
    final precisa = _int(view['categoriasPorRodada'], 6);
    final motivo = _str(view['motivoNaoComecar']);
    final minhaAtiva = sugestoes.where(
      (s) => s['minha'] == true && s['status'] != 'recusada',
    );
    final podeSugerir = widget.isHost || minhaAtiva.isEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: StopColors.papel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: StopColors.tinta, width: 3),
        boxShadow: _sombraDura(StopColors.vermelho, 5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.category_rounded,
                color: StopColors.vermelho,
                size: 22,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Categorias da partida',
                  style: _tituloCartaz(cor: StopColors.tinta, tamanho: 17),
                ),
              ),
              Text(
                '${listaFinal.length} na lista',
                style: const TextStyle(
                  color: StopColors.tintaSuave,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.isHost
                ? 'Você monta a lista: marque as sugestões do jogo, '
                      'inclua as sugestões da turma e tire o que não '
                      'quiser. Precisa de pelo menos $precisa para '
                      'começar.'
                : 'O anfitrião monta a lista. Sugira uma categoria: '
                      'se ele incluir, ela entra na partida!',
            style: const TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          if (motivo.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0BF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: StopColors.laranja, width: 2.5),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_rounded,
                    color: StopColors.laranja,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      motivo,
                      style: const TextStyle(
                        color: StopColors.tinta,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (listaFinal.isEmpty)
            const Text(
              'Nenhuma categoria na lista ainda.',
              style: TextStyle(
                color: StopColors.tinta,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < listaFinal.length; i++)
                  _chipCategoria(
                    nome: _str(listaFinal[i]['nome']),
                    indice: i,
                    selected: true,
                    onTap: () {},
                    onRemove: widget.isHost
                        ? () => _acao('remover_categoria', {
                            'categoriaId': _str(listaFinal[i]['id']),
                          })
                        : null,
                  ),
              ],
            ),
          if (sugestoes.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SecaoTitulo('Sugestões da turma'),
            const SizedBox(height: 10),
            for (var i = 0; i < sugestoes.length; i++) ...[
              Builder(
                builder: (context) {
                  final sugestao = sugestoes[i];
                  final status = _str(sugestao['status'], 'pendente');
                  final cor = _corStop(i + 3);
                  return Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: cor.fundo,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cor.forte, width: 2.5),
                      boxShadow: _sombraDura(cor.forte, 3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            PlayerAvatar(
                              avatarId: _str(
                                sugestao['autorAvatarId'],
                                'raposa',
                              ),
                              corId: _str(sugestao['autorCorId'], 'amarelo'),
                              estilo: AvatarStyle.decode(
                                sugestao['autorEstilo'] as String?,
                              ),
                              size: 30,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _str(sugestao['nome']),
                                    style: const TextStyle(
                                      color: StopColors.tinta,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    sugestao['minha'] == true
                                        ? 'sua sugestão'
                                        : 'sugestão de '
                                              '${_str(sugestao['autorNome'], 'jogador')}',
                                    style: const TextStyle(
                                      color: StopColors.tintaSuave,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              switch (status) {
                                'aprovada' => 'NA LISTA ✓',
                                'recusada' => 'NÃO ENTROU',
                                _ => 'ESPERANDO',
                              },
                              style: TextStyle(
                                color: status == 'aprovada'
                                    ? StopColors.verde
                                    : status == 'recusada'
                                    ? StopColors.vermelho
                                    : StopColors.laranja,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        if (widget.isHost && status == 'pendente') ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _botaoPequeno(
                                  label: 'Incluir na lista',
                                  icon: Icons.add_circle_rounded,
                                  color: StopColors.verde,
                                  onPressed: () {
                                    _guardarCategoriaTurma(
                                      _str(sugestao['nome']),
                                      autorNome: _str(sugestao['autorNome']),
                                    );
                                    _acao('aprovar_categoria', {
                                      'sugestaoId': _str(sugestao['id']),
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _botaoPequeno(
                                  label: 'Não incluir',
                                  icon: Icons.cancel_rounded,
                                  color: StopColors.vermelho,
                                  onPressed: () => _acao('recusar_categoria', {
                                    'sugestaoId': _str(sugestao['id']),
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (widget.isHost && status == 'aprovada') ...[
                          const SizedBox(height: 10),
                          _botaoPequeno(
                            label: 'Tirar da lista',
                            icon: Icons.remove_circle_rounded,
                            color: StopColors.vermelho,
                            onPressed: () => _acao('recusar_categoria', {
                              'sugestaoId': _str(sugestao['id']),
                            }),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
          const SizedBox(height: 8),
          if (podeSugerir) ...[
            _SecaoTitulo(
              widget.isHost
                  ? 'Criar categoria da turma'
                  : 'Sugerir uma categoria',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sugestao,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(
                      color: StopColors.tinta,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ex.: Superpoder inútil',
                      hintStyle: TextStyle(
                        color: StopColors.roxo.withValues(alpha: 0.55),
                        fontWeight: FontWeight.w700,
                      ),
                      counterText: '',
                      filled: true,
                      fillColor: StopColors.branco,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: StopColors.roxo,
                          width: 2.5,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: StopColors.roxo,
                          width: 2.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: StopColors.tinta,
                          width: 3.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _enviarSugestao(),
                  ),
                ),
                const SizedBox(width: 9),
                SizedBox(
                  width: 118,
                  child: _botaoPequeno(
                    label: widget.isHost ? 'Adicionar' : 'Sugerir',
                    icon: Icons.send_rounded,
                    color: StopColors.roxo,
                    onPressed: _enviarSugestao,
                  ),
                ),
              ],
            ),
          ] else
            const Text(
              'Sua sugestão já foi enviada — o anfitrião decide se '
              'ela entra na lista.',
              style: TextStyle(
                color: StopColors.tintaSuave,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          if (widget.isHost && sugestoesJogo.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _SecaoTitulo('Sugestões do jogo'),
            const SizedBox(height: 6),
            const Text(
              'Toque para marcar e desmarcar as categorias prontas.',
              style: TextStyle(
                color: StopColors.tintaSuave,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < sugestoesJogo.length; i++)
                  _chipCategoria(
                    nome: _str(sugestoesJogo[i]['nome']),
                    indice: i,
                    selected: sugestoesJogo[i]['selecionada'] == true,
                    onTap: () => _acao('alternar_categoria', {
                      'categoriaId': _str(sugestoesJogo[i]['id']),
                    }),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Jogar sozinho (simulado)
// ---------------------------------------------------------------------------

/// Configuração da partida solo: quantidade de bots, ritmo e a
/// lista de categorias — os bots **sugerem** categorias (uma
/// cada) e o humano, anfitrião, escolhe o que entra, junto das
/// sugestões do jogo e das categorias da turma da configuração.
/// A partida só começa com categorias suficientes escolhidas.
class StopSoloSetupScreen extends StatefulWidget {
  const StopSoloSetupScreen({super.key, required this.config});

  /// Configuração montada na tela do jogo (modo, rodadas, tempo,
  /// categorias por rodada e a pré-seleção de categorias).
  final StopConfig config;

  @override
  State<StopSoloSetupScreen> createState() => _StopSoloSetupScreenState();
}

class _StopSoloSetupScreenState extends State<StopSoloSetupScreen> {
  int _quantidadeBots = 5;
  bool _ritmoRapido = true;
  PlayerProfile _profile = const PlayerProfile();

  /// Semente da mesa: os bots mostrados aqui (sugerindo) são os
  /// mesmos da partida, porque a sessão sorteia com a mesma.
  final int _seed = math.Random().nextInt(1 << 31);

  /// Escolhas do humano: sugestões do jogo marcadas, categorias
  /// da turma marcadas e sugestões dos bots incluídas (por nome).
  late final Set<String> _bancoSelecionadas = {
    ...widget.config.categoriasEscolhidasIds,
  };
  late final Set<String> _turmaSelecionadas = {
    for (final categoria in widget.config.categoriasTurma) categoria.id,
  };
  final Set<String> _botsIncluidas = {};

  @override
  void initState() {
    super.initState();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: stopGameId,
    );
    carregarPerfilLocal().then((profile) {
      if (mounted) setState(() => _profile = profile);
    });
  }

  /// Bots da mesa (mesmo sorteio da sessão, pela semente).
  List<SoloBot> get _bots => pickSoloBots(
    _quantidadeBots,
    math.Random(_seed),
    excludeAvatarId: _profile.avatarId,
  );

  /// Uma sugestão de categoria por bot, estável nesta tela.
  List<({SoloBot bot, String nome})> get _sugestoesDosBots {
    final nomes = [...stopSugestoesDosBots]..shuffle(math.Random(_seed + 1));
    final vistos = <String>{};
    final sugestoes = <({SoloBot bot, String nome})>[];
    for (final bot in _bots) {
      for (final nome in nomes) {
        if (vistos.add(_normalizarNomeCategoria(nome))) {
          sugestoes.add((bot: bot, nome: nome));
          break;
        }
      }
    }
    return sugestoes;
  }

  List<StopCategoria> get _sugestoesDoJogo {
    final doTema = stopCategoriasDoTema(widget.config.tema);
    final idsTema = {for (final c in doTema) c.id};
    return [
      ...doTema,
      for (final categoria in stopCategorias)
        if (!idsTema.contains(categoria.id)) categoria,
    ];
  }

  int get _totalEscolhidas =>
      _bancoSelecionadas.length +
      widget.config.categoriasTurma
          .where((c) => _turmaSelecionadas.contains(c.id))
          .length +
      _sugestoesDosBots.where((s) => _botsIncluidas.contains(s.nome)).length;

  bool get _categoriasSuficientes =>
      _totalEscolhidas >= widget.config.categoriasPorRodada;

  /// Lista final montada pelo humano para a partida solo.
  StopConfig get _configFinal {
    final turma = <StopCategoriaTurma>[
      for (final categoria in widget.config.categoriasTurma)
        if (_turmaSelecionadas.contains(categoria.id)) categoria,
      for (final sugestao in _sugestoesDosBots)
        if (_botsIncluidas.contains(sugestao.nome))
          StopCategoriaTurma(
            id: _idCategoriaTurma(sugestao.nome),
            nome: sugestao.nome,
            autorId: sugestao.bot.id,
          ),
    ];
    return widget.config.copyWith(
      categoriasEscolhidasIds: [
        for (final categoria in stopCategorias)
          if (_bancoSelecionadas.contains(categoria.id)) categoria.id,
      ],
      categoriasTurma: turma,
      incluirCategoriasDoBanco: false,
    );
  }

  Future<void> _comecar() async {
    if (!_categoriasSuficientes) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    // Sugestões dos bots incluídas ficam guardadas no aparelho
    // como categorias da turma para as próximas partidas.
    for (final sugestao in _sugestoesDosBots) {
      if (_botsIncluidas.contains(sugestao.nome)) {
        _guardarCategoriaTurma(sugestao.nome, autorNome: sugestao.bot.name);
      }
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StopSoloGameScreen(
          profile: _profile,
          config: _configFinal,
          quantidadeBots: _quantidadeBots,
          ritmoRapido: _ritmoRapido,
          seed: _seed,
        ),
      ),
    );
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: stopGameId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sugestoesBots = _sugestoesDosBots;
    final sugestoesJogo = _sugestoesDoJogo;
    return Scaffold(
      backgroundColor: StopColors.papel,
      body: _PapelPautado(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: StopColors.tinta,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'JOGAR SOZINHO',
                    style: TextStyle(
                      color: StopColors.vermelho,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const Spacer(),
                  const BotaoDeSom(tamanho: 36),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Você contra a turma\nsimulada!',
                style: _tituloCartaz(
                  cor: StopColors.vermelho,
                  tamanho: 36,
                  sombra: StopColors.amarelo,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Partida completa de Stop com jogadores simulados: '
                'letra sorteada, categorias, corrida pelo botão STOP '
                'e validação resposta por resposta. Sem Wi-Fi, sem '
                'esperar ninguém.',
                style: TextStyle(
                  color: StopColors.tintaSuave,
                  fontSize: 14.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              PlayerProfileCard(
                profile: _profile,
                onTap: () async {
                  final profile = await showPlayerProfileSheet(
                    context,
                    initial: _profile,
                  );
                  if (profile != null && mounted) {
                    setState(() => _profile = profile);
                  }
                },
              ),
              const SizedBox(height: 24),
              const _SecaoTitulo('Jogadores simulados'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final quantidade in const [3, 5, 7, 9, 11])
                    _StopChip(
                      label: '$quantidade bots',
                      selected: _quantidadeBots == quantidade,
                      onTap: () => setState(() => _quantidadeBots = quantidade),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SecaoTitulo('Ritmo rápido para testar'),
                        SizedBox(height: 3),
                        Text(
                          'Bots respondem e votam mais depressa e os '
                          'tempos da rodada encurtam.',
                          style: TextStyle(
                            color: StopColors.tintaSuave,
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Switch(
                    value: _ritmoRapido,
                    activeThumbColor: StopColors.branco,
                    activeTrackColor: StopColors.vermelho,
                    onChanged: (v) => setState(() => _ritmoRapido = v),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const _SecaoTitulo('Categorias da partida'),
              const SizedBox(height: 6),
              Text(
                'Você é o anfitrião: só entra o que você marcar. '
                'Escolha pelo menos '
                '${widget.config.categoriasPorRodada} categorias '
                '(uma rodada cheia) — $_totalEscolhidas escolhidas.',
                style: const TextStyle(
                  color: StopColors.tintaSuave,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StopButton(
                      label: 'Marcar 12 do tema',
                      icon: Icons.playlist_add_check_rounded,
                      color: StopColors.azul,
                      height: 46,
                      fontSize: 13.5,
                      onPressed: () => setState(() {
                        _bancoSelecionadas.addAll(
                          stopCategoriasDoTema(widget.config.tema)
                              .take(12)
                              .map((c) => c.id),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StopButton(
                      label: 'Limpar escolhas',
                      icon: Icons.clear_all_rounded,
                      color: StopColors.turquesa,
                      height: 46,
                      fontSize: 13.5,
                      onPressed: _totalEscolhidas == 0
                          ? null
                          : () => setState(() {
                              _bancoSelecionadas.clear();
                              _turmaSelecionadas.clear();
                              _botsIncluidas.clear();
                            }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _SecaoTitulo('Sugestões dos bots'),
              const SizedBox(height: 4),
              const Text(
                'Cada bot sugeriu uma categoria. Toque para incluir '
                'ou tirar da lista.',
                style: TextStyle(
                  color: StopColors.tintaSuave,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < sugestoesBots.length; i++)
                    _chipCategoria(
                      nome:
                          '${sugestoesBots[i].nome} · '
                          '${sugestoesBots[i].bot.name}',
                      indice: i + 4,
                      selected: _botsIncluidas.contains(sugestoesBots[i].nome),
                      onTap: () => setState(() {
                        final nome = sugestoesBots[i].nome;
                        if (!_botsIncluidas.remove(nome)) {
                          _botsIncluidas.add(nome);
                        }
                      }),
                    ),
                ],
              ),
              if (widget.config.categoriasTurma.isNotEmpty) ...[
                const SizedBox(height: 20),
                const _SecaoTitulo('Categorias da turma'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (
                      var i = 0;
                      i < widget.config.categoriasTurma.length;
                      i++
                    )
                      _chipCategoria(
                        nome: widget.config.categoriasTurma[i].nome,
                        indice: i + 2,
                        selected: _turmaSelecionadas.contains(
                          widget.config.categoriasTurma[i].id,
                        ),
                        onTap: () => setState(() {
                          final id = widget.config.categoriasTurma[i].id;
                          if (!_turmaSelecionadas.remove(id)) {
                            _turmaSelecionadas.add(id);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              _SecaoTitulo(
                'Sugestões do jogo (${_bancoSelecionadas.length} marcadas)',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < sugestoesJogo.length; i++)
                    _chipCategoria(
                      nome: sugestoesJogo[i].nome,
                      indice: i,
                      selected: _bancoSelecionadas.contains(
                        sugestoesJogo[i].id,
                      ),
                      onTap: () => setState(() {
                        final id = sugestoesJogo[i].id;
                        if (!_bancoSelecionadas.remove(id)) {
                          _bancoSelecionadas.add(id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (!_categoriasSuficientes) ...[
                Text(
                  'Faltam ${widget.config.categoriasPorRodada - _totalEscolhidas} '
                  'categorias para começar: marque sugestões do jogo, '
                  'da turma ou dos bots.',
                  style: const TextStyle(
                    color: StopColors.vermelho,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _StopButton(
                label: 'Começar partida solo',
                icon: Icons.play_arrow_rounded,
                color: StopColors.vermelho,
                onPressed: _categoriasSuficientes ? _comecar : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Partida solo em andamento, na mesma tela de partida da sala
/// ([StopView]), alimentada pela [StopSoloSession] local: o timer da
/// tela chama `step` e as ações da tela viram
/// `action(tipo, dados, now)`.
class StopSoloGameScreen extends StatefulWidget {
  const StopSoloGameScreen({
    super.key,
    required this.profile,
    required this.config,
    required this.quantidadeBots,
    required this.ritmoRapido,
    this.seed,
  });

  final PlayerProfile profile;
  final StopConfig config;
  final int quantidadeBots;
  final bool ritmoRapido;

  /// Semente da mesa (os bots que sugeriram categorias na tela
  /// anterior são os mesmos da partida).
  final int? seed;

  @override
  State<StopSoloGameScreen> createState() => _StopSoloGameScreenState();
}

class _StopSoloGameScreenState extends State<StopSoloGameScreen> {
  late final StopSoloSession _session;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _session = _criarSessaoSolo(
      profile: widget.profile,
      config: widget.config,
      quantidadeBots: widget.quantidadeBots,
      ritmoRapido: widget.ritmoRapido,
      seed: widget.seed,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _session.step(DateTime.now());
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StopColors.papel,
      body: Stack(
        children: [
          Positioned.fill(
            child: StopView(
              view: _session.view(DateTime.now()),
              isHost: true,
              topInset: 56,
              onAction: (action) {
                final tipo = _str(action['tipo'], _str(action['kind']));
                if (tipo.isEmpty) return;
                _session.action(tipo, action, DateTime.now());
                if (mounted) setState(() {});
              },
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  color: StopColors.tinta.withValues(alpha: 0.75),
                  tooltip: 'Sair da partida solo',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partida em tela inteira
// ---------------------------------------------------------------------------

/// A partida do Stop em tela inteira, a partir da visão que o
/// anfitrião enviou para este jogador (ou da sessão solo). Devolve
/// ações por [onAction] com `kind` e `tipo` iguais (ver o cabeçalho
/// do arquivo). Mesma assinatura de `CompleteFraseView`, para a sala
/// despachar por `view['gameId'] == 'stop'`.
class StopView extends StatefulWidget {
  const StopView({
    super.key,
    required this.view,
    required this.onAction,
    required this.isHost,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;
  final bool isHost;

  /// Respiro no topo do conteúdo (o X de sair sobreposto no solo e
  /// na sala pede um respiro maior para não cobrir o cronômetro).
  final double topInset;

  @override
  State<StopView> createState() => _StopViewState();
}

class _StopViewState extends State<StopView> {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  /// Um campo por categoria da rodada, guardado por
  /// rodada+categoria para a digitação sobreviver às atualizações da
  /// visão (o cronômetro redesenha a tela a cada segundo).
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, Timer> _debounce = {};

  /// Campos que o jogador já mexeu: a visão não sobrescreve a
  /// digitação dele ao ecoar a resposta enviada.
  final Set<String> _touched = {};

  /// Rodadas cuja explicação já foi mostrada (uma por rodada) e
  /// rodadas cuja transição de validação já passou.
  final Set<int> _explicacoesMostradas = {};
  final Set<int> _transicoesValidacao = {};
  bool _explicacaoAberta = false;
  bool _transicaoValidacaoAberta = false;
  int _ultimaRodada = -1;

  /// Cena explicativa/transição já avisada ao jogo (`cena_aberta`),
  /// para o relógio pausar durante a leitura.
  String? _cenaAvisada;
  bool _cenaSyncAgendado = false;

  /// Último momento sonoro pedido (a trilha só troca quando o momento
  /// muda de verdade, nunca a cada rebuild do cronômetro).
  MomentoSonoro? _ultimoMomento;

  /// Marca de inversão otimista local por grupoId na categoria
  /// atual, até a visão confirmar em `minhaMarca`.
  final Map<String, bool> _marcaLocal = {};
  String _marcaLocalCategoria = '';

  /// Confirmação otimista local (chave fase+rodada+categoria), até a
  /// visão confirmar em `confirmados`/`euConfirmei`.
  String? _confirmadoLocal;

  /// Rodada em que eu apertei STOP: enviar é enviar, as respostas
  /// travam na hora (sem esperar a visão confirmar).
  int? _deiStopRodada;

  /// Orientação já pedida ao sistema (`true` deitado, `false` em pé):
  /// só chama `setPreferredOrientations` quando a fase vira de grupo.
  bool? _deitadaAplicada;

  /// (Sem aviso temporizado por cima do conteúdo: a pílula de
  /// girar só aparece enquanto a tela ainda não girou.)

  Map<String, Object?> get view => widget.view;
  String get _fase => _str(view['fase'], 'aguardando');
  int get _rodada => _int(view['rodada'], 1);
  int get _totalRodadas => _int(view['totalRodadas'], 5);
  String get _letra => _str(view['letra'], '?').toUpperCase();
  int get _segundosRestantes => _int(view['segundosRestantes']);
  bool get _relogioPausado => _bool(view['relogioPausado']);
  List<Map<String, Object?>> get _categorias => _mapList(view['categorias']);
  Map<String, Object?> get _minhasRespostas => _map(view['minhasRespostas']);
  List<Map<String, Object?>> get _jogadores => _mapList(view['jogadores']);
  List<Map<String, Object?>> get _placar => _mapList(view['placar']);

  String get _meuId =>
      _str(view['meuId'], _str(view['euId'], _str(view['jogadorId'])));

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  void initState() {
    super.initState();
    _ultimaRodada = _rodada;
    _sincronizarOrientacao();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizarMomento();
      _talvezOverlays();
    });
  }

  @override
  void didUpdateWidget(StopView old) {
    super.didUpdateWidget(old);
    final faseAntiga = _str(old.view['fase'], 'aguardando');
    // Revanche: a nova partida merece explicação e transição outra vez.
    if (faseAntiga == 'fim' && _fase == 'escrita') {
      _explicacoesMostradas.clear();
      _transicoesValidacao.clear();
      _transicaoValidacaoAberta = false;
      _limparCampos();
    }
    if (_rodada != _ultimaRodada) {
      _ultimaRodada = _rodada;
      if (_fase == 'escrita') _limparCampos();
    }
    if (_fase != 'validacao') _transicaoValidacaoAberta = false;
    if (_fase != 'escrita') _explicacaoAberta = false;
    _sincronizarOrientacao();
    _reagirMudancas(old);
    _sincronizarMomento();
    _talvezOverlays();
  }

  @override
  void dispose() {
    // Sair da partida restaura a orientação padrão do app (retrato,
    // como no `main`): home, lobby e setup são em pé.
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    for (final timer in _debounce.values) {
      timer.cancel();
    }
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Pede a orientação da fase ao sistema, só quando o grupo muda
  /// (em pé ↔ deitado). Girar a tela não recria o estado: respostas
  /// digitadas, votos e confirmações ficam onde estavam.
  void _sincronizarOrientacao() {
    final deitada = stopFaseDeitada(_fase);
    if (_deitadaAplicada == deitada) return;
    _deitadaAplicada = deitada;
    SystemChrome.setPreferredOrientations(orientacoesPreferidasStop(_fase));
  }

  /// A tela está deitada agora (largura maior que a altura)?
  bool get _telaDeitada {
    final tamanho = MediaQuery.sizeOf(context);
    return tamanho.width > tamanho.height;
  }

  /// Pílula discreta pedindo para girar o celular: só enquanto a
  /// tela ainda não girou para a orientação da fase — nunca como
  /// camada por cima das respostas já deitadas. Não bloqueia toque.
  Widget _avisoGirar() {
    final querDeitada = stopFaseDeitada(_fase);
    final visivel = querDeitada != _telaDeitada;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 16,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: TurmoraMotion.swap,
          opacity: visivel ? 1 : 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: StopColors.tinta,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: StopColors.amarelo, width: 2.5),
                boxShadow: _sombraDura(StopColors.tinta, 3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    querDeitada
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                    size: 18,
                    color: StopColors.amarelo,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    querDeitada
                        ? 'Vire o celular deitado'
                        : 'Vire o celular em pé',
                    style: const TextStyle(
                      color: StopColors.branco,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _limparCampos() {
    for (final timer in _debounce.values) {
      timer.cancel();
    }
    _debounce.clear();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _touched.clear();
    _marcaLocal.clear();
    _marcaLocalCategoria = '';
    _confirmadoLocal = null;
    _deiStopRodada = null;
  }

  /// Momento sonoro da fase atual, no registro do jogo `stop`
  /// (escrita, validação e pódio; o placar mantém a validação).
  MomentoSonoro get _momentoAtual => switch (_fase) {
    'validacao' || 'placar' => MomentoSonoro.validacao,
    'fim' => MomentoSonoro.podio,
    _ => MomentoSonoro.escrita,
  };

  void _sincronizarMomento() {
    final momento = _momentoAtual;
    if (momento == _ultimoMomento) return;
    _ultimoMomento = momento;
    ServicoDeSom.instancia.tocarMomento(momento, jogo: stopGameId);
  }

  /// Telas inteiras que esperam o toque: a explicação da rodada (uma
  /// por rodada, ao abrir a escrita, com o sorteio da letra) e a
  /// transição para a validação (uma por rodada). Enquanto qualquer
  /// uma estiver aberta, a cena pausa o relógio da fase.
  void _talvezOverlays() {
    if (!mounted) return;
    if (!_explicacaoAberta &&
        _fase == 'escrita' &&
        !_explicacoesMostradas.contains(_rodada)) {
      _explicacoesMostradas.add(_rodada);
      ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta, volumeRelativo: 0.8);
      HapticFeedback.lightImpact();
      setState(() => _explicacaoAberta = true);
      return;
    }
    if (_explicacaoAberta || _transicaoValidacaoAberta) return;
    if (_fase == 'validacao' && !_transicoesValidacao.contains(_rodada)) {
      _transicoesValidacao.add(_rodada);
      ServicoDeSom.instancia.efeito(EfeitoSonoro.tensao, volumeRelativo: 0.9);
      HapticFeedback.mediumImpact();
      setState(() => _transicaoValidacaoAberta = true);
    }
  }

  /// Som e háptico nas viradas (a visão chega a cada segundo por
  /// causa do cronômetro; nada aqui pode repetir).
  void _reagirMudancas(StopView old) {
    final som = ServicoDeSom.instancia;
    final faseAntiga = _str(old.view['fase'], 'aguardando');
    if (faseAntiga != _fase) {
      switch (_fase) {
        case 'validacao':
          HapticFeedback.heavyImpact();
        case 'placar':
          som.tocarCueStop(CueSonoroStop.pontos);
        case 'fim':
          som.tocarCueStop(CueSonoroStop.podio);
          HapticFeedback.heavyImpact();
      }
    }
    // Alguém deu STOP: a graça começou.
    if (old.view['stopPor'] == null && view['stopPor'] != null) {
      som.tocarCueStop(CueSonoroStop.botao);
      HapticFeedback.heavyImpact();
    }
    // Contagem final do relógio da escrita.
    final segundosAntigos = _int(old.view['segundosRestantes'], -1);
    if (_fase == 'escrita' &&
        _segundosRestantes != segundosAntigos &&
        !_relogioPausado) {
      if (_segundosRestantes == 2) {
        som.efeito(EfeitoSonoro.contagem, volumeRelativo: 0.85);
      }
      if (_segundosRestantes >= 1 && _segundosRestantes <= 3) {
        HapticFeedback.lightImpact();
      }
    }
  }

  /// Avisa o jogo quando uma cena abre/fecha (pós-frame, para não
  /// chamar `setState` do pai no meio do build).
  String? get _chaveCena => _explicacaoAberta
      ? 'explicacao-$_rodada'
      : _transicaoValidacaoAberta
      ? 'validacao-$_rodada'
      : null;

  void _sincronizarCena() {
    final chave = _chaveCena;
    if (chave == _cenaAvisada || _cenaSyncAgendado) return;
    _cenaSyncAgendado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cenaSyncAgendado = false;
      if (!mounted) return;
      final atual = _chaveCena;
      if (atual == _cenaAvisada) return;
      _cenaAvisada = atual;
      _acao(atual == null ? 'cena_fechada' : 'cena_aberta');
    });
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(context, jogo: JogoTurmora.stop, view: view);
    _sincronizarCena();
    return _PapelPautado(
      child: Stack(
        children: [
          Positioned.fill(child: _conteudo()),
          if (_explicacaoAberta)
            Positioned.fill(
              child: _ExplicacaoRodada(
                rodada: _rodada,
                totalRodadas: _totalRodadas,
                letra: _letra,
                categorias: [
                  for (final categoria in _categorias)
                    _str(categoria['nome'], _str(categoria['id'])),
                ],
                onDone: () {
                  if (mounted) setState(() => _explicacaoAberta = false);
                },
              ),
            ),
          if (_transicaoValidacaoAberta)
            Positioned.fill(
              child: _TransicaoValidacao(
                stopPorNome: _nomeStopPor(),
                onDone: () {
                  if (mounted) {
                    setState(() => _transicaoValidacaoAberta = false);
                  }
                },
              ),
            ),
          _avisoGirar(),
        ],
      ),
    );
  }

  Widget _conteudo() {
    final deitada = stopFaseDeitada(_fase) && _telaDeitada;
    final conteudo = switch (_fase) {
      'escrita' => _escrita(),
      'validacao' => _validacao(),
      'placar' => _placarRodada(),
      'fim' => _podio(),
      _ => _aguardando(),
    };
    return SafeArea(
      top: false,
      child: Padding(
        // Deitado, cada pixel de altura conta: respiro mínimo no
        // topo/embaixo e espaço à esquerda só para o X de sair
        // sobreposto não cobrir o título pequenininho.
        padding: deitada
            ? const EdgeInsets.fromLTRB(46, 6, 12, 8)
            : EdgeInsets.fromLTRB(20, widget.topInset, 20, 20),
        child: deitada
            // Sem AnimatedSwitcher deitado: nada de camada da fase
            // anterior por cima das respostas (captura do Cainã).
            ? KeyedSubtree(
                key: ValueKey('stop-fase-$_fase-$_rodada'),
                child: conteudo,
              )
            : TurmoraAnimatedSwap(
                child: KeyedSubtree(
                  key: ValueKey('stop-fase-$_fase-$_rodada'),
                  child: conteudo,
                ),
              ),
      ),
    );
  }

  /// Grade que mostra **todos** os itens de uma vez, sem rolagem:
  /// colunas/linhas calculadas do espaço real (celular deitado) e
  /// do formato alvo do card, células iguais dividindo a altura.
  Widget _gradeAdaptativa({
    required int total,
    required double formatoAlvo,
    required Widget Function(int indice) itemBuilder,
  }) {
    if (total == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final largura = constraints.maxWidth;
        final altura = constraints.maxHeight;
        var colunas = math
            .sqrt(total * (largura / altura) / formatoAlvo)
            .round();
        colunas = colunas.clamp(1, total);
        final linhas = (total / colunas).ceil();
        // Reequilibra: se a última linha ficaria quase vazia,
        // prefere uma coluna a menos com células maiores.
        while (colunas > 1 && (total / (colunas - 1)).ceil() == linhas) {
          colunas--;
        }
        const gap = 7.0;
        return Column(
          children: [
            for (var linha = 0; linha < linhas; linha++) ...[
              if (linha > 0) const SizedBox(height: gap),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var coluna = 0; coluna < colunas; coluna++) ...[
                      if (coluna > 0) const SizedBox(width: gap),
                      Expanded(
                        child: linha * colunas + coluna < total
                            ? itemBuilder(linha * colunas + coluna)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Cabeçalho deitado: uma linha só, título discreto, categoria
  /// em destaque (os cards da validação encolheram e liberaram
  /// altura para ela) e detalhe à direita.
  Widget _cabecalhoDeitado({
    required String titulo,
    required String destaque,
    required Color corDestaque,
    required String detalhe,
  }) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Transform.rotate(
            angle: -0.07,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [StopColors.laranja, StopColors.vermelho],
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: StopColors.tinta, width: 2.5),
                boxShadow: _sombraDura(StopColors.tinta, 2.5),
              ),
              child: Text(
                _letra,
                style: const TextStyle(
                  color: StopColors.branco,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            titulo,
            style: const TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              destaque,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _tituloCartaz(cor: corDestaque, tamanho: 21),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            detalhe,
            style: const TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _aguardando() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('STOP!', style: _estiloStop(52)),
          const SizedBox(height: 10),
          const Text(
            'A partida já vai começar.\nPrepare a caneta!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 15,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Nome de quem deu STOP, resolvido da visão (`stopPor` pode vir
  /// como nome, id ou mapa com nome).
  String? _nomeStopPor() {
    final stopPor = view['stopPor'];
    if (stopPor == null) return null;
    if (stopPor is Map) {
      final nome = _str(stopPor['nome']);
      return nome.isEmpty ? null : nome;
    }
    final texto = _str(stopPor);
    if (texto.isEmpty) return null;
    for (final jogador in _jogadores) {
      if (_str(jogador['jogadorId'], _str(jogador['id'])) == texto) {
        final nome = _str(jogador['nome']);
        return nome.isEmpty ? texto : nome;
      }
    }
    return texto;
  }

  // --- Confirmação de todos (tempo só na escrita) ---

  /// Chave da etapa que espera confirmação: validação por categoria
  /// e placar da rodada.
  String get _chaveConfirmacao => _fase == 'validacao'
      ? 'validacao-$_rodada-$_validacaoCategoriaId'
      : '$_fase-$_rodada';

  /// Ids de quem já confirmou nesta etapa (visão: `confirmados`,
  /// lista de ids; aceita também lista de mapas).
  Set<String> get _confirmados {
    final ids = <String>{};
    final bruto = view['confirmados'];
    if (bruto is List) {
      for (final item in bruto) {
        if (item is Map) {
          final id = _str(item['jogadorId'], _str(item['id']));
          if (id.isNotEmpty) ids.add(id);
        } else if (item != null) {
          ids.add(item.toString());
        }
      }
    }
    return ids;
  }

  bool get _euConfirmei =>
      view['euConfirmei'] == true ||
      _confirmadoLocal == _chaveConfirmacao ||
      (_meuId.isNotEmpty && _confirmados.contains(_meuId)) ||
      _jogadores.any(
        (j) =>
            j['souEu'] == true &&
            _confirmados.contains(_str(j['jogadorId'], _str(j['id']))),
      );

  void _confirmar() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.8);
    HapticFeedback.selectionClick();
    setState(() => _confirmadoLocal = _chaveConfirmacao);
    _acao('confirmar');
  }

  /// Quem já confirmou, em avatares com check — sem relógio: a
  /// etapa avança quando todos confirmarem. [compacto] é o modo
  /// deitado: avatares menores, numa linha só, embaixo.
  Widget _quemConfirmou({bool compacto = false}) {
    final confirmados = _confirmados;
    final jogadores = _jogadores;
    if (jogadores.isEmpty) return const SizedBox.shrink();
    final total = jogadores.where((j) => j['conectado'] != false).length;
    final quantos = jogadores.where((j) {
      final id = _str(j['jogadorId'], _str(j['id']));
      return confirmados.contains(id) || (j['souEu'] == true && _euConfirmei);
    }).length;
    final tamanhoAvatar = compacto ? 22.0 : 34.0;
    final avatares = Wrap(
      alignment: compacto ? WrapAlignment.start : WrapAlignment.center,
      spacing: compacto ? 4 : 7,
      runSpacing: compacto ? 4 : 7,
      children: [
        for (final jogador in jogadores)
          Builder(
            builder: (context) {
              final id = _str(jogador['jogadorId'], _str(jogador['id']));
              final confirmou =
                  confirmados.contains(id) ||
                  (jogador['souEu'] == true && _euConfirmei);
              return Opacity(
                opacity: jogador['conectado'] == false ? 0.35 : 1,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlayerAvatar(
                      avatarId: _avatarIdDe(
                        jogador['personagem'],
                        jogador['avatarId'],
                      ),
                      corId: _corIdDe(jogador['cor'], jogador['corId']),
                      estilo: AvatarStyle.decode(jogador['estilo'] as String?),
                      size: tamanhoAvatar,
                    ),
                    if (confirmou)
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: compacto ? 12 : 16,
                          height: compacto ? 12 : 16,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: StopColors.verde,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: StopColors.branco, width: 1.4),
                            ),
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: compacto ? 8 : 11,
                            color: StopColors.branco,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
    final texto = _bool(view['todosConfirmaram'])
        ? 'Todos confirmaram!'
        : compacto
        ? '$quantos de $total confirmaram'
        : '$quantos de $total confirmaram · avança quando '
              'todos confirmarem, sem pressa';
    if (compacto) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: avatares),
          const SizedBox(width: 9),
          Text(
            texto,
            style: const TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        avatares,
        const SizedBox(height: 7),
        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: StopColors.tintaSuave,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  /// Botão Confirmar da etapa (validação/placar) + emergência do
  /// anfitrião discreta. Sem relógio empurrando. Deitado: avatares
  /// menores à esquerda e botão menor à direita, tudo embaixo.
  Widget _botaoConfirmar(String label) {
    if (_telaDeitada) {
      return SizedBox(
        height: 40,
        child: Row(
          children: [
            Expanded(child: _quemConfirmou(compacto: true)),
            if (widget.isHost)
              IconButton(
                tooltip: 'Avançar mesmo assim (emergência do anfitrião)',
                icon: const Icon(
                  Icons.skip_next_rounded,
                  size: 20,
                  color: StopColors.tintaSuave,
                ),
                onPressed: () => _acao('avancar'),
              ),
            const SizedBox(width: 6),
            SizedBox(
              width: 228,
              child: _StopButton(
                label: _euConfirmei ? 'Confirmado · aguardando' : label,
                icon: _euConfirmei
                    ? Icons.check_circle_rounded
                    : Icons.check_rounded,
                color: StopColors.verde,
                height: 38,
                fontSize: 13.5,
                onPressed: _euConfirmei ? null : _confirmar,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _quemConfirmou(),
        const SizedBox(height: 12),
        _StopButton(
          label: _euConfirmei ? 'Confirmado · aguardando a turma' : label,
          icon: _euConfirmei ? Icons.check_circle_rounded : Icons.check_rounded,
          color: StopColors.verde,
          height: 50,
          onPressed: _euConfirmei ? null : _confirmar,
        ),
        if (widget.isHost)
          TextButton(
            onPressed: () => _acao('avancar'),
            child: const Text(
              'Avançar mesmo assim (emergência do anfitrião)',
              style: TextStyle(
                color: StopColors.tintaSuave,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  /// Cabeçalho discreto da partida: rodada, letra em destaque e
  /// cronômetro simples. Sem cardzinhos de etapas.
  Widget _cabecalho({required String titulo}) {
    final segundos = _segundosRestantes;
    // Tempo só na hora de responder: fora da escrita, sem cronômetro.
    final relogio = _fase == 'escrita' && segundos > 0
        ? '${segundos ~/ 60}:${(segundos % 60).toString().padLeft(2, '0')}'
        : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // A letra como carimbo: quadrado arredondado vermelho,
        // levemente torto, borda grossa e sombra dura.
        Transform.rotate(
          angle: -0.07,
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [StopColors.laranja, StopColors.vermelho],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: StopColors.tinta, width: 3),
              boxShadow: _sombraDura(StopColors.tinta, 4),
            ),
            child: Text(
              _letra,
              style: const TextStyle(
                color: StopColors.branco,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                height: 1,
                shadows: [
                  Shadow(color: StopColors.tinta, offset: Offset(2, 2)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: _tituloCartaz(cor: StopColors.tinta, tamanho: 20),
              ),
              const SizedBox(height: 2),
              Text(
                'Rodada $_rodada de $_totalRodadas',
                style: const TextStyle(
                  color: StopColors.tintaSuave,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (relogio != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: _relogioPausado
                  ? const Color(0xFFD2F2F5)
                  : segundos <= 10
                  ? StopColors.vermelho
                  : StopColors.amarelo,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: StopColors.tinta, width: 2.5),
              boxShadow: _sombraDura(StopColors.tinta, 3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _relogioPausado ? Icons.pause_rounded : Icons.timer_rounded,
                  size: 16,
                  color: !_relogioPausado && segundos <= 10
                      ? StopColors.branco
                      : StopColors.tinta,
                ),
                const SizedBox(width: 6),
                Text(
                  relogio,
                  style: TextStyle(
                    color: !_relogioPausado && segundos <= 10
                        ? StopColors.branco
                        : StopColors.tinta,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // --- Escrita ---

  TextEditingController _campo(String categoriaId) {
    final chave = '$_rodada-$categoriaId';
    final existente = _controllers[chave];
    if (existente != null) {
      _preencher(chave, existente, categoriaId);
      return existente;
    }
    final controller = TextEditingController();
    _controllers[chave] = controller;
    _preencher(chave, controller, categoriaId);
    return controller;
  }

  void _preencher(
    String chave,
    TextEditingController controller,
    String categoriaId,
  ) {
    if (_touched.contains(chave)) return;
    final enviada = _minhasRespostas[categoriaId];
    if (enviada is String && enviada.isNotEmpty && controller.text != enviada) {
      controller.text = enviada;
    }
  }

  void _enviarResposta(String categoriaId, String texto) {
    _acao('resposta', {'categoriaId': categoriaId, 'texto': texto.trim()});
  }

  void _aoDigitar(String categoriaId, String texto) {
    final chave = '$_rodada-$categoriaId';
    _touched.add(chave);
    // Envia com uma folga curta: a resposta vale ao vivo (STOP,
    // graça), mas sem mandar uma ação por tecla pela rede.
    _debounce[chave]?.cancel();
    _debounce[chave] = Timer(const Duration(milliseconds: 450), () {
      _enviarResposta(categoriaId, texto);
    });
    setState(() {});
  }

  int get _preenchidasLocais {
    var total = 0;
    for (final categoria in _categorias) {
      final id = _str(categoria['id']);
      final controller = _controllers['$_rodada-$id'];
      final texto =
          controller?.text.trim() ?? _str(_minhasRespostas[id]).trim();
      if (texto.isNotEmpty) total++;
    }
    return total;
  }

  /// Eu dei o STOP (local ou pela visão): respostas travadas.
  bool get _travado {
    if (_deiStopRodada == _rodada) return true;
    if (view['travado'] == true || view['jaEnviei'] == true) return true;
    final stopPor = view['stopPor'];
    if (stopPor == null) return false;
    final id = stopPor is Map
        ? _str(stopPor['jogadorId'], _str(stopPor['id']))
        : _str(stopPor);
    if (id.isEmpty) return false;
    if (_meuId.isNotEmpty && id == _meuId) return true;
    return _jogadores.any(
      (j) => j['souEu'] == true && _str(j['jogadorId'], _str(j['id'])) == id,
    );
  }

  Widget _escrita() {
    final categorias = _categorias;
    final total = categorias.length;
    final preenchidas = math.max(
      _preenchidasLocais,
      math.min(_int(view['preenchidas']), total),
    );
    final stopPor = _nomeStopPor();
    final graca = view['gracaRestante'] is num
        ? (view['gracaRestante'] as num).ceil()
        : 0;
    final tudoPreenchido = total > 0 && preenchidas >= total;
    final possoStop =
        stopPor == null && (_bool(view['possoStop']) || tudoPreenchido);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(titulo: 'Escreva com a letra $_letra'),
        const SizedBox(height: 12),
        // Progresso discreto: quantas categorias já têm resposta.
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : preenchidas / total,
                  minHeight: 9,
                  color: StopColors.verde,
                  backgroundColor: StopColors.azul.withValues(alpha: 0.25),
                ),
              ),
            ),
            const SizedBox(width: 11),
            Text(
              '$preenchidas de $total',
              style: const TextStyle(
                color: StopColors.tinta,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        if (stopPor != null && !_travado) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [StopColors.laranja, StopColors.vermelho],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: StopColors.tinta, width: 3),
              boxShadow: _sombraDura(StopColors.tinta, 4),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.campaign_rounded,
                  color: StopColors.branco,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    graca > 0
                        ? '$stopPor deu STOP! Você tem ${graca}s '
                              'para terminar.'
                        : '$stopPor deu STOP! Terminando…',
                    style: const TextStyle(
                      color: StopColors.branco,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Expanded(
          child: ListView.separated(
            // Respiro à direita/embaixo para a sombra dura dos cards
            // não ser cortada pela área de rolagem.
            padding: const EdgeInsets.fromLTRB(2, 2, 8, 10),
            itemCount: total,
            separatorBuilder: (_, _) => const SizedBox(height: 13),
            itemBuilder: (context, index) {
              final categoria = categorias[index];
              final id = _str(categoria['id'], '$index');
              final nome = _str(categoria['nome'], id);
              final controller = _campo(id);
              final texto = controller.text.trim();
              final letraErrada =
                  texto.isNotEmpty && !_comecaComLetra(texto, _letra);
              // Cada categoria tem a sua cor: fundo claro colorido,
              // borda grossa e sombra dura na cor forte.
              final cor = _corStop(index);
              return Container(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 13),
                decoration: BoxDecoration(
                  color: cor.fundo,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: letraErrada ? StopColors.vermelho : cor.forte,
                    width: 3,
                  ),
                  boxShadow: _sombraDura(
                    letraErrada ? StopColors.vermelho : cor.forte,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            nome,
                            style: _tituloCartaz(
                              cor: cor.forte,
                              tamanho: 16.5,
                              sombra: StopColors.branco,
                            ),
                          ),
                        ),
                        if (_travado)
                          Icon(Icons.lock_rounded, size: 19, color: cor.forte)
                        else if (texto.isNotEmpty && !letraErrada)
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 21,
                            color: StopColors.verde,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: ValueKey('stop-campo-$_rodada-$id'),
                      controller: controller,
                      // Enviar é enviar: depois do STOP, sem editar.
                      enabled: !_travado,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: index < total - 1
                          ? TextInputAction.next
                          : TextInputAction.done,
                      style: const TextStyle(
                        color: StopColors.tinta,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: '$_letra…',
                        hintStyle: TextStyle(
                          color: cor.forte.withValues(alpha: 0.55),
                          fontWeight: FontWeight.w800,
                        ),
                        filled: true,
                        fillColor: StopColors.branco,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: cor.forte, width: 2.5),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: letraErrada
                                ? StopColors.vermelho
                                : cor.forte,
                            width: 2.5,
                          ),
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: cor.forte, width: 2.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: letraErrada
                                ? StopColors.vermelho
                                : StopColors.tinta,
                            width: 3.5,
                          ),
                        ),
                      ),
                      onChanged: (valor) => _aoDigitar(id, valor),
                      onSubmitted: (valor) {
                        _debounce['$_rodada-$id']?.cancel();
                        _enviarResposta(id, valor);
                      },
                    ),
                    if (letraErrada)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 2),
                        child: Text(
                          'Precisa começar com a letra $_letra.',
                          style: const TextStyle(
                            color: StopColors.vermelho,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      )
                    else if (texto.length == 1)
                      const Padding(
                        padding: EdgeInsets.only(top: 6, left: 2),
                        child: Text(
                          'Só a letra nasce inválida na validação — '
                          'complete a palavra!',
                          style: TextStyle(
                            color: StopColors.laranja,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (_travado)
          // Enviar é enviar: respostas travadas aguardando os
          // outros, sem campos editáveis e sem confirmar extra.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [StopColors.roxo, StopColors.tinta],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: StopColors.tinta, width: 3),
              boxShadow: _sombraDura(StopColors.amarelo, 5),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_rounded,
                  color: StopColors.amarelo,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Respostas enviadas e travadas',
                        style: TextStyle(
                          color: StopColors.branco,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        graca > 0
                            ? 'Você deu STOP! Aguardando os outros '
                                  'terminarem (${graca}s de graça)…'
                            : 'Aguardando os outros terminarem…',
                        style: const TextStyle(
                          color: Color(0xFFEBDFFF),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          // Botão STOP grande, só com tudo preenchido.
          _StopButton(
            label: stopPor != null
                ? 'STOP dado por $stopPor'
                : tudoPreenchido
                ? 'STOP!'
                : 'STOP! · faltam ${total - preenchidas}',
            icon: Icons.pan_tool_rounded,
            color: StopColors.vermelho,
            height: 66,
            onPressed: possoStop
                ? () {
                    // Garante as respostas finais antes do STOP.
                    for (final categoria in categorias) {
                      final id = _str(categoria['id']);
                      _debounce['$_rodada-$id']?.cancel();
                      final texto = _controllers['$_rodada-$id']?.text ?? '';
                      if (texto.trim().isNotEmpty) {
                        _enviarResposta(id, texto);
                      }
                    }
                    ServicoDeSom.instancia.tocarCueStop(CueSonoroStop.botao);
                    HapticFeedback.heavyImpact();
                    // Enviar é enviar: trava na hora.
                    setState(() => _deiStopRodada = _rodada);
                    _acao('stop');
                  }
                : null,
          ),
      ],
    );
  }

  // --- Validação ---

  /// Nome da categoria em validação. O contrato traz o índice em
  /// `validacaoCategoria` e nome/id em `validacaoCategoriaNome` /
  /// `validacaoCategoriaId`; a leitura aceita também mapa/texto.
  String get _validacaoCategoriaNome {
    final nome = _str(view['validacaoCategoriaNome']);
    if (nome.isNotEmpty) return nome;
    final categoria = view['validacaoCategoria'];
    if (categoria is Map) {
      return _str(categoria['nome'], _str(categoria['id'], 'Categoria'));
    }
    if (categoria is num) {
      final i = categoria.round();
      if (i >= 0 && i < _categorias.length) {
        return _str(_categorias[i]['nome'], 'Categoria');
      }
      return 'Categoria';
    }
    final texto = _str(categoria);
    if (texto.isEmpty) return 'Categoria';
    for (final item in _categorias) {
      if (_str(item['id']) == texto) return _str(item['nome'], texto);
    }
    return texto;
  }

  String get _validacaoCategoriaId {
    final id = _str(view['validacaoCategoriaId']);
    if (id.isNotEmpty) return id;
    final categoria = view['validacaoCategoria'];
    if (categoria is Map) return _str(categoria['id']);
    if (categoria is num) {
      final i = categoria.round();
      if (i >= 0 && i < _categorias.length) return _str(_categorias[i]['id']);
      return '';
    }
    return _str(categoria);
  }

  int get _validacaoIndice {
    final categoria = view['validacaoCategoria'];
    if (categoria is num) return categoria.round();
    return _int(view['validacaoIndice'], _int(view['categoriaIndice'], -1));
  }

  /// Chave do card na validação: o `grupoId` anônimo do grupo de
  /// respostas iguais (visão antiga, com `jogadorId`, ainda lê).
  String _grupoIdDe(Map<String, Object?> resposta) => _str(
    resposta['grupoId'],
    _str(resposta['alvoId'], _str(resposta['jogadorId'], _str(resposta['id']))),
  );

  /// Eu escrevi esta resposta? (Só a minha tela sabe, para eu não
  /// clicar no meu card; o card em si não diz quem escreveu.)
  bool _ehMinha(Map<String, Object?> resposta) {
    if (resposta['minhaResposta'] == true ||
        resposta['souEu'] == true ||
        resposta['minha'] == true ||
        resposta['eu'] == true) {
      return true;
    }
    final jogadorId = _str(resposta['jogadorId'], _str(resposta['id']));
    return _meuId.isNotEmpty && jogadorId == _meuId;
  }

  /// Minha marca de inversão neste grupo (otimista local até a
  /// visão confirmar).
  bool _minhaMarca(Map<String, Object?> resposta) {
    final grupoId = _grupoIdDe(resposta);
    if (_marcaLocalCategoria == _validacaoCategoriaId &&
        _marcaLocal.containsKey(grupoId)) {
      return _marcaLocal[grupoId]!;
    }
    return _bool(resposta['minhaMarca']);
  }

  /// Estado atual do grupo com as marcas (incluindo a minha
  /// otimista): padrão, a menos que a maioria tenha marcado para
  /// inverter; empate mantém o padrão.
  bool _validaAtual(Map<String, Object?> resposta) {
    final padrao = resposta['padraoValida'] is bool
        ? resposta['padraoValida'] as bool
        : _str(resposta['texto']).trim().length > 1;
    final votantes = _int(resposta['votantes']);
    if (votantes <= 0) {
      return resposta['validaParcial'] is bool
          ? resposta['validaParcial'] as bool
          : padrao;
    }
    var marcas = _int(resposta['marcasInverter']);
    final marcaVisao = _bool(resposta['minhaMarca']);
    final minha = _minhaMarca(resposta);
    if (minha && !marcaVisao) marcas++;
    if (!minha && marcaVisao) marcas--;
    return padrao != (marcas * 2 > votantes);
  }

  int _marcasAtuais(Map<String, Object?> resposta) {
    var marcas = _int(resposta['marcasInverter']);
    final marcaVisao = _bool(resposta['minhaMarca']);
    final minha = _minhaMarca(resposta);
    if (minha && !marcaVisao) marcas++;
    if (!minha && marcaVisao) marcas--;
    return marcas;
  }

  /// Clique no card: marca a inversão do grupo inteiro
  /// (derrubar/recuperar) ou desfaz a marca clicando de novo. Sem
  /// botões vale/não vale e sem autor no card.
  void _alternar(Map<String, Object?> resposta) {
    final grupoId = _grupoIdDe(resposta);
    ServicoDeSom.instancia.tocarCueStop(CueSonoroStop.validacaoVoto);
    HapticFeedback.selectionClick();
    setState(() {
      if (_marcaLocalCategoria != _validacaoCategoriaId) {
        _marcaLocal.clear();
        _marcaLocalCategoria = _validacaoCategoriaId;
      }
      _marcaLocal[grupoId] = !_minhaMarca(resposta);
    });
    _acao('alternar_validacao', {
      'grupoId': grupoId,
      'categoriaId': _validacaoCategoriaId,
    });
  }

  /// Card anônimo de um grupo de respostas iguais na validação:
  /// sem nome, avatar nem cor de autor — a cor gira pela posição
  /// do card na grade, igual para todo mundo. O estado fica bem
  /// claro no próprio card (VALE verde / NÃO VALE vermelho
  /// riscado) e o clique inverte o grupo inteiro. [compacto] é o
  /// modo deitado: card menor, resposta inteira sem corte e sem
  /// rolagem, liberando altura para o título/categoria.
  Widget _cardValidacao(
    Map<String, Object?> resposta, {
    bool compacto = false,
    int indice = 0,
  }) {
    final texto = _str(resposta['texto']);
    final quantidade = _int(resposta['quantidade'], 1);
    final valida = _validaAtual(resposta);
    final padrao = resposta['padraoValida'] is bool
        ? resposta['padraoValida'] as bool
        : texto.trim().length > 1;
    final minhaMarca = _minhaMarca(resposta);
    final marcas = _marcasAtuais(resposta);
    final votantes = _int(resposta['votantes']);
    final precisa = _int(resposta['precisaParaInverter'], votantes ~/ 2 + 1);
    final possoClicar = !_ehMinha(resposta) && resposta['possoVotar'] != false;
    final corCard = _corStop(indice);
    final corEstado = valida ? StopColors.verde : StopColors.vermelho;
    // Fonte da resposta adapta ao tamanho do texto para caber
    // inteira no card deitado (resposta tem no máximo 40 letras e
    // ocupa a largura toda do card, sem avatar do lado).
    final fonteResposta = compacto
        ? (texto.length <= 16
              ? 15.5
              : texto.length <= 26
              ? 13.5
              : texto.length <= 34
              ? 11.5
              : 10.5)
        : 18.0;
    final rodape = !possoClicar
        ? 'quem escreveu não vota nesta'
        : minhaMarca
        ? 'você marcou para ${padrao ? 'derrubar' : 'recuperar'} · '
              'toque para desfazer'
        : marcas > 0
        ? '$marcas de $precisa marcas para '
              '${padrao ? 'derrubar' : 'recuperar'} · toque para marcar'
        : 'toque para ${padrao ? 'derrubar' : 'recuperar'}';
    final card = Container(
      padding: compacto
          ? const EdgeInsets.fromLTRB(8, 4, 8, 4)
          : const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: valida ? corCard.fundo : const Color(0xFFF6E3E6),
        borderRadius: BorderRadius.circular(compacto ? 13 : 17),
        border: Border.all(
          color: valida ? corCard.forte : StopColors.vermelho,
          width: compacto ? 2.5 : 3,
        ),
        boxShadow: _sombraDura(
          valida ? corCard.forte : StopColors.vermelho,
          compacto ? 3 : 4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  texto,
                  maxLines: compacto ? 4 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valida ? StopColors.tinta : StopColors.tintaSuave,
                    fontSize: fonteResposta,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                    decoration: valida ? null : TextDecoration.lineThrough,
                    decorationColor: StopColors.vermelho,
                    decorationThickness: 2,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compacto ? 2 : 7),
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compacto ? 7 : 9,
                  vertical: compacto ? 3 : 4,
                ),
                decoration: BoxDecoration(
                  color: corEstado,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: StopColors.tinta, width: 1.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      valida ? Icons.check_rounded : Icons.close_rounded,
                      size: compacto ? 11 : 13,
                      color: StopColors.branco,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      valida ? 'VALE' : 'NÃO VALE',
                      style: TextStyle(
                        color: StopColors.branco,
                        fontSize: compacto ? 9.5 : 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              if (minhaMarca)
                Icon(
                  Icons.touch_app_rounded,
                  size: compacto ? 12 : 14,
                  color: corEstado,
                ),
              if (minhaMarca) const SizedBox(width: 4),
              Expanded(
                child: Text(
                  rodape,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: minhaMarca ? corEstado : StopColors.tintaSuave,
                    fontSize: compacto ? 10 : 11.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              if (quantidade > 1) ...[
                const SizedBox(width: 6),
                // Iguais juntas num card só: o selo diz quantas
                // vezes a resposta apareceu (repetida vale menos
                // para cada autor), sem dizer quem escreveu.
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compacto ? 6 : 8,
                    vertical: compacto ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: StopColors.amarelo,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: StopColors.tinta, width: 1.6),
                  ),
                  child: Text(
                    compacto ? '×$quantidade' : '×$quantidade repetida',
                    style: TextStyle(
                      color: StopColors.tinta,
                      fontSize: compacto ? 9.5 : 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
              if (!padrao)
                Text(
                  'só a letra',
                  style: TextStyle(
                    color: StopColors.vermelho,
                    fontSize: compacto ? 10 : 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    if (!possoClicar) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _alternar(resposta),
        borderRadius: BorderRadius.circular(compacto ? 13 : 17),
        child: card,
      ),
    );
  }

  Widget _validacao() {
    // Quem não respondeu nem aparece (o motor já filtra; a tela
    // também, por segurança com visões antigas).
    final respostas = [
      for (final resposta in _mapList(view['validacaoRespostas']))
        if (_str(resposta['texto']).trim().isNotEmpty) resposta,
    ];
    final total = _int(view['validacaoTotal'], _categorias.length);
    final indice = _validacaoIndice;
    final detalheCategoria = indice >= 0 && total > 0
        ? 'Categoria ${indice + 1} de $total'
        : 'Respostas com a letra $_letra';
    if (_telaDeitada) {
      // Deitado: categoria em destaque numa linha, cards anônimos
      // menores na grade sem rolar e confirmar menor embaixo.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalhoDeitado(
            titulo: 'Vale ou não vale?',
            destaque: _validacaoCategoriaNome,
            corDestaque: _corStop(indice < 0 ? 0 : indice).forte,
            detalhe: '$detalheCategoria · Rodada $_rodada/$_totalRodadas',
          ),
          const SizedBox(height: 7),
          Expanded(
            child: respostas.isEmpty
                ? const Center(
                    child: Text(
                      'Ninguém respondeu esta categoria.',
                      style: TextStyle(
                        color: StopColors.tintaSuave,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : _gradeAdaptativa(
                    total: respostas.length,
                    formatoAlvo: 2.4,
                    itemBuilder: (i) =>
                        _cardValidacao(respostas[i], compacto: true, indice: i),
                  ),
          ),
          const SizedBox(height: 7),
          _botaoConfirmar('Confirmar'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(titulo: 'Vale ou não vale?'),
        const SizedBox(height: 14),
        Text(
          _validacaoCategoriaNome,
          textAlign: TextAlign.center,
          style: _tituloCartaz(
            cor: _corStop(indice < 0 ? 0 : indice).forte,
            tamanho: 28,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$detalheCategoria · respostas iguais aparecem juntas, '
          'sem dizer quem escreveu, e já nascem valendo: toque '
          'numa para derrubar ou recuperar',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: StopColors.tintaSuave,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: respostas.isEmpty
              ? const Center(
                  child: Text(
                    'Ninguém respondeu esta categoria.',
                    style: TextStyle(
                      color: StopColors.tintaSuave,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(2, 2, 8, 10),
                  itemCount: respostas.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 13),
                  itemBuilder: (context, index) =>
                      _cardValidacao(respostas[index], indice: index),
                ),
        ),
        const SizedBox(height: 12),
        // Sem relógio: a categoria só avança quando todos
        // confirmarem que terminaram de conferir.
        _botaoConfirmar('Confirmar'),
      ],
    );
  }

  // --- Placar da rodada e pódio ---

  Widget _linhaPlacar(
    Map<String, Object?> jogador,
    int posicao, {
    bool mostrarRodada = true,
    bool compacto = false,
  }) {
    final nome = _str(jogador['nome'], 'Jogador');
    final pontos = _int(jogador['pontos']);
    final pontosRodada = _int(jogador['pontosRodada']);
    final corId = _corIdDe(jogador['cor'], jogador['corId']);
    final corJogador = corDoJogador(corId);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 10 : 14,
        vertical: compacto ? 5 : 10,
      ),
      decoration: BoxDecoration(
        color: posicao == 0 ? const Color(0xFFFFF0BF) : _fundoDoJogador(corId),
        borderRadius: BorderRadius.circular(compacto ? 13 : 16),
        border: Border.all(
          color: posicao == 0 ? StopColors.amarelo : corJogador,
          width: compacto ? 2.5 : 3,
        ),
        boxShadow: _sombraDura(
          posicao == 0 ? StopColors.amarelo : corJogador,
          compacto ? 3 : 4,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compacto ? 26 : 30,
            child: Text(
              '${posicao + 1}º',
              style: _tituloCartaz(
                cor: posicao == 0 ? StopColors.vermelho : StopColors.tinta,
                tamanho: compacto ? 14 : 16,
                sombra: StopColors.branco,
              ),
            ),
          ),
          PlayerAvatar(
            avatarId: _avatarIdDe(jogador['personagem'], jogador['avatarId']),
            corId: _corIdDe(jogador['cor'], jogador['corId']),
            estilo: AvatarStyle.decode(jogador['estilo'] as String?),
            size: compacto ? 26 : 40,
          ),
          SizedBox(width: compacto ? 8 : 11),
          Expanded(
            child: Text(
              nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: StopColors.tinta,
                fontSize: compacto ? 13.5 : 15.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (mostrarRodada && pontosRodada != 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: pontosRodada > 0
                    ? StopColors.verde
                    : StopColors.vermelho,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: StopColors.tinta, width: 2),
              ),
              child: Text(
                pontosRodada > 0 ? '+$pontosRodada' : '$pontosRodada',
                style: const TextStyle(
                  color: StopColors.branco,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          SizedBox(width: compacto ? 7 : 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$pontos pts',
                maxLines: 1,
                style: TextStyle(
                  color: StopColors.tinta,
                  fontSize: compacto ? 13.5 : 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placarRodada() {
    final placar = _placar;
    final ultima = _rodada >= _totalRodadas;
    final rotulo = ultima ? 'Confirmar e ver o pódio' : 'Confirmar';
    if (_telaDeitada) {
      // Deitado: título pequenininho, todo mundo na grade sem
      // rolar e confirmar menor embaixo.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalhoDeitado(
            titulo: 'Placar',
            destaque: 'Rodada $_rodada',
            corDestaque: StopColors.vermelho,
            detalhe: 'de $_totalRodadas rodadas',
          ),
          const SizedBox(height: 7),
          Expanded(
            child: _gradeAdaptativa(
              total: placar.length,
              formatoAlvo: 3.2,
              itemBuilder: (i) => _linhaPlacar(placar[i], i, compacto: true),
            ),
          ),
          const SizedBox(height: 7),
          _botaoConfirmar(rotulo),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(titulo: 'Placar da rodada'),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(2, 2, 8, 10),
            itemCount: placar.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _linhaPlacar(placar[index], index),
          ),
        ),
        const SizedBox(height: 12),
        // Sem relógio: o placar só avança quando todos confirmarem.
        _botaoConfirmar(
          ultima ? 'Confirmar e ver o pódio' : 'Confirmar e continuar',
        ),
      ],
    );
  }

  Widget _degrauPodio(
    Map<String, Object?> jogador,
    int posicao, {
    bool compacto = false,
  }) {
    final alturas = compacto
        ? const [52.0, 40.0, 30.0]
        : const [118.0, 88.0, 66.0];
    const cores = [StopColors.amarelo, Color(0xFF7FB3E8), Color(0xFFFF9E57)];
    final nome = _str(jogador['nome'], 'Jogador');
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          PlayerAvatar(
            avatarId: _avatarIdDe(jogador['personagem'], jogador['avatarId']),
            corId: _corIdDe(jogador['cor'], jogador['corId']),
            estilo: AvatarStyle.decode(jogador['estilo'] as String?),
            size: compacto
                ? (posicao == 0 ? 38 : 32)
                : (posicao == 0 ? 64 : 52),
          ),
          SizedBox(height: compacto ? 4 : 7),
          Text(
            nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: StopColors.tinta,
              fontSize: compacto ? 12 : 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${_int(jogador['pontos'])} pts',
            style: TextStyle(
              color: StopColors.tintaSuave,
              fontSize: compacto ? 11 : 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: compacto ? 5 : 9),
          Container(
            height: alturas[posicao],
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cores[posicao],
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              border: Border.all(color: StopColors.tinta, width: 3),
              boxShadow: _sombraDura(StopColors.tinta),
            ),
            child: Text(
              '${posicao + 1}º',
              style: _tituloCartaz(
                cor: StopColors.tinta,
                tamanho: compacto ? 18 : 28,
                sombra: StopColors.branco,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _podio() {
    final placar = _placar;
    final topo = placar.take(3).toList();
    final resto = placar.skip(3).toList();
    final vencedor = placar.isEmpty ? null : _str(placar.first['nome']);
    final trofeu = Center(
      child: Transform.rotate(
        angle: -0.06,
        child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [StopColors.amarelo, StopColors.laranja],
            ),
            shape: BoxShape.circle,
            border: Border.all(color: StopColors.tinta, width: 3),
            boxShadow: _sombraDura(StopColors.vermelho, 5),
          ),
          child: const Icon(
            Icons.emoji_events_rounded,
            size: 40,
            color: StopColors.tinta,
          ),
        ),
      ),
    );
    final titulo = Text(
      vencedor == null || vencedor.isEmpty
          ? 'Fim da partida!'
          : '$vencedor venceu!',
      textAlign: TextAlign.center,
      style: _tituloCartaz(cor: StopColors.vermelho, tamanho: 30),
    );
    const subtitulo = Text(
      'Pódio do STOP!',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: StopColors.tintaSuave,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
    Widget degrausDe({required bool compacto}) => topo.isEmpty
        ? const SizedBox.shrink()
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (topo.length > 1) _degrauPodio(topo[1], 1, compacto: compacto),
              if (topo.length > 1) const SizedBox(width: 10),
              _degrauPodio(topo[0], 0, compacto: compacto),
              if (topo.length > 2) const SizedBox(width: 10),
              if (topo.length > 2) _degrauPodio(topo[2], 2, compacto: compacto),
            ],
          );
    final degraus = degrausDe(compacto: false);
    final restoLista = ListView.separated(
      padding: const EdgeInsets.fromLTRB(2, 2, 8, 10),
      itemCount: resto.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          _linhaPlacar(resto[index], index + 3, mostrarRodada: false),
    );
    final revanche = widget.isHost
        ? _StopButton(
            label: 'Revanche',
            icon: Icons.replay_rounded,
            color: StopColors.vermelho,
            onPressed: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
              _acao('revanche');
            },
          )
        : const Text(
            'Aguardando o anfitrião pedir revanche…',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: StopColors.tintaSuave,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          );
    if (_telaDeitada) {
      // Deitado: vencedor e revanche à esquerda; degraus compactos
      // e o resto do placar na grade à direita — tudo visível de
      // uma vez, sem rolar.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                trofeu,
                const SizedBox(height: 8),
                titulo,
                const SizedBox(height: 4),
                subtitulo,
                const SizedBox(height: 14),
                revanche,
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                degrausDe(compacto: true),
                const SizedBox(height: 10),
                Expanded(
                  child: _gradeAdaptativa(
                    total: resto.length,
                    formatoAlvo: 3.2,
                    itemBuilder: (i) => _linhaPlacar(
                      resto[i],
                      i + 3,
                      mostrarRodada: false,
                      compacto: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        trofeu,
        const SizedBox(height: 8),
        titulo,
        const SizedBox(height: 4),
        subtitulo,
        const SizedBox(height: 20),
        degraus,
        const SizedBox(height: 16),
        Expanded(child: restoLista),
        const SizedBox(height: 10),
        revanche,
      ],
    );
  }
}
// ---------------------------------------------------------------------------
// Explicação da rodada (sorteio da letra) e transição de validação
// ---------------------------------------------------------------------------

/// Explicação única antes de cada rodada: "Rodada N", roleta rápida
/// de letras que para na letra sorteada, regra em uma frase e as
/// categorias da rodada. Só sai no toque (o relógio fica pausado
/// pela cena); tocar durante a roleta só revela a letra.
class _ExplicacaoRodada extends StatefulWidget {
  const _ExplicacaoRodada({
    required this.rodada,
    required this.totalRodadas,
    required this.letra,
    required this.categorias,
    required this.onDone,
  });

  final int rodada;
  final int totalRodadas;
  final String letra;
  final List<String> categorias;
  final VoidCallback onDone;

  @override
  State<_ExplicacaoRodada> createState() => _ExplicacaoRodadaState();
}

class _ExplicacaoRodadaState extends State<_ExplicacaoRodada> {
  static const _letrasRoleta = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  Timer? _timer;
  int _passo = 0;
  bool _revelada = false;

  String get _letraMostrada => _revelada
      ? widget.letra
      : _letrasRoleta[(_passo * 7 + widget.rodada * 3) % _letrasRoleta.length];

  @override
  void initState() {
    super.initState();
    // Roleta curta e legível (~1,1 s), desacelerando no fim.
    _timer = Timer.periodic(const Duration(milliseconds: 75), (timer) {
      if (!mounted) return;
      _passo++;
      if (_passo >= 15) {
        _revelar();
      } else {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque, volumeRelativo: 0.35);
        setState(() {});
      }
    });
  }

  void _revelar() {
    _timer?.cancel();
    _timer = null;
    if (_revelada) return;
    ServicoDeSom.instancia.tocarCueStop(CueSonoroStop.letra);
    HapticFeedback.mediumImpact();
    if (mounted) setState(() => _revelada = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StopColors.papel,
      child: InkWell(
        onTap: () {
          if (!_revelada) {
            _revelar();
            return;
          }
          ServicoDeSom.instancia.efeito(
            EfeitoSonoro.escrita,
            volumeRelativo: 0.8,
          );
          widget.onDone();
        },
        child: _PapelPautado(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Text(
                    'RODADA ${widget.rodada} DE ${widget.totalRodadas}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: StopColors.vermelho,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Transform.rotate(
                      angle: -0.05,
                      child: AnimatedContainer(
                        duration: TurmoraMotion.swap,
                        width: 176,
                        height: 176,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _revelada
                                ? const [
                                    StopColors.laranja,
                                    StopColors.vermelho,
                                  ]
                                : const [Color(0xFFFFF0BF), StopColors.amarelo],
                          ),
                          borderRadius: BorderRadius.circular(36),
                          border: Border.all(color: StopColors.tinta, width: 4),
                          boxShadow: [
                            ..._sombraDura(StopColors.amarelo, 7),
                            ..._sombraDura(StopColors.tinta, 12),
                          ],
                        ),
                        child: Text(
                          _letraMostrada,
                          style: TextStyle(
                            color: _revelada
                                ? StopColors.branco
                                : StopColors.tinta,
                            fontSize: 104,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            shadows: [
                              Shadow(
                                color: _revelada
                                    ? StopColors.tinta
                                    : StopColors.branco,
                                offset: const Offset(3, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _revelada
                        ? 'A letra é ${widget.letra}!'
                        : 'Sorteando a letra…',
                    textAlign: TextAlign.center,
                    style: _tituloCartaz(cor: StopColors.vermelho, tamanho: 28),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Escreva uma resposta com essa letra para cada '
                    'categoria. Preencheu tudo? Aperte STOP! Resposta '
                    'que ninguém repetiu vale mais.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: StopColors.tintaSuave,
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (widget.categorias.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < widget.categorias.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _corStop(i).fundo,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _corStop(i).forte,
                                width: 2.5,
                              ),
                              boxShadow: _sombraDura(_corStop(i).forte, 3),
                            ),
                            child: Text(
                              widget.categorias[i],
                              style: TextStyle(
                                color: _corStop(i).forte,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const Spacer(),
                  AnimatedOpacity(
                    duration: TurmoraMotion.swap,
                    opacity: _revelada ? 1 : 0.35,
                    child: Text(
                      _revelada
                          ? 'Toque para começar a escrever'
                          : 'Toque para revelar a letra',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: StopColors.vermelho,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Transição de tela inteira para a validação: anuncia o STOP e a
/// conferência, e só sai no toque (relógio pausado pela cena).
class _TransicaoValidacao extends StatelessWidget {
  const _TransicaoValidacao({required this.stopPorNome, required this.onDone});

  final String? stopPorNome;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StopColors.papel,
      child: InkWell(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          onDone();
        },
        child: _PapelPautado(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Center(
                    child: Transform.rotate(
                      angle: -0.06,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 34,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [StopColors.laranja, StopColors.vermelho],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: StopColors.tinta, width: 4),
                          boxShadow: [
                            ..._sombraDura(StopColors.amarelo, 6),
                            ..._sombraDura(StopColors.tinta, 11),
                          ],
                        ),
                        child: const Text(
                          'STOP!',
                          style: TextStyle(
                            color: StopColors.branco,
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            height: 1,
                            shadows: [
                              Shadow(
                                color: StopColors.tinta,
                                offset: Offset(3, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    stopPorNome == null
                        ? 'Hora de validar!'
                        : '$stopPorNome deu STOP!',
                    textAlign: TextAlign.center,
                    style: _tituloCartaz(cor: StopColors.tinta, tamanho: 29),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Agora a turma confere categoria por categoria: '
                    'vote vale ou não vale nas respostas dos outros.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: StopColors.tintaSuave,
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Toque para validar',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: StopColors.vermelho,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
