/// Capa de cada jogo da Turmora (pedido do Cainã, 2026-12-19).
///
/// Ao entrar num jogo, a primeira coisa que a pessoa vê é a **capa
/// do jogo** — como capa de jogo mesmo: nome criativo grande, logo/
/// emblema vetorial próprio, subtítulo descritivo pequeno e a arte
/// do mundo daquele jogo ocupando a tela inteira. **Toque em
/// qualquer lugar** e entra na primeira página do jogo; o botão
/// discreto "Como jogar" abre o guia sem entrar.
///
/// Cada capa vive no mundo do seu jogo, tudo desenhado em código
/// (vetor, sem imagem de IA), na paleta da [GuiaIdentidade] que a
/// home e o guia já usam:
///
/// * **REMATE** (complete a frase) — mural de cartazes coloridos e
///   balão de fala com reticências;
/// * **STOP** (categorias com a letra) — cartela pautada, letra
///   sorteada e carimbo octogonal;
/// * **RABISCO** (desenho em cadeia) — folha de ateliê rabiscada,
///   lápis e gotas de guache;
/// * **FARSANTE** (quem está blefando?) — noir: holofote, máscara e
///   carimbo vermelho;
/// * **CORPO FALA** (mímica e palpite) — marquise de teatro com
///   lâmpadas, cortina e silhueta gesticulando;
/// * **CODINOME** (descubra quem você é) — ficha do arquivo de
///   identidades com aba, clipe e carimbo de interrogação.
///
/// Regra das páginas simples (2026-12-19): **sem rolagem vertical
/// em nenhuma tela** — a capa é uma página só, com poucos
/// elementos, e cabe inteira em pé e deitada (deitada vira duas
/// colunas), em telas baixas e com fonte grande do sistema.
///
/// ## Como ligar na abertura de um jogo (integração)
///
/// ```dart
/// // Na home, no toque do card do jogo:
/// abrirJogoComCapa(
///   context,
///   jogo: JogoTurmora.remate,
///   primeiraPagina: (_) => const CompleteFraseSetupScreen(),
/// );
/// ```
///
/// [abrirJogoComCapa] empilha a capa; o toque nela troca a capa
/// pela primeira página (`pushReplacement`), então o voltar da
/// primeira página retorna direto para a home, sem passar pela
/// capa de novo. Sem `onComoJogar`, o botão abre o guia visual do
/// jogo ([showGameGuide]).
///
/// Quem preferir montar a rota na mão usa [CapaJogoScreen]
/// direto, com `onEntrar` decidindo a navegação.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'game_guide.dart';
import 'motion.dart';

/// Os nove jogos da Turmora, na ordem do catálogo da home.
enum JogoTurmora {
  remate,
  stop,
  rabisco,
  farsante,
  corpoFala,
  codinome,
  devaneio,
  golpe,
  perfil;

  /// Guia (nome, subtítulo e identidade) do jogo — fonte única dos
  /// nomes criativos decididos em 2026-12-19.
  GameGuide get guia => switch (this) {
    JogoTurmora.remate => completeFraseGuide,
    JogoTurmora.stop => stopGuide,
    JogoTurmora.rabisco => desenhoGuide,
    JogoTurmora.farsante => impostorGuide,
    JogoTurmora.corpoFala => mimicaGuide,
    JogoTurmora.codinome => quemSouEuGuide,
    JogoTurmora.devaneio => devaneioGuide,
    JogoTurmora.golpe => golpeGuide,
    JogoTurmora.perfil => perfilGuide,
  };

  /// Nome criativo grande da capa (ex.: REMATE).
  String get nome => guia.title;

  /// Subtítulo descritivo pequeno junto do nome.
  String get subtitulo => guia.subtitle;

  /// Slug estável do jogo (o mesmo do guia/sala).
  String get slug => guia.slug;

  /// Frase de capa: uma linha só, o clima do jogo.
  String get chamada => switch (this) {
    JogoTurmora.remate => 'O final mais engraçado vence o confronto.',
    JogoTurmora.stop => 'Preencha tudo antes que alguém grite.',
    JogoTurmora.rabisco => 'A corrente que transforma qualquer desenho.',
    JogoTurmora.farsante => 'Todo mundo sabe a palavra. Menos um.',
    JogoTurmora.corpoFala => 'Sem falar uma palavra, faça a turma adivinhar.',
    JogoTurmora.codinome => 'Todo mundo sabe quem você é. Menos você.',
    JogoTurmora.devaneio => 'Uma dica, um sonho, uma carta escondida.',
    JogoTurmora.golpe => 'Diga quem você é. Se tiver coragem.',
    JogoTurmora.perfil => 'Um celular só. Quem é, onde é, o que é?',
  };

  /// Quantidade de jogadores, como no guia.
  String get jogadores => switch (this) {
    JogoTurmora.remate => '3 a 12 jogadores',
    JogoTurmora.stop => '1 a 12 jogadores',
    JogoTurmora.rabisco => '3 a 12 jogadores',
    JogoTurmora.farsante => '4 a 12 jogadores',
    JogoTurmora.corpoFala => '3 a 12 jogadores',
    JogoTurmora.codinome => '3 a 12 jogadores',
    JogoTurmora.devaneio => '3 a 12 jogadores',
    JogoTurmora.golpe => '3 a 10 jogadores',
    JogoTurmora.perfil => '2 ou mais · 1 celular',
  };

  /// Jogo pelo slug do guia/sala (`complete-a-frase` também vale
  /// para o REMATE); `null` se o slug não for de um dos nove.
  static JogoTurmora? porSlug(String slug) {
    final guia = gameGuideBySlug(slug);
    if (guia == null) return null;
    for (final jogo in values) {
      if (jogo.guia.slug == guia.slug) return jogo;
    }
    return null;
  }
}

/// Abre a capa do [jogo] e, no toque, entra na [primeiraPagina].
///
/// A capa sai da pilha ao entrar (`pushReplacement`): voltar da
/// primeira página vai direto para onde a capa foi aberta (a
/// home). [onComoJogar] substitui o guia padrão do botão discreto.
Future<void> abrirJogoComCapa(
  BuildContext context, {
  required JogoTurmora jogo,
  required WidgetBuilder primeiraPagina,
  VoidCallback? onComoJogar,
}) {
  return Navigator.of(context).push(
    turmoraRoute<void>(
      Builder(
        builder: (capaContext) => CapaJogoScreen(
          jogo: jogo,
          onComoJogar: onComoJogar,
          onEntrar: () => Navigator.of(capaContext)
              .pushReplacement(turmoraRoute<void>(primeiraPagina(capaContext))),
        ),
      ),
    ),
  );
}

/// Capa em tela cheia de um jogo: nome, emblema, subtítulo e arte
/// do mundo do jogo; toque em qualquer lugar para entrar.
///
/// Página simples, sem rolagem: cabe inteira em pé e deitada.
class CapaJogoScreen extends StatelessWidget {
  const CapaJogoScreen({
    super.key,
    required this.jogo,
    required this.onEntrar,
    this.onComoJogar,
    this.onVoltar,
  });

  final JogoTurmora jogo;

  /// Toque na capa (ou no botão Entrar): vai para a primeira
  /// página do jogo.
  final VoidCallback onEntrar;

  /// Botão discreto "Como jogar". Sem ele, abre o guia visual do
  /// jogo por cima da capa.
  final VoidCallback? onComoJogar;

