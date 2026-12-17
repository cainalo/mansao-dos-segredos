/// Trilha sonora e efeitos do Turmora.
///
/// Todos os áudios são sintetizados pelo próprio projeto (veja
/// `assets/audio/README.md` e `tool/gerar_sons.py`): loops ambientes por
/// clima e efeitos curtos que tocam por cima da música, sem cortá-la.
///
/// Uso rápido nas telas de jogo:
/// ```dart
/// final som = ServicoDeSom.instancia;
/// som.tocarAmbiente(ClimaSonoro.misterio); // ao entrar no jogo
/// som.efeito(EfeitoSonoro.acerto);         // em cada acerto
/// som.efeito(EfeitoSonoro.vitoria);        // no fim da partida
/// ```
/// Ao voltar ao catálogo, o próprio catálogo retoma o [ClimaSonoro.tema].
/// Qualquer erro de áudio é capturado e ignorado: som nunca derruba o jogo.
library;

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Climas da música ambiente, um por família de jogos.
enum ClimaSonoro {
  /// Tema geral festivo e leve (catálogo e telas neutras).
  tema('Tema da turma', 'audio/ambiente_tema.ogg'),

  /// Mistério/noite: Cidade Dorme, Infiltrado, Mansão 13, Rastro Sombrio,
  /// Dossiê Véspera, Duelo de Pistas, Perfil Secreto.
  misterio('Noite de mistério', 'audio/ambiente_misterio.ogg'),

  /// Auditório de programa de TV: Quiz Clássico e Quiz em Equipe.
  auditorio('Auditório do quiz', 'audio/ambiente_auditorio.ogg'),

  /// Palco de teatro: Mímica Relâmpago.
  palco('Palco da mímica', 'audio/ambiente_palco.ogg'),

  /// Papel e desenho: Stop da Turma, Desenho Relâmpago, Telefone
  /// Desenhado, Forca Cooperativa.
  papel('Papel e lápis', 'audio/ambiente_papel.ogg'),

  /// Cartaz divertido: Última palavra da frase.
  cartaz('Cartaz divertido', 'audio/ambiente_cartaz.ogg'),

  /// Aventura/épico leve: Crônicas de Valedorn, A Grande Expedição,
  /// Territórios, Império Urbano, Conselho de Ferro, Linha de Ruptura.
  aventura('Aventura épica', 'audio/ambiente_aventura.ogg'),

  /// Cooperativo calmo: Sintonia, Contagem Silenciosa, História em
  /// Cadeia, Memória.
  cooperativo('Calma em equipe', 'audio/ambiente_cooperativo.ogg');

  const ClimaSonoro(this.rotulo, this.arquivo);

  /// Nome amigável do clima, para exibir na interface.
  final String rotulo;

  /// Caminho do loop dentro de `assets/`.
  final String arquivo;
}

/// Efeitos curtos que tocam por cima da música ambiente.
enum EfeitoSonoro {
  /// Vinheta de transição ao abrir um jogo ou trocar de fase.
  vinheta('audio/efeito_vinheta.ogg'),

  /// Toque leve de botão/confirmação.
  toque('audio/efeito_toque.ogg'),

  /// Acerto (resposta certa, ponto marcado).
  acerto('audio/efeito_acerto.ogg'),

  /// Erro suave, sem buzina (resposta errada, vez perdida).
  erro('audio/efeito_erro.ogg'),

  /// Tensão de votação/revelação (~2 s de pulso crescente).
  tensao('audio/efeito_tensao.ogg'),

  /// Contagem final: três tiques e um tom — tocar faltando ~1,8 s.
  contagem('audio/efeito_contagem.ogg'),

  /// Vitória/fim de partida comemorado.
  vitoria('audio/efeito_vitoria.ogg'),

  /// Derrota suave, sem drama.
  derrota('audio/efeito_derrota.ogg');

  const EfeitoSonoro(this.arquivo);

  /// Caminho do efeito dentro de `assets/`.
  final String arquivo;
}

