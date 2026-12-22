/// Conteúdo do **GOLPE** — Coup com os nomes em português da
/// edição brasileira, mais as expansões configuráveis.
///
/// Base (5 papéis): **Duque** (Taxar +3, bloqueia Ajuda Externa),
/// **Assassino** (Assassinar por 3), **Capitão** (Extorquir 2,
/// bloqueia Extorsão), **Embaixador** (Trocar: compra 2 e devolve
/// 2, bloqueia Extorsão) e **Condessa** (só bloqueia Assassinato).
/// Gerais: **Renda** +1, **Ajuda Externa** +2 (bloqueável pelo
/// Duque ou substituto) e **Golpe de Estado** por 7 (obrigatório
/// com 10+ moedas). Cada um começa com 2 influências e 2 moedas;
/// o baralho da Corte tem 3 cópias de cada papel até 6 jogadores,
/// 4 cópias com 7–8 e 5 cópias com 9–10.
///
/// Expansões (configuráveis antes da partida):
/// - Slot do Duque: Duque, **Especulador** (Apostar: pega moedas
///   iguais às suas, até 5; bloqueia Ajuda Externa) ou
///   **Burocrata** (Cooperar: pega 3 e dá 1 a outro jogador;
///   bloqueia Ajuda Externa).
/// - Slot do Embaixador: Embaixador, **Inquisidor** (Trocar compra
///   1 e devolve 1, ou Examinar uma carta escolhida pelo alvo,
///   podendo forçar a troca dela com a Corte; bloqueia Extorsão),
///   **Bobo da Corte** (Desordem: pega 1 carta da Corte e 1 do
///   alvo, pode trocar uma sua e devolve 1 à Corte e 1 ao alvo;
///   bloqueia Desordem e Extorsão) ou **Socialista**
///   (Compartilhar: todos os outros escolhem dar 1 moeda ou 1
///   carta; bloqueia Extorsão).
/// - **A Reforma**: Católico/Protestante alternando a partir do
///   jogador inicial e o **Asilo**. Mesma religião não pode dar
///   Golpe de Estado, Assassinar, Extorquir, Examinar nem
///   bloquear a Ajuda Externa do outro (salvo se todos os vivos
///   forem da mesma religião); contestar pode. **Conversão**:
///   paga 1 ao Asilo para converter a si, 2 para converter outro.
///   **Corrupção**: alega não ter Duque/substituto e pega tudo do
///   Asilo.
///
/// Sem twist de reputação e sem papel inventado: contestar segue
/// a regra clássica (verdade: contestador perde influência e a
/// carta revelada volta embaralhada à Corte, comprando
/// substituta; blefe: alegante perde; custos pagos não voltam).
library;

/// Um papel (influência secreta) do GOLPE.
class GolpePapel {
  const GolpePapel({
    required this.id,
    required this.nome,
    required this.resumo,
    required this.acaoId,
    required this.acaoNome,
    required this.bloqueia,
    required this.corHex,
    required this.simbolo,
    required this.valor,
    required this.slot,
  });

  /// Id estável (`duque`, `assassino`, `capitao`, `embaixador`,
  /// `condessa`, `inquisidor`, `especulador`, `burocrata`, `bobo`,
  /// `socialista`). É o que viaja na visão do jogo.
  final String id;

  final String nome;

  /// Frase curta para a carta/explicação (pt-BR).
  final String resumo;

  /// Ação principal que este papel alega, ou `''` para a Condessa,
  /// que só bloqueia.
  final String acaoId;

  /// Nome da ação principal do papel, ou `''`.
  final String acaoNome;

  /// O que este papel bloqueia, em texto curto, ou `''`.
  final String bloqueia;

  /// Cor da carta em `#RRGGBB`.
  final String corHex;

  /// Letra-símbolo da carta.
  final String simbolo;

  /// Valor estratégico aproximado (1–10) para os bots decidirem
  /// qual influência perder e quais cartas manter; não é regra.
  final int valor;

  /// Slot do elenco: `duque`, `assassino`, `capitao`,
  /// `embaixador` ou `condessa`. As expansões substituem o slot
  /// do Duque e o do Embaixador.
  final String slot;
}

