/// Progressão da Turmora (frente D, 2026-12-19): missões do dia,
/// sequência de dias jogando e títulos engraçados desbloqueáveis.
///
/// Tudo local, no aparelho, sem dinheiro real e sem pay-to-win:
/// missão é convite, nunca obrigação — não fazer não tira nada,
/// não quebra recompensa de partida e não bloqueia jogo nenhum.
/// Título é só enfeite de perfil. Moeda de missão é a mesma moeda
/// da loja (`ranking_loja.dart`), ganha jogando.
///
/// ## Como integrar (para a ligação posterior, sem retrabalho)
///
/// 1. **Registrar o fim de cada partida** — no mesmo ponto em que a
///    integração já chama `RankingLojaStore.registrarResultado`
///    (pódio/placar final, solo e sala QR), uma única vez por
///    partida, só para o jogador dono deste aparelho:
///
///    ```dart
///    final progressao = await ProgressaoStore.carregar();
///    final registro = await progressao.registrarPartida(
///      jogoId: 'complete-frase', // ids de [jogosProgressao]
///      venceu: colocacao == 1,
///      colocacao: colocacao, // 1 = vencedor; alimenta missão de pódio
///      pontos: placarFinal, // placar bruto do jogo
///      // Só o Complete a frase sabe disto; nos outros jogos deixe
///      // `null`/0 e as missões "sem pronta" simplesmente não andam:
///      usouRespostaPronta: usouProntaNaPartida,
///      respostasSemPronta: respostasEscritasPorMim,
///      solo: modoSolo, // ou emSala: true na sala QR
///    );
///    // registro.missoesConcluidasAgora / registro.titulosNovos /
///    // registro.sequenciaAtual servem para a celebração na tela.
///    ```
///
/// 2. **Mostrar as missões e resgatar** — [ProgressaoStore.missoesDeHoje]
///    devolve as 3 do dia já com progresso/concluída/resgatada, para
///    a tela desenhar sem regra própria. Ao tocar em "Resgatar",
///    [ProgressaoStore.resgatar] (ou `resgatarTodas`) marca o
///    resgate, salva e devolve **quantas moedas creditar**; quem
///    credita é a integração, no saldo do `ranking_loja`:
///
///    ```dart
///    final moedas = await progressao.resgatar(missaoId);
///    if (moedas > 0) {
///      final ranking = await RankingLojaStore.carregar();
///      ranking.garantirPerfil(perfil.nome).moedas += moedas;
///      await ranking.salvar();
///    }
///    ```
///
///    Resgatar duas vezes devolve 0 na segunda (não duplica). O
///    resgate é gravado antes de devolver as moedas: se o app cair
///    entre o resgate e o crédito no ranking, a moeda se perde em
///    vez de duplicar — não há transação entre as duas chaves do
///    `SharedPreferences`, e preferimos perder a duplicar.
///
/// 3. **Sequência e títulos no perfil** — `sequenciaAtual`,
///    `sequenciaRecorde`, `sequenciaEmRisco` e `usandoTolerancia`
///    alimentam o selo "🔥 5 dias"; `titulosDesbloqueados`,
///    `catalogoTitulos` (para mostrar os ainda trancados com a
///    descrição do marco) e `tituloEquipado` alimentam a escolha
///    de título, com `equiparTitulo(id)`/`desequiparTitulo()`.
///    Mostrar o título equipado junto do nome no perfil e na sala
///    é passo da integração (esta frente não edita telas nem o
///    protocolo da sala); o valor já fica persistido aqui.
///
/// ## Regras
///
/// - **Missões do dia:** 3 por dia (uma fácil, uma média, uma
///   desafio), sorteadas de forma determinística pela data local —
///   todo aparelho vê as mesmas missões no mesmo dia, sem servidor.
///   O progresso vem só dos eventos de [registrarPartida] daquele
///   dia; à meia-noite local os contadores zeram e missão concluída
///   e não resgatada expira sem punição. Recompensa típica do dia
///   inteiro: ~80 moedas (comparável a 1–2 partidas boas).
/// - **Sequência (streak) com tolerância:** jogar em dias seguidos
///   soma; pular **um** dia não quebra — jogando no dia seguinte, a
///   sequência continua de onde estava (o dia pulado não soma).
///   Pular dois dias seguidos zera a sequência atual; o recorde
///   fica. Sem congelamento pago, sem perda de moeda/título.
/// - **Títulos:** marcos de partidas, vitórias por jogo, jogos
///   diferentes, sequência, missões concluídas etc. (ver
///   [catalogoTitulos]). Desbloquear não equipa sozinho: o jogador
///   escolhe em `equiparTitulo`. Título desbloqueado nunca volta
///   a trancar, mesmo se o critério mudar numa versão futura.
///
/// Persistência: um único JSON no `SharedPreferences` sob
/// [ProgressaoStore.chavePrefs] (chave própria, separada da do
/// ranking), leitura tolerante campo a campo — lixo, tipo errado
/// ou versão futura caem nos padrões sem lançar.
///
/// Limitações conhecidas: é tudo local e o relógio do aparelho manda
/// (adiantar a data troca as missões e pode inflar a sequência —
/// aceitável num jogo de festa sem servidor); missões "sem pronta"
/// só andam se o jogo informar `usouRespostaPronta`/
/// `respostasSemPronta`; convidados da sala não têm progressão
/// neste aparelho (cada um acumula no seu).
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import 'ranking_loja.dart' show nomeDoJogo;

/// Jogos que as missões/títulos conhecem pelo nome (os 8 atuais).
/// Id fora da lista é aceito no registro e conta para as missões
/// genéricas; só não vira missão "jogue X" nem título de jogo.
const List<String> jogosProgressao = [
  'complete-frase',
  'stop',
  'desenho',
  'impostor',
  'mimica',
  'quem-sou-eu',
  'devaneio',
  'golpe',
  'perfil',
];

/// Tipo de missão: diz de qual contador do dia sai o progresso.
enum TipoMissao {
  partidas,
  vitorias,
  jogosDiferentes,
  jogarJogo,
  vencerJogo,
  podio,
  pontos,
  semPronta,
  respostasProprias,
  solo,
  sala,
}