/// Clima recomendado para um jogo pelo título (ou slug) dele.
///
/// Aceita o título como aparece no catálogo, com ou sem acento/quebra de
/// linha. Jogos desconhecidos caem no [ClimaSonoro.tema].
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
  bool tem(List<String> trechos) => trechos.any(nome.contains);
  if (tem([
    'cidade dorme',
    'infiltrado',
    'mansao 13',
    'rastro sombrio',
    'dossie vespera',
    'duelo de pistas',
    'perfil secreto',
  ])) {
    return ClimaSonoro.misterio;
  }
  if (tem(['quiz'])) return ClimaSonoro.auditorio;
  if (tem(['mimica'])) return ClimaSonoro.palco;
  if (tem(['stop', 'desenho', 'telefone', 'forca'])) return ClimaSonoro.papel;
  if (tem(['ultima palavra', 'complete a frase'])) return ClimaSonoro.cartaz;
  if (tem([
    'valedorn',
    'expedicao',
    'territorios',
    'imperio',
    'conselho',
    'linha de ruptura',
  ])) {
    return ClimaSonoro.aventura;
  }
  if (tem(['sintonia', 'contagem', 'historia', 'memoria'])) {
    return ClimaSonoro.cooperativo;
  }
  return ClimaSonoro.tema;
}

/// Serviço único de som do app (singleton).
///
/// A música ambiente toca em loop, baixo por padrão para não atrapalhar a
/// conversa da turma, com fade ao trocar de clima. Volume, mudo e o
/// liga/desliga da música ficam persistidos em `shared_preferences`.
class ServicoDeSom {
  ServicoDeSom._();

  /// A instância única usada pelo app inteiro.
  static final ServicoDeSom instancia = ServicoDeSom._();

  static const _chaveVolume = 'turmora_som_volume';
  static const _chaveMudo = 'turmora_som_mudo';
  static const _chaveMusica = 'turmora_som_musica_ativa';

  /// Fração do volume geral aplicada à música (ambiente discreto).
  static const _ganhoAmbiente = 0.38;

  /// Volume geral (0 a 1). Padrão 0,7; persiste entre aberturas.
  final ValueNotifier<double> volume = ValueNotifier(0.7);

  /// Mudo geral: silencia música e efeitos sem perder o volume escolhido.
  final ValueNotifier<bool> mudo = ValueNotifier(false);

  /// Liga/desliga só a música ambiente (efeitos continuam).
  final ValueNotifier<bool> musicaAtiva = ValueNotifier(true);

  /// Clima que está tocando (ou o último pedido, se a música estiver
  /// desligada/muda). `null` quando a música foi parada de propósito.
  final ValueNotifier<ClimaSonoro?> climaAtual = ValueNotifier(null);

  AudioPlayer? _musica;
  double _volumeAtualMusica = 0;
  final List<AudioPlayer> _efeitosTocando = [];
  Timer? _fade;
  Completer<void>? _fadeCompleter;
  int _geracao = 0;
  bool _inicializado = false;
  Future<void>? _inicializando;

  double get _volumeMusica =>
      (mudo.value || !musicaAtiva.value) ? 0 : volume.value * _ganhoAmbiente;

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
    } catch (_) {
      // Sem preferências, valem os padrões.
    }
    _inicializado = true;
  }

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

  /// Toca um efeito por cima da música, sem interrompê-la.
  ///
  /// Vários efeitos podem se sobrepor (até 6 ao mesmo tempo).
  /// [volumeRelativo] escala o efeito em relação ao volume geral.
  void efeito(EfeitoSonoro efeito, {double volumeRelativo = 1}) {
    if (mudo.value || volume.value <= 0) return;
    unawaited(_tocarEfeito(efeito, volumeRelativo));
  }

  Future<void> _tocarEfeito(EfeitoSonoro efeito, double volumeRelativo) async {
    await inicializar();
    if (mudo.value || _efeitosTocando.length >= 6) return;
    final player = AudioPlayer();
    _efeitosTocando.add(player);
    try {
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
    } catch (_) {}
  }
}
