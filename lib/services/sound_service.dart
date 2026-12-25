/// Trilha sonora e efeitos da Turmora e dos seus jogos (Complete a
/// frase, Stop!, Desenho, Impostor, Mímica e Quem sou eu?).
///
/// ## Áudio de mídia, não de toque/notificação
///
/// Todos os players (música e efeitos) usam contexto explícito de
/// **mídia**: no Android, `usageType: media` + `contentType: music`
/// (stream de mídia, controlado pelos botões de volume de mídia); no
/// iOS, categoria `playback`. Veja [ServicoDeSom.contextoAudioMidia] e
/// [ServicoDeSom.contextoAudioMidiaEfeitos].
///
/// Isso corrige o comportamento anterior, em que
/// `AudioContextConfig(respectSilence: true).build()` fazia o Android
/// usar `USAGE_NOTIFICATION_RINGTONE` (e o iOS, a categoria `ambient`):
/// os sons do app apareciam como toque/notificação, seguiam o volume de
/// toque e sumiam no modo silencioso. Com mídia de verdade, o som segue
/// o volume de mídia e o mudo é o do próprio app
/// ([ServicoDeSom.mudo]/[ServicoDeSom.volume]).
///
/// ## Trilhas por jogo e momento
///
/// A música é organizada por jogo e por [MomentoSonoro] no registro
/// [ServicoDeSom.trilhasPorJogo]. A tela pede o momento
/// (`tocarMomento(MomentoSonoro.votacao)`, `tocarTrilhaApp()`) e o
/// serviço resolve o arquivo, faz crossfade suave, não reinicia se a
/// trilha já for a mesma e nunca deixa duas trilhas tocando juntas
/// (a anterior só coexiste durante o crossfade e é parada em seguida).
///
/// Uso rápido:
/// ```dart
/// final som = ServicoDeSom.instancia;
/// som.tocarTrilhaApp();                       // home do Turmora
/// som.tocarMomento(MomentoSonoro.escrita);    // Complete a frase
/// som.tocarMomento(MomentoSonoro.votacao);
/// som.tocarCueFrase(CueSonoroFrase.suspense); // efeito com ducking
/// som.tocarMomentoStop(MomentoSonoro.escrita); // Stop: escrita
/// som.tocarMomentoStop(MomentoSonoro.validacao);
/// som.tocarCueStop(CueSonoroStop.botao);      // alguém apertou STOP!
/// som.pausarParaSegundoPlano();               // app foi para trás
/// som.retomarDoSegundoPlano();                // app voltou
/// ```
///
/// Identidade por jogo (4.1.0): Desenho é ateliê (vibrafone/marimba,
/// rabiscos de lápis e papel), Impostor é suspense noir (pizzicato,
/// clarinete, batimento cardíaco e vinil, sem bateria genérica),
/// Mímica é teatro/orquestra (cordas, metais, tímpano, cortina e
/// aplausos) e Quem sou eu? é arquivo (carimbos, gaveta de fichário,
/// papel manila e máquina de escrever). Gerador:
/// `tool/gerar_trilhas_jogos.py`.
///
/// As chamadas antigas ([ServicoDeSom.tocarAmbiente],
/// [ServicoDeSom.tocarAmbienteCompleteFrase], [ClimaSonoro]) continuam
/// funcionando e apontam para as trilhas novas: `tema` é a home do
/// Turmora e `cartaz` é a trilha de escrita do Complete a frase.
///
/// Volume, mudo, música e efeitos persistem em `shared_preferences`.
/// Qualquer erro de áudio é capturado e ignorado: som nunca derruba o
/// jogo.
library;

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/host_lines.dart';

/// Momentos sonoros de uma partida/app, usados para escolher a trilha.
///
/// Cada jogo mapeia os momentos que usa em
/// [ServicoDeSom.trilhasPorJogo]; momentos sem trilha naquele jogo
/// simplesmente não trocam a música.
enum MomentoSonoro {
  /// Home/catálogo do Turmora (fora de qualquer jogo).
  appHome,

  /// Criação de frase própria antes da partida.
  criacaoFrase,

  /// Escrita das respostas.
  escrita,

  /// Validação das respostas da rodada (Stop: tribunal brincalhão que
  /// decide se a palavra vale).
  validacao,

  /// Votação nos confrontos.
  votacao,

  /// Revelação de autores, votos e pontos.
  revelacao,