/// Dificuldade da missão (um slot de cada por dia).
enum DificuldadeMissao {
  facil('Fácil'),
  media('Média'),
  desafio('Desafio');

  const DificuldadeMissao(this.nome);
  final String nome;
}

/// Uma missão do dia (definição pura, sem progresso).
class MissaoDoDia {
  const MissaoDoDia({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.tipo,
    required this.dificuldade,
    required this.meta,
    required this.recompensaMoedas,
    this.jogoId,
  });

  /// Id estável dentro do dia (ex.: `jogar-1`, `vencer-stop`).
  final String id;
  final String titulo;
  final String descricao;
  final TipoMissao tipo;
  final DificuldadeMissao dificuldade;

  /// Quanto precisa fazer (progresso é limitado a este valor).
  final int meta;

  /// Moedas devolvidas pelo resgate ao concluir.
  final int recompensaMoedas;

  /// Jogo específico, nas missões [TipoMissao.jogarJogo] e
  /// [TipoMissao.vencerJogo].
  final String? jogoId;
}

/// Missão do dia já com o progresso de hoje, pronta para a tela.
class MissaoProgresso {
  const MissaoProgresso({
    required this.missao,
    required this.progresso,
    required this.resgatada,
  });

  final MissaoDoDia missao;

  /// Progresso de hoje, já limitado à meta.
  final int progresso;

  /// Recompensa já resgatada hoje.
  final bool resgatada;

  bool get concluida => progresso >= missao.meta;

  /// Concluída e ainda esperando o toque em "Resgatar".
  bool get resgatavel => concluida && !resgatada;

  /// Fração 0–1 para a barrinha da tela.
  double get fracao =>
      missao.meta <= 0 ? 1 : (progresso / missao.meta).clamp(0, 1).toDouble();
}

/// Um título engraçado desbloqueável por marco.
class TituloProgressao {
  const TituloProgressao({
    required this.id,
    required this.nome,
    required this.descricao,
  });

  final String id;

  /// Nome exibido junto do jogador (ex.: "Rei do Remate").
  final String nome;

  /// Como desbloqueia, em pt-BR, para mostrar no título trancado.
  final String descricao;
}

/// Catálogo de títulos. O critério de cada id vive em
/// [ProgressaoStore._criterioTitulo]; título novo entra nos dois.
const List<TituloProgressao> catalogoTitulos = [
  TituloProgressao(
    id: 'estreante',
    nome: 'Estreante da Turma',
    descricao: 'Jogue a sua primeira partida.',
  ),
  TituloProgressao(
    id: 'pe-quente',
    nome: 'Pé Quente',
    descricao: 'Vença a sua primeira partida.',
  ),
  TituloProgressao(
    id: 'campeao-moral',
    nome: 'Campeão Moral',
    descricao: 'Acumule 10 partidas sem vencer. A turma reconhece o esforço.',
  ),
  TituloProgressao(
    id: 'mestre-da-frase',
    nome: 'Rei do Remate',
    descricao: 'Vença 3 partidas de REMATE (complete a frase).',
  ),
  TituloProgressao(
    id: 'rei-do-remate',
    nome: 'Dono do STOP',
    descricao: 'Vença 3 partidas de STOP (categorias com a letra).',
  ),
  TituloProgressao(
    id: 'rabisco-de-ouro',
    nome: 'Rabisco de Ouro',
    descricao: 'Vença 3 partidas de RABISCO (desenho em cadeia).',
  ),
  TituloProgressao(
    id: 'cacador-de-farsante',
    nome: 'Caçador de Farsante',
    descricao: 'Vença 3 partidas de FARSANTE (quem está blefando?).',
  ),
  TituloProgressao(
    id: 'corpo-que-fala',
    nome: 'Corpo que Fala',
    descricao: 'Vença 3 partidas de CORPO FALA (mímica e palpite).',
  ),
  TituloProgressao(
    id: 'sou-lenda',
    nome: 'Quem Sou Eu? Sou Lenda',
    descricao: 'Vença 3 partidas de CODINOME (descubra quem você é).',
  ),
  TituloProgressao(
    id: 'turista-dos-jogos',
    nome: 'Turista dos Jogos',
    descricao: 'Jogue 4 jogos diferentes.',
  ),
  TituloProgressao(
    id: 'poliglota-da-bagunca',
    nome: 'Poliglota da Bagunça',
    descricao: 'Jogue todos os 9 jogos da Turmora.',
  ),
  TituloProgressao(
    id: 'morador-do-podio',
    nome: 'Morador do Pódio',
    descricao: 'Fique entre os 3 primeiros em 10 partidas.',
  ),
  TituloProgressao(
    id: 'trofeus-de-plastico',
    nome: 'Colecionador de Troféus de Plástico',
    descricao: 'Vença 10 partidas.',
  ),
  TituloProgressao(
    id: 'terror-da-turma',
    nome: 'Terror da Turma',
    descricao: 'Vença 25 partidas.',
  ),
  TituloProgressao(
    id: 'maratonista-do-sofa',
    nome: 'Maratonista do Sofá',
    descricao: 'Jogue 25 partidas.',
  ),
  TituloProgressao(
    id: 'socio-fundador',
    nome: 'Sócio Fundador da Bagunça',
    descricao: 'Jogue 50 partidas.',
  ),
  TituloProgressao(
    id: 'patrimonio-da-turma',
    nome: 'Patrimônio da Turma',
    descricao: 'Jogue 100 partidas.',
  ),
  TituloProgressao(
    id: 'noite-sem-fim',
    nome: 'Noite Sem Fim',
    descricao: 'Jogue 5 partidas no mesmo dia.',
  ),
  TituloProgressao(
    id: 'visitante-frequente',
    nome: 'Visitante Frequente',
    descricao: 'Jogue em 3 dias de sequência.',
  ),
  TituloProgressao(
    id: 'relogio-da-turma',
    nome: 'Relógio da Turma',
    descricao: 'Jogue em 7 dias de sequência.',
  ),
  TituloProgressao(
    id: 'calendario-humano',
    nome: 'Calendário Humano',
    descricao: 'Jogue em 14 dias de sequência.',
  ),
  TituloProgressao(
    id: 'cacador-de-missoes',
    nome: 'Caçador de Missões',
    descricao: 'Conclua 5 missões do dia.',
  ),
  TituloProgressao(
    id: 'funcionario-do-mes',
    nome: 'Funcionário do Mês da Turmora',
    descricao: 'Conclua 15 missões do dia.',
  ),
  TituloProgressao(
    id: 'autor-original',
    nome: 'Autor Original',
    descricao: 'Termine 5 partidas sem usar resposta pronta.',
  ),
  TituloProgressao(
    id: 'poeta-de-plantao',
    nome: 'Poeta de Plantão',
    descricao: 'Escreva 20 respostas próprias (sem pronta).',
  ),
  TituloProgressao(
    id: 'treinador-solo',
    nome: 'Treinador Solo',
    descricao: 'Jogue 10 partidas no modo solo.',
  ),
  TituloProgressao(
    id: 'anfitriao-de-carteirinha',
    nome: 'Anfitrião de Carteirinha',
    descricao: 'Jogue 10 partidas em sala com a turma.',
  ),
];