const List<GolpePapel> golpePapeis = [
  GolpePapel(
    id: 'duque',
    nome: 'Duque',
    resumo: 'Taxar: +3 moedas. Bloqueia Ajuda Externa.',
    acaoId: 'taxar',
    acaoNome: 'Taxar',
    bloqueia: 'Ajuda Externa',
    corHex: '#0E7A5F',
    simbolo: 'D',
    valor: 9,
    slot: 'duque',
  ),
  GolpePapel(
    id: 'especulador',
    nome: 'Especulador',
    resumo:
        'Apostar: pega moedas iguais às suas, até 5. '
        'Bloqueia Ajuda Externa.',
    acaoId: 'apostar',
    acaoNome: 'Apostar',
    bloqueia: 'Ajuda Externa',
    corHex: '#8E2434',
    simbolo: 'E',
    valor: 9,
    slot: 'duque',
  ),
  GolpePapel(
    id: 'burocrata',
    nome: 'Burocrata',
    resumo:
        'Cooperar: pega 3 moedas e dá 1 a outro jogador. '
        'Bloqueia Ajuda Externa.',
    acaoId: 'cooperar',
    acaoNome: 'Cooperar',
    bloqueia: 'Ajuda Externa',
    corHex: '#14665A',
    simbolo: 'B',
    valor: 8,
    slot: 'duque',
  ),
  GolpePapel(
    id: 'assassino',
    nome: 'Assassino',
    resumo: 'Assassinar: paga 3, o alvo perde uma influência.',
    acaoId: 'assassinar',
    acaoNome: 'Assassinar',
    bloqueia: '',
    corHex: '#101613',
    simbolo: 'A',
    valor: 7,
    slot: 'assassino',
  ),
  GolpePapel(
    id: 'capitao',
    nome: 'Capitão',
    resumo: 'Extorquir: tira 2 moedas do alvo. Bloqueia Extorsão.',
    acaoId: 'extorquir',
    acaoNome: 'Extorquir',
    bloqueia: 'Extorsão',
    corHex: '#24507E',
    simbolo: 'C',
    valor: 8,
    slot: 'capitao',
  ),
  GolpePapel(
    id: 'embaixador',
    nome: 'Embaixador',
    resumo:
        'Trocar: compra 2 da Corte e devolve 2. '
        'Bloqueia Extorsão.',
    acaoId: 'trocar',
    acaoNome: 'Trocar',
    bloqueia: 'Extorsão',
    corHex: '#1D5C4D',
    simbolo: 'E',
    valor: 5,
    slot: 'embaixador',
  ),
  GolpePapel(
    id: 'inquisidor',
    nome: 'Inquisidor',
    resumo:
        'Trocar compra 1 e devolve 1, ou Examinar uma carta '
        'do alvo. Bloqueia Extorsão.',
    acaoId: 'trocar_inquisidor',
    acaoNome: 'Trocar',
    bloqueia: 'Extorsão',
    corHex: '#4A2438',
    simbolo: 'I',
    valor: 7,
    slot: 'embaixador',
  ),
  GolpePapel(
    id: 'bobo',
    nome: 'Bobo da Corte',
    resumo:
        'Desordem: mistura cartas suas, do alvo e da Corte. '
        'Bloqueia Desordem e Extorsão.',
    acaoId: 'desordem',
    acaoNome: 'Desordem',
    bloqueia: 'Desordem e Extorsão',
    corHex: '#6B3FA0',
    simbolo: 'B',
    valor: 6,
    slot: 'embaixador',
  ),
  GolpePapel(
    id: 'socialista',
    nome: 'Socialista',
    resumo:
        'Compartilhar: todos os outros dão 1 moeda ou 1 carta. '
        'Bloqueia Extorsão.',
    acaoId: 'compartilhar',
    acaoNome: 'Compartilhar',
    bloqueia: 'Extorsão',
    corHex: '#A02C2C',
    simbolo: 'S',
    valor: 7,
    slot: 'embaixador',
  ),
  GolpePapel(
    id: 'condessa',
    nome: 'Condessa',
    resumo: 'Só bloqueia Assassinato.',
    acaoId: '',
    acaoNome: '',
    bloqueia: 'Assassinato',
    corHex: '#8A6D1F',
    simbolo: 'C',
    valor: 6,
    slot: 'condessa',
  ),
];