  /// Botão discreto de voltar. Sem ele, volta pela navegação
  /// (se houver para onde voltar).
  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) {
    final identidade = jogo.guia.identidade;
    return Scaffold(
      backgroundColor: identidade.fundo,
      body: Semantics(
        button: true,
        label: 'Entrar no ${jogo.nome}, ${jogo.subtitulo}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onEntrar,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Fundo caverna da casca com véu na cor do jogo e a
              // arte vetorial do mundo dele por cima.
              const TurmoraFundoCaverna(),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      identidade.fundo.withValues(alpha: 0.45),
                      identidade.fundo.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              CustomPaint(painter: _CenaCapaPainter(jogo)),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final deitada =
                        constraints.maxWidth > constraints.maxHeight;
                    return Padding(
                      padding: EdgeInsets.fromLTRB(
                        deitada ? 28 : 22,
                        10,
                        deitada ? 28 : 22,
                        18,
                      ),
                      child: Column(
                        children: [
                          _barraTopo(context),
                          Expanded(
                            child: deitada
                                ? _conteudoDeitado(context, constraints)
                                : _conteudoEmPe(context, constraints),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Voltar discreto · TURMORA APRESENTA · Como jogar discreto.
  Widget _barraTopo(BuildContext context) {
    final identidade = jogo.guia.identidade;
    final podeVoltar = onVoltar != null || Navigator.of(context).canPop();
    return Row(
      children: [
        Expanded(
          child: podeVoltar
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: _BotaoDiscreto(
                    icone: Icons.arrow_back_rounded,
                    rotulo: 'Voltar',
                    identidade: identidade,
                    onTap: onVoltar ?? () => Navigator.of(context).pop(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'TURMORA APRESENTA',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                color: identidade.papel.withValues(alpha: 0.72),
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.6,
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: _BotaoDiscreto(
              icone: Icons.menu_book_rounded,
              rotulo: 'Como jogar',
              identidade: identidade,
              onTap: onComoJogar ?? () => showGameGuide(context, jogo.guia),
            ),
          ),
        ),
      ],
    );
  }

  Widget _conteudoEmPe(BuildContext context, BoxConstraints constraints) {
    // Escala única pela altura: tela baixa encolhe a capa inteira
    // em vez de rolar ou cortar.
    final escala = (constraints.maxHeight / 720).clamp(0.6, 1.12);
    return Column(
      children: [
        const Spacer(flex: 3),
        _emblema(196 * escala),
        SizedBox(height: 22 * escala),
        _nome(62 * escala),
        SizedBox(height: 12 * escala),
        _subtitulo(),
        SizedBox(height: 16 * escala),
        _chamada(),
        SizedBox(height: 14 * escala),
        _chipJogadores(),
        const Spacer(flex: 4),
        _botaoEntrar(),
        const SizedBox(height: 10),
        _dicaToque(),
      ],
    );
  }

  Widget _conteudoDeitado(BuildContext context, BoxConstraints constraints) {
    final escala = (constraints.maxHeight / 400).clamp(0.62, 1.0);
    return Row(
      children: [
        Expanded(flex: 5, child: Center(child: _emblema(230 * escala))),
        Expanded(
          flex: 6,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _nome(54 * escala),
              SizedBox(height: 10 * escala),
              _subtitulo(),
              SizedBox(height: 14 * escala),
              _chamada(),
              SizedBox(height: 12 * escala),
              _chipJogadores(),
              SizedBox(height: 22 * escala),
              _botaoEntrar(),
              const SizedBox(height: 8),
              _dicaToque(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emblema(double tamanho) {
    return TurmoraEntrance(
      child: SizedBox(
        width: tamanho,
        height: tamanho,
        child: CustomPaint(painter: _EmblemaPainter(jogo)),
      ),
    );
  }

  /// Nome criativo grande, na letra do mundo de cada jogo.
  Widget _nome(double tamanho) {
    final identidade = jogo.guia.identidade;
    final base = TextStyle(
      fontSize: tamanho,
      height: 1.02,
      fontWeight: FontWeight.w900,
      color: identidade.papel,
    );
    final Widget texto = switch (jogo) {
      // Cartaz impresso: cada letra numa tinta do mural.
      JogoTurmora.remate => Transform.rotate(
        angle: -0.018,
        child: Text.rich(
          TextSpan(
            children: [
              for (var i = 0; i < jogo.nome.length; i++)
                TextSpan(
                  text: jogo.nome[i],
                  style: TextStyle(color: identidade.acento(i)),
                ),
            ],
          ),
          maxLines: 1,
          textAlign: TextAlign.center,
          style: base.copyWith(
            letterSpacing: 1,
            shadows: [
              Shadow(
                color: identidade.tinta,
                offset: Offset(tamanho * 0.055, tamanho * 0.055),
              ),
            ],
          ),
        ),
      ),
      // Carimbo da cartela: branco com sombra vermelha dura.
      JogoTurmora.stop => Text(
        jogo.nome,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: base.copyWith(
          letterSpacing: tamanho * 0.16,
          shadows: [
            Shadow(
              color: identidade.destaque,
              offset: Offset(tamanho * 0.07, tamanho * 0.07),
            ),
          ],
        ),
      ),
      // Letra de ateliê, serifada e inclinada como assinatura.
      JogoTurmora.rabisco => Transform.rotate(
        angle: -0.02,
        child: Text(
          jogo.nome,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: base.copyWith(
            fontFamily: 'serif',
            fontStyle: FontStyle.italic,
            letterSpacing: 1,
            shadows: [
              Shadow(
                color: identidade.destaque.withValues(alpha: 0.85),
                offset: Offset(tamanho * 0.045, tamanho * 0.045),
              ),
            ],
          ),
        ),
      ),
      // Dossiê noir: máquina de escrever, espaçado, filete vermelho.
      JogoTurmora.farsante => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            jogo.nome,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: base.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              letterSpacing: tamanho * 0.14,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: tamanho * 2.1,
            height: 3,
            color: identidade.destaque,
          ),
        ],
      ),
      // Letreiro de teatro: serifado dourado.
      JogoTurmora.corpoFala => Text(
        jogo.nome,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: base.copyWith(
          fontFamily: 'serif',
          fontFamilyFallback: const ['Georgia', 'Times New Roman'],
          color: identidade.destaqueSecundario,
          letterSpacing: tamanho * 0.04,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.55),
              offset: Offset(0, tamanho * 0.05),
              blurRadius: tamanho * 0.12,
            ),
          ],
        ),
      ),
      // Livro de sonhos: serifado espaçado com brilho de lua.
      JogoTurmora.devaneio => Text(
        jogo.nome,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: base.copyWith(
          fontFamily: 'serif',
          fontFamilyFallback: const ['Georgia', 'Times New Roman'],
          letterSpacing: tamanho * 0.12,
          shadows: [
            Shadow(
              color: identidade.destaque.withValues(alpha: 0.85),
              offset: Offset(0, tamanho * 0.04),
              blurRadius: tamanho * 0.16,
            ),
          ],
        ),
      ),
      // Cédula antiga: serifado dourado espaçado com sombra funda.
      JogoTurmora.golpe => Text(
        jogo.nome,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: base.copyWith(
          fontFamily: 'serif',
          fontFamilyFallback: const ['Georgia', 'Times New Roman'],
          color: identidade.destaque,
          letterSpacing: tamanho * 0.14,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.7),
              offset: Offset(0, tamanho * 0.05),
              blurRadius: tamanho * 0.1,
            ),
          ],
        ),
      ),
      // Dossiê confidencial: serifado kraft com carimbo vermelho.
      JogoTurmora.perfil => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            jogo.nome,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: base.copyWith(
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              letterSpacing: tamanho * 0.18,
              shadows: [
                Shadow(
                  color: identidade.destaqueSecundario,
                  offset: Offset(tamanho * 0.05, tamanho * 0.05),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: tamanho * 2.4,
            height: 3,
            color: identidade.destaqueSecundario,
          ),
        ],
      ),
      // Ficha do arquivo: carimbo espaçado sobre o verde-gaveta.
      JogoTurmora.codinome => Text(
        jogo.nome,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: base.copyWith(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
          letterSpacing: tamanho * 0.1,
          shadows: [
            Shadow(
              color: identidade.destaque,
              offset: Offset(tamanho * 0.05, tamanho * 0.05),
            ),
          ],
        ),
      ),
    };
    // Nome nunca corta: encolhe para caber na largura da página.
    return TurmoraEntrance(
      index: 1,
      child: FittedBox(fit: BoxFit.scaleDown, child: texto),
    );
  }

  Widget _subtitulo() {
    final identidade = jogo.guia.identidade;
    return TurmoraEntrance(
      index: 2,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: identidade.destaque,
            borderRadius: BorderRadius.circular(99),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                offset: const Offset(0, 3),
                blurRadius: 8,
              ),
            ],
          ),
          child: Text(
            jogo.subtitulo,
            maxLines: 1,
            style: TextStyle(
              color: identidade.destaque.computeLuminance() > 0.32
                  ? identidade.tinta
                  : Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _chamada() {
    final identidade = jogo.guia.identidade;
    return TurmoraEntrance(
      index: 3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Text(
          jogo.chamada,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            color: identidade.papel.withValues(alpha: 0.92),
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
      ),
    );
  }

  Widget _chipJogadores() {
    final identidade = jogo.guia.identidade;
    return TurmoraEntrance(
      index: 4,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_rounded,
              size: 16,
              color: identidade.papel.withValues(alpha: 0.75),
            ),
            const SizedBox(width: 6),
            Text(
              jogo == JogoTurmora.perfil
                  ? '${jogo.jogadores} · passando de mão em mão'
                  : '${jogo.jogadores} · cada um no seu celular',
              maxLines: 1,
              style: TextStyle(
                color: identidade.papel.withValues(alpha: 0.75),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botaoEntrar() {
    final identidade = jogo.guia.identidade;
    return TurmoraEntrance(
      index: 5,
      child: _PulsoEntrar(identidade: identidade, onTap: onEntrar),
    );
  }

  Widget _dicaToque() {
    final identidade = jogo.guia.identidade;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'toque em qualquer lugar para entrar',
        maxLines: 1,
        style: TextStyle(
          color: identidade.papel.withValues(alpha: 0.55),
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// Botão pequeno e discreto da barra do topo da capa.
class _BotaoDiscreto extends StatelessWidget {
  const _BotaoDiscreto({
    required this.icone,
    required this.rotulo,
    required this.identidade,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final GuiaIdentidade identidade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: rotulo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: identidade.papel.withValues(alpha: 0.28)),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 15, color: identidade.papel),
                const SizedBox(width: 5),
                Text(
                  rotulo,
                  maxLines: 1,
                  style: TextStyle(
                    color: identidade.papel,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão Entrar da capa, com pulso suave (respeita reduzir
/// movimento do sistema).
class _PulsoEntrar extends StatefulWidget {
  const _PulsoEntrar({required this.identidade, required this.onTap});

  final GuiaIdentidade identidade;
  final VoidCallback onTap;

  @override
  State<_PulsoEntrar> createState() => _PulsoEntrarState();
}

class _PulsoEntrarState extends State<_PulsoEntrar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final identidade = widget.identidade;
    final corBotao = identidade.destaqueSecundario;
    return Semantics(
      button: true,
      label: 'Entrar',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final pulso = Curves.easeInOut.transform(_controller.value);
            return Transform.scale(
              scale: 1 + pulso * 0.035,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 34,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: corBotao,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: corBotao.withValues(alpha: 0.45 + pulso * 0.3),
                      blurRadius: 18 + pulso * 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 22,
                      color: corBotao.computeLuminance() > 0.32
                          ? identidade.tinta
                          : Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Entrar',
                      style: TextStyle(
                        color: corBotao.computeLuminance() > 0.32
                            ? identidade.tinta
                            : Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Arte vetorial da capa: cena de fundo + emblema, por jogo.
// ---------------------------------------------------------------------------

void _texto(
  Canvas canvas,
  String texto, {
  required Offset centro,
  required double tamanho,
  required Color cor,
  FontWeight peso = FontWeight.w900,
  String? familia,
  double espacamento = 0,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(
        color: cor,
        fontSize: tamanho,
        fontWeight: peso,
        fontFamily: familia ?? 'Roboto',
        letterSpacing: espacamento,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, centro - Offset(painter.width / 2, painter.height / 2));
}

Paint _tinta(Color cor, [double alpha = 1]) =>
    Paint()..color = cor.withValues(alpha: alpha);

Paint _traco(Color cor, double largura, [double alpha = 1]) => Paint()
  ..color = cor.withValues(alpha: alpha)
  ..style = PaintingStyle.stroke
  ..strokeWidth = largura
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Fundo em tela cheia do mundo de cada jogo.
/// Arte vetorial do mundo de um jogo, para reusar fora da capa
/// (card da home, topo do guia) sem imagem de IA — o REMATE usa
/// esta arte de mural no lugar da imagem antiga.
class ArteCapaJogo extends StatelessWidget {
  const ArteCapaJogo({super.key, required this.jogo});

  final JogoTurmora jogo;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _CenaCapaPainter(jogo), size: Size.infinite);
}

class _CenaCapaPainter extends CustomPainter {
  const _CenaCapaPainter(this.jogo);

  final JogoTurmora jogo;

  @override
  void paint(Canvas canvas, Size size) {
    final id = jogo.guia.identidade;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [id.fundoClaro, id.fundo],
        ).createShader(rect),
    );
    // Vinheta suave nas bordas, para o centro mandar na capa.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.15),
          radius: 1.05,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.42)],
          stops: const [0.55, 1],
        ).createShader(rect),
    );
    switch (jogo) {
      case JogoTurmora.remate:
        _cenaRemate(canvas, size, id);
      case JogoTurmora.stop:
        _cenaStop(canvas, size, id);
      case JogoTurmora.rabisco:
        _cenaRabisco(canvas, size, id);
      case JogoTurmora.farsante:
        _cenaFarsante(canvas, size, id);
      case JogoTurmora.corpoFala:
        _cenaCorpoFala(canvas, size, id);
      case JogoTurmora.codinome:
        _cenaCodinome(canvas, size, id);
      case JogoTurmora.devaneio:
        _cenaDevaneio(canvas, size, id);
      case JogoTurmora.golpe:
        _cenaGolpe(canvas, size, id);
      case JogoTurmora.perfil:
        _cenaPerfil(canvas, size, id);
    }
  }

  /// Quadro de investigação: fichas kraft ligadas por fio
  /// vermelho com pinos, sobre o azul tinta do dossiê.
  void _cenaPerfil(Canvas canvas, Size size, GuiaIdentidade id) {
    final random = math.Random(53);
    // Fichas de papel espalhadas.
    for (var i = 0; i < 14; i++) {
      final cx = random.nextDouble() * size.width;
      final cy = random.nextDouble() * size.height;
      final w = 60 + random.nextDouble() * 90;
      final h = w * 1.35;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate((random.nextDouble() - 0.5) * 0.5);
      final ficha = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        const Radius.circular(6),
      );
      canvas.drawRRect(ficha, _tinta(id.papel, 0.16));
      canvas.drawRRect(ficha, _traco(id.acento(3), 1.6, 0.5));
      for (var linha = 0; linha < 4; linha++) {
        final y = -h / 2 + 16 + linha * (h / 5);
        canvas.drawLine(
          Offset(-w / 2 + 10, y),
          Offset(w / 2 - 10 - random.nextDouble() * 22, y),
          _traco(id.papel, 2, 0.28),
        );
      }
      canvas.restore();
    }
    // Fio vermelho ligando pinos.
    final pinos = [
      Offset(size.width * 0.14, size.height * 0.2),
      Offset(size.width * 0.52, size.height * 0.1),
      Offset(size.width * 0.86, size.height * 0.3),
      Offset(size.width * 0.34, size.height * 0.82),
      Offset(size.width * 0.76, size.height * 0.9),
    ];
    for (var i = 0; i < pinos.length - 1; i++) {
      canvas.drawLine(
        pinos[i],
        pinos[i + 1],
        _traco(id.destaqueSecundario, 2, 0.75),
      );
    }
    for (final pino in pinos) {
      canvas.drawCircle(pino, 6, _tinta(id.destaqueSecundario));
      canvas.drawCircle(pino, 6, _traco(id.destaque, 1.6));
    }
  }

  /// Cofre de palácio: arcos de vitral, poeira dourada e a porta
  /// redonda enorme atrás da mesa.
  void _cenaGolpe(Canvas canvas, Size size, GuiaIdentidade id) {
    final random = math.Random(41);
    for (var i = 0; i < 90; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        0.8 + random.nextDouble() * 1.8,
        _tinta(id.destaque, 0.35),
      );
    }
    final centro = Offset(size.width * 0.5, size.height * 0.42);
    final raio = size.width * 0.34;
    canvas.drawCircle(centro, raio, _tinta(id.fundoClaro, 0.55));
    canvas.drawCircle(centro, raio, _traco(id.destaque, 5));
    canvas.drawCircle(centro, raio * 0.78, _traco(id.destaque, 2.5));
    for (var i = 0; i < 12; i++) {
      final angulo = i * math.pi / 6;
      canvas.drawLine(
        centro + Offset(math.cos(angulo), math.sin(angulo)) * raio * 0.82,
        centro + Offset(math.cos(angulo), math.sin(angulo)) * raio * 0.96,
        _traco(id.destaque, 4),
      );
    }
    canvas.drawCircle(centro, raio * 0.2, _tinta(id.destaque, 0.85));
  }

  /// Arquipélago de sonhos: estrelas, lua crescente e ilhas
  /// flutuantes com cachoeira nas bordas.
  void _cenaDevaneio(Canvas canvas, Size size, GuiaIdentidade id) {
    final random = math.Random(23);
    for (var i = 0; i < 110; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.85,
        ),
        0.8 + random.nextDouble() * 1.7,
        _tinta(id.papel, 0.55),
      );
    }
    final lua = Offset(size.width * 0.87, size.height * 0.12);
    canvas.drawCircle(lua, 40, _tinta(id.destaque, 0.22));
    canvas.drawCircle(lua, 28, _tinta(id.destaque));
    canvas.drawCircle(lua + const Offset(13, -7), 23, _tinta(id.fundoClaro));
    for (final (x, y, largura) in [
      (0.07, 0.3, 64.0),
      (0.95, 0.52, 52.0),
      (0.1, 0.8, 44.0),
      (0.92, 0.88, 58.0),
    ]) {
      final topo = Offset(size.width * x, size.height * y);
      final caminho = Path()
        ..moveTo(topo.dx - largura / 2, topo.dy)
        ..quadraticBezierTo(
          topo.dx,
          topo.dy - 13,
          topo.dx + largura / 2,
          topo.dy,
        )
        ..lineTo(topo.dx + largura * 0.15, topo.dy + largura * 0.75)
        ..lineTo(topo.dx - largura * 0.12, topo.dy + largura * 0.5)
        ..close();
      canvas.drawPath(caminho, _tinta(id.acento(3), 0.5));
      canvas.drawOval(
        Rect.fromCenter(
          center: topo + const Offset(0, -2),
          width: largura,
          height: 13,
        ),
        _tinta(const Color(0xFF248A56), 0.55),
      );
      canvas.drawLine(
        topo + const Offset(0, 4),
        topo + Offset(0, largura * 1.2),
        _traco(id.acento(2), 3.5, 0.45),
      );
    }
  }

  /// Mural: cartazes inclinados nas bordas + confete de papel.
  void _cenaRemate(Canvas canvas, Size size, GuiaIdentidade id) {
    final cartazes = <(Offset, double, int)>[
      (Offset(size.width * 0.06, size.height * 0.16), -0.16, 0),
      (Offset(size.width * 0.94, size.height * 0.12), 0.14, 1),
      (Offset(size.width * 0.02, size.height * 0.62), 0.1, 2),
      (Offset(size.width * 0.98, size.height * 0.58), -0.12, 3),
      (Offset(size.width * 0.12, size.height * 0.92), 0.08, 4),
      (Offset(size.width * 0.9, size.height * 0.94), -0.07, 5),
    ];
    for (final (centro, giro, acento) in cartazes) {
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(giro);
      final cartaz = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 92, height: 122),
        const Radius.circular(8),
      );
      canvas.drawRRect(cartaz, _tinta(id.acento(acento), 0.34));
      canvas.drawRRect(cartaz, _traco(id.papel, 2.5, 0.35));
      for (var linha = 0; linha < 3; linha++) {
        canvas.drawLine(
          Offset(-32, -34 + linha * 22),
          Offset(32 - linha * 12, -34 + linha * 22),
          _traco(id.papel, 5, 0.4),
        );
      }
      canvas.restore();
    }
    final random = math.Random(7);
    for (var i = 0; i < 46; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(random.nextDouble() * math.pi);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 9, height: 4),
        _tinta(id.acento(i), 0.5),
      );
      canvas.restore();
    }
  }

  /// Cartela: pauta e colunas desvanecendo no fundo.
  void _cenaStop(Canvas canvas, Size size, GuiaIdentidade id) {
    for (var y = 56.0; y < size.height; y += 56) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        _traco(id.papel, 1.4, 0.13),
      );
    }
    for (var x = 64.0; x < size.width; x += 64) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        _traco(id.papel, 1.4, 0.09),
      );
    }
    // Letras sorteadas flutuando nas bordas.
    const letras = ['A', 'M', 'P', 'S', 'C', 'B'];
    final posicoes = [
      Offset(size.width * 0.1, size.height * 0.2),
      Offset(size.width * 0.9, size.height * 0.16),
      Offset(size.width * 0.06, size.height * 0.52),
      Offset(size.width * 0.94, size.height * 0.48),
      Offset(size.width * 0.14, size.height * 0.86),
      Offset(size.width * 0.88, size.height * 0.9),
    ];
    for (var i = 0; i < letras.length; i++) {
      canvas.drawCircle(posicoes[i], 25, _tinta(id.acento(i), 0.32));
      canvas.drawCircle(posicoes[i], 25, _traco(id.papel, 2, 0.35));
      _texto(
        canvas,
        letras[i],
        centro: posicoes[i],
        tamanho: 26,
        cor: id.papel.withValues(alpha: 0.75),
      );
    }
  }

  /// Ateliê: respingos de guache e traços soltos nas bordas.
  void _cenaRabisco(Canvas canvas, Size size, GuiaIdentidade id) {
    final random = math.Random(11);
    for (var i = 0; i < 26; i++) {
      final centro = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      canvas.drawCircle(
        centro,
        3 + random.nextDouble() * 9,
        _tinta(id.acento(i), 0.4),
      );
    }
    // Rabiscos de margem: espirais e zigue-zagues.
    for (final (origem, acento) in [
      (Offset(size.width * 0.08, size.height * 0.18), 0),
      (Offset(size.width * 0.92, size.height * 0.3), 1),
      (Offset(size.width * 0.1, size.height * 0.78), 2),
      (Offset(size.width * 0.9, size.height * 0.82), 4),
    ]) {
      final espiral = Path();
      for (var t = 0.0; t <= math.pi * 5; t += 0.25) {
        final r = 3 + t * 2.4;
        final ponto = origem + Offset(math.cos(t) * r, math.sin(t) * r);
        if (t == 0) {
          espiral.moveTo(ponto.dx, ponto.dy);
        } else {
          espiral.lineTo(ponto.dx, ponto.dy);
        }
      }
      canvas.drawPath(espiral, _traco(id.acento(acento), 3.5, 0.65));
    }
  }

  /// Noir: persianas de luz e fumaça baixa.
  void _cenaFarsante(Canvas canvas, Size size, GuiaIdentidade id) {
    for (var i = 0; i < 7; i++) {
      final y = size.height * 0.06 + i * size.height * 0.075;
      final faixa = Path()
        ..moveTo(0, y)
        ..lineTo(size.width, y - size.height * 0.045)
        ..lineTo(size.width, y - size.height * 0.045 + 16)
        ..lineTo(0, y + 16)
        ..close();
      canvas.drawPath(faixa, _tinta(id.destaqueSecundario, 0.07));
    }
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        Offset(size.width * (0.12 + i * 0.19), size.height * 1.02),
        size.width * 0.24,
        _tinta(id.papel, 0.05),
      );
    }
  }

  /// Teatro: cortinas laterais com dobras e fileira de lâmpadas.
  void _cenaCorpoFala(Canvas canvas, Size size, GuiaIdentidade id) {
    for (final lado in [0, 1]) {
      final largura = size.width * 0.16;
      final x0 = lado == 0 ? 0.0 : size.width - largura;
      for (var dobra = 0; dobra < 4; dobra++) {
        final x = x0 + largura * dobra / 4;
        final caminho = Path()
          ..moveTo(x, 0)
          ..quadraticBezierTo(
            x + largura / 8,
            size.height * 0.45,
            x + (lado == 0 ? -6 : 6),
            size.height,
          )
          ..lineTo(x + largura / 4, size.height)
          ..quadraticBezierTo(
            x + largura / 4 + largura / 8,
            size.height * 0.45,
            x + largura / 4,
            0,
          )
          ..close();
        canvas.drawPath(
          caminho,
          _tinta(
            dobra.isEven ? id.destaque : id.fundo,
            dobra.isEven ? 0.5 : 0.65,
          ),
        );
      }
    }
  }

  /// Arquivo: gavetas do fichário desvanecendo no fundo.
  void _cenaCodinome(Canvas canvas, Size size, GuiaIdentidade id) {
    final larguraGaveta = size.width * 0.42;
    for (var linha = 0; linha < 6; linha++) {
      for (var coluna = 0; coluna < 3; coluna++) {
        final rect = Rect.fromLTWH(
          coluna * (larguraGaveta + 14) - 30,
          40 + linha * (size.height / 5.4),
          larguraGaveta,
          size.height / 6.4,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          _traco(id.papel, 1.6, 0.14),
        );
        // Puxador e porta-etiqueta da gaveta.
        final centro = rect.center;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: centro, width: 74, height: 22),
            const Radius.circular(5),
          ),
          _traco(id.destaqueSecundario, 1.6, 0.22),
        );
        canvas.drawLine(
          Offset(centro.dx - 24, centro.dy),
          Offset(centro.dx + 24, centro.dy),
          _traco(id.papel, 3, 0.2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CenaCapaPainter oldDelegate) => oldDelegate.jogo != jogo;
}