/// Título do catálogo pelo id, ou `null` se desconhecido.
TituloProgressao? tituloDoCatalogo(String id) {
  for (final titulo in catalogoTitulos) {
    if (titulo.id == id) return titulo;
  }
  return null;
}

/// O que um registro de partida rendeu, para a tela de celebração.
class RegistroProgressao {
  const RegistroProgressao({
    required this.missoesConcluidasAgora,
    required this.titulosNovos,
    required this.sequenciaAtual,
    required this.sequenciaRecorde,
    required this.moedasResgataveis,
  });

  /// Missões que esta partida acabou de concluir (não inclui as que
  /// já estavam concluídas esperando resgate).
  final List<MissaoProgresso> missoesConcluidasAgora;

  /// Títulos desbloqueados por esta partida.
  final List<TituloProgressao> titulosNovos;

  final int sequenciaAtual;
  final int sequenciaRecorde;

  /// Soma das moedas de missões concluídas e ainda não resgatadas
  /// hoje — o valor que um `resgatarTodas()` devolveria agora.
  final int moedasResgataveis;
}

/// Chave do dia local (`2026-12-19`), base do sorteio e da virada.
String chaveDoDia(DateTime data) {
  final local = data.toLocal();
  String dois(int valor) => valor.toString().padLeft(2, '0');
  return '${local.year}-${dois(local.month)}-${dois(local.day)}';
}

/// Dias de calendário entre duas datas locais (b − a), ignorando a
/// hora. Negativo se [b] é antes de [a].
int _diferencaDias(DateTime a, DateTime b) {
  final diaA = DateTime.utc(
    a.toLocal().year,
    a.toLocal().month,
    a.toLocal().day,
  );
  final diaB = DateTime.utc(
    b.toLocal().year,
    b.toLocal().month,
    b.toLocal().day,
  );
  return diaB.difference(diaA).inDays;
}

/// PRNG próprio (xorshift32): o sorteio do dia precisa ser igual em
/// todo aparelho e em toda versão, então não depende do `Random`
/// da plataforma.
class _Sorteio {
  _Sorteio(int semente) : _estado = semente == 0 ? 0x9E3779B9 : semente;

  int _estado;

  int _proximo() {
    var x = _estado & 0xFFFFFFFF;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _estado = x & 0xFFFFFFFF;
    return _estado;
  }

  int abaixoDe(int limite) => _proximo() % limite;

  void embaralhar<T>(List<T> lista) {
    for (var i = lista.length - 1; i > 0; i--) {
      final j = abaixoDe(i + 1);
      final troca = lista[i];
      lista[i] = lista[j];
      lista[j] = troca;
    }
  }
}