/// Opções de cada slot substituível, na ordem da configuração.
const List<String> golpeOpcoesSlotDuque = ['duque', 'especulador', 'burocrata'];
const List<String> golpeOpcoesSlotEmbaixador = [
  'embaixador',
  'inquisidor',
  'bobo',
  'socialista',
];

/// Os 5 papéis em jogo com as substituições escolhidas, na ordem
/// Duque/substituto, Assassino, Capitão, Embaixador/substituto,
/// Condessa.
List<GolpePapel> golpePapeisDaPartida({
  required String slotDuque,
  required String slotEmbaixador,
}) => [
  golpePapelPorId(slotDuque)!,
  golpePapelPorId('assassino')!,
  golpePapelPorId('capitao')!,
  golpePapelPorId(slotEmbaixador)!,
  golpePapelPorId('condessa')!,
];

GolpePapel? golpePapelPorId(String id) {
  for (final papel in golpePapeis) {
    if (papel.id == id) return papel;
  }
  return null;
}

String golpeNomePapel(String id) => golpePapelPorId(id)?.nome ?? id;

/// Valor estratégico do papel (bots); desconhecido vale 0.
int golpeValorPapel(String id) => golpePapelPorId(id)?.valor ?? 0;

/// Uma ação jogável no turno.
class GolpeAcao {
  const GolpeAcao({
    required this.id,
    required this.nome,
    required this.resumo,
    required this.custo,
    required this.precisaAlvo,
    required this.papelAlegado,
    required this.bloqueavelPor,
  });

  final String id;
  final String nome;
  final String resumo;

  /// Moedas pagas ao declarar (sem reembolso se a ação for
  /// contestada ou bloqueada).
  final int custo;

  final bool precisaAlvo;

  /// Papel alegado ao fazer a ação (`''` = sem papel).
  final String papelAlegado;

  /// Papéis que podem bloquear a ação (vazio = não bloqueável).
  /// Ajuda Externa e Extorsão dependem dos substitutos em jogo:
  /// o motor resolve com a configuração da partida.
  final List<String> bloqueavelPor;
}

const List<GolpeAcao> golpeAcoes = [
  GolpeAcao(
    id: 'renda',
    nome: 'Renda',
    resumo: '+1 moeda. Ninguém contesta nem bloqueia.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: '',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'ajuda',
    nome: 'Ajuda Externa',
    resumo: '+2 moedas. O Duque (ou substituto) pode bloquear.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: '',
    bloqueavelPor: ['duque', 'especulador', 'burocrata'],
  ),
  GolpeAcao(
    id: 'taxar',
    nome: 'Taxar',
    resumo: 'Alega Duque: +3 moedas.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: 'duque',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'apostar',
    nome: 'Apostar',
    resumo: 'Alega Especulador: pega moedas iguais às suas, até 5.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: 'especulador',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'cooperar',
    nome: 'Cooperar',
    resumo: 'Alega Burocrata: pega 3 moedas e dá 1 a outro jogador.',
    custo: 0,
    precisaAlvo: true,
    papelAlegado: 'burocrata',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'assassinar',
    nome: 'Assassinar',
    resumo:
        'Alega Assassino: paga 3, o alvo perde uma influência. '
        'A Condessa pode bloquear.',
    custo: 3,
    precisaAlvo: true,
    papelAlegado: 'assassino',
    bloqueavelPor: ['condessa'],
  ),
  GolpeAcao(
    id: 'extorquir',
    nome: 'Extorquir',
    resumo:
        'Alega Capitão: tira 2 moedas do alvo (1 se ele só '
        'tiver 1). Capitão ou Embaixador/substituto bloqueia.',
    custo: 0,
    precisaAlvo: true,
    papelAlegado: 'capitao',
    bloqueavelPor: [
      'capitao',
      'embaixador',
      'inquisidor',
      'bobo',
      'socialista',
    ],
  ),
  GolpeAcao(
    id: 'trocar',
    nome: 'Trocar',
    resumo: 'Alega Embaixador: compra 2 da Corte e devolve 2.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: 'embaixador',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'trocar_inquisidor',
    nome: 'Trocar',
    resumo: 'Alega Inquisidor: compra 1 da Corte e devolve 1.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: 'inquisidor',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'examinar',
    nome: 'Examinar',
    resumo:
        'Alega Inquisidor: o alvo mostra uma carta; você pode '
        'forçar a troca dela com a Corte.',
    custo: 0,
    precisaAlvo: true,
    papelAlegado: 'inquisidor',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'desordem',
    nome: 'Desordem',
    resumo:
        'Alega Bobo da Corte: pega 1 carta da Corte e 1 do '
        'alvo, pode trocar uma sua e devolve 1 e 1. O alvo pode '
        'alegar Bobo da Corte para bloquear.',
    custo: 0,
    precisaAlvo: true,
    papelAlegado: 'bobo',
    bloqueavelPor: ['bobo'],
  ),
  GolpeAcao(
    id: 'compartilhar',
    nome: 'Compartilhar',
    resumo:
        'Alega Socialista: todos os outros escolhem dar 1 '
        'moeda ou 1 carta.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: 'socialista',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'conversao',
    nome: 'Conversão',
    resumo:
        'A Reforma: paga 1 ao Asilo para converter a si, 2 '
        'para converter outro jogador.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: '',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'corrupcao',
    nome: 'Corrupção',
    resumo:
        'A Reforma: alega não ter Duque/substituto e pega '
        'todas as moedas do Asilo.',
    custo: 0,
    precisaAlvo: false,
    papelAlegado: '',
    bloqueavelPor: [],
  ),
  GolpeAcao(
    id: 'golpe',
    nome: 'Golpe de Estado',
    resumo:
        'Por 7 moedas, o alvo perde uma influência. Ninguém '
        'contesta nem bloqueia.',
    custo: 7,
    precisaAlvo: true,
    papelAlegado: '',
    bloqueavelPor: [],
  ),
];