  /// Pódio/fim de partida.
  podio,
}

/// Climas da música ambiente (API antiga, mantida por compatibilidade).
///
/// [tema] e [cartaz] apontam para as trilhas novas do contrato
/// ([MomentoSonoro.appHome] e [MomentoSonoro.escrita]); os demais são
/// legado dos jogos removidos, sem arquivo — tocá-los resulta em
/// silêncio (o erro é capturado) e [climaParaJogo] nunca os retorna.
enum ClimaSonoro {
  /// Trilha da home do Turmora.
  tema('Tema do Turmora', 'audio/turmora_home.ogg'),

  /// Trilha de escrita do Complete a frase (cartaz/auditório).
  cartaz('REMATE', 'audio/complete_frase_escrita.ogg'),

  /// Trilha de escrita do Stop (corrida de caderno, papel e lápis).
  stop('STOP', 'audio/stop_escrita.ogg'),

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
  derrota('audio/efeito_derrota.ogg'),

  /// Transição para um novo confronto na votação.
  confronto('audio/efeito_confronto.ogg'),

  /// Pontos somados na revelação/placar.
  pontos('audio/efeito_pontos.ogg'),

  /// Empate num confronto ou na partida.
  empate('audio/efeito_empate.ogg'),

  /// Stop: roleta de cliques parando na letra sorteada, com sino e
  /// arpejo de revelação.
  stopLetra('audio/stop_letra.ogg'),

  /// Stop: botão STOP! apertado — impacto de tambor, sino, stab de
  /// metais e o lápis caindo na mesa.
  stopBotao('audio/stop_botao.ogg'),

  /// Stop: voto na validação — martelo de juiz em batida dupla com
  /// carimbo grave e confirmação de marimba.
  stopValidacaoVoto('audio/stop_validacao_voto.ogg'),

  /// Stop: pontos da rodada somando — riscos de lápis na folha e
  /// escala de marimba subindo.
  stopPontos('audio/stop_pontos.ogg');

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

  /// Transição de tela inteira para o próximo confronto.
  transicaoConfronto(
    EfeitoSonoro.confronto,
    volumeRelativo: 0.95,
    abaixarMusica: true,
  ),
  voto(EfeitoSonoro.voto, volumeRelativo: 0.9),
  todosVotaram(EfeitoSonoro.tensao, volumeRelativo: 0.6, abaixarMusica: true),
  suspense(EfeitoSonoro.tensao, volumeRelativo: 0.95, abaixarMusica: true),
  revelacao(EfeitoSonoro.revelacao, volumeRelativo: 1, abaixarMusica: true),

  /// Pontos de um confronto somando no placar.
  pontos(EfeitoSonoro.pontos, volumeRelativo: 0.95, abaixarMusica: true),
  celebracaoRodada(EfeitoSonoro.acerto, volumeRelativo: 0.9),
  placar(EfeitoSonoro.toque, volumeRelativo: 0.6),
  ultimaRodada(EfeitoSonoro.contagem, volumeRelativo: 0.9, abaixarMusica: true),
  podio(EfeitoSonoro.vitoria, volumeRelativo: 1, abaixarMusica: true),
  vitoria(EfeitoSonoro.vitoria, volumeRelativo: 1, abaixarMusica: true),
  derrota(EfeitoSonoro.derrota, volumeRelativo: 0.9, abaixarMusica: true),
  empate(EfeitoSonoro.empate, volumeRelativo: 0.95, abaixarMusica: true),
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

/// Cue sonoro de cada momento do Stop: a tela diz o que aconteceu e o
/// serviço escolhe efeito, volume relativo e ducking, no mesmo desenho
/// do [CueSonoroFrase]. As trilhas dos momentos vêm de
/// [ServicoDeSom.trilhasPorJogo] (`stop`: escrita, validação e pódio).
enum CueSonoroStop {
  /// Letra sorteada (roleta parando e revelação).
  letra(EfeitoSonoro.stopLetra, volumeRelativo: 0.95, abaixarMusica: true),

  /// Alguém apertou o botão STOP! e a escrita acabou.
  botao(EfeitoSonoro.stopBotao, volumeRelativo: 1, abaixarMusica: true),

  /// Voto registrado na validação de uma palavra.
  validacaoVoto(EfeitoSonoro.stopValidacaoVoto, volumeRelativo: 0.9),