/// As 3 missões de uma data, sorteadas deterministicamente: mesma
/// data, mesmas missões, em qualquer aparelho. Função pura (não lê
/// nem grava progresso) — serve também para prévia/teste.
List<MissaoDoDia> missoesParaData(DateTime data) {
  final local = data.toLocal();
  final diasDesdeEpoca = DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(2020)).inDays;
  final sorteio = _Sorteio((diasDesdeEpoca * 2654435761) & 0xFFFFFFFF);

  MissaoDoDia jogarJogo(
    String jogoId,
    DificuldadeMissao dificuldade,
    int moedas,
  ) {
    final nome = nomeDoJogo(jogoId);
    return MissaoDoDia(
      id: 'jogar-$jogoId',
      titulo: 'Visita ao $nome',
      descricao: 'Jogue 1 partida de $nome hoje.',
      tipo: TipoMissao.jogarJogo,
      dificuldade: dificuldade,
      meta: 1,
      recompensaMoedas: moedas,
      jogoId: jogoId,
    );
  }

  List<MissaoDoDia> poolFacil(String jogo) => [
    const MissaoDoDia(
      id: 'jogar-1',
      titulo: 'Aquecimento',
      descricao: 'Jogue 1 partida hoje, de qualquer jogo.',
      tipo: TipoMissao.partidas,
      dificuldade: DificuldadeMissao.facil,
      meta: 1,
      recompensaMoedas: 15,
    ),
    jogarJogo(jogo, DificuldadeMissao.facil, 15),
    const MissaoDoDia(
      id: 'pontos-40',
      titulo: 'Primeiros pontos',
      descricao: 'Some 40 pontos nas partidas de hoje.',
      tipo: TipoMissao.pontos,
      dificuldade: DificuldadeMissao.facil,
      meta: 40,
      recompensaMoedas: 15,
    ),
    const MissaoDoDia(
      id: 'solo-1',
      titulo: 'Treino rápido',
      descricao: 'Jogue 1 partida no modo solo hoje.',
      tipo: TipoMissao.solo,
      dificuldade: DificuldadeMissao.facil,
      meta: 1,
      recompensaMoedas: 15,
    ),
  ];

  List<MissaoDoDia> poolMedia(String jogo) => [
    const MissaoDoDia(
      id: 'jogar-2',
      titulo: 'Dose dupla',
      descricao: 'Jogue 2 partidas hoje.',
      tipo: TipoMissao.partidas,
      dificuldade: DificuldadeMissao.media,
      meta: 2,
      recompensaMoedas: 25,
    ),
    const MissaoDoDia(
      id: 'vencer-1',
      titulo: 'Gosto de vitória',
      descricao: 'Vença 1 partida hoje.',
      tipo: TipoMissao.vitorias,
      dificuldade: DificuldadeMissao.media,
      meta: 1,
      recompensaMoedas: 25,
    ),
    const MissaoDoDia(
      id: 'jogos-diferentes-2',
      titulo: 'Variando o cardápio',
      descricao: 'Jogue 2 jogos diferentes hoje.',
      tipo: TipoMissao.jogosDiferentes,
      dificuldade: DificuldadeMissao.media,
      meta: 2,
      recompensaMoedas: 25,
    ),
    const MissaoDoDia(
      id: 'podio-1',
      titulo: 'Perto do topo',
      descricao: 'Fique entre os 3 primeiros em 1 partida hoje.',
      tipo: TipoMissao.podio,
      dificuldade: DificuldadeMissao.media,
      meta: 1,
      recompensaMoedas: 25,
    ),
    jogarJogo(jogo, DificuldadeMissao.media, 25),
    const MissaoDoDia(
      id: 'sem-pronta-1',
      titulo: 'Sem cola',
      descricao:
          'Termine 1 partida de Complete a frase sem usar resposta pronta.',
      tipo: TipoMissao.semPronta,
      dificuldade: DificuldadeMissao.media,
      meta: 1,
      recompensaMoedas: 25,
    ),
    const MissaoDoDia(
      id: 'respostas-proprias-3',
      titulo: 'Caneta própria',
      descricao: 'Escreva 3 respostas suas no Complete a frase hoje.',
      tipo: TipoMissao.respostasProprias,
      dificuldade: DificuldadeMissao.media,
      meta: 3,
      recompensaMoedas: 25,
    ),
    const MissaoDoDia(
      id: 'sala-1',
      titulo: 'Turma reunida',
      descricao: 'Jogue 1 partida em sala com a turma hoje.',
      tipo: TipoMissao.sala,
      dificuldade: DificuldadeMissao.media,
      meta: 1,
      recompensaMoedas: 25,
    ),
  ];

  List<MissaoDoDia> poolDesafio(String jogo) {
    final nome = nomeDoJogo(jogo);
    return [
      const MissaoDoDia(
        id: 'jogar-3',
        titulo: 'Noite cheia',
        descricao: 'Jogue 3 partidas hoje.',
        tipo: TipoMissao.partidas,
        dificuldade: DificuldadeMissao.desafio,
        meta: 3,
        recompensaMoedas: 40,
      ),
      const MissaoDoDia(
        id: 'vencer-2',
        titulo: 'Duas taças',
        descricao: 'Vença 2 partidas hoje.',
        tipo: TipoMissao.vitorias,
        dificuldade: DificuldadeMissao.desafio,
        meta: 2,
        recompensaMoedas: 40,
      ),
      const MissaoDoDia(
        id: 'jogos-diferentes-3',
        titulo: 'Rodízio completo',
        descricao: 'Jogue 3 jogos diferentes hoje.',
        tipo: TipoMissao.jogosDiferentes,
        dificuldade: DificuldadeMissao.desafio,
        meta: 3,
        recompensaMoedas: 40,
      ),
      MissaoDoDia(
        id: 'vencer-$jogo',
        titulo: 'Dono do $nome',
        descricao: 'Vença 1 partida de $nome hoje.',
        tipo: TipoMissao.vencerJogo,
        dificuldade: DificuldadeMissao.desafio,
        meta: 1,
        recompensaMoedas: 40,
        jogoId: jogo,
      ),
      const MissaoDoDia(
        id: 'pontos-150',
        titulo: 'Chuva de pontos',
        descricao: 'Some 150 pontos nas partidas de hoje.',
        tipo: TipoMissao.pontos,
        dificuldade: DificuldadeMissao.desafio,
        meta: 150,
        recompensaMoedas: 40,
      ),
      const MissaoDoDia(
        id: 'podio-2',
        titulo: 'Frequentador do pódio',
        descricao: 'Fique entre os 3 primeiros em 2 partidas hoje.',
        tipo: TipoMissao.podio,
        dificuldade: DificuldadeMissao.desafio,
        meta: 2,
        recompensaMoedas: 40,
      ),
      const MissaoDoDia(
        id: 'respostas-proprias-6',
        titulo: 'Escritor da turma',
        descricao: 'Escreva 6 respostas suas no Complete a frase hoje.',
        tipo: TipoMissao.respostasProprias,
        dificuldade: DificuldadeMissao.desafio,
        meta: 6,
        recompensaMoedas: 40,
      ),
    ];
  }

  String jogoSorteado() =>
      jogosProgressao[sorteio.abaixoDe(jogosProgressao.length)];

  final escolhidas = <MissaoDoDia>[];
  for (final pool in [
    poolFacil(jogoSorteado()),
    poolMedia(jogoSorteado()),
    poolDesafio(jogoSorteado()),
  ]) {
    sorteio.embaralhar(pool);
    // Sem repetir tipo nem jogo específico no mesmo dia: missão
    // duplicada ("jogue 1" + "jogue 2") é chata e paga duas vezes
    // pela mesma coisa.
    final escolhida = pool.firstWhere(
      (missao) => escolhidas.every(
        (outra) =>
            outra.tipo != missao.tipo &&
            (missao.jogoId == null || outra.jogoId != missao.jogoId),
      ),
      orElse: () => pool.first,
    );
    escolhidas.add(escolhida);
  }
  return escolhidas;
}

/// Progressão persistente deste aparelho. Carregue com [carregar];
/// cada mutação já salva sozinha. [relogio] é injetável para teste
/// (virada de dia, sequência) e os métodos aceitam `data:` como
/// "agora" alternativo — é o mesmo relógio, não prévia de futuro:
/// passar uma data futura vira o dia de verdade.
class ProgressaoStore {
  ProgressaoStore._({DateTime Function()? relogio})
    : _relogio = relogio ?? DateTime.now;

