// ignore_for_file: prefer_interpolation_to_compose_strings
/// Interfaces dos jogos multiplayer, com estado privado apresentado
/// exclusivamente no aparelho do participante correspondente.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

Map<String, Object?> _map(Object? value) {
  if (value is! Map) return {};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

List<Map<String, Object?>> _maps(Object? value) {
  if (value is! List) return [];
  return value.whereType<Map>().map(_map).toList();
}

class CidadeDormeView extends StatelessWidget {
  const CidadeDormeView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final public = _map(view['public']);
    final players = _maps(public['players']);
    final phase = view['phase'] as String? ?? 'night';
    final role = view['role'] as String? ?? '';
    final log = (public['log'] as List? ?? const []).whereType<String>().toList();
    final roleLabels = {
      'ladrao': 'Ladrão',
      'detetive': 'Detetive',
      'guardiao': 'Guardião',
      'vidente': 'Vidente',
      'cacador': 'Caçador',
      'cidadao': 'Cidadão',
    };
    final voteTargets = _maps(view['voteTargets']);
    final nightOptions = _maps(view['nightOptions']);
    final hunterTargets = _maps(view['hunterTargets']);
    final inbox = (view['inbox'] as List? ?? const []).whereType<String>().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          phase == 'ended'
              ? 'A cidade acordou'
              : phase == 'night'
                  ? 'Cidade Dorme · Noite ' + (public['night'] ?? 1).toString()
                  : phase == 'day'
                      ? 'A cidade acordou'
                      : phase == 'voting'
                          ? 'Hora de votar'
                          : 'Última ação do Caçador',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Seu papel secreto',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                roleLabels[role] ?? role,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontWeight: FontWeight.w900,
                  fontSize: 23,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                view['description'] as String? ?? '',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
              if ((view['allies'] as List? ?? const []).isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Seus aliados: ' +
                      (view['allies'] as List)
                          .map((id) => players.firstWhere(
                                (player) => player['id'] == id,
                                orElse: () => {'name': 'Jogador'},
                              )['name'])
                          .join(', '),
                  style: const TextStyle(
                    color: TurmoraColors.coral,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (inbox.isNotEmpty) ...[
          const SizedBox(height: 12),
          TurmoraPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informação privada',
                  style: TextStyle(
                    color: TurmoraColors.mint,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                for (final message in inbox)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _section('Participantes', Icons.groups, [
          for (final player in players)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    player['alive'] == true ? Icons.circle : Icons.person_off,
                    color: player['alive'] == true
                        ? TurmoraColors.mint
                        : TurmoraColors.coral,
                    size: 12,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      player['name'] as String? ?? '',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (player['alive'] != true)
                    Text(
                      roleLabels[player['role']] ?? 'Eliminado',
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
        ]),
        const SizedBox(height: 12),
        if (phase == 'night') ...[
          _section('A noite está acontecendo', Icons.nightlight_round, [
            if (view['nightSubmitted'] == true)
              const Text(
                'Sua ação foi enviada. Aguarde os outros participantes.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              )
            else if (view['nightActor'] == true && nightOptions.isNotEmpty) ...[
              const Text(
                'Escolha seu alvo em segredo. Sua decisão aparece apenas no seu celular.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              for (final option in nightOptions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TurmoraOutlineButton(
                    label: (option['label'] as String? ?? '') +
                        ': ' + (option['targetName'] as String? ?? ''),
                    icon: Icons.visibility_off,
                    onPressed: () => onAction({
                      'kind': 'acao_noite',
                      'action': option['action'],
                      'targetId': option['targetId'],
                    }),
                  ),
                ),
            ] else
              const Text(
                'Seu papel não age agora. Aguarde a cidade amanhecer.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
            const SizedBox(height: 6),
            Text(
              (view['nightSubmittedCount'] ?? 0).toString() +
                  ' de ' + (view['nightActorCount'] ?? 0).toString() +
                  ' ações recebidas',
              style: const TextStyle(
                color: TurmoraColors.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ]),
        ],
        if (phase == 'day') ...[
          _section('Discussão aberta', Icons.wb_sunny, [
            Text(
              log.isEmpty ? 'A cidade pode discutir o que aconteceu.' : log.last,
              style: const TextStyle(color: TurmoraColors.paper, height: 1.45),
            ),
            if (view['canStartVoting'] == true) ...[
              const SizedBox(height: 12),
              TurmoraActionButton(
                label: 'Abrir votação',
                icon: Icons.how_to_vote,
                onPressed: () => onAction({'kind': 'iniciar_votacao'}),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 9),
                child: Text(
                  'Quando a discussão terminar, qualquer participante vivo pode abrir a votação.',
                  style: TextStyle(color: TurmoraColors.muted, fontSize: 12),
                ),
              ),
          ]),
        ],
        if (phase == 'voting') ...[
          _section('Voto secreto', Icons.how_to_vote, [
            if (view['canVote'] == true) ...[
              const Text(
                'Escolha quem deve ser eliminado. Seu voto não aparece para os outros até o resultado.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              for (final target in voteTargets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TurmoraOutlineButton(
                    label: target['name'] as String? ?? '',
                    icon: Icons.person_remove_alt_1,
                    onPressed: () => onAction({
                      'kind': 'voto',
                      'targetId': target['id'],
                    }),
                  ),
                ),
            ] else
              Text(
                view['hasVoted'] == true
                    ? 'Seu voto foi registrado. Aguarde o restante da cidade.'
                    : 'Você foi eliminado e não participa desta votação.',
                style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
            const SizedBox(height: 7),
            Text(
              (view['voteSubmittedCount'] ?? 0).toString() +
                  ' de ' + (view['voteEligibleCount'] ?? 0).toString() +
                  ' votos recebidos',
              style: const TextStyle(
                color: TurmoraColors.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ]),
        ],
        if (phase == 'hunterReaction') ...[
          _section('O Caçador foi eliminado', Icons.flash_on, [
            if (view['hunterCanAct'] == true) ...[
              const Text(
                'Antes de sair, escolha alguém para levar junto ou encerre sua última ação.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              for (final target in hunterTargets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TurmoraOutlineButton(
                    label: target['name'] as String? ?? '',
                    icon: Icons.bolt,
                    onPressed: () => onAction({
                      'kind': 'tiro_cacador',
                      'targetId': target['id'],
                    }),
                  ),
                ),
              TurmoraOutlineButton(
                label: 'Não levar ninguém',
                icon: Icons.check,
                onPressed: () => onAction({'kind': 'tiro_cacador'}),
              ),
            ] else
              const Text(
                'A última ação do Caçador está sendo resolvida.',
                style: TextStyle(color: TurmoraColors.muted),
              ),
          ]),
        ],
        if (phase == 'ended') ...[
          const SizedBox(height: 8),
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(Icons.emoji_events, color: TurmoraColors.yellow, size: 42),
                const SizedBox(height: 8),
                Text(
                  public['winner'] == 'guests'
                      ? 'Vitória dos convidados!'
                      : 'Vitória dos ladrões!',
                  style: const TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  public['endReason'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class InfiltradoView extends StatefulWidget {
  const InfiltradoView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<InfiltradoView> createState() => _InfiltradoViewState();
}

class _InfiltradoViewState extends State<InfiltradoView> {
  final _clueController = TextEditingController();
  final _guessController = TextEditingController();

  @override
  void dispose() {
    _clueController.dispose();
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'clues';
    final players = _maps(widget.view['players']);
    final candidates = _maps(widget.view['voteCandidates']);
    final isAlive = widget.view['alive'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          phase == 'finished'
              ? 'Fim da rodada'
              : 'Infiltrado · Rodada ' + (widget.view['round'] ?? 1).toString(),
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.view['isInfiltrator'] == true
                    ? 'Sua palavra secreta · cuidado para não se revelar'
                    : 'Sua palavra secreta',
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.view['word'] as String? ?? '',
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.view['isInfiltrator'] == true
                    ? 'Sua palavra é parecida com a do grupo. Descubra a palavra deles sem ser descoberto.'
                    : 'Todos do grupo receberam a mesma palavra. Há uma pessoa com uma palavra diferente.',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (phase == 'clues' && isAlive) ...[
          if (widget.view['canSubmitClue'] == true) ...[
            const Text(
              'Dê uma pista curta sem falar a palavra secreta.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _clueController,
              maxLength: 70,
              decoration: const InputDecoration(
                hintText: 'Sua pista',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TurmoraActionButton(
              label: 'Enviar pista',
              icon: Icons.send,
              onPressed: () {
                final text = _clueController.text.trim();
                if (text.isEmpty) return;
                widget.onAction({'kind': 'clue', 'text': text});
                _clueController.clear();
              },
            ),
          ] else
            const Text(
              'Sua pista foi enviada. Aguarde os outros participantes.',
              style: TextStyle(color: TurmoraColors.muted),
            ),
        ],
        if (phase == 'clues' || phase == 'votes') ...[
          const SizedBox(height: 14),
          _section('Participantes', Icons.groups, [
            for (final player in players)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      player['alive'] == true ? Icons.circle : Icons.person_off,
                      color: player['alive'] == true
                          ? TurmoraColors.mint
                          : TurmoraColors.coral,
                      size: 12,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        player['name'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (player['clue'] != null)
                      Text(
                        player['clue'] as String,
                        style: const TextStyle(
                          color: TurmoraColors.yellow,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
          ]),
        ],
        if (phase == 'votes' && isAlive) ...[
          const SizedBox(height: 14),
          _section('Quem parece estar blefando?', Icons.how_to_vote, [
            if (widget.view['canVote'] == true) ...[
              const Text(
                'Vote em segredo em quem você acha que recebeu a palavra diferente.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
              const SizedBox(height: 9),
              for (final player in candidates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TurmoraOutlineButton(
                    label: player['name'] as String? ?? '',
                    icon: Icons.person_search,
                    onPressed: () => widget.onAction({
                      'kind': 'vote',
                      'targetId': player['id'],
                    }),
                  ),
                ),
            ] else
              const Text(
                'Seu voto foi registrado. Aguarde a decisão do grupo.',
                style: TextStyle(color: TurmoraColors.muted),
              ),
          ]),
        ],
        if (phase == 'guess' && widget.view['canGuess'] == true) ...[
          const SizedBox(height: 14),
          _section('Última chance', Icons.psychology_alt, [
            const Text(
              'O grupo descobriu quem você é. Tente adivinhar a palavra recebida pelos demais.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _guessController,
              decoration: const InputDecoration(hintText: 'Qual era a palavra do grupo?'),
            ),
            const SizedBox(height: 10),
            TurmoraActionButton(
              label: 'Arriscar a palavra',
              icon: Icons.lightbulb,
              onPressed: () {
                final text = _guessController.text.trim();
                if (text.isEmpty) return;
                widget.onAction({'kind': 'guess', 'text': text});
                _guessController.clear();
              },
            ),
          ]),
        ],
        if (phase == 'guess' && widget.view['canGuess'] != true)
          const TurmoraPanel(
            child: Text(
              'O infiltrado tem uma última chance de adivinhar a palavra do grupo.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
          ),
        if (phase == 'finished') ...[
          const SizedBox(height: 14),
          TurmoraPanel(
            child: Column(
              children: [
                Icon(
                  widget.view['winner'] == 'grupo'
                      ? Icons.groups
                      : Icons.masks,
                  color: TurmoraColors.yellow,
                  size: 42,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.view['winner'] == 'grupo'
                      ? 'O grupo venceu!'
                      : 'O infiltrado venceu!',
                  style: const TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.view['result'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
                ),
                const SizedBox(height: 12),
                Text(
                  'Palavra do grupo: ' + (widget.view['groupWord'] ?? '').toString() + '\n' +
                  'Palavra do infiltrado: ' + (widget.view['infiltratorWord'] ?? '').toString() + '\n' +
                  'Infiltrado: ' + (widget.view['infiltratorName'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TurmoraColors.muted, height: 1.5),
                ),
                if (widget.view['isHost'] == true) ...[
                  const SizedBox(height: 14),
                  TurmoraActionButton(
                    label: 'Jogar novamente',
                    icon: Icons.replay,
                    onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (widget.view['result'] != null && phase != 'finished')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              widget.view['result'] as String,
              style: const TextStyle(color: TurmoraColors.yellow, height: 1.4),
            ),
          ),
      ],
    );
  }
}

class ContagemSilenciosaView extends StatelessWidget {
  const ContagemSilenciosaView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final count = view['count'] as int? ?? 0;
    final target = view['target'] as int? ?? 12;
    final finished = view['phase'] == 'finished';
    final progress = target == 0 ? 0.0 : (count / target).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Contagem Silenciosa',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        TurmoraPanel(
          child: Column(
            children: [
              Text(
                count.toString(),
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'de ' + target.toString(),
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 13),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.white12,
                  color: TurmoraColors.mint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          view['message'] as String? ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
        ),
        const SizedBox(height: 12),
        Text(
          'Erros da turma: ' + (view['failures'] ?? 0).toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        if (!finished)
          TurmoraActionButton(
            label: 'Enviar ' + (view['nextNumber'] ?? count + 1).toString(),
            icon: Icons.touch_app,
            onPressed: () => onAction({
              'kind': 'next_number',
              'number': view['nextNumber'] ?? count + 1,
            }),
          )
        else
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(Icons.emoji_events, color: TurmoraColors.yellow, size: 42),
                const SizedBox(height: 8),
                const Text(
                  'Desafio concluído em equipe!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                if (view['isHost'] == true) ...[
                  const SizedBox(height: 12),
                  TurmoraActionButton(
                    label: 'Tentar novamente',
                    icon: Icons.replay,
                    onPressed: () => onAction({'kind': 'jogar_de_novo'}),
                  ),
                ],
              ],
            ),
          ),
        if (view['lastPlayer'] != null) ...[
          const SizedBox(height: 12),
          Text(
            'Último número: ' + (view['lastPlayer'] as String),
            textAlign: TextAlign.center,
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Cada número precisa ser enviado por uma pessoa diferente da anterior. Sem combinar a ordem: só atenção e sintonia.',
          textAlign: TextAlign.center,
          style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }
}

class HistoriaEmCadeiaView extends StatefulWidget {
  const HistoriaEmCadeiaView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<HistoriaEmCadeiaView> createState() => _HistoriaEmCadeiaViewState();
}

class _HistoriaEmCadeiaViewState extends State<HistoriaEmCadeiaView> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final story = _maps(widget.view['story']);
    final finished = widget.view['phase'] == 'finished';
    final yourTurn = widget.view['yourTurn'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'História em Cadeia',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          finished
              ? 'A história ficou pronta.'
              : 'Vez de ' + (widget.view['currentPlayer'] ?? 'um participante').toString() +
                  ' · ' + (widget.view['turn'] ?? 0).toString() +
                  '/' + (widget.view['maxTurns'] ?? 0).toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
        ),
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (story.isEmpty)
                const Text(
                  'Era uma vez...',
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              for (final entry in story)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry['name'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.mint,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry['text'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 17,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (yourTurn && !finished) ...[
          const Text(
            'Continue a história com uma frase ou pequeno trecho. Sua contribuição será exibida para todo mundo.',
            style: TextStyle(color: TurmoraColors.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _textController,
            maxLength: 90,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'O que acontece agora?',
              counterText: '',
            ),
          ),
          const SizedBox(height: 9),
          TurmoraActionButton(
            label: 'Adicionar à história',
            icon: Icons.edit,
            onPressed: () {
              final text = _textController.text.trim();
              if (text.isEmpty) return;
              widget.onAction({'kind': 'story_word', 'text': text});
              _textController.clear();
            },
          ),
        ] else if (!finished)
          const TurmoraPanel(
            child: Text(
              'Aguarde sua vez. Você verá cada contribuição assim que ela for enviada.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
          )
        else
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(Icons.auto_stories, color: TurmoraColors.yellow, size: 40),
                const SizedBox(height: 8),
                const Text(
                  'História concluída!',
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (widget.view['isHost'] == true) ...[
                  const SizedBox(height: 12),
                  TurmoraActionButton(
                    label: 'Criar outra história',
                    icon: Icons.replay,
                    onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

Widget _section(String title, IconData icon, List<Widget> children) {
  return TurmoraPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: TurmoraColors.yellow, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}