GolpeAcao? golpeAcaoPorId(String id) {
  for (final acao in golpeAcoes) {
    if (acao.id == id) return acao;
  }
  return null;
}

String golpeNomeAcao(String id) => golpeAcaoPorId(id)?.nome ?? id;

/// Papel alegado pela ação, ou `null` se ela não alega papel.
String? golpePapelDaAcao(String acaoId) {
  final papel = golpeAcaoPorId(acaoId)?.papelAlegado ?? '';
  return papel.isEmpty ? null : papel;
}

/// Nome da religião da Reforma (`catolico`/`protestante`).
String golpeNomeReligiao(String id) => switch (id) {
  'catolico' => 'Católico',
  'protestante' => 'Protestante',
  _ => id,
};

/// Linhas da tela de explicação (uma tela, avança no toque /
/// confirmação de todos — regra da casa, sem apresentador). A
/// tela acrescenta as linhas das expansões em jogo.
const List<String> golpeExplicacao = [
  'Cada um guarda 2 influências secretas e 2 moedas. O baralho da Corte guarda o resto.',
  'Na sua vez: Renda (+1), Ajuda Externa (+2, bloqueável) ou Golpe de Estado (7 moedas, o alvo perde uma influência).',
  'Para ação de carta, toque em Usar uma carta, escolha qual carta vai alegar e depois a ação dela — mesmo sem ter a carta. Blefe faz parte.',
  'Quem duvidar contesta: se a carta existia, quem contestou perde uma influência e a carta revelada troca com a Corte; se era blefe, quem alegou perde.',
  'Ajuda Externa, Assassinato e Extorsão podem ser bloqueados alegando o papel certo — e o bloqueio também pode ser contestado.',
  'Com 10 ou mais moedas, o Golpe de Estado é obrigatório. Perdeu as 2 influências, saiu. O último de pé vence.',
];

/// Linha de explicação de um papel em jogo (expansões inclusive).
String golpeLinhaPapel(String papelId) {
  final papel = golpePapelPorId(papelId);
  if (papel == null) return '';
  return '${papel.nome}: ${papel.resumo}';
}

const String golpeExplicacaoReforma =
    'A Reforma: Católicos e Protestantes alternados e o Asilo. '
    'Mesma religião não ataca nem bloqueia a Ajuda Externa do '
    'outro. Conversão paga ao Asilo; Corrupção alega não ter o '
    'Duque/substituto e leva o Asilo.';