  /// Pontos da rodada somando no placar.
  pontos(EfeitoSonoro.stopPontos, volumeRelativo: 0.95, abaixarMusica: true),

  /// Pódio/fim de partida (fanfarra, reaproveita a vitória geral).
  podio(EfeitoSonoro.vitoria, volumeRelativo: 1, abaixarMusica: true),

  /// Toque leve de botão/confirmação.
  toque(EfeitoSonoro.toque, volumeRelativo: 0.7),

  /// Erro suave (ação recusada, palavra repetida etc.).
  erro(EfeitoSonoro.erro, volumeRelativo: 0.8);

  const CueSonoroStop(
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
/// Qualquer variação do nome do Complete a frase (com ou sem
/// acento/quebra de linha) cai em [ClimaSonoro.cartaz] e o Stop cai em
/// [ClimaSonoro.stop]; o resto cai no [ClimaSonoro.tema] das telas
/// neutras.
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
  if (nome == 'remate' ||
      nome.contains('complete a frase') ||
      nome.contains('ultima palavra') ||
      nome.contains('complete-a-frase') ||
      nome.contains('ultima-palavra')) {
    return ClimaSonoro.cartaz;
  }
  if (nome == 'stop' || nome.contains('stop ')) {
    return ClimaSonoro.stop;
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

/// Arquivo da trilha de [momento] no [jogo], ou `null` se o jogo não
/// tem trilha para esse momento (ou não está no registro).
///
/// Atalho de [ServicoDeSom.arquivoTrilha] para quem prefere função
/// solta; os dois leem o mesmo registro.
String? arquivoTrilha(String jogo, MomentoSonoro momento) =>
    ServicoDeSom.arquivoTrilha(jogo, momento);

/// Serviço único de som do app (singleton).
///
/// A música toca em loop, baixo por padrão para não atrapalhar a
/// conversa da turma, com crossfade ao trocar de trilha e ducking
/// curto nos efeitos de chamada (vinheta, confronto, suspense,
/// revelação, pontos, empate, pódio). Volume, mudo, música e efeitos
/// ficam persistidos.
class ServicoDeSom {
  ServicoDeSom._();

  /// A instância única usada pelo app inteiro.
  static final ServicoDeSom instancia = ServicoDeSom._();

  /// Slug do app no registro de trilhas (home/catálogo).
  static const String jogoApp = 'turmora';

  /// Slug do Complete a frase no registro de trilhas.
  static const String jogoCompleteFrase = 'complete-a-frase';

  /// Slug do Stop no registro de trilhas.
  static const String jogoStop = 'stop';

  /// Slugs dos jogos da noite de 2026-12-17 no registro de trilhas.
  static const String jogoDesenho = 'desenho';
  static const String jogoImpostor = 'impostor';
  static const String jogoMimica = 'mimica';
  static const String jogoQuemSouEu = 'quem-sou-eu';
  static const String jogoDevaneio = 'devaneio';
  static const String jogoGolpe = 'golpe';
  static const String jogoPerfil = 'perfil';

  /// Registro de trilhas por jogo e momento (caminhos dentro de
  /// `assets/`). Jogo novo entra aqui com os momentos que usa; não é
  /// preciso mexer no restante do serviço.
  static const Map<String, Map<MomentoSonoro, String>> trilhasPorJogo = {
    jogoApp: {MomentoSonoro.appHome: 'audio/turmora_home.ogg'},
    jogoCompleteFrase: {
      MomentoSonoro.criacaoFrase: 'audio/complete_frase_escrita.ogg',
      MomentoSonoro.escrita: 'audio/complete_frase_escrita.ogg',
      MomentoSonoro.votacao: 'audio/complete_frase_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/complete_frase_revelacao.ogg',
      MomentoSonoro.podio: 'audio/complete_frase_podio.ogg',
    },
    jogoStop: {
      MomentoSonoro.escrita: 'audio/stop_escrita.ogg',
      MomentoSonoro.validacao: 'audio/stop_validacao.ogg',
      MomentoSonoro.podio: 'audio/stop_podio.ogg',
    },
    jogoDesenho: {
      MomentoSonoro.escrita: 'audio/desenho_escrita.ogg',
      MomentoSonoro.votacao: 'audio/desenho_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/desenho_revelacao.ogg',
      MomentoSonoro.podio: 'audio/desenho_podio.ogg',
    },
    jogoImpostor: {
      MomentoSonoro.escrita: 'audio/impostor_escrita.ogg',
      MomentoSonoro.votacao: 'audio/impostor_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/impostor_revelacao.ogg',
      MomentoSonoro.podio: 'audio/impostor_podio.ogg',
    },
    jogoMimica: {
      MomentoSonoro.escrita: 'audio/mimica_escrita.ogg',
      MomentoSonoro.votacao: 'audio/mimica_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/mimica_revelacao.ogg',
      MomentoSonoro.podio: 'audio/mimica_podio.ogg',
    },
    jogoQuemSouEu: {
      MomentoSonoro.escrita: 'audio/quem_sou_eu_escrita.ogg',
      MomentoSonoro.votacao: 'audio/quem_sou_eu_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/quem_sou_eu_revelacao.ogg',
      MomentoSonoro.podio: 'audio/quem_sou_eu_podio.ogg',
    },
    jogoDevaneio: {
      MomentoSonoro.escrita: 'audio/devaneio_escrita.ogg',
      MomentoSonoro.votacao: 'audio/devaneio_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/devaneio_revelacao.ogg',
      MomentoSonoro.podio: 'audio/devaneio_podio.ogg',
    },
    jogoGolpe: {
      MomentoSonoro.escrita: 'audio/golpe_escrita.ogg',
      MomentoSonoro.votacao: 'audio/golpe_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/golpe_revelacao.ogg',
      MomentoSonoro.podio: 'audio/golpe_podio.ogg',
    },
    jogoPerfil: {
      MomentoSonoro.escrita: 'audio/perfil_escrita.ogg',
      MomentoSonoro.votacao: 'audio/perfil_votacao.ogg',
      MomentoSonoro.revelacao: 'audio/perfil_revelacao.ogg',
      MomentoSonoro.podio: 'audio/perfil_podio.ogg',
    },
  };

  /// Arquivo da trilha de [momento] no [jogo], ou `null` se não há
  /// trilha registrada para esse par.
  static String? arquivoTrilha(String jogo, MomentoSonoro momento) =>
      trilhasPorJogo[jogo]?[momento];

  /// Se trocar de [arquivoAtual] para [arquivoNovo] exige reiniciar a
  /// reprodução. Mesma trilha (ex.: criação de frase → escrita, que
  /// dividem o arquivo) não reinicia; sem trilha nova, nada muda.
  /// Lógica pura, exposta para teste.
  static bool deveTrocarTrilha(
    String? arquivoAtual,
    String? arquivoNovo, {
    bool reiniciar = false,
  }) {
    if (arquivoNovo == null) return false;
    if (reiniciar) return true;
    return arquivoAtual != arquivoNovo;
  }

  /// Se a música deve voltar ao sair do segundo plano: só se estava
  /// tocando e continua ligada e sem mudo. Lógica pura, para teste.
  static bool podeRetomarDoSegundoPlano({
    required bool estavaTocando,
    required bool mudo,
    required bool musicaAtiva,
  }) => estavaTocando && !mudo && musicaAtiva;

  /// Contexto Android de mídia da música: stream de mídia (botões de
  /// volume de mídia), conteúdo musical, foco total e sem forçar o
  /// alto-falante de chamada.
  static const AudioContextAndroid contextoAndroidMidia = AudioContextAndroid(
    isSpeakerphoneOn: false,
    audioMode: AndroidAudioMode.normal,
    stayAwake: false,
    contentType: AndroidContentType.music,
    usageType: AndroidUsageType.media,
    audioFocus: AndroidAudioFocus.gain,
  );

  /// Contexto Android de mídia dos efeitos: idêntico ao da música,
  /// exceto o foco transitório com ducking — o efeito é curto, então
  /// ele só abaixa temporariamente quem estiver tocando (inclusive a
  /// nossa trilha, que também abaixa pelo ducking interno) em vez de
  /// tomar o foco de vez e pausar a música.
  static const AudioContextAndroid contextoAndroidMidiaEfeitos =
      AudioContextAndroid(
        isSpeakerphoneOn: false,
        audioMode: AndroidAudioMode.normal,
        stayAwake: false,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.gainTransientMayDuck,
      );

  /// Contexto de mídia usado por todos os players de música.
  ///
  /// Não pode ser `const` porque o `AudioContext` do audioplayers não
  /// tem construtor const; a parte Android é
  /// [contextoAndroidMidia] (const) e a do iOS é a categoria
  /// `playback`, que ignora o interruptor silencioso e segue o volume
  /// de mídia.
  static final AudioContext contextoAudioMidia = AudioContext(
    android: contextoAndroidMidia,
    iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
  );

  /// Contexto de mídia usado por todos os players de efeito: igual ao
  /// da música, com foco transitório/ducking (ver
  /// [contextoAndroidMidiaEfeitos]); no iOS, `playback` com
  /// `duckOthers` para abaixar o áudio de outros apps durante o
  /// efeito curto.
  static final AudioContext contextoAudioMidiaEfeitos = AudioContext(
    android: contextoAndroidMidiaEfeitos,
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.duckOthers},
    ),
  );

  static const _chaveVolume = 'turmora_som_volume';
  static const _chaveMudo = 'turmora_som_mudo';
  static const _chaveMusica = 'turmora_som_musica_ativa';
  static const _chaveEfeitos = 'turmora_som_efeitos_ativos';

  /// Fração do volume geral aplicada à música (ambiente discreto).
  static const _ganhoAmbiente = 0.38;

  /// Quanto a música abaixa durante um efeito de chamada.
  static const _fatorDucking = 0.3;

  /// Duração do crossfade entre trilhas.
  static const _duracaoCrossfade = Duration(milliseconds: 800);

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
  /// Mantido em sincronia com [momentoAtual] para a interface antiga.
  final ValueNotifier<ClimaSonoro?> climaAtual = ValueNotifier(null);

  /// Momento sonoro atual (ou o último pedido). `null` quando a música
  /// foi parada de propósito ou um clima legado foi pedido direto.
  final ValueNotifier<MomentoSonoro?> momentoAtual = ValueNotifier(null);

  /// Arquivo da trilha atual dentro de `assets/` (ou o último pedido).
  final ValueNotifier<String?> trilhaAtual = ValueNotifier(null);

  String? _jogoAtual;

  /// Jogo da trilha atual ([jogoApp], [jogoCompleteFrase], [jogoStop]
  /// ou um slug futuro), ou `null` se nenhuma trilha foi
  /// pedida/parada.
  String? get jogoAtual => _jogoAtual;

  AudioPlayer? _musica;

  /// Player da trilha anterior ainda audível durante o crossfade.
  /// Qualquer interrupção do fade o para, para nunca sobrarem duas
  /// trilhas tocando juntas.
  AudioPlayer? _playerSaindo;

  String? _arquivoAtual;
  double _volumeAtualMusica = 0;
  double _fatorAtual = 1;
  final List<AudioPlayer> _efeitosTocando = [];
  Timer? _fade;
  Timer? _ducking;
  Completer<void>? _fadeCompleter;
  int _geracao = 0;
  bool _inicializado = false;
  Future<void>? _inicializando;

  /// App em segundo plano: música pausada, aguardando a volta.
  bool _emSegundoPlano = false;

  /// Se a música estava tocando quando foi pausada para o segundo
  /// plano (e portanto deve retomar na volta, se nada tiver mudado).
  bool _estavaTocandoAntesDePausar = false;

  double get _volumeMusica => (mudo.value || !musicaAtiva.value)
      ? 0
      : volume.value * _ganhoAmbiente * _fatorAtual;

  Future<void> _aplicarContexto(
    AudioPlayer player,
    AudioContext contexto,
  ) async {
    try {
      await player.setAudioContext(contexto);
    } catch (_) {
      // Se a plataforma recusar o contexto, o erro é ignorado e o som
      // toca com o padrão dela — nunca derruba o jogo.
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

  /// Toca a trilha da home do Turmora ([MomentoSonoro.appHome]).
  Future<void> tocarTrilhaApp() =>
      tocarMomento(MomentoSonoro.appHome, jogo: jogoApp);

  /// Toca a trilha de [momento] no [jogo] (padrão: Complete a frase),
  /// com crossfade suave a partir da trilha anterior.
  ///
  /// Se a trilha do momento já for a que está tocando (ex.: criação de
  /// frase e escrita dividem o arquivo), não reinicia — só atualiza
  /// [momentoAtual]. Se o jogo não tem trilha para o momento, mantém a
  /// trilha atual. Se a música estiver desligada ou muda, o momento
  /// fica registrado e começa a tocar quando for religada.
  Future<void> tocarMomento(
    MomentoSonoro momento, {
    String jogo = jogoCompleteFrase,
  }) async {
    final arquivo = arquivoTrilha(jogo, momento);
    if (arquivo == null) return;
    _jogoAtual = jogo;
    momentoAtual.value = momento;
    climaAtual.value = _climaParaMomento(jogo, momento);
    await _tocarArquivo(arquivo);
  }

  /// Clima equivalente ao momento, para a interface antiga que lê
  /// [climaAtual] (rótulo do controle de som).
  ClimaSonoro? _climaParaMomento(String jogo, MomentoSonoro momento) {
    if (jogo == jogoApp) return ClimaSonoro.tema;
    if (jogo == jogoCompleteFrase) return ClimaSonoro.cartaz;
    if (jogo == jogoStop) return ClimaSonoro.stop;
    return null;
  }

  /// Toca a trilha de [momento] do Stop (escrita, validação ou pódio),
  /// com o mesmo crossfade/ducking dos outros jogos. Atalho para
  /// `tocarMomento(momento, jogo: jogoStop)`.
  Future<void> tocarMomentoStop(MomentoSonoro momento) =>
      tocarMomento(momento, jogo: jogoStop);

  /// Toca a trilha de escrita do Complete a frase. É a chamada que a
  /// tela do jogo faz ao entrar; ao voltar ao início, quem chama
  /// retoma a home com [tocarTrilhaApp] (ou [ClimaSonoro.tema]).
  Future<void> tocarAmbienteCompleteFrase({bool reiniciar = false}) async {
    if (!reiniciar) return tocarMomento(MomentoSonoro.escrita);
    _jogoAtual = jogoCompleteFrase;
    momentoAtual.value = MomentoSonoro.escrita;
    climaAtual.value = ClimaSonoro.cartaz;
    await _tocarArquivo(
      arquivoTrilha(jogoCompleteFrase, MomentoSonoro.escrita)!,
      reiniciar: true,
    );
  }

  /// Toca o loop do [clima] com crossfade, trocando a trilha anterior.
  ///
  /// [ClimaSonoro.tema] e [ClimaSonoro.cartaz] são os momentos
  /// [MomentoSonoro.appHome] e [MomentoSonoro.escrita]; os climas
  /// legados tocam o arquivo deles direto (silêncio se não existir).
  /// Se a mesma trilha já estiver tocando, não faz nada (a menos que
  /// [reiniciar] seja `true`).
  Future<void> tocarAmbiente(
    ClimaSonoro clima, {
    bool reiniciar = false,
  }) async {
    climaAtual.value = clima;
    switch (clima) {
      case ClimaSonoro.tema:
        _jogoAtual = jogoApp;
        momentoAtual.value = MomentoSonoro.appHome;
      case ClimaSonoro.cartaz:
        _jogoAtual = jogoCompleteFrase;
        momentoAtual.value = MomentoSonoro.escrita;
      case ClimaSonoro.stop:
        _jogoAtual = jogoStop;
        momentoAtual.value = MomentoSonoro.escrita;
      default:
        _jogoAtual = null;
        momentoAtual.value = null;
    }
    await _tocarArquivo(clima.arquivo, reiniciar: reiniciar);
  }

  /// Núcleo da troca de trilha: crossfade do player anterior para um
  /// novo tocando [arquivo] em loop, sem reiniciar se já for a mesma
  /// trilha e sem deixar duas trilhas tocando juntas.
  Future<void> _tocarArquivo(String arquivo, {bool reiniciar = false}) async {
    await inicializar();
    if (!deveTrocarTrilha(_arquivoAtual, arquivo, reiniciar: reiniciar) &&
        _musica != null) {
      if (!_emSegundoPlano) await _aplicarVolumeMusica();
      return;
    }
    final arquivoAnterior = _arquivoAtual;
    final volumeAnterior = _volumeAtualMusica;
    _arquivoAtual = arquivo;
    trilhaAtual.value = arquivo;
    final geracao = ++_geracao;
    final anterior = _musica;
    final player = AudioPlayer();
    _musica = player;
    try {
      await _aplicarContexto(player, contextoAudioMidia);
      await player.setReleaseMode(ReleaseMode.loop);
      // Começa mudo: o crossfade sobe o volume. Se o arquivo não
      // existir, o erro cai no catch com a trilha anterior intacta.
      await player.play(AssetSource(arquivo), volume: 0);
      if (geracao != _geracao) {
        // Outra troca assumiu no meio: descarta este player se ele já
        // não é o atual, para não sobrepor trilhas.
        if (!identical(_musica, player)) {
          try {
            await player.stop();
            await player.dispose();
          } catch (_) {}
        }
        return;
      }
      _volumeAtualMusica = 0;
      if (_emSegundoPlano) {
        // Pedido feito com o app atrás: registra e deixa pausado; a
        // retomada acontece em [retomarDoSegundoPlano].
        await player.pause();
        _estavaTocandoAntesDePausar = !mudo.value && musicaAtiva.value;
        if (anterior != null) {
          try {
            await anterior.stop();
            await anterior.dispose();
          } catch (_) {}
        }
        return;
      }
      await _crossfade(anterior, volumeAnterior, player, _volumeMusica);
      if (anterior != null) {
        try {
          await anterior.stop();
          await anterior.dispose();
        } catch (_) {}
        if (identical(_playerSaindo, anterior)) _playerSaindo = null;
      }
    } catch (_) {
      // Áudio indisponível (sem saída, asset ausente...): se a trilha
      // anterior ainda existe, ela continua; senão, segue em silêncio.
      if (geracao == _geracao) {
        if (anterior != null && arquivoAnterior != null) {
          _musica = anterior;
          _arquivoAtual = arquivoAnterior;
          trilhaAtual.value = arquivoAnterior;
          if (!_emSegundoPlano) await _aplicarVolumeMusica();
        } else if (identical(_musica, player)) {
          _musica = null;
        }
      }
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  /// Para a música com fade e esquece momento, clima e trilha atuais.
  Future<void> pararAmbiente() async {
    climaAtual.value = null;
    momentoAtual.value = null;
    trilhaAtual.value = null;
    _jogoAtual = null;
    _arquivoAtual = null;
    _estavaTocandoAntesDePausar = false;
    _ducking?.cancel();
    _fatorAtual = 1;
    ++_geracao;
    final player = _musica;
    _musica = null;
    if (player == null) {
      _cancelarFade();
      return;
    }
    try {
      await _fadePara(player, 0, const Duration(milliseconds: 450));
      // Para o player capturado mesmo se outra trilha começou no meio:
      // ele não é mais o atual e não pode continuar audível.
      await player.stop();
      await player.dispose();
    } catch (_) {}
  }

  /// Pausa a música porque o app foi para segundo plano, lembrando se
  /// ela estava tocando para [retomarDoSegundoPlano]. Efeitos curtos
  /// não são pausados (terminam sozinhos). Idempotente.
  Future<void> pausarParaSegundoPlano() async {
    if (_emSegundoPlano) return;
    _emSegundoPlano = true;
    _estavaTocandoAntesDePausar =
        _musica != null &&
        _arquivoAtual != null &&
        !mudo.value &&
        musicaAtiva.value;
    _ducking?.cancel();
    _fatorAtual = 1;
    _cancelarFade();
    final saindo = _playerSaindo;
    _playerSaindo = null;
    if (saindo != null) {
      try {
        await saindo.stop();
        await saindo.dispose();
      } catch (_) {}
    }
    try {
      await _musica?.pause();
    } catch (_) {}
  }

  /// Retoma a música ao voltar do segundo plano, só se ela estava
  /// tocando quando pausou e continua ligada e sem mudo. Idempotente.
  Future<void> retomarDoSegundoPlano() async {
    if (!_emSegundoPlano) return;
    _emSegundoPlano = false;
    final deveRetomar = podeRetomarDoSegundoPlano(
      estavaTocando: _estavaTocandoAntesDePausar,
      mudo: mudo.value,
      musicaAtiva: musicaAtiva.value,
    );
    _estavaTocandoAntesDePausar = false;
    if (!deveRetomar) return;
    final player = _musica;
    final arquivo = _arquivoAtual;
    if (player == null) {
      if (arquivo != null) await _tocarArquivo(arquivo, reiniciar: true);
      return;
    }
    try {
      await player.resume();
      _volumeAtualMusica = 0;
      await _fadePara(player, _volumeMusica, const Duration(milliseconds: 600));
    } catch (_) {}
  }

  /// Toca o cue de um momento do Complete a frase, com o volume e o
  /// ducking certos para ele. Seguro de chamar de qualquer fase:
  /// mudo/efeitos desligados/falha de áudio viram silêncio.
  void tocarCueFrase(CueSonoroFrase cue) {
    if (cue.abaixarMusica) _abaixarMusicaTemporariamente();
    efeito(cue.efeito, volumeRelativo: cue.volumeRelativo);
  }

  /// Toca o cue de um momento do Stop, com o volume e o ducking
  /// certos para ele. Seguro de chamar de qualquer fase:
  /// mudo/efeitos desligados/falha de áudio viram silêncio.
  void tocarCueStop(CueSonoroStop cue) {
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
      await _aplicarContexto(player, contextoAudioMidiaEfeitos);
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

  /// Abaixa a música por ~2 s para a chamada respirar, como a mesa de
  /// som de um programa de TV. Chamadas seguidas só estendem o prazo;
  /// o volume escolhido pelo jogador é preservado. Somado ao foco
  /// transitório com ducking dos efeitos, o efeito importante fica em
  /// primeiro plano sem pausar a trilha.
  void _abaixarMusicaTemporariamente() {
    if (_musica == null ||
        _musica!.state != PlayerState.playing ||
        _emSegundoPlano ||
        mudo.value ||
        !musicaAtiva.value) {
      // Sem trilha tocando de verdade, não há o que abaixar (e nenhum
      // timer de fade/ducking fica pendurado).
      return;
    }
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
  /// Ao religar, retoma a trilha atual (ou a home, se nenhuma foi
  /// pedida ainda).
  Future<void> definirMusicaAtiva(bool ativa) async {
    musicaAtiva.value = ativa;
    await _persistir();
    if (ativa) {
      final arquivo = _arquivoAtual;
      if (_musica == null && arquivo != null) {
        await _tocarArquivo(arquivo, reiniciar: true);
      } else if (_musica == null) {
        await tocarTrilhaApp();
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
    if (player == null || _emSegundoPlano) return;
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

  /// Cancela o fade em andamento. Se havia uma trilha saindo no
  /// crossfade, ela é parada aqui para não ficar tocando junto.
  void _cancelarFade() {
    _fade?.cancel();
    _fade = null;
    final completer = _fadeCompleter;
    _fadeCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete();
    final saindo = _playerSaindo;
    _playerSaindo = null;
    if (saindo != null) {
      unawaited(() async {
        try {
          await saindo.stop();
          await saindo.dispose();
        } catch (_) {}
      }());
    }
  }

  /// Fade de volume de um player, de [inicio] (padrão: volume atual da
  /// música) até [alvo].
  Future<void> _fadePara(
    AudioPlayer player,
    double alvo,
    Duration duracao, {
    double? inicio,
  }) {
    _cancelarFade();
    final completer = Completer<void>();
    _fadeCompleter = completer;
    final volumeInicio = inicio ?? _volumeAtualMusica;
    const passo = Duration(milliseconds: 45);
    final totalPassos = (duracao.inMilliseconds / passo.inMilliseconds).ceil();
    var passoAtual = 0;
    _fade = Timer.periodic(passo, (timer) async {
      try {
        passoAtual++;
        final fracao = (passoAtual / totalPassos).clamp(0.0, 1.0);
        _volumeAtualMusica = volumeInicio + (alvo - volumeInicio) * fracao;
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

  /// Crossfade: [anterior] desce de [volumeAnterior] a zero enquanto
  /// [novo] sobe de zero a [alvo]. Sem player anterior, é só o fade de
  /// entrada. Quem chama para/descarta o anterior ao final.
  Future<void> _crossfade(
    AudioPlayer? anterior,
    double volumeAnterior,
    AudioPlayer novo,
    double alvo,
  ) {
    if (anterior == null) {
      return _fadePara(
        novo,
        alvo,
        const Duration(milliseconds: 900),
        inicio: 0,
      );
    }
    _cancelarFade();
    _playerSaindo = anterior;
    final completer = Completer<void>();
    _fadeCompleter = completer;
    const passo = Duration(milliseconds: 45);
    final totalPassos =
        (_duracaoCrossfade.inMilliseconds / passo.inMilliseconds).ceil();
    var passoAtual = 0;
    _fade = Timer.periodic(passo, (timer) async {
      try {
        passoAtual++;
        final fracao = (passoAtual / totalPassos).clamp(0.0, 1.0);
        _volumeAtualMusica = alvo * fracao;
        await anterior.setVolume(volumeAnterior * (1 - fracao));
        await novo.setVolume(_volumeAtualMusica);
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