  /// Chave única no `SharedPreferences` (própria desta frente).
  static const String chavePrefs = 'turmora_progressao_v1';

  final DateTime Function() _relogio;

  // --- Contadores de hoje (zeram na virada do dia) ---
  String _diaAtual = '';
  int _partidasHoje = 0;
  int _vitoriasHoje = 0;
  int _podiosHoje = 0;
  int _pontosHoje = 0;
  int _partidasSemProntaHoje = 0;
  int _respostasSemProntaHoje = 0;
  int _partidasSoloHoje = 0;
  int _partidasSalaHoje = 0;
  final Set<String> _jogosHoje = {};
  final Map<String, int> _partidasPorJogoHoje = {};
  final Map<String, int> _vitoriasPorJogoHoje = {};
  final Set<String> _resgatadasHoje = {};

  // --- Sequência de dias ---
  DateTime? _ultimoDiaJogado;
  int _sequencia = 0;
  int _sequenciaRecorde = 0;
  int _diasJogados = 0;

  // --- Totais da vida (alimentam os títulos) ---
  int _partidasTotais = 0;
  int _vitoriasTotais = 0;
  int _podiosTotais = 0;
  int _missoesConcluidasTotais = 0;
  int _missoesResgatadasTotais = 0;
  int _partidasSemProntaTotais = 0;
  int _respostasSemProntaTotais = 0;
  int _partidasSoloTotais = 0;
  int _partidasSalaTotais = 0;
  int _maiorPartidasNumDia = 0;
  final Set<String> _jogosJogados = {};
  final Map<String, int> _vitoriasPorJogo = {};
  final Set<String> _titulosDesbloqueados = {};
  String? _tituloEquipadoId;

  /// Store zerado em memória (testes e prévia). Mutações salvam no
  /// `SharedPreferences` como no store carregado, igual ao padrão
  /// do `RankingLojaStore.memoria`.
  factory ProgressaoStore.memoria({DateTime Function()? relogio}) =>
      ProgressaoStore._(relogio: relogio);

