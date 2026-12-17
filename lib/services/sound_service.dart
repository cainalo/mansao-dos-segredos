/// Trilha sonora e efeitos do Complete a frase.
///
/// Direção de 2026-12-17: o Complete a frase é o único jogo. O clima
/// dele é o cartaz/auditório ([ClimaSonoro.cartaz], dedilhado e assobio
/// sobre groove de programa de TV) e cada fase tem um efeito próprio
/// via [CueSonoroFrase] — escrita, envio, votação, suspense, revelação,
/// celebração, pódio. Todos os áudios são sintetizados pelo próprio
/// projeto (veja `assets/audio/README.md` e `tool/gerar_sons.py`); os
/// efeitos `efeito_escrita/envio/voto/revelacao.ogg` seguem a mesma
/// receita (ruído filtrado + senoides com harmônicos, sem amostras).
///
/// Uso rápido na tela do jogo:
/// ```dart
/// final som = ServicoDeSom.instancia;
/// som.tocarAmbienteCompleteFrase();          // ao entrar no jogo
/// som.tocarCueFrase(CueSonoroFrase.escrita); // ao abrir a escrita
/// som.tocarCueFrase(CueSonoroFrase.envio);   // ao enviar a resposta
/// som.tocarCueFrase(CueSonoroFrase.suspense);// antes de revelar
/// ```
/// Ou, ligando direto nas fases do apresentador:
/// `som.tocarFase(CompleteFrasePhase.votacao)`.
///
/// Volume, mudo, música e efeitos persistem em `shared_preferences`.
/// O contexto de áudio respeita o silêncio do sistema quando a
/// plataforma permite (`respectSilence`: interruptor silencioso no iOS,
/// uso de notificação no Android). Qualquer erro de áudio é capturado
/// e ignorado: som nunca derruba o jogo.
library;

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/host_lines.dart';

/// Climas da música ambiente.
///
/// Só [tema] (catálogo/início) e [cartaz] (Complete a frase) têm
/// arquivo em `assets/audio/`; os demais valores são legado dos jogos
/// removidos, mantidos para não quebrar chamadas antigas — tocá-los
/// resulta em silêncio (o erro é capturado) e [climaParaJogo] nunca os
/// retorna. A integração pode removê-los quando nenhuma tela os citar.
enum ClimaSonoro {
  /// Tema geral festivo e leve (início e telas neutras).
  tema('Tema da turma', 'audio/ambiente_tema.ogg'),

