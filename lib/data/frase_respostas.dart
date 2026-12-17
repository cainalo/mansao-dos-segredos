/// Respostas **específicas por frase** do Complete a frase.
///
/// Decisão do Cainã (2026-12-17): nada de resposta genérica que sirva
/// para qualquer frase. Cada prompt do banco tem respostas escritas
/// para ele — usadas pelos bots do modo solo (escolhendo pelo tom da
/// personalidade) e pelo botão de "resposta pronta" de quem travou.
///
/// Os bancos vivem em arquivos `respostas_<quadro>.dart` neste mesmo
/// diretório, como mapas do texto exato do prompt para a lista de
/// respostas dele. Prompt sem respostas específicas não entra no
/// sorteio (o motor filtra), então o banco jogável é exatamente o
/// banco coberto.
///
/// Na rodada tripla, cada resposta traz os 3 itens separados por
/// ` | `. Em prompt com `{nome}`, a resposta pode citar `{nome}`,
/// substituído pelo mesmo participante citado na frase.
library;

import 'respostas_bilhete_personagem.dart';
import 'respostas_completar_1.dart';
import 'respostas_completar_2.dart';
import 'respostas_completar_3.dart';
import 'respostas_desculpa_mensagem.dart';
import 'respostas_legenda_letra.dart';
import 'respostas_palavra.dart';
import 'respostas_polemica.dart';
import 'respostas_titulo_slogan.dart';
import 'respostas_tripla.dart';

/// Uma resposta pronta, escrita para um prompt específico.
class RespostaEspecifica {
  const RespostaEspecifica(this.texto, this.tom);

  /// Texto da resposta (na tripla: `item 1 | item 2 | item 3`).
  final String texto;

  /// Tom da resposta, para o bot escolher conforme a personalidade:
  /// `engracada`, `absurda`, `fofa`, `polemica`, `dramatica` ou
  /// `esperta` (resposta afiada, de quem joga para ganhar).
  final String tom;
}

/// Banco completo: texto exato do prompt → respostas escritas para
/// ele. Montado na integração a partir dos arquivos
/// `respostas_<quadro>.dart`.
const Map<String, List<RespostaEspecifica>> respostasPorFrase = {
  ...respostasCompletar1,
  ...respostasCompletar2,
  ...respostasCompletar3,
  ...respostasTripla,
  ...respostasPolemica,
  ...respostasPalavra,
  ...respostasDesculpaMensagem,
  ...respostasTituloSlogan,
  ...respostasLegendaLetra,
  ...respostasBilhetePersonagem,
};

/// Tons válidos de [RespostaEspecifica.tom].
const Set<String> tonsDeResposta = {
  'engracada',
  'absurda',
  'fofa',
  'polemica',
  'dramatica',
  'esperta',
};
