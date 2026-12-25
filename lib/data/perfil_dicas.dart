/// As **20 dicas** de cada carta do PERFIL.
///
/// O banco principal (`perfil_content.dart`) traz 8 dicas por
/// carta; os arquivos por categoria trazem as 12 restantes,
/// escritas para a ficha completa de quem lê: o leitor vê a
/// categoria, a resposta e as 20 dicas numeradas, e escolhe a
/// ordem de leitura conforme os palpites da turma.
library;

import 'perfil_content.dart';
import 'perfil_dicas_ano.dart';
import 'perfil_dicas_coisa.dart';
import 'perfil_dicas_lugar.dart';
import 'perfil_dicas_pessoa.dart';

/// Dicas extras (12 por carta) de todas as categorias, por id.
const Map<String, List<String>> perfilDicasExtras = {
  ...perfilDicasExtrasPessoa,
  ...perfilDicasExtrasLugar,
  ...perfilDicasExtrasCoisa,
  ...perfilDicasExtrasAno,
};

/// As 20 dicas da [carta], numeradas na ficha do leitor, da
/// mais difícil para a mais fácil (regra do Cainã: a maior
/// parte das dicas não pode ser tão óbvia). As 5 primeiras
/// principais e as 9 primeiras extras são indiretas e
/// exigentes; só o trecho final entrega mais, com a dica mais
/// reveladora por último. O leitor lê na ordem que quiser
/// conforme os palpites.
List<String> perfilDicasDaCarta(PerfilCarta carta) {
  final principais = carta.dicas;
  final extras = perfilDicasExtras[carta.id] ?? const <String>[];
  List<String> faixa(List<String> lista, int inicio, int fim) =>
      lista.sublist(inicio.clamp(0, lista.length), fim.clamp(0, lista.length));
  return [
    ...faixa(principais, 0, 5),
    ...faixa(extras, 0, 9),
    ...faixa(principais, 5, 7),
    ...faixa(extras, 9, 12),
    ...faixa(principais, 7, 8),
  ];
}

/// Um número da carta: dica ou instrução, como no jogo.
class PerfilItem {
  const PerfilItem({
    required this.numero,
    required this.texto,
    required this.ehInstrucao,
  });

  /// Número de 1 a 20 que o jogador escolhe.
  final int numero;
  final String texto;
  final bool ehInstrucao;
}

/// Os seis tipos de instrução das cartas, como no jogo
/// pesquisado. Nas de avançar/voltar, depois de cumprir, o
/// jogador palpita normalmente.
const List<String> perfilTiposInstrucao = [
  'Avance %d casas',
  'Volte %d casas',
  'Escolha um jogador para avançar %d casas',
  'Escolha um jogador para voltar %d casas',
  'Perca sua vez (sem palpitar)',
  'Um palpite a qualquer hora (ficha azul)',
];

/// Os 20 números da [carta]: 14 dicas e 6 instruções (uma de
/// cada tipo) misturadas em posições variadas por carta, sem
/// padrão previsível. A distribuição é fixa por carta (semente
/// pelo id), então a mesma carta sempre tem as instruções nos
/// mesmos números, como na carta física.
List<PerfilItem> perfilItensDaCarta(PerfilCarta carta) {
  final dicas = perfilDicasDaCarta(carta).take(14).toList();
  var semente = 0;
  for (final unidade in carta.id.codeUnits) {
    semente = (semente * 31 + unidade) & 0x7fffffff;
  }
  int proximo(int limite) {
    semente = (semente * 1103515245 + 12345) & 0x7fffffff;
    return semente % limite;
  }

  // Posições das 6 instruções: uma em cada faixa de números
  // (1-3, 4-6, 7-10, 11-13, 14-16, 17-20), sorteada dentro da
  // faixa — espalhadas pela carta, sem padrão previsível.
  const faixas = [(0, 3), (3, 6), (6, 10), (10, 13), (13, 16), (16, 20)];
  final posicoesInstrucao = {
    for (final (inicio, fim) in faixas) inicio + proximo(fim - inicio),
  };
  final tipos = [...perfilTiposInstrucao];
  for (var i = tipos.length - 1; i > 0; i--) {
    final j = proximo(i + 1);
    final troca = tipos[i];
    tipos[i] = tipos[j];
    tipos[j] = troca;
  }

  final itens = <PerfilItem>[];
  var indiceDica = 0;
  var indiceInstrucao = 0;
  for (var numero = 1; numero <= 20; numero++) {
    if (posicoesInstrucao.contains(numero - 1)) {
      final modelo = tipos[indiceInstrucao++];
      final casas = 1 + proximo(3);
      itens.add(
        PerfilItem(
          numero: numero,
          texto: modelo
              .replaceAll('%d casas', casas == 1 ? '1 casa' : '$casas casas')
              .replaceAll('%d', '$casas'),
          ehInstrucao: true,
        ),
      );
    } else {
      itens.add(
        PerfilItem(
          numero: numero,
          texto: indiceDica < dicas.length ? dicas[indiceDica++] : '',
          ehInstrucao: false,
        ),
      );
    }
  }
  return itens;
}
