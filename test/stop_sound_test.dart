/// Testes da trilha e dos efeitos do Stop: registro no
/// [ServicoDeSom.trilhasPorJogo], arquivos existentes em
/// `assets/audio/`, cues próprios e canal de mídia mantido.
///
/// Nenhum teste toca áudio de verdade: só registro, arquivos e lógica
/// pura (mesmo padrão de `sound_service_test.dart`).
library;

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';

void main() {
  group('registro do Stop (jogo stop, por momento)', () {
    test('escrita, validação e pódio resolvem os arquivos do Stop', () {
      expect(ServicoDeSom.jogoStop, 'stop');
      expect(
        ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.escrita),
        'audio/stop_escrita.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.validacao),
        'audio/stop_validacao.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.podio),
        'audio/stop_podio.ogg',
      );
      // A função solta lê o mesmo registro.
      expect(
        arquivoTrilha('stop', MomentoSonoro.validacao),
        'audio/stop_validacao.ogg',
      );
      expect(ServicoDeSom.trilhasPorJogo.keys, contains('stop'));
    });

    test('momentos que o Stop não usa devolvem null (não trocam a trilha)', () {
      expect(ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.appHome), isNull);
      expect(
        ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.criacaoFrase),
        isNull,
      );
      expect(ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.votacao), isNull);
      expect(
        ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.revelacao),
        isNull,
      );
    });

    test('as três trilhas do Stop são arquivos distintos', () {
      final trilhas = ServicoDeSom.trilhasPorJogo['stop']!.values.toSet();
      expect(trilhas, hasLength(3));
    });

    test('Complete a frase e home continuam intactos', () {
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.escrita),
        'audio/complete_frase_escrita.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('complete-a-frase', MomentoSonoro.podio),
        'audio/complete_frase_podio.ogg',
      );
      expect(
        ServicoDeSom.arquivoTrilha('turmora', MomentoSonoro.appHome),
        'audio/turmora_home.ogg',
      );
    });

    test('compatibilidade: clima do Stop é a trilha de escrita dele', () {
      expect(ClimaSonoro.stop.arquivo, 'audio/stop_escrita.ogg');
      expect(climaParaJogo('Stop'), ClimaSonoro.stop);
      expect(climaParaJogo('stop'), ClimaSonoro.stop);
      expect(climaParaJogo('Complete a frase'), ClimaSonoro.cartaz);
      expect(climaParaJogo('home'), ClimaSonoro.tema);
    });
  });

  group('arquivos do Stop existem em assets/audio', () {
    test('trilhas registradas do Stop existem e não estão vazias', () {
      for (final arquivo in ServicoDeSom.trilhasPorJogo['stop']!.values) {
        final f = File('assets/$arquivo');
        expect(f.existsSync(), isTrue, reason: 'falta assets/$arquivo');
        expect(f.lengthSync(), greaterThan(100 * 1024), reason: arquivo);
      }
    });

    test('efeitos do Stop existem e não estão vazios', () {
      for (final efeito in [
        EfeitoSonoro.stopLetra,
        EfeitoSonoro.stopBotao,
        EfeitoSonoro.stopValidacaoVoto,
        EfeitoSonoro.stopPontos,
      ]) {
        final f = File('assets/${efeito.arquivo}');
        expect(
          f.existsSync(),
          isTrue,
          reason: 'falta assets/${efeito.arquivo}',
        );
        expect(f.lengthSync(), greaterThan(5 * 1024), reason: efeito.arquivo);
      }
    });

    test('toda trilha registrada (todos os jogos) existe em assets/', () {
      for (final trilhas in ServicoDeSom.trilhasPorJogo.values) {
        for (final arquivo in trilhas.values) {
          expect(
            File('assets/$arquivo').existsSync(),
            isTrue,
            reason: 'falta assets/$arquivo',
          );
        }
      }
    });
  });

  group('efeitos e cues do Stop', () {
    test('efeitos apontam para os arquivos stop_*.ogg', () {
      expect(EfeitoSonoro.stopLetra.arquivo, 'audio/stop_letra.ogg');
      expect(EfeitoSonoro.stopBotao.arquivo, 'audio/stop_botao.ogg');
      expect(
        EfeitoSonoro.stopValidacaoVoto.arquivo,
        'audio/stop_validacao_voto.ogg',
      );
      expect(EfeitoSonoro.stopPontos.arquivo, 'audio/stop_pontos.ogg');
    });

    test('cues usam os efeitos do Stop, com ducking nos de chamada', () {
      expect(CueSonoroStop.letra.efeito, EfeitoSonoro.stopLetra);
      expect(CueSonoroStop.letra.abaixarMusica, isTrue);
      expect(CueSonoroStop.botao.efeito, EfeitoSonoro.stopBotao);
      expect(CueSonoroStop.botao.abaixarMusica, isTrue);
      expect(
        CueSonoroStop.validacaoVoto.efeito,
        EfeitoSonoro.stopValidacaoVoto,
      );
      expect(CueSonoroStop.pontos.efeito, EfeitoSonoro.stopPontos);
      expect(CueSonoroStop.pontos.abaixarMusica, isTrue);
      for (final cue in CueSonoroStop.values) {
        expect(cue.volumeRelativo, inInclusiveRange(0.1, 1));
      }
    });

    test(
      'troca de momento no Stop troca de arquivo (crossfade do serviço)',
      () {
        final escrita = ServicoDeSom.arquivoTrilha(
          'stop',
          MomentoSonoro.escrita,
        );
        final validacao = ServicoDeSom.arquivoTrilha(
          'stop',
          MomentoSonoro.validacao,
        );
        final podio = ServicoDeSom.arquivoTrilha('stop', MomentoSonoro.podio);
        expect(ServicoDeSom.deveTrocarTrilha(escrita, validacao), isTrue);
        expect(ServicoDeSom.deveTrocarTrilha(validacao, podio), isTrue);
        expect(ServicoDeSom.deveTrocarTrilha(escrita, escrita), isFalse);
      },
    );
  });

  group('canal de mídia mantido (não toque/notificação)', () {
    test('música e efeitos seguem em usage media + conteúdo music', () {
      final musica = ServicoDeSom.contextoAudioMidia.android;
      final efeitos = ServicoDeSom.contextoAudioMidiaEfeitos.android;
      expect(musica.usageType, AndroidUsageType.media);
      expect(musica.contentType, AndroidContentType.music);
      expect(musica.audioFocus, AndroidAudioFocus.gain);
      expect(efeitos.usageType, AndroidUsageType.media);
      expect(efeitos.contentType, AndroidContentType.music);
      expect(efeitos.audioFocus, AndroidAudioFocus.gainTransientMayDuck);
      expect(
        ServicoDeSom.contextoAudioMidia.iOS.category,
        AVAudioSessionCategory.playback,
      );
      expect(
        ServicoDeSom.contextoAudioMidiaEfeitos.iOS.category,
        AVAudioSessionCategory.playback,
      );
    });
  });
}