  /// Carrega do aparelho; primeira vez ou dado ilegível devolve o
  /// store zerado, sem lançar.
  static Future<ProgressaoStore> carregar({
    DateTime Function()? relogio,
  }) async {
    final store = ProgressaoStore._(relogio: relogio);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chavePrefs);
    if (raw == null || raw.isEmpty) return store;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) store._lerJson(decoded);
    } on FormatException {
      // Lixo salvo: começa do zero em vez de quebrar a tela.
    }
    store._sanitizar();
    return store;
  }

  /// Salva o estado atual no aparelho.
  Future<void> salvar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chavePrefs, jsonEncode(_paraJson()));
  }

  Map<String, Object?> _paraJson() => {
    'versao': 1,
    'diaAtual': _diaAtual,
    'partidasHoje': _partidasHoje,
    'vitoriasHoje': _vitoriasHoje,
    'podiosHoje': _podiosHoje,
    'pontosHoje': _pontosHoje,
    'partidasSemProntaHoje': _partidasSemProntaHoje,
    'respostasSemProntaHoje': _respostasSemProntaHoje,
    'partidasSoloHoje': _partidasSoloHoje,
    'partidasSalaHoje': _partidasSalaHoje,
    'jogosHoje': _jogosHoje.toList(),
    'partidasPorJogoHoje': _partidasPorJogoHoje,
    'vitoriasPorJogoHoje': _vitoriasPorJogoHoje,
    'resgatadasHoje': _resgatadasHoje.toList(),
    'ultimoDiaJogado': _ultimoDiaJogado?.toIso8601String(),
    'sequencia': _sequencia,
    'sequenciaRecorde': _sequenciaRecorde,
    'diasJogados': _diasJogados,
    'partidasTotais': _partidasTotais,
    'vitoriasTotais': _vitoriasTotais,
    'podiosTotais': _podiosTotais,
    'missoesConcluidasTotais': _missoesConcluidasTotais,
    'missoesResgatadasTotais': _missoesResgatadasTotais,
    'partidasSemProntaTotais': _partidasSemProntaTotais,
    'respostasSemProntaTotais': _respostasSemProntaTotais,
    'partidasSoloTotais': _partidasSoloTotais,
    'partidasSalaTotais': _partidasSalaTotais,
    'maiorPartidasNumDia': _maiorPartidasNumDia,
    'jogosJogados': _jogosJogados.toList(),
    'vitoriasPorJogo': _vitoriasPorJogo,
    'titulosDesbloqueados': _titulosDesbloqueados.toList(),
    'tituloEquipadoId': _tituloEquipadoId,
  };

  void _lerJson(Map<dynamic, dynamic> json) {
    int inteiro(String chave) {
      final valor = json[chave];
      return valor is num ? math.max(0, valor.toInt()) : 0;
    }

    Set<String> conjunto(String chave) {
      final valor = json[chave];
      if (valor is! List) return {};
      return {
        for (final item in valor)
          if (item is String && item.isNotEmpty) item,
      };
    }

    Map<String, int> mapaInt(String chave) {
      final valor = json[chave];
      if (valor is! Map) return {};
      return {
        for (final entrada in valor.entries)
          if (entrada.key is String && entrada.value is num)
            entrada.key as String: math.max(0, (entrada.value as num).toInt()),
      };
    }

    final dia = json['diaAtual'];
    _diaAtual = dia is String ? dia : '';
    _partidasHoje = inteiro('partidasHoje');
    _vitoriasHoje = inteiro('vitoriasHoje');
    _podiosHoje = inteiro('podiosHoje');
    _pontosHoje = inteiro('pontosHoje');
    _partidasSemProntaHoje = inteiro('partidasSemProntaHoje');
    _respostasSemProntaHoje = inteiro('respostasSemProntaHoje');
    _partidasSoloHoje = inteiro('partidasSoloHoje');
    _partidasSalaHoje = inteiro('partidasSalaHoje');
    _jogosHoje
      ..clear()
      ..addAll(conjunto('jogosHoje'));
    _partidasPorJogoHoje
      ..clear()
      ..addAll(mapaInt('partidasPorJogoHoje'));
    _vitoriasPorJogoHoje
      ..clear()
      ..addAll(mapaInt('vitoriasPorJogoHoje'));
    _resgatadasHoje
      ..clear()
      ..addAll(conjunto('resgatadasHoje'));
    final ultimo = json['ultimoDiaJogado'];
    _ultimoDiaJogado = ultimo is String ? DateTime.tryParse(ultimo) : null;
    _sequencia = inteiro('sequencia');
    _sequenciaRecorde = inteiro('sequenciaRecorde');
    _diasJogados = inteiro('diasJogados');
    _partidasTotais = inteiro('partidasTotais');
    _vitoriasTotais = inteiro('vitoriasTotais');
    _podiosTotais = inteiro('podiosTotais');
    _missoesConcluidasTotais = inteiro('missoesConcluidasTotais');
    _missoesResgatadasTotais = inteiro('missoesResgatadasTotais');
    _partidasSemProntaTotais = inteiro('partidasSemProntaTotais');
    _respostasSemProntaTotais = inteiro('respostasSemProntaTotais');
    _partidasSoloTotais = inteiro('partidasSoloTotais');
    _partidasSalaTotais = inteiro('partidasSalaTotais');
    _maiorPartidasNumDia = inteiro('maiorPartidasNumDia');
    _jogosJogados
      ..clear()
      ..addAll(conjunto('jogosJogados'));
    _vitoriasPorJogo
      ..clear()
      ..addAll(mapaInt('vitoriasPorJogo'));
    _titulosDesbloqueados
      ..clear()
      ..addAll(conjunto('titulosDesbloqueados'));
    final equipado = json['tituloEquipadoId'];
    _tituloEquipadoId = equipado is String ? equipado : null;
  }

  /// Coerência mínima depois de ler dado qualquer: recorde nunca
  /// menor que a sequência, título equipado precisa existir e estar
  /// desbloqueado, títulos desconhecidos saem do conjunto.
  void _sanitizar() {
    _sequenciaRecorde = math.max(_sequenciaRecorde, _sequencia);
    _titulosDesbloqueados.removeWhere((id) => tituloDoCatalogo(id) == null);
    final equipado = _tituloEquipadoId;
    if (equipado != null && !temTitulo(equipado)) {
      _tituloEquipadoId = null;
    }
  }

  DateTime _agora(DateTime? data) => data ?? _relogio();

  /// Vira o dia se [agora] já é outro dia depois do guardado:
  /// zera os contadores de hoje e as resgatadas. Relógio andando
  /// para trás não apaga o dia atual.
  void _sincronizarDia(DateTime agora) {
    final hoje = chaveDoDia(agora);
    if (_diaAtual == hoje) return;
    if (_diaAtual.isNotEmpty && hoje.compareTo(_diaAtual) < 0) return;
    _diaAtual = hoje;
    _partidasHoje = 0;
    _vitoriasHoje = 0;
    _podiosHoje = 0;
    _pontosHoje = 0;
    _partidasSemProntaHoje = 0;
    _respostasSemProntaHoje = 0;
    _partidasSoloHoje = 0;
    _partidasSalaHoje = 0;
    _jogosHoje.clear();
    _partidasPorJogoHoje.clear();
    _vitoriasPorJogoHoje.clear();
    _resgatadasHoje.clear();
  }

  int _progressoBruto(MissaoDoDia missao) => switch (missao.tipo) {
    TipoMissao.partidas => _partidasHoje,
    TipoMissao.vitorias => _vitoriasHoje,
    TipoMissao.jogosDiferentes => _jogosHoje.length,
    TipoMissao.jogarJogo => _partidasPorJogoHoje[missao.jogoId] ?? 0,
    TipoMissao.vencerJogo => _vitoriasPorJogoHoje[missao.jogoId] ?? 0,
    TipoMissao.podio => _podiosHoje,
    TipoMissao.pontos => _pontosHoje,
    TipoMissao.semPronta => _partidasSemProntaHoje,
    TipoMissao.respostasProprias => _respostasSemProntaHoje,
    TipoMissao.solo => _partidasSoloHoje,
    TipoMissao.sala => _partidasSalaHoje,
  };

  /// As 3 missões de hoje com progresso, na ordem fácil/média/desafio.
  List<MissaoProgresso> missoesDeHoje({DateTime? data}) {
    final agora = _agora(data);
    _sincronizarDia(agora);
    // Relógio atrás do dia guardado: as missões são as do dia
    // guardado (é dele que são os contadores), não as da data lida.
    final dataDasMissoes = _diaAtual == chaveDoDia(agora)
        ? agora
        : DateTime.tryParse(_diaAtual) ?? agora;
    return [
      for (final missao in missoesParaData(dataDasMissoes))
        MissaoProgresso(
          missao: missao,
          progresso: math.min(_progressoBruto(missao), missao.meta),
          resgatada: _resgatadasHoje.contains(missao.id),
        ),
    ];
  }

  /// Progresso de hoje de uma missão pelo id (0 se ela não é de hoje).
  int progresso(String missaoId, {DateTime? data}) {
    for (final item in missoesDeHoje(data: data)) {
      if (item.missao.id == missaoId) return item.progresso;
    }
    return 0;
  }

  /// Moedas esperando resgate nas missões concluídas de hoje.
  int moedasResgataveis({DateTime? data}) =>
      missoesDeHoje(data: data)
          .where((item) => item.resgatavel)
          .fold(0, (soma, item) => soma + item.missao.recompensaMoedas);

  /// Registra o fim de uma partida do jogador deste aparelho:
  /// anda missões de hoje, sequência e totais dos títulos, salva e
  /// devolve o que rendeu para a celebração. Não credita moeda —
  /// moeda de missão sai no [resgatar].
  ///
  /// [usouRespostaPronta] `null` = o jogo não sabe (não conta para
  /// missão "sem pronta"); `false` = terminou sem pronta.
  /// [solo]/[emSala]: informe só um; se os dois vierem, vale sala.
  Future<RegistroProgressao> registrarPartida({
    required String jogoId,
    required bool venceu,
    int? colocacao,
    int pontos = 0,
    bool? usouRespostaPronta,
    int respostasSemPronta = 0,
    bool solo = false,
    bool emSala = false,
    DateTime? data,
  }) async {
    if (jogoId.trim().isEmpty) {
      throw ArgumentError.value(jogoId, 'jogoId', 'não pode ser vazio');
    }
    final agora = _agora(data);
    final diaDoEvento = chaveDoDia(agora);
    // Evento de um dia anterior ao guardado (relógio voltou): conta
    // para os totais da vida, mas não mexe nas missões de hoje nem
    // na sequência.
    final ehHoje = _diaAtual.isEmpty || diaDoEvento.compareTo(_diaAtual) >= 0;
    final antes = ehHoje
        ? {for (final item in missoesDeHoje(data: agora)) item.missao.id: item}
        : const <String, MissaoProgresso>{};
    if (ehHoje) _sincronizarDia(agora);

    final pontosLimpos = math.max(0, pontos);
    final respostasLimpas = math.max(0, respostasSemPronta);
    final podio =
        venceu || (colocacao != null && colocacao >= 1 && colocacao <= 3);

    _partidasTotais += 1;
    if (venceu) {
      _vitoriasTotais += 1;
      _vitoriasPorJogo[jogoId] = (_vitoriasPorJogo[jogoId] ?? 0) + 1;
    }
    if (podio) _podiosTotais += 1;
    _jogosJogados.add(jogoId);
    if (usouRespostaPronta == false) _partidasSemProntaTotais += 1;
    _respostasSemProntaTotais += respostasLimpas;
    if (emSala) {
      _partidasSalaTotais += 1;
    } else if (solo) {
      _partidasSoloTotais += 1;
    }

    if (ehHoje) {
      _partidasHoje += 1;
      if (venceu) {
        _vitoriasHoje += 1;
        _vitoriasPorJogoHoje[jogoId] = (_vitoriasPorJogoHoje[jogoId] ?? 0) + 1;
      }
      if (podio) _podiosHoje += 1;
      _pontosHoje += pontosLimpos;
      _jogosHoje.add(jogoId);
      _partidasPorJogoHoje[jogoId] = (_partidasPorJogoHoje[jogoId] ?? 0) + 1;
      if (usouRespostaPronta == false) _partidasSemProntaHoje += 1;
      _respostasSemProntaHoje += respostasLimpas;
      if (emSala) {
        _partidasSalaHoje += 1;
      } else if (solo) {
        _partidasSoloHoje += 1;
      }
      _maiorPartidasNumDia = math.max(_maiorPartidasNumDia, _partidasHoje);
      _registrarDiaNaSequencia(agora);
    }

    final concluidasAgora = <MissaoProgresso>[];
    if (ehHoje) {
      for (final item in missoesDeHoje(data: agora)) {
        final anterior = antes[item.missao.id];
        if (item.concluida && !(anterior?.concluida ?? false)) {
          concluidasAgora.add(item);
          _missoesConcluidasTotais += 1;
        }
      }
    }

    final titulosNovos = _avaliarTitulos();
    await salvar();
    return RegistroProgressao(
      missoesConcluidasAgora: concluidasAgora,
      titulosNovos: titulosNovos,
      sequenciaAtual: sequenciaAtual(data: agora),
      sequenciaRecorde: _sequenciaRecorde,
      moedasResgataveis: ehHoje ? moedasResgataveis(data: agora) : 0,
    );
  }

  /// Sequência: mesmo dia não soma; dia seguinte soma 1; pular um
  /// dia (diferença 2) mantém e soma 1 — a tolerância; pular dois
  /// ou mais recomeça em 1.
  void _registrarDiaNaSequencia(DateTime agora) {
    final ultimo = _ultimoDiaJogado;
    if (ultimo == null) {
      _sequencia = 1;
      _diasJogados += 1;
    } else {
      final diferenca = _diferencaDias(ultimo, agora);
      if (diferenca <= 0) return; // já contou hoje (ou relógio voltou)
      _diasJogados += 1;
      _sequencia = diferenca <= 2 ? _sequencia + 1 : 1;
    }
    _ultimoDiaJogado = DateTime(
      agora.toLocal().year,
      agora.toLocal().month,
      agora.toLocal().day,
    );
    _sequenciaRecorde = math.max(_sequenciaRecorde, _sequencia);
  }

  /// Dias de sequência valendo agora: continua valendo no dia
  /// seguinte ao último jogo e no dia da tolerância (um dia pulado);
  /// depois disso, 0 até jogar de novo.
  int sequenciaAtual({DateTime? data}) {
    final ultimo = _ultimoDiaJogado;
    if (ultimo == null || _sequencia == 0) return 0;
    final diferenca = _diferencaDias(ultimo, _agora(data));
    if (diferenca < 0) return _sequencia; // relógio voltou: não pune
    return diferenca <= 2 ? _sequencia : 0;
  }

  /// Maior sequência já alcançada (nunca cai).
  int get sequenciaRecorde => _sequenciaRecorde;

  /// Total de dias distintos em que já jogou.
  int get diasJogados => _diasJogados;

  /// Último dia em que jogou, ou `null` se nunca jogou.
  DateTime? get ultimoDiaJogado => _ultimoDiaJogado;

  /// Tem sequência viva, mas ainda não jogou hoje.
  bool sequenciaEmRisco({DateTime? data}) {
    final ultimo = _ultimoDiaJogado;
    if (ultimo == null || sequenciaAtual(data: data) == 0) return false;
    return _diferencaDias(ultimo, _agora(data)) >= 1;
  }

  /// Pulou ontem e está no dia da tolerância: jogando hoje, a
  /// sequência continua; não jogando, ela zera amanhã.
  bool usandoTolerancia({DateTime? data}) {
    final ultimo = _ultimoDiaJogado;
    if (ultimo == null || _sequencia == 0) return false;
    return _diferencaDias(ultimo, _agora(data)) == 2;
  }

  /// Resgata a recompensa de uma missão concluída de hoje: marca,
  /// salva e devolve as moedas para a integração creditar no
  /// `ranking_loja` (ver cabeçalho). Devolve 0 se a missão não é de
  /// hoje, não concluiu ou já foi resgatada.
  Future<int> resgatar(String missaoId, {DateTime? data}) async {
    final agora = _agora(data);
    for (final item in missoesDeHoje(data: agora)) {
      if (item.missao.id != missaoId) continue;
      if (!item.resgatavel) return 0;
      _resgatadasHoje.add(missaoId);
      _missoesResgatadasTotais += 1;
      _avaliarTitulos();
      await salvar();
      return item.missao.recompensaMoedas;
    }
    return 0;
  }

  /// Resgata todas as missões concluídas de hoje de uma vez e
  /// devolve o total de moedas a creditar (0 se nenhuma).
  Future<int> resgatarTodas({DateTime? data}) async {
    final agora = _agora(data);
    var total = 0;
    for (final item in missoesDeHoje(data: agora)) {
      if (!item.resgatavel) continue;
      _resgatadasHoje.add(item.missao.id);
      _missoesResgatadasTotais += 1;
      total += item.missao.recompensaMoedas;
    }
    if (total > 0) {
      _avaliarTitulos();
      await salvar();
    }
    return total;
  }

  bool _criterioTitulo(String id) => switch (id) {
    'estreante' => _partidasTotais >= 1,
    'pe-quente' => _vitoriasTotais >= 1,
    'campeao-moral' => _partidasTotais - _vitoriasTotais >= 10,
    'mestre-da-frase' => (_vitoriasPorJogo['complete-frase'] ?? 0) >= 3,
    'rei-do-remate' => (_vitoriasPorJogo['stop'] ?? 0) >= 3,
    'rabisco-de-ouro' => (_vitoriasPorJogo['desenho'] ?? 0) >= 3,
    'cacador-de-farsante' => (_vitoriasPorJogo['impostor'] ?? 0) >= 3,
    'corpo-que-fala' => (_vitoriasPorJogo['mimica'] ?? 0) >= 3,
    'sou-lenda' => (_vitoriasPorJogo['quem-sou-eu'] ?? 0) >= 3,
    'turista-dos-jogos' =>
      _jogosJogados.where(jogosProgressao.contains).length >= 4,
    'poliglota-da-bagunca' =>
      _jogosJogados.where(jogosProgressao.contains).length >=
          jogosProgressao.length,
    'morador-do-podio' => _podiosTotais >= 10,
    'trofeus-de-plastico' => _vitoriasTotais >= 10,
    'terror-da-turma' => _vitoriasTotais >= 25,
    'maratonista-do-sofa' => _partidasTotais >= 25,
    'socio-fundador' => _partidasTotais >= 50,
    'patrimonio-da-turma' => _partidasTotais >= 100,
    'noite-sem-fim' => _maiorPartidasNumDia >= 5,
    'visitante-frequente' => _sequenciaRecorde >= 3,
    'relogio-da-turma' => _sequenciaRecorde >= 7,
    'calendario-humano' => _sequenciaRecorde >= 14,
    'cacador-de-missoes' => _missoesConcluidasTotais >= 5,
    'funcionario-do-mes' => _missoesConcluidasTotais >= 15,
    'autor-original' => _partidasSemProntaTotais >= 5,
    'poeta-de-plantao' => _respostasSemProntaTotais >= 20,
    'treinador-solo' => _partidasSoloTotais >= 10,
    'anfitriao-de-carteirinha' => _partidasSalaTotais >= 10,
    _ => false,
  };

  /// Marca os títulos recém-desbloqueados e devolve só os novos.
  List<TituloProgressao> _avaliarTitulos() {
    final novos = <TituloProgressao>[];
    for (final titulo in catalogoTitulos) {
      if (_titulosDesbloqueados.contains(titulo.id)) continue;
      if (!_criterioTitulo(titulo.id)) continue;
      _titulosDesbloqueados.add(titulo.id);
      novos.add(titulo);
    }
    return novos;
  }

  /// Se o título está desbloqueado (gravado ou critério já batido —
  /// dado antigo sem o conjunto gravado não perde título).
  bool temTitulo(String tituloId) =>
      _titulosDesbloqueados.contains(tituloId) || _criterioTitulo(tituloId);

  /// Títulos desbloqueados, na ordem do catálogo.
  List<TituloProgressao> get titulosDesbloqueados => [
    for (final titulo in catalogoTitulos)
      if (temTitulo(titulo.id)) titulo,
  ];

  /// Título equipado no perfil, ou `null` se nenhum escolhido.
  TituloProgressao? get tituloEquipado {
    final id = _tituloEquipadoId;
    if (id == null || !temTitulo(id)) return null;
    return tituloDoCatalogo(id);
  }

  /// Equipa um título desbloqueado. `false` se desconhecido ou
  /// ainda trancado (não equipa título que não ganhou).
  Future<bool> equiparTitulo(String tituloId) async {
    if (tituloDoCatalogo(tituloId) == null || !temTitulo(tituloId)) {
      return false;
    }
    _titulosDesbloqueados.add(tituloId);
    _tituloEquipadoId = tituloId;
    await salvar();
    return true;
  }

  /// Tira o título equipado (perfil volta a mostrar só o nome).
  Future<void> desequiparTitulo() async {
    if (_tituloEquipadoId == null) return;
    _tituloEquipadoId = null;
    await salvar();
  }

  // --- Totais para a tela de perfil/estatísticas ---
  int get partidasTotais => _partidasTotais;
  int get vitoriasTotais => _vitoriasTotais;
  int get podiosTotais => _podiosTotais;
  int get missoesConcluidasTotais => _missoesConcluidasTotais;
  int get missoesResgatadasTotais => _missoesResgatadasTotais;
  int get partidasSemProntaTotais => _partidasSemProntaTotais;
  int get respostasSemProntaTotais => _respostasSemProntaTotais;
}