  /// Cartaz/auditório do Complete a frase: o clima do programa.
  cartaz('Cartaz do Complete a frase', 'audio/ambiente_cartaz.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  misterio('Noite de mistério', 'audio/ambiente_misterio.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  auditorio('Auditório do quiz', 'audio/ambiente_auditorio.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  palco('Palco da mímica', 'audio/ambiente_palco.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  papel('Papel e lápis', 'audio/ambiente_papel.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  aventura('Aventura épica', 'audio/ambiente_aventura.ogg'),

  /// Legado (jogos removidos); sem arquivo, toca em silêncio.
  cooperativo('Calma em equipe', 'audio/ambiente_cooperativo.ogg');

  const ClimaSonoro(this.rotulo, this.arquivo);

  /// Nome amigável do clima, para exibir na interface.
  final String rotulo;

  /// Caminho do loop dentro de `assets/`.
  final String arquivo;
}

/// O clima oficial do Complete a frase.
const ClimaSonoro climaDoCompleteFrase = ClimaSonoro.cartaz;

/// Efeitos curtos que tocam por cima da música ambiente.
enum EfeitoSonoro {
  /// Vinheta de transição ao abrir o jogo ou trocar de fase.
  vinheta('audio/efeito_vinheta.ogg'),

  /// Toque leve de botão/confirmação.
  toque('audio/efeito_toque.ogg'),

  /// Rabisco de lápis: abrir a escrita / começar a digitar.
  escrita('audio/efeito_escrita.ogg'),

  /// Whoosh + pop: resposta enviada (ou trocada).
  envio('audio/efeito_envio.ogg'),

  /// Clique de urna + confirmação: voto registrado (ou trocado).
  voto('audio/efeito_voto.ogg'),

  /// Acerto (ponto marcado, destaque da rodada).
  acerto('audio/efeito_acerto.ogg'),

  /// Erro suave, sem buzina (ação recusada, vez perdida).
  erro('audio/efeito_erro.ogg'),

  /// Tensão de votação/revelação (~2 s de pulso crescente).
  tensao('audio/efeito_tensao.ogg'),

  /// Rufada + ta-da curto: revelar autores e votos.
  revelacao('audio/efeito_revelacao.ogg'),

  /// Contagem final: três tiques e um tom — tocar faltando ~1,8 s.
  contagem('audio/efeito_contagem.ogg'),

  /// Vitória/fim de partida comemorado (fanfarra e palmas).
  vitoria('audio/efeito_vitoria.ogg'),

  /// Derrota suave, sem drama (ex.: o robô venceu).
  derrota('audio/efeito_derrota.ogg');

  const EfeitoSonoro(this.arquivo);

  /// Caminho do efeito dentro de `assets/`.
  final String arquivo;
}

/// Cue sonoro de cada momento do Complete a frase: a tela diz o que
/// aconteceu e o serviço escolhe efeito, volume relativo e se a música
/// abaixa (ducking) para o efeito respirar, como num programa de TV.
enum CueSonoroFrase {
  abertura(EfeitoSonoro.vinheta, volumeRelativo: 0.9, abaixarMusica: true),

  /// Vinheta curta de quadro novo, a cada rodada (reaproveita a
  /// vinheta, mais baixa, para não cansar a cada rodada).
  quadroNovo(EfeitoSonoro.vinheta, volumeRelativo: 0.65, abaixarMusica: true),

  /// Grande final: fanfarra de abertura da rodada decisiva.
  grandeFinal(EfeitoSonoro.vitoria, volumeRelativo: 0.85, abaixarMusica: true),
  escrita(EfeitoSonoro.escrita, volumeRelativo: 0.7),
  escritaQuaseFim(EfeitoSonoro.contagem, volumeRelativo: 0.85),
  envio(EfeitoSonoro.envio, volumeRelativo: 0.9),
  todosResponderam(EfeitoSonoro.acerto, volumeRelativo: 0.7),
  votacao(EfeitoSonoro.vinheta, volumeRelativo: 0.75, abaixarMusica: true),
  voto(EfeitoSonoro.voto, volumeRelativo: 0.9),
  todosVotaram(EfeitoSonoro.tensao, volumeRelativo: 0.6, abaixarMusica: true),
  suspense(EfeitoSonoro.tensao, volumeRelativo: 0.95, abaixarMusica: true),
  revelacao(EfeitoSonoro.revelacao, volumeRelativo: 1, abaixarMusica: true),
  celebracaoRodada(EfeitoSonoro.acerto, volumeRelativo: 0.9),
  placar(EfeitoSonoro.toque, volumeRelativo: 0.6),
  ultimaRodada(EfeitoSonoro.contagem, volumeRelativo: 0.9, abaixarMusica: true),
  podio(EfeitoSonoro.vitoria, volumeRelativo: 1, abaixarMusica: true),
  vitoria(EfeitoSonoro.vitoria, volumeRelativo: 1, abaixarMusica: true),
  derrota(EfeitoSonoro.derrota, volumeRelativo: 0.9, abaixarMusica: true),
  empate(EfeitoSonoro.acerto, volumeRelativo: 0.9, abaixarMusica: true),
  toque(EfeitoSonoro.toque, volumeRelativo: 0.7),
  erro(EfeitoSonoro.erro, volumeRelativo: 0.8);

  const CueSonoroFrase(
    this.efeito, {
    this.volumeRelativo = 1,
    this.abaixarMusica = false,
  });

  final EfeitoSonoro efeito;
  final double volumeRelativo;

  /// Se a música ambiente abaixa por ~2 s enquanto o efeito toca.
  final bool abaixarMusica;
}

/// Cue de cada fase do apresentador, para a tela ligar som e Turi com
/// uma chamada só: `ServicoDeSom.instancia.tocarFase(fase)`.
CueSonoroFrase cueParaFase(CompleteFrasePhase fase) => switch (fase) {
  CompleteFrasePhase.abertura => CueSonoroFrase.abertura,
  CompleteFrasePhase.regraEscrita => CueSonoroFrase.toque,
  CompleteFrasePhase.escrita => CueSonoroFrase.escrita,
  CompleteFrasePhase.escritaQuaseFim => CueSonoroFrase.escritaQuaseFim,
  CompleteFrasePhase.respostaEnviada => CueSonoroFrase.envio,
  CompleteFrasePhase.todosResponderam => CueSonoroFrase.todosResponderam,
  CompleteFrasePhase.regraVotacao => CueSonoroFrase.toque,
  CompleteFrasePhase.votacao => CueSonoroFrase.votacao,
  CompleteFrasePhase.votoRegistrado => CueSonoroFrase.voto,
  CompleteFrasePhase.todosVotaram => CueSonoroFrase.todosVotaram,
  CompleteFrasePhase.suspenseRevelacao => CueSonoroFrase.suspense,
  CompleteFrasePhase.revelacaoAutores => CueSonoroFrase.revelacao,
  CompleteFrasePhase.celebracaoRodada => CueSonoroFrase.celebracaoRodada,
  CompleteFrasePhase.placar => CueSonoroFrase.placar,
  CompleteFrasePhase.ultimaRodada => CueSonoroFrase.ultimaRodada,
  CompleteFrasePhase.podio => CueSonoroFrase.podio,
  CompleteFrasePhase.vitoria => CueSonoroFrase.vitoria,
  CompleteFrasePhase.roboVenceu => CueSonoroFrase.derrota,
  CompleteFrasePhase.empate => CueSonoroFrase.empate,
  CompleteFrasePhase.despedida => CueSonoroFrase.toque,
};

/// Efeito de cada momento genérico do apresentador (`null` = silêncio,
/// para balões de espera não virarem ruído). É o mapa que o gancho
/// `HostPresenter.onMoment` pode usar direto, sem switch na tela.
EfeitoSonoro? efeitoParaMomento(HostMoment momento) => switch (momento) {
  HostMoment.abertura || HostMoment.comecou => EfeitoSonoro.vinheta,
  HostMoment.votacao => EfeitoSonoro.voto,
  HostMoment.suspense => EfeitoSonoro.tensao,
  HostMoment.revelacao => EfeitoSonoro.revelacao,
  HostMoment.celebracao => EfeitoSonoro.vitoria,
  HostMoment.placar => EfeitoSonoro.acerto,
  HostMoment.ultimaRodada => EfeitoSonoro.contagem,
  HostMoment.fimDeJogo => EfeitoSonoro.vitoria,
  HostMoment.regra || HostMoment.suaVez => EfeitoSonoro.toque,
  HostMoment.boasVindas ||
  HostMoment.espera ||
  HostMoment.quaseLa ||
  HostMoment.todosProntos ||
  HostMoment.despedida => null,
};

/// Clima recomendado para um jogo pelo título (ou slug) dele.
///
/// Só o Complete a frase existe: qualquer variação do nome dele (com
/// ou sem acento/quebra de linha) cai em [ClimaSonoro.cartaz]; o resto
/// cai no [ClimaSonoro.tema] das telas neutras.
ClimaSonoro climaParaJogo(String titulo) {
  final nome = titulo
      .toLowerCase()
      .replaceAll('\n', ' ')
      .replaceAll(RegExp(r'[áàâã]'), 'a')
      .replaceAll(RegExp(r'[éê]'), 'e')
      .replaceAll(RegExp(r'[í]'), 'i')
      .replaceAll(RegExp(r'[óôõ]'), 'o')
      .replaceAll(RegExp(r'[ú]'), 'u')
      .replaceAll('ç', 'c');
  if (nome.contains('complete a frase') ||
      nome.contains('ultima palavra') ||
      nome.contains('complete-a-frase') ||
      nome.contains('ultima-palavra')) {
    return ClimaSonoro.cartaz;
  }
  return ClimaSonoro.tema;
}

/// Cue de anúncio de cada quadro do programa. A maioria usa a vinheta
/// curta de quadro novo; quadros de escrita rápida ganham o rabisco e
/// os de debate, a tensão leve — variedade sem áudio novo. Na grande
/// final, use [CueSonoroFrase.grandeFinal] no lugar.
CueSonoroFrase cueParaDesafio(DesafioFrase desafio) => switch (desafio) {
  DesafioFrase.umaPalavraSo ||
  DesafioFrase.bilheteDeGeladeira ||
  DesafioFrase.mensagemQueNuncaMandaria => CueSonoroFrase.escrita,
  DesafioFrase.opiniaoPolemica => CueSonoroFrase.suspense,
  DesafioFrase.ultimaPalavra => CueSonoroFrase.ultimaRodada,
  _ => CueSonoroFrase.quadroNovo,
};

/// Cue da chamada de clima no início da partida (vinheta do programa).
CueSonoroFrase cueParaClima(ClimaPartida clima) => CueSonoroFrase.abertura;

/// Serviço único de som do app (singleton).
///
/// A música ambiente toca em loop, baixo por padrão para não atrapalhar
/// a conversa da turma, com fade ao trocar de clima e ducking curto
/// nos efeitos de chamada (vinheta, suspense, revelação, pódio).
/// Volume, mudo, música e efeitos ficam persistidos.
class ServicoDeSom {
  ServicoDeSom._();

  /// A instância única usada pelo app inteiro.
  static final ServicoDeSom instancia = ServicoDeSom._();

  static const _chaveVolume = 'turmora_som_volume';
  static const _chaveMudo = 'turmora_som_mudo';
  static const _chaveMusica = 'turmora_som_musica_ativa';
  static const _chaveEfeitos = 'turmora_som_efeitos_ativos';

  /// Fração do volume geral aplicada à música (ambiente discreto).
  static const _ganhoAmbiente = 0.38;

  /// Quanto a música abaixa durante um efeito de chamada.
  static const _fatorDucking = 0.3;

  /// Volume geral (0 a 1). Padrão 0,7; persiste entre aberturas.
  final ValueNotifier<double> volume = ValueNotifier(0.7);

  /// Mudo geral: silencia música e efeitos sem perder o volume escolhido.
  final ValueNotifier<bool> mudo = ValueNotifier(false);

  /// Liga/desliga só a música ambiente (efeitos continuam).
  final ValueNotifier<bool> musicaAtiva = ValueNotifier(true);

  /// Liga/desliga só os efeitos (a música continua).
  final ValueNotifier<bool> efeitosAtivos = ValueNotifier(true);

  /// Clima que está tocando (ou o último pedido, se a música estiver
  /// desligada/muda). `null` quando a música foi parada de propósito.
  final ValueNotifier<ClimaSonoro?> climaAtual = ValueNotifier(null);

  AudioPlayer? _musica;
  double _volumeAtualMusica = 0;
  double _fatorAtual = 1;
  final List<AudioPlayer> _efeitosTocando = [];
  Timer? _fade;
  Timer? _ducking;
  Completer<void>? _fadeCompleter;
  int _geracao = 0;
  bool _inicializado = false;
  Future<void>? _inicializando;

  double get _volumeMusica => (mudo.value || !musicaAtiva.value)
      ? 0
      : volume.value * _ganhoAmbiente * _fatorAtual;

  /// Contexto que respeita o silêncio do sistema quando possível:
  /// interruptor silencioso no iOS e uso de notificação no Android.
  /// Se a plataforma recusar, o erro é ignorado e o som toca normal.
  static final AudioContext _contextoRespeitaSilencio = AudioContextConfig(
    respectSilence: true,
  ).build();

  Future<void> _aplicarContexto(AudioPlayer player) async {
    try {
      await player.setAudioContext(_contextoRespeitaSilencio);
    } catch (_) {
      // Sem contexto especial: vale o padrão da plataforma.
    }
  }

  /// Carrega as preferências salvas. Idempotente e seguro de chamar sem
  /// `await` na abertura do app: nada aqui trava a primeira tela.
  Future<void> inicializar() {
    if (_inicializado) return Future.value();
    return _inicializando ??= _inicializar();
  }

  Future<void> _inicializar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      volume.value = (prefs.getDouble(_chaveVolume) ?? 0.7).clamp(0.0, 1.0);
      mudo.value = prefs.getBool(_chaveMudo) ?? false;
      musicaAtiva.value = prefs.getBool(_chaveMusica) ?? true;
      efeitosAtivos.value = prefs.getBool(_chaveEfeitos) ?? true;
    } catch (_) {
      // Sem preferências, valem os padrões.
    }
    _inicializado = true;
  }

  /// Toca o clima do Complete a frase (cartaz/auditório). É a chamada
  /// que a tela do jogo faz ao entrar; ao voltar ao início, quem chama
  /// retoma [ClimaSonoro.tema] com [tocarAmbiente].
  Future<void> tocarAmbienteCompleteFrase({bool reiniciar = false}) =>
      tocarAmbiente(climaDoCompleteFrase, reiniciar: reiniciar);

  /// Toca o loop do [clima] com fade, trocando o clima anterior.
  ///
  /// Se o mesmo clima já estiver tocando, não faz nada (a menos que
  /// [reiniciar] seja `true`). Se a música estiver desligada ou muda, o
  /// clima fica registrado e começa a tocar quando for religada.
  Future<void> tocarAmbiente(
    ClimaSonoro clima, {
    bool reiniciar = false,
  }) async {
    await inicializar();
    if (climaAtual.value == clima && _musica != null && !reiniciar) {
      await _aplicarVolumeMusica();
      return;
    }
    climaAtual.value = clima;
    final geracao = ++_geracao;
    try {
      final anterior = _musica;
      if (anterior != null) {
        await _fadePara(anterior, 0, const Duration(milliseconds: 550));
        if (geracao != _geracao) return;
        await anterior.stop();
        unawaited(anterior.dispose());
      }
      final player = AudioPlayer();
      _musica = player;
      await _aplicarContexto(player);
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource(clima.arquivo), volume: 0);
      _volumeAtualMusica = 0;
      if (geracao != _geracao) return;
      await _fadePara(player, _volumeMusica, const Duration(milliseconds: 900));
    } catch (_) {
      // Áudio indisponível (sem saída, asset ausente...): segue em silêncio.
    }
  }