/// Emblema/logo vetorial de cada jogo, desenhado no quadrado dado.
class _EmblemaPainter extends CustomPainter {
  const _EmblemaPainter(this.jogo);

  final JogoTurmora jogo;

  @override
  void paint(Canvas canvas, Size size) {
    final id = jogo.guia.identidade;
    // Halo atrás do emblema, na cor-assinatura do jogo.
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            id.destaque.withValues(alpha: 0.34),
            id.destaque.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    switch (jogo) {
      case JogoTurmora.remate:
        _emblemaRemate(canvas, size, id);
      case JogoTurmora.stop:
        _emblemaStop(canvas, size, id);
      case JogoTurmora.rabisco:
        _emblemaRabisco(canvas, size, id);
      case JogoTurmora.farsante:
        _emblemaFarsante(canvas, size, id);
      case JogoTurmora.corpoFala:
        _emblemaCorpoFala(canvas, size, id);
      case JogoTurmora.codinome:
        _emblemaCodinome(canvas, size, id);
      case JogoTurmora.devaneio:
        _emblemaDevaneio(canvas, size, id);
      case JogoTurmora.golpe:
        _emblemaGolpe(canvas, size, id);
      case JogoTurmora.perfil:
        _emblemaPerfil(canvas, size, id);
    }
  }

