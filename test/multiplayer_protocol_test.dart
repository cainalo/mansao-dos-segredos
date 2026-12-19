import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/local_ip.dart';
import 'package:mansao_dos_segredos/multiplayer/protocol.dart';

void main() {
  group('protocolo JSON', () {
    test('encode/decode preserva tipo e campos', () {
      const message = ProtocolMessage(MsgType.join, {
        'name': 'Ana',
        'code': 'ABCD',
      });
      final decoded = ProtocolMessage.tryDecode(message.encode());
      expect(decoded, isNotNull);
      expect(decoded!.type, MsgType.join);
      expect(decoded.stringField('name'), 'Ana');
      expect(decoded.stringField('code'), 'ABCD');
    });

    test('rejeita lixo, não-objeto e tipo desconhecido', () {
      expect(ProtocolMessage.tryDecode('não é json'), isNull);
      expect(ProtocolMessage.tryDecode('[1,2,3]'), isNull);
      expect(ProtocolMessage.tryDecode('{"type":"desconhecido"}'), isNull);
      expect(ProtocolMessage.tryDecode('{"sem":"type"}'), isNull);
      expect(ProtocolMessage.tryDecode(42), isNull);
    });

    test('join carrega o perfil (avatar e cor) do jogador', () {
      final message = joinMessage(
        name: 'Ana',
        code: 'ABCD',
        avatarId: 'coruja',
        corId: 'roxo',
      );
      final decoded = ProtocolMessage.tryDecode(message.encode())!;
      expect(decoded.type, MsgType.join);
      expect(decoded.stringField('avatarId'), 'coruja');
      expect(decoded.stringField('corId'), 'roxo');
    });

    test('join sem perfil entra com os padrões (cliente antigo)', () {
      final decoded = ProtocolMessage.tryDecode(
        joinMessage(name: 'Ana', code: 'ABCD').encode(),
      )!;
      expect(decoded.stringField('avatarId'), defaultAvatarId);
      expect(decoded.stringField('corId'), defaultCorId);

      // Mensagem antiga, sem os campos, continua decodificando.
      final antiga = ProtocolMessage.tryDecode(
        '{"type":"join","name":"Ana","code":"ABCD"}',
      )!;
      expect(antiga.stringField('avatarId'), isNull);
      expect(
        normalizeProfileId(
          antiga.stringField('avatarId'),
          fallback: defaultAvatarId,
        ),
        defaultAvatarId,
      );
    });

    test('join carrega o estilo personalizado codificado', () {
      const estilo =
          'v2|ac=coroa|ex=feliz|po=reto|fu=confete'
          '|mo=anel-ouro|an=pulo|pe=2|ca=castanho|ro=azul';
      final decoded = ProtocolMessage.tryDecode(
        joinMessage(name: 'Ana', code: 'ABCD', estilo: estilo).encode(),
      )!;
      expect(decoded.stringField('estilo'), estilo);
    });

    test('join sem estilo manda o padrão (cliente antigo entra normal)', () {
      final decoded = ProtocolMessage.tryDecode(
        joinMessage(name: 'Ana', code: 'ABCD').encode(),
      )!;
      expect(decoded.stringField('estilo'), defaultEstilo);

      // Mensagem de cliente antigo, sem o campo, continua decodificando
      // e o anfitrião lê null (preserva/padrão na sala).
      final antiga = ProtocolMessage.tryDecode(
        '{"type":"join","name":"Ana","code":"ABCD"}',
      )!;
      expect(antiga.stringField('estilo'), isNull);
      expect(sanitizeEstilo(antiga.stringField('estilo')), defaultEstilo);
    });

    test('sanitizeEstilo só aceita caracteres seguros até 160', () {
      expect(
        sanitizeEstilo('v2|ac=oculos-sol|an=pulo'),
        'v2|ac=oculos-sol|an=pulo',
      );
      expect(sanitizeEstilo('  v2|ac=bone  '), 'v2|ac=bone');
      expect(sanitizeEstilo(''), defaultEstilo);
      expect(sanitizeEstilo(null), defaultEstilo);
      expect(sanitizeEstilo(42), defaultEstilo);
      expect(sanitizeEstilo('com espaço'), defaultEstilo);
      expect(sanitizeEstilo('MAIUSCULA'), defaultEstilo);
      expect(sanitizeEstilo('ac=chapéu'), defaultEstilo);
      expect(sanitizeEstilo('<script>alert(1)</script>'), defaultEstilo);
      expect(sanitizeEstilo('a' * 161), defaultEstilo);
      expect(sanitizeEstilo('a' * 160), 'a' * 160);
      // Estilo inválido no join vira padrão, sem derrubar a entrada.
      final decoded = ProtocolMessage.tryDecode(
        joinMessage(name: 'Ana', code: 'ABCD', estilo: 'inválido!').encode(),
      )!;
      expect(decoded.stringField('estilo'), defaultEstilo);
    });

    test('normalizeProfileId saneia formato e preserva id novo', () {
      expect(normalizeProfileId('  Coruja ', fallback: 'x'), 'coruja');
      expect(normalizeProfileId('dragao', fallback: 'x'), 'dragao');
      expect(normalizeProfileId('', fallback: 'x'), 'x');
      expect(normalizeProfileId(null, fallback: 'x'), 'x');
      expect(normalizeProfileId(42, fallback: 'x'), 'x');
      expect(normalizeProfileId('com espaço!', fallback: 'x'), 'x');
      expect(normalizeProfileId('a' * 40, fallback: 'x'), 'x');
    });

    test('código da sala tem 4 caracteres sem ambiguidade', () {
      for (var i = 0; i < 50; i++) {
        final code = generateRoomCode(Random(i));
        expect(code.length, 4);
        expect(
          RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{4}$').hasMatch(code),
          isTrue,
        );
      }
    });
  });

  group('QR code de entrada', () {
    test('QR de instalação e QR de entrada têm destinos separados', () {
      final installation = installUrl(host: '192.168.0.10', code: 'abcd');
      final joining = joinUrl(host: '192.168.0.10', code: 'abcd');

      expect(Uri.parse(installation).path, '/install');
      expect(Uri.parse(installation).queryParameters['code'], 'ABCD');
      expect(Uri.parse(joining).path, '/join');
      expect(Uri.parse(joining).queryParameters['code'], 'ABCD');
      expect(parseJoinTarget(installation), isNull);
      expect(
        parseJoinTarget(joining),
        const JoinTarget(host: '192.168.0.10', port: 8765, code: 'ABCD'),
      );
    });

    test('URL HTTP do anfitrião ida e volta', () {
      final url = joinUrl(host: '192.168.0.10', code: 'abcd');
      expect(url, 'http://192.168.0.10:8765/join?code=ABCD');
      expect(
        parseJoinTarget(url),
        const JoinTarget(host: '192.168.0.10', port: 8765, code: 'ABCD'),
      );
    });

    test('esquema mansao:// também é aceito', () {
      expect(
        parseJoinTarget('mansao://join?host=10.0.0.5&port=9000&code=xyzw'),
        const JoinTarget(host: '10.0.0.5', port: 9000, code: 'XYZW'),
      );
    });

    test('conteúdo estranho é rejeitado', () {
      expect(parseJoinTarget('https://example.com'), isNull);
      expect(parseJoinTarget('texto qualquer'), isNull);
      expect(parseJoinTarget('http://192.168.0.10:8765/join'), isNull);
    });

    test('URL do WebSocket é montada a partir do alvo', () {
      const target = JoinTarget(host: '192.168.1.20', port: 8765, code: 'ABCD');
      expect(target.webSocketUrl, 'ws://192.168.1.20:8765/ws');
    });
  });

  group('IP local', () {
    test('reconhece faixas privadas', () {
      expect(isPrivateIpv4('192.168.0.10'), isTrue);
      expect(isPrivateIpv4('10.0.0.5'), isTrue);
      expect(isPrivateIpv4('172.16.0.1'), isTrue);
      expect(isPrivateIpv4('172.32.0.1'), isFalse);
      expect(isPrivateIpv4('8.8.8.8'), isFalse);
      expect(isPrivateIpv4('não é ip'), isFalse);
    });
  });
}