  /// Para a música ambiente com fade e esquece o clima atual.
  Future<void> pararAmbiente() async {
    climaAtual.value = null;
    _ducking?.cancel();
    _fatorAtual = 1;
    final geracao = ++_geracao;
    final player = _musica;
    _musica = null;
    if (player == null) return;
    try {
      await _fadePara(player, 0, const Duration(milliseconds: 450));
      if (geracao != _geracao) return;
      await player.stop();
      await player.dispose();
    } catch (_) {}
  }

  /// Toca o cue de um momento do Complete a frase, com o volume e o
  /// ducking certos para ele. Seguro de chamar de qualquer fase:
  /// mudo/efeitos desligados/falha de áudio viram silêncio.
  void tocarCueFrase(CueSonoroFrase cue) {
    if (cue.abaixarMusica) _abaixarMusicaTemporariamente();
    efeito(cue.efeito, volumeRelativo: cue.volumeRelativo);
  }

  /// Toca o cue da fase do apresentador (ver [cueParaFase]).
  void tocarFase(CompleteFrasePhase fase) => tocarCueFrase(cueParaFase(fase));

  /// Toca o cue de anúncio do quadro da rodada; com [grandeFinal],
  /// toca a fanfarra da rodada decisiva no lugar.
  void tocarQuadro(DesafioFrase desafio, {bool grandeFinal = false}) =>
      tocarCueFrase(
        grandeFinal ? CueSonoroFrase.grandeFinal : cueParaDesafio(desafio),
      );