  /// Ficha do dossiê com silhueta, lupa e carimbo.
  void _emblemaPerfil(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.06);
    final ficha = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 118 * u, height: 158 * u),
      Radius.circular(10 * u),
    );
    canvas.drawRRect(ficha.shift(Offset(6 * u, 7 * u)), _tinta(id.tinta));
    canvas.drawRRect(ficha, _tinta(id.papel));
    canvas.drawRRect(ficha, _traco(id.tinta, 4 * u));
    // Foto da silhueta misteriosa.
    final foto = Rect.fromCenter(
      center: Offset(0, -34 * u),
      width: 78 * u,
      height: 72 * u,
    );
    canvas.drawRect(foto, _tinta(id.fundoClaro));
    canvas.drawCircle(Offset(0, -48 * u), 15 * u, _tinta(id.tinta));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -14 * u),
        width: 52 * u,
        height: 34 * u,
      ),
      _tinta(id.tinta),
    );
    // Linhas da ficha.
    for (var i = 0; i < 3; i++) {
      final y = 22 * u + i * 17 * u;
      canvas.drawLine(
        Offset(-44 * u, y),
        Offset((44 - i * 13) * u, y),
        _traco(id.acento(3), 4 * u),
      );
    }
    canvas.restore();
    // Lupa sobre a ficha.
    final lente = c + Offset(52 * u, 34 * u);
    canvas.drawLine(
      lente + Offset(24 * u, 24 * u),
      lente + Offset(52 * u, 52 * u),
      _traco(id.tinta, 13 * u),
    );
    canvas.drawCircle(lente, 34 * u, _tinta(id.destaque, 0.28));
    canvas.drawCircle(lente, 34 * u, _traco(id.destaque, 6 * u));
    // Carimbo vermelho girado.
    canvas.save();
    canvas.translate(c.dx - 46 * u, c.dy + 58 * u);
    canvas.rotate(-0.22);
    final carimbo = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 74 * u, height: 30 * u),
      Radius.circular(6 * u),
    );
    canvas.drawRRect(carimbo, _traco(id.destaqueSecundario, 4 * u));
    canvas.drawCircle(
      Offset.zero,
      8 * u,
      _traco(id.destaqueSecundario, 3.4 * u),
    );
    canvas.restore();
  }

  /// Duas cédulas de influência e a moeda do golpe.
  void _emblemaGolpe(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    for (final (deslocamento, giro) in [
      (Offset(-40 * u, 18 * u), -0.2),
      (Offset(40 * u, 18 * u), 0.2),
    ]) {
      canvas.save();
      canvas.translate(c.dx + deslocamento.dx, c.dy + deslocamento.dy);
      canvas.rotate(giro);
      final carta = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 88 * u, height: 124 * u),
        Radius.circular(9 * u),
      );
      canvas.drawRRect(carta.shift(Offset(5 * u, 6 * u)), _tinta(id.tinta));
      canvas.drawRRect(carta, _tinta(id.papel));
      canvas.drawRRect(carta, _traco(id.destaque, 4 * u));
      canvas.drawCircle(Offset.zero, 24 * u, _traco(id.fundoClaro, 3 * u));
      canvas.drawCircle(Offset.zero, 10 * u, _tinta(id.destaque));
      canvas.restore();
    }
    final moeda = c + Offset(0, -62 * u);
    canvas.drawCircle(moeda, 30 * u, _tinta(id.destaque));
    canvas.drawCircle(moeda, 30 * u, _traco(id.tinta, 3 * u));
    canvas.drawCircle(moeda, 21 * u, _traco(id.tinta, 2 * u));
  }

  /// Cartas de sonho em leque sob a lua crescente.
  void _emblemaDevaneio(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    for (final (deslocamento, giro, acento) in [
      (Offset(-42 * u, 22 * u), -0.24, 2),
      (Offset(42 * u, 22 * u), 0.24, 1),
      (Offset(0, 8 * u), 0.0, 0),
    ]) {
      canvas.save();
      canvas.translate(c.dx + deslocamento.dx, c.dy + deslocamento.dy);
      canvas.rotate(giro);
      final carta = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 92 * u, height: 128 * u),
        Radius.circular(10 * u),
      );
      canvas.drawRRect(carta.shift(Offset(5 * u, 6 * u)), _tinta(id.tinta));
      canvas.drawRRect(carta, _tinta(id.acento(acento)));
      canvas.drawRRect(carta, _traco(id.tinta, 4 * u));
      final ilha = Path()
        ..moveTo(-30 * u, 8 * u)
        ..lineTo(-4 * u, 8 * u)
        ..lineTo(4 * u, 46 * u)
        ..lineTo(-14 * u, 26 * u)
        ..close();
      canvas.drawPath(ilha, _tinta(id.tinta, 0.8));
      final ilhaClara = Path()
        ..moveTo(-4 * u, 8 * u)
        ..lineTo(30 * u, 8 * u)
        ..lineTo(14 * u, 28 * u)
        ..lineTo(4 * u, 46 * u)
        ..close();
      canvas.drawPath(ilhaClara, _tinta(id.tinta, 0.45));
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, 6 * u),
          width: 64 * u,
          height: 13 * u,
        ),
        _tinta(const Color(0xFF248A56)),
      );
      canvas.drawCircle(Offset(18 * u, -38 * u), 13 * u, _tinta(id.papel));
      canvas.drawCircle(
        Offset(24 * u, -42 * u),
        11 * u,
        _tinta(id.acento(acento)),
      );
      canvas.restore();
    }
    final lua = c + Offset(0, -78 * u);
    canvas.drawCircle(lua, 26 * u, _tinta(id.destaque));
    canvas.drawCircle(lua + Offset(11 * u, -6 * u), 21 * u, _tinta(id.fundo));
  }

  /// Balão de fala de cartaz com "...!" sobre cartazes do mural.
  void _emblemaRemate(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    for (final (deslocamento, giro, acento) in [
      (Offset(-38 * u, 16 * u), -0.22, 0),
      (Offset(40 * u, 10 * u), 0.2, 1),
    ]) {
      canvas.save();
      canvas.translate(c.dx + deslocamento.dx, c.dy + deslocamento.dy);
      canvas.rotate(giro);
      final cartaz = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 96 * u, height: 128 * u),
        Radius.circular(9 * u),
      );
      canvas.drawRRect(cartaz, _tinta(id.acento(acento)));
      canvas.drawRRect(cartaz, _traco(id.tinta, 4 * u));
      canvas.restore();
    }
    // Balão principal.
    final balao = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, -14 * u),
        width: 158 * u,
        height: 104 * u,
      ),
      Radius.circular(26 * u),
    );
    canvas.drawRRect(
      balao.shift(Offset(6 * u, 7 * u)),
      _tinta(id.destaqueSecundario),
    );
    canvas.drawRRect(balao, _tinta(id.papel));
    canvas.drawRRect(balao, _traco(id.tinta, 5 * u));
    // Rabicho do balão.
    final rabicho = Path()
      ..moveTo(c.dx - 34 * u, c.dy + 34 * u)
      ..lineTo(c.dx - 52 * u, c.dy + 72 * u)
      ..lineTo(c.dx - 4 * u, c.dy + 38 * u)
      ..close();
    canvas.drawPath(rabicho, _tinta(id.papel));
    canvas.drawPath(rabicho, _traco(id.tinta, 5 * u));
    // Reticências coloridas + exclamação: o remate esperando.
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        c + Offset((-44 + i * 30) * u, -8 * u),
        9 * u,
        _tinta(id.acento(i)),
      );
    }
    _texto(
      canvas,
      '!',
      centro: c + Offset(52 * u, -16 * u),
      tamanho: 64 * u,
      cor: id.destaqueSecundario,
    );
  }

  /// Cartela com a letra sorteada e o carimbo octogonal.
  void _emblemaStop(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.05);
    final cartela = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 148 * u, height: 168 * u),
      Radius.circular(12 * u),
    );
    canvas.drawRRect(cartela.shift(Offset(7 * u, 8 * u)), _tinta(id.destaque));
    canvas.drawRRect(cartela, _tinta(id.papel));
    canvas.drawRRect(cartela, _traco(id.tinta, 4.5 * u));
    // Cabeçalho da cartela com a letra.
    canvas.drawCircle(Offset(0, -52 * u), 27 * u, _tinta(id.destaque));
    canvas.drawCircle(Offset(0, -52 * u), 27 * u, _traco(id.tinta, 4 * u));
    _texto(
      canvas,
      'A',
      centro: Offset(0, -52 * u),
      tamanho: 36 * u,
      cor: Colors.white,
    );
    // Linhas das categorias, uma preenchida.
    const preenchidas = ['Arara', 'Aracaju', 'Arroz'];
    for (var i = 0; i < 4; i++) {
      final y = (-8 + i * 26) * u;
      canvas.drawLine(
        Offset(-58 * u, y + 9 * u),
        Offset(58 * u, y + 9 * u),
        _traco(id.tinta, 2.2 * u, 0.35),
      );
      if (i < preenchidas.length) {
        _texto(
          canvas,
          preenchidas[i],
          centro: Offset(-30 * u, y - 2 * u),
          tamanho: 17 * u,
          cor: id.tinta.withValues(alpha: 0.85),
          peso: FontWeight.w700,
          familia: 'serif',
        );
        final check = Path()
          ..moveTo(40 * u, y - 2 * u)
          ..lineTo(46 * u, y + 4 * u)
          ..lineTo(57 * u, y - 9 * u);
        canvas.drawPath(check, _traco(id.acento(2), 4.5 * u));
      }
    }
    canvas.restore();
    // Carimbo octogonal no canto da cartela.
    canvas.save();
    canvas.translate(c.dx + 58 * u, c.dy + 62 * u);
    canvas.rotate(0.18);
    final octogono = Path();
    for (var i = 0; i < 8; i++) {
      final angulo = math.pi / 8 + i * math.pi / 4;
      final ponto = Offset(math.cos(angulo), math.sin(angulo)) * 40 * u;
      if (i == 0) {
        octogono.moveTo(ponto.dx, ponto.dy);
      } else {
        octogono.lineTo(ponto.dx, ponto.dy);
      }
    }
    octogono.close();
    canvas.drawPath(octogono, _tinta(id.destaque));
    canvas.drawPath(octogono, _traco(Colors.white, 4 * u));
    _texto(
      canvas,
      'STOP',
      centro: Offset.zero,
      tamanho: 17 * u,
      cor: Colors.white,
      espacamento: 1,
    );
    canvas.restore();
  }

  /// Folha de ateliê rabiscada com lápis e guaches.
  void _emblemaRabisco(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    canvas.save();
    canvas.translate(c.dx - 8 * u, c.dy);
    canvas.rotate(-0.07);
    final folha = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 138 * u, height: 168 * u),
      Radius.circular(6 * u),
    );
    canvas.drawRRect(folha.shift(Offset(7 * u, 8 * u)), _tinta(id.destaque));
    canvas.drawRRect(folha, _tinta(id.papel));
    canvas.drawRRect(folha, _traco(id.tinta, 4 * u));
    // Rabisco: casinha, sol e grama num traço só.
    final traco = _traco(id.tinta, 4.5 * u);
    final casa = Path()
      ..moveTo(-42 * u, 44 * u)
      ..lineTo(-42 * u, -6 * u)
      ..lineTo(0, -42 * u)
      ..lineTo(42 * u, -6 * u)
      ..lineTo(42 * u, 44 * u)
      ..moveTo(-14 * u, 44 * u)
      ..lineTo(-14 * u, 12 * u)
      ..lineTo(14 * u, 12 * u)
      ..lineTo(14 * u, 44 * u);
    canvas.drawPath(casa, traco);
    canvas.drawCircle(
      Offset(42 * u, -52 * u),
      13 * u,
      _traco(id.acento(1), 4.5 * u),
    );
    for (var i = 0; i < 8; i++) {
      final angulo = i * math.pi / 4;
      canvas.drawLine(
        Offset(42 * u, -52 * u) +
            Offset(math.cos(angulo), math.sin(angulo)) * 18 * u,
        Offset(42 * u, -52 * u) +
            Offset(math.cos(angulo), math.sin(angulo)) * 25 * u,
        _traco(id.acento(1), 4 * u),
      );
    }
    final grama = Path()..moveTo(-56 * u, 58 * u);
    for (var x = -56.0; x < 56; x += 14) {
      grama.lineTo((x + 7) * u, 46 * u);
      grama.lineTo((x + 14) * u, 58 * u);
    }
    canvas.drawPath(grama, _traco(id.acento(5), 4 * u));
    // Assinatura rabiscada.
    final assinatura = Path()
      ..moveTo(-48 * u, -64 * u)
      ..quadraticBezierTo(-30 * u, -78 * u, -16 * u, -64 * u)
      ..quadraticBezierTo(-4 * u, -52 * u, 12 * u, -66 * u);
    canvas.drawPath(assinatura, _traco(id.acento(0), 4 * u));
    canvas.restore();
    // Lápis diagonal sobre a folha.
    canvas.save();
    canvas.translate(c.dx + 52 * u, c.dy + 34 * u);
    canvas.rotate(0.72);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -18 * u),
          width: 22 * u,
          height: 104 * u,
        ),
        Radius.circular(4 * u),
      ),
      _tinta(id.destaqueSecundario),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(0, -66 * u),
        width: 22 * u,
        height: 14 * u,
      ),
      _tinta(id.acento(4)),
    );
    final ponta = Path()
      ..moveTo(-11 * u, 34 * u)
      ..lineTo(11 * u, 34 * u)
      ..lineTo(0, 62 * u)
      ..close();
    canvas.drawPath(ponta, _tinta(const Color(0xFFF2C894)));
    canvas.drawPath(ponta, _traco(id.tinta, 3 * u));
    final grafite = Path()
      ..moveTo(-4.5 * u, 50 * u)
      ..lineTo(4.5 * u, 50 * u)
      ..lineTo(0, 62 * u)
      ..close();
    canvas.drawPath(grafite, _tinta(id.tinta));
    canvas.restore();
    // Gotas de guache.
    for (final (posicao, raio, acento) in [
      (Offset(-72 * u, -64 * u), 11.0, 0),
      (Offset(76 * u, -58 * u), 9.0, 2),
      (Offset(-78 * u, 66 * u), 8.0, 4),
    ]) {
      canvas.drawCircle(c + posicao, raio * u, _tinta(id.acento(acento)));
    }
  }

  /// Máscara sob o holofote, com carimbo de interrogação.
  void _emblemaFarsante(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    // Cone do holofote.
    final cone = Path()
      ..moveTo(c.dx, c.dy - 96 * u)
      ..lineTo(c.dx - 78 * u, c.dy + 84 * u)
      ..lineTo(c.dx + 78 * u, c.dy + 84 * u)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            id.destaqueSecundario.withValues(alpha: 0.4),
            id.destaqueSecundario.withValues(alpha: 0.04),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      c + Offset(0, -98 * u),
      6 * u,
      _tinta(id.destaqueSecundario, 0.9),
    );
    // Chapéu de detetive.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, -38 * u),
          width: 142 * u,
          height: 16 * u,
        ),
        Radius.circular(8 * u),
      ),
      _tinta(id.acento(3)),
    );
    final copa = Path()
      ..moveTo(c.dx - 44 * u, c.dy - 40 * u)
      ..quadraticBezierTo(c.dx - 40 * u, c.dy - 84 * u, c.dx, c.dy - 86 * u)
      ..quadraticBezierTo(
        c.dx + 40 * u,
        c.dy - 84 * u,
        c.dx + 44 * u,
        c.dy - 40 * u,
      )
      ..close();
    canvas.drawPath(copa, _tinta(id.acento(3)));
    canvas.drawRect(
      Rect.fromCenter(
        center: c + Offset(0, -48 * u),
        width: 86 * u,
        height: 12 * u,
      ),
      _tinta(id.destaque),
    );
    // Máscara creme.
    final mascara = Path()
      ..moveTo(c.dx - 56 * u, c.dy - 22 * u)
      ..quadraticBezierTo(c.dx, c.dy - 40 * u, c.dx + 56 * u, c.dy - 22 * u)
      ..quadraticBezierTo(c.dx + 58 * u, c.dy + 34 * u, c.dx, c.dy + 66 * u)
      ..quadraticBezierTo(
        c.dx - 58 * u,
        c.dy + 34 * u,
        c.dx - 56 * u,
        c.dy - 22 * u,
      )
      ..close();
    canvas.drawPath(mascara, _tinta(id.papel));
    canvas.drawPath(mascara, _traco(id.tinta, 4 * u));
    // Olhos vazados, um piscando de blefe.
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-24 * u, 2 * u),
        width: 26 * u,
        height: 13 * u,
      ),
      _tinta(id.tinta),
    );
    canvas.drawLine(
      c + Offset(12 * u, 2 * u),
      c + Offset(37 * u, 2 * u),
      _traco(id.tinta, 6 * u),
    );
    // Sorriso de quem está blefando.
    final sorriso = Path()
      ..moveTo(c.dx - 22 * u, c.dy + 34 * u)
      ..quadraticBezierTo(
        c.dx + 6 * u,
        c.dy + 48 * u,
        c.dx + 30 * u,
        c.dy + 28 * u,
      );
    canvas.drawPath(sorriso, _traco(id.destaque, 5.5 * u));
    // Carimbo vermelho com interrogação.
    canvas.save();
    canvas.translate(c.dx + 66 * u, c.dy + 58 * u);
    canvas.rotate(0.24);
    canvas.drawCircle(Offset.zero, 27 * u, _traco(id.destaque, 4.5 * u, 0.92));
    _texto(
      canvas,
      '?',
      centro: Offset.zero,
      tamanho: 36 * u,
      cor: id.destaque.withValues(alpha: 0.95),
      familia: 'monospace',
    );
    canvas.restore();
  }

  /// Silhueta gesticulando sob o arco da marquise.
  void _emblemaCorpoFala(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    // Arco da marquise com lâmpadas.
    final arco = Rect.fromCenter(
      center: c + Offset(0, 18 * u),
      width: 176 * u,
      height: 196 * u,
    );
    canvas.drawArc(
      arco,
      math.pi,
      math.pi,
      false,
      _traco(id.destaqueSecundario, 5 * u),
    );
    for (var i = 0; i <= 10; i++) {
      final angulo = math.pi + i * math.pi / 10;
      final ponto =
          arco.center +
          Offset(
            math.cos(angulo) * arco.width / 2,
            math.sin(angulo) * arco.height / 2,
          );
      canvas.drawCircle(ponto, 11 * u, _tinta(id.destaqueSecundario, 0.3));
      canvas.drawCircle(ponto, 5 * u, _tinta(id.destaqueSecundario));
    }
    // Palco.
    canvas.drawLine(
      c + Offset(-80 * u, 82 * u),
      c + Offset(80 * u, 82 * u),
      _traco(id.destaqueSecundario, 5 * u),
    );
    // Silhueta: cabeça, tronco e braços em gesto grande.
    final silhueta = _tinta(id.papel);
    canvas.drawCircle(c + Offset(0, -34 * u), 17 * u, silhueta);
    final corpo = Path()
      ..moveTo(c.dx - 13 * u, c.dy - 14 * u)
      ..quadraticBezierTo(c.dx, c.dy - 20 * u, c.dx + 13 * u, c.dy - 14 * u)
      ..lineTo(c.dx + 17 * u, c.dy + 44 * u)
      ..lineTo(c.dx + 34 * u, c.dy + 80 * u)
      ..lineTo(c.dx + 16 * u, c.dy + 80 * u)
      ..lineTo(c.dx + 2 * u, c.dy + 52 * u)
      ..lineTo(c.dx - 14 * u, c.dy + 80 * u)
      ..lineTo(c.dx - 32 * u, c.dy + 80 * u)
      ..lineTo(c.dx - 17 * u, c.dy + 44 * u)
      ..close();
    canvas.drawPath(corpo, silhueta);
    // Braços: um para o alto, outro apontando — mímica clássica.
    canvas.drawLine(
      c + Offset(10 * u, -8 * u),
      c + Offset(52 * u, -52 * u),
      _traco(id.papel, 13 * u),
    );
    canvas.drawCircle(c + Offset(54 * u, -55 * u), 8 * u, silhueta);
    canvas.drawLine(
      c + Offset(-10 * u, -8 * u),
      c + Offset(-54 * u, 16 * u),
      _traco(id.papel, 13 * u),
    );
    canvas.drawCircle(c + Offset(-57 * u, 18 * u), 8 * u, silhueta);
    // Faixa dourada no tronco, como figurino.
    canvas.drawLine(
      c + Offset(-15 * u, 18 * u),
      c + Offset(15 * u, 30 * u),
      _traco(id.destaque, 9 * u),
    );
  }

  /// Ficha do arquivo de identidades com aba, clipe e carimbo.
  void _emblemaCodinome(Canvas canvas, Size size, GuiaIdentidade id) {
    final c = size.center(Offset.zero);
    final u = size.width / 200;
    // Ficha de trás, desalinhada.
    canvas.save();
    canvas.translate(c.dx + 16 * u, c.dy + 6 * u);
    canvas.rotate(0.09);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 132 * u, height: 164 * u),
        Radius.circular(8 * u),
      ),
      _tinta(id.acento(3), 0.55),
    );
    canvas.restore();
    canvas.save();
    canvas.translate(c.dx - 6 * u, c.dy);
    canvas.rotate(-0.04);
    // Aba da ficha.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-66 * u, -110 * u, 62 * u, 30 * u),
        Radius.circular(7 * u),
      ),
      _tinta(id.destaqueSecundario),
    );
    _texto(
      canvas,
      'Nº ?',
      centro: Offset(-35 * u, -97 * u),
      tamanho: 16 * u,
      cor: id.tinta,
      familia: 'monospace',
    );
    final ficha = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 142 * u, height: 168 * u),
      Radius.circular(9 * u),
    );
    canvas.drawRRect(ficha.shift(Offset(7 * u, 8 * u)), _tinta(id.destaque));
    canvas.drawRRect(ficha, _tinta(id.papel));
    canvas.drawRRect(ficha, _traco(id.tinta, 4 * u));
    // Foto da identidade: silhueta sem rosto.
    final foto = RRect.fromRectAndRadius(
      Rect.fromLTWH(-56 * u, -66 * u, 52 * u, 64 * u),
      Radius.circular(6 * u),
    );
    canvas.drawRRect(foto, _tinta(id.acento(1), 0.4));
    canvas.drawRRect(foto, _traco(id.tinta, 3.5 * u));
    canvas.drawCircle(Offset(-30 * u, -42 * u), 13 * u, _tinta(id.tinta, 0.8));
    final ombros = Path()
      ..moveTo(-52 * u, -4 * u)
      ..quadraticBezierTo(-30 * u, -26 * u, -8 * u, -4 * u)
      ..close();
    canvas.drawPath(ombros, _tinta(id.tinta, 0.8));
    _texto(
      canvas,
      '?',
      centro: Offset(-30 * u, -44 * u),
      tamanho: 24 * u,
      cor: id.papel,
      familia: 'monospace',
    );
    // Linhas da ficha ao lado da foto e abaixo.
    for (var i = 0; i < 3; i++) {
      final y = (-54 + i * 24) * u;
      canvas.drawLine(
        Offset(8 * u, y),
        Offset((58 - i * 14) * u, y),
        _traco(id.tinta, 5 * u, 0.45),
      );
    }
    for (var i = 0; i < 2; i++) {
      final y = (22 + i * 26) * u;
      canvas.drawLine(
        Offset(-56 * u, y),
        Offset((56 - i * 22) * u, y),
        _traco(id.tinta, 5 * u, 0.35),
      );
    }
    canvas.restore();
    // Clipe de papel no topo.
    canvas.save();
    canvas.translate(c.dx + 44 * u, c.dy - 78 * u);
    canvas.rotate(0.3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 20 * u, height: 46 * u),
        Radius.circular(10 * u),
      ),
      _traco(id.destaqueSecundario, 5 * u),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, 4 * u), width: 9 * u, height: 32 * u),
        Radius.circular(5 * u),
      ),
      _traco(id.destaqueSecundario, 4 * u),
    );
    canvas.restore();
    // Carimbo da interrogação no canto.
    canvas.save();
    canvas.translate(c.dx + 62 * u, c.dy + 64 * u);
    canvas.rotate(-0.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 58 * u, height: 58 * u),
        Radius.circular(9 * u),
      ),
      _traco(id.acento(2), 4.5 * u, 0.92),
    );
    _texto(
      canvas,
      '?',
      centro: Offset.zero,
      tamanho: 40 * u,
      cor: id.acento(2).withValues(alpha: 0.95),
      familia: 'monospace',
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EmblemaPainter oldDelegate) => oldDelegate.jogo != jogo;
}
