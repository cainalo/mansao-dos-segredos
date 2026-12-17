/// Testes do núcleo de áudio: contexto de mídia (não toque), registro
/// de trilhas por jogo/momento, lógica pura de troca de trilha e de
/// retomada do segundo plano, e os efeitos/cues novos.
///
/// Nenhum teste toca áudio de verdade: só configuração e lógica pura.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';

void main() {
  group('contexto de mídia (Android não é toque/notificação)', () {
    test(
      'música: usage media, conteúdo music, foco gain, sem speakerphone',
      () {
        final android = ServicoDeSom.contextoAudioMidia.android;
        expect(android.usageType, AndroidUsageType.media);
        expect(android.usageType, isNot(AndroidUsageType.notificationRingtone));
        expect(android.usageType, isNot(AndroidUsageType.notification));
        expect(android.contentType, AndroidContentType.music);
        expect(android.audioFocus, AndroidAudioFocus.gain);
        expect(android.isSpeakerphoneOn, isFalse);
        expect(android.audioMode, AndroidAudioMode.normal);
        // A parte Android const é a mesma usada no contexto completo.
        expect(android, ServicoDeSom.contextoAndroidMidia);
      },
    );

    test('efeitos: mídia também, com foco transitório que abaixa (duck)', () {
      final android = ServicoDeSom.contextoAudioMidiaEfeitos.android;
      expect(android.usageType, AndroidUsageType.media);
      expect(android.contentType, AndroidContentType.music);
      // Efeito curto não toma o foco de vez (isso pausaria a trilha);
      // ele só abaixa quem está tocando enquanto dura.
      expect(android.audioFocus, AndroidAudioFocus.gainTransientMayDuck);
      expect(android.isSpeakerphoneOn, isFalse);
      expect(android, ServicoDeSom.contextoAndroidMidiaEfeitos);
    });

    test('iOS: categoria playback nos dois contextos (não ambient)', () {
      expect(
        ServicoDeSom.contextoAudioMidia.iOS.category,
        AVAudioSessionCategory.playback,
      );
      expect(
        ServicoDeSom.contextoAudioMidiaEfeitos.iOS.category,
        AVAudioSessionCategory.playback,
      );
      expect(
        ServicoDeSom.contextoAudioMidiaEfeitos.iOS.options,
        contains(AVAudioSessionOptions.duckOthers),
      );
    });
  });

  group('registro de trilhas por jogo e momento', () {
    test('home do Turmora', () {
      expect(
        ServicoDeSom.arquivoTrilha('turmora', MomentoSonoro.appHome),
        'audio/turmora_home.ogg',
      );
      expect(
        arquivoTrilha('turmora', MomentoSonoro.appHome),
        'audio/turmora_home.ogg',
      );
      expect(
        ServicoDeSom.trilhasPorJogo.keys,
        containsAll(['turmora', 'complete-a-frase']),
      );
    });

    test('Complete a frase: um arquivo por momento do contrato', () {
      expect(
        ServicoDeSom.arquivoTrilha(
          'complete-a-frase',
          MomentoSonoro.criacaoFrase,
        ),
        'audio/complete_frase_escrita.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.escrita),
        'audio/complete_frase_escrita.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.votacao),
        'audio/complete_frase_votacao.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.revelacao),
        'audio/complete_frase_revelacao.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.podio),
        'audio/complete_frase_podio.ogg',
      );
    });

    test('momento sem trilha ou jogo desconhecido devolve null', () {
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.appHome),
        isNull,
      );
      expect(
        ServicoDeSom.arquivoTrilha('turmora', MomentoSonoro.votacao),
        isNull,
      );
      expect(
        ServicoDeSom.arquivoTrilha('jogo-futuro', MomentoSonoro.escrita),
        isNull,
      );
    });

    test('todas as trilhas registradas são .ogg em audio/', () {
      for (final trilhas in ServicoDeSom.trilhasPorJogo.values) {
        for (final arquivo in trilhas.values) {
          expect(arquivo, startsWith('audio/'));
          expect(arquivo, endsWith('.ogg'));
        }
      }
    });

    test('compatibilidade: tema é a home e cartaz é a escrita', () {
      expect(ClimaSonoro.tema.arquivo, 'audio/turmora_home.ogg');
      expect(ClimaSonoro.cartaz.arquivo, 'audio/complete_frase_escrita.ogg');
      expect(climaDoCompleteFrase, ClimaSonoro.cartaz);
      expect(climaParaJogo('Complete a frase'), ClimaSonoro.cartaz);
      expect(climaParaJogo('home'), ClimaSonoro.tema);
    });
  });

  group('troca de trilha (lógica pura)', () {
    test('criação de frase → escrita não reinicia (mesmo arquivo)', () {
      final criacao = ServicoDeSom.arquivoTrilha(
        'complete-a-frase',
        MomentoSonoro.criacaoFrase,
      );
      final escrita = ServicoDeSom.arquivoTrilha(
        'complete-a-frase',
        MomentoSonoro.escrita,
      );
      expect(criacao, escrita);
      expect(ServicoDeSom.deveTrocarTrilha(criacao, escrita), isFalse);
    });

    test('momento diferente com arquivo diferente troca', () {
      final escrita = ServicoDeSom.arquivoTrilha(
        'complete-a-frase',
        MomentoSonoro.escrita,
      );
      final votacao = ServicoDeSom.arquivoTrilha(
        'complete-a-frase',
        MomentoSonoro.votacao,
      );
      expect(ServicoDeSom.deveTrocarTrilha(escrita, votacao), isTrue);
      expect(ServicoDeSom.deveTrocarTrilha(null, votacao), isTrue);
    });

    test('sem trilha nova não troca; reiniciar força a troca', () {
      expect(
        ServicoDeSom.deveTrocarTrilha('audio/turmora_home.ogg', null),
        isFalse,
      );
      expect(
        ServicoDeSom.deveTrocarTrilha(
          'audio/turmora_home.ogg',
          'audio/turmora_home.ogg',
          reiniciar: true,
        ),
        isTrue,
      );
    });
  });

  group('segundo plano (lógica pura)', () {
    test('retoma só se estava tocando, sem mudo e com música ligada', () {
      expect(
        ServicoDeSom.podeRetomarDoSegundoPlano(
          estavaTocando: true,
          mudo: false,
          musicaAtiva: true,
        ),
        isTrue,
      );
      expect(
        ServicoDeSom.podeRetomarDoSegundoPlano(
          estavaTocando: false,
          mudo: false,
          musicaAtiva: true,
        ),
        isFalse,
      );
      expect(
        ServicoDeSom.podeRetomarDoSegundoPlano(
          estavaTocando: true,
          mudo: true,
          musicaAtiva: true,
        ),
        isFalse,
      );
      expect(
        ServicoDeSom.podeRetomarDoSegundoPlano(
          estavaTocando: true,
          mudo: false,
          musicaAtiva: false,
        ),
        isFalse,
      );
    });
  });

  group('efeitos e cues novos', () {
    test('confronto, pontos e empate apontam para os arquivos do contrato', () {
      expect(EfeitoSonoro.confronto.arquivo, 'audio/efeito_confronto.ogg');
      expect(EfeitoSonoro.pontos.arquivo, 'audio/efeito_pontos.ogg');
      expect(EfeitoSonoro.empate.arquivo, 'audio/efeito_empate.ogg');
    });

    test('cues novos usam os efeitos novos e abaixam a música', () {
      expect(CueSonoroFrase.transicaoConfronto.efeito, EfeitoSonoro.confronto);
      expect(CueSonoroFrase.transicaoConfronto.abaixarMusica, isTrue);
      expect(CueSonoroFrase.pontos.efeito, EfeitoSonoro.pontos);
      expect(CueSonoroFrase.pontos.abaixarMusica, isTrue);
      expect(CueSonoroFrase.empate.efeito, EfeitoSonoro.empate);
      expect(CueSonoroFrase.empate.abaixarMusica, isTrue);
    });

    test('estado inicial exposto para a interface', () {
      final som = ServicoDeSom.instancia;
      expect(som.momentoAtual.value, isNull);
      expect(som.trilhaAtual.value, isNull);
      expect(som.jogoAtual, isNull);
      expect(som.volume.value, inInclusiveRange(0, 1));
    });
  });
}