  /// Toca um efeito por cima da música, sem interrompê-la.
  ///
  /// Vários efeitos podem se sobrepor (até 6 ao mesmo tempo).
  /// [volumeRelativo] escala o efeito em relação ao volume geral.
  void efeito(EfeitoSonoro efeito, {double volumeRelativo = 1}) {
    if (mudo.value || !efeitosAtivos.value || volume.value <= 0) return;
    unawaited(_tocarEfeito(efeito, volumeRelativo));
  }

  Future<void> _tocarEfeito(EfeitoSonoro efeito, double volumeRelativo) async {
    await inicializar();
    if (mudo.value || !efeitosAtivos.value || _efeitosTocando.length >= 6) {
      return;
    }
    final player = AudioPlayer();
    _efeitosTocando.add(player);
    try {
      await _aplicarContexto(player);
      await player.setReleaseMode(ReleaseMode.stop);
      unawaited(
        player.onPlayerComplete.first.then((_) async {
          _efeitosTocando.remove(player);
          try {
            await player.dispose();
          } catch (_) {}
        }),
      );
      await player.play(
        AssetSource(efeito.arquivo),
        volume: (volume.value * volumeRelativo).clamp(0.0, 1.0),
      );
    } catch (_) {
      _efeitosTocando.remove(player);
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  /// Abaixa a música por ~2 s para a chamada do apresentador respirar,
  /// como a mesa de som de um programa de TV. Chamadas seguidas só
  /// estendem o prazo; o volume escolhido pelo jogador é preservado.
  void _abaixarMusicaTemporariamente() {
    if (_musica == null || mudo.value || !musicaAtiva.value) return;
    _fatorAtual = _fatorDucking;
    unawaited(_aplicarVolumeMusica(comFade: true));
    _ducking?.cancel();
    _ducking = Timer(const Duration(milliseconds: 2100), () {
      _fatorAtual = 1;
      unawaited(_aplicarVolumeMusica(comFade: true));
    });
  }

  /// Define o volume geral (0 a 1) e persiste a escolha.
  Future<void> definirVolume(double novoVolume) async {
    volume.value = novoVolume.clamp(0.0, 1.0);
    await _aplicarVolumeMusica();
    await _persistir();
  }

  /// Alterna o mudo geral (ou define com [valor]) e persiste a escolha.
  Future<void> alternarMudo([bool? valor]) async {
    mudo.value = valor ?? !mudo.value;
    await _aplicarVolumeMusica();
    await _persistir();
  }

  /// Liga/desliga só a música ambiente e persiste a escolha.
  ///
  /// Ao religar, retoma o clima atual (ou o tema, se nenhum foi pedido).
  Future<void> definirMusicaAtiva(bool ativa) async {
    musicaAtiva.value = ativa;
    await _persistir();
    if (ativa) {
      final clima = climaAtual.value ?? ClimaSonoro.tema;
      if (_musica == null) {
        await tocarAmbiente(clima, reiniciar: true);
      } else {
        await _aplicarVolumeMusica(comFade: true);
      }
    } else {
      await _aplicarVolumeMusica(comFade: true);
    }
  }

  /// Liga/desliga só os efeitos e persiste a escolha.
  Future<void> definirEfeitosAtivos(bool ativos) async {
    efeitosAtivos.value = ativos;
    await _persistir();
  }

  Future<void> _aplicarVolumeMusica({bool comFade = false}) async {
    final player = _musica;
    if (player == null) return;
    try {
      if (comFade) {
        await _fadePara(
          player,
          _volumeMusica,
          const Duration(milliseconds: 450),
        );
      } else {
        _cancelarFade();
        _volumeAtualMusica = _volumeMusica;
        await player.setVolume(_volumeMusica);
      }
    } catch (_) {}
  }

  void _cancelarFade() {
    _fade?.cancel();
    _fade = null;
    final completer = _fadeCompleter;
    _fadeCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  Future<void> _fadePara(AudioPlayer player, double alvo, Duration duracao) {
    _cancelarFade();
    final completer = Completer<void>();
    _fadeCompleter = completer;
    const passo = Duration(milliseconds: 45);
    final totalPassos = (duracao.inMilliseconds / passo.inMilliseconds).ceil();
    var passoAtual = 0;
    double? inicio;
    _fade = Timer.periodic(passo, (timer) async {
      try {
        inicio ??= _volumeAtualMusica;
        passoAtual++;
        final fracao = (passoAtual / totalPassos).clamp(0.0, 1.0);
        _volumeAtualMusica = inicio! + (alvo - inicio!) * fracao;
        await player.setVolume(_volumeAtualMusica);
        if (fracao >= 1) {
          timer.cancel();
          if (!completer.isCompleted) completer.complete();
        }
      } catch (_) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });
    return completer.future;
  }

  Future<void> _persistir() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_chaveVolume, volume.value);
      await prefs.setBool(_chaveMudo, mudo.value);
      await prefs.setBool(_chaveMusica, musicaAtiva.value);
      await prefs.setBool(_chaveEfeitos, efeitosAtivos.value);
    } catch (_) {}
  }
}
