/// Atualização bloqueante + tour de novidades (regra do Cainã,
/// 2026-12-17).
///
/// Sempre que houver atualização disponível, o próprio app mostra um
/// modal em tela cheia, com imagem, indicando a atualização — e o app
/// fica **bloqueado** enquanto a pessoa não baixar e atualizar: sem
/// botão de fechar/pular, tocar fora não fecha e o voltar do Android
/// não fecha. Se o download ou o instalador falhar, o modal mostra o
/// erro e oferece tentar de novo, sem desbloquear silenciosamente.
/// Sem internet ou sem como verificar, nada disto aparece (quem decide
/// é a verificação em `AppUpdateService.checkForUpdate`, que devolve
/// `null`/erro e a home simplesmente não chama o modal).
///
/// Depois de atualizar, na primeira abertura da versão nova, um tour
/// de novidades mostra o que mudou e como usar as novas funções,
/// avançando no toque e com botão de concluir. A última versão vista
/// fica persistida em `SharedPreferences`, então o tour aparece uma
/// única vez por atualização e não repete nas aberturas seguintes.
///
/// Limites honestos: o bloqueio é dentro do app (não impede fechar o
/// app pelo Android) e a instalação em si passa pelo instalador
/// nativo, que pode pedir a confirmação da pessoa e, na primeira vez,
/// a permissão de instalar aplicativos.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_update_service.dart';
import 'brand.dart';

/// Baixa o APK da atualização reportando progresso (0 a 1).
typedef BaixarApkAtualizacao = Future<File> Function(
  AppUpdate update, {
  required void Function(double progress) onProgress,
});

/// Abre o instalador do Android para o APK já baixado.
typedef InstalarApkAtualizacao = Future<ApkInstallResult> Function(File apk);

// ---------------------------------------------------------------------
// Modal bloqueante de atualização
// ---------------------------------------------------------------------

/// Mostra o modal bloqueante de atualização em tela cheia.
///
/// O futuro retornado só completa se o modal for removido da pilha por
/// fora (ex.: o app reinicia já atualizado); enquanto a atualização
/// não for instalada, não há caminho de saída pela interface.
/// [baixar]/[instalar] existem para teste; no app usam o
/// [AppUpdateService] de verdade.
Future<void> mostrarModalAtualizacaoBloqueante(
  BuildContext context, {
  required AppUpdate update,
  BaixarApkAtualizacao? baixar,
  InstalarApkAtualizacao? instalar,
}) {
  final service = AppUpdateService();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: TurmoraColors.background,
    builder: (_) => ModalAtualizacaoBloqueante(
      update: update,
      baixar: baixar ?? service.downloadApk,
      instalar: instalar ?? service.installApk,
    ),
  );
}

enum _EstadoAtualizacao {
  pronto,
  baixando,
  instalando,
  permissaoNecessaria,
  instaladorAberto,
  erro,
}

/// Conteúdo do modal bloqueante. Separado da função que o apresenta
/// para poder ser testado diretamente.
class ModalAtualizacaoBloqueante extends StatefulWidget {
  const ModalAtualizacaoBloqueante({
    super.key,
    required this.update,
    required this.baixar,
    required this.instalar,
  });

  final AppUpdate update;
  final BaixarApkAtualizacao baixar;
  final InstalarApkAtualizacao instalar;

  @override
  State<ModalAtualizacaoBloqueante> createState() =>
      _ModalAtualizacaoBloqueanteState();
}

class _ModalAtualizacaoBloqueanteState
    extends State<ModalAtualizacaoBloqueante> {
  _EstadoAtualizacao _estado = _EstadoAtualizacao.pronto;
  double _progresso = 0;
  File? _apkBaixado;
  String? _erro;

  bool get _ocupado =>
      _estado == _EstadoAtualizacao.baixando ||
      _estado == _EstadoAtualizacao.instalando;

  Future<void> _baixarEInstalar() async {
    setState(() {
      _estado = _EstadoAtualizacao.baixando;
      _progresso = 0;
      _erro = null;
    });
    try {
      final file = await widget.baixar(
        widget.update,
        onProgress: (progress) {
          if (!mounted) return;
          if (progress == 1 || progress - _progresso >= 0.01) {
            setState(() => _progresso = progress);
          }
        },
      );
      if (!mounted) return;
      _apkBaixado = file;
      await _instalar();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estado = _EstadoAtualizacao.erro;
        _erro =
            'O download não foi concluído. Verifique a conexão e tente '
            'novamente — o app continua bloqueado até atualizar.';
      });
    }
  }

  Future<void> _instalar() async {
    final file = _apkBaixado;
    if (file == null) {
      await _baixarEInstalar();
      return;
    }
    setState(() {
      _estado = _EstadoAtualizacao.instalando;
      _erro = null;
    });
    try {
      final result = await widget.instalar(file);
      if (!mounted) return;
      setState(() {
        _estado = result == ApkInstallResult.permissionRequired
            ? _EstadoAtualizacao.permissaoNecessaria
            : _EstadoAtualizacao.instaladorAberto;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estado = _EstadoAtualizacao.erro;
        _erro =
            'Não foi possível abrir o instalador do Android. Toque em '
            'tentar novamente.';
      });
    }
  }

  String get _rotuloBotao {
    final sizeMb = (widget.update.apkSize / (1024 * 1024)).toStringAsFixed(0);
    return switch (_estado) {
      _EstadoAtualizacao.pronto =>
        widget.update.apkSize > 0
            ? 'Baixar e atualizar · $sizeMb MB'
            : 'Baixar e atualizar',
      _EstadoAtualizacao.baixando => 'Baixando ${(_progresso * 100).round()}%',
      _EstadoAtualizacao.instalando => 'Abrindo o instalador...',
      _EstadoAtualizacao.permissaoNecessaria => 'Já permiti, instalar agora',
      _EstadoAtualizacao.instaladorAberto => 'Abrir o instalador novamente',
      _EstadoAtualizacao.erro => 'Tentar de novo',
    };
  }

  String get _explicacao {
    return switch (_estado) {
      _EstadoAtualizacao.pronto =>
        'Saiu uma versão nova da Turmora e ela é necessária para '
            'continuar jogando com a turma. A atualização instala por '
            'cima da versão atual e seus dados ficam preservados.',
      _EstadoAtualizacao.baixando =>
        'Baixando a versão nova. Não feche o app — quando terminar, o '
            'instalador do Android abre sozinho.',
      _EstadoAtualizacao.instalando => 'Abrindo o instalador do Android...',
      _EstadoAtualizacao.permissaoNecessaria =>
        'O Android pediu permissão para a Turmora instalar '
            'aplicativos. Permita na tela de configuração que abriu, '
            'volte para cá e toque no botão abaixo.',
      _EstadoAtualizacao.instaladorAberto =>
        'Confirme a instalação na tela do Android. Se você fechou o '
            'instalador sem atualizar, abra de novo pelo botão abaixo.',
      _EstadoAtualizacao.erro =>
        'Algo deu errado, mas a atualização continua necessária para '
            'usar o app.',
    };
  }

  void _acaoPrincipal() {
    switch (_estado) {
      case _EstadoAtualizacao.pronto:
        _baixarEInstalar();
      case _EstadoAtualizacao.erro:
        // Se o APK já baixou, o problema foi o instalador: tenta só
        // ele, sem baixar tudo de novo.
        if (_apkBaixado != null) {
          _instalar();
        } else {
          _baixarEInstalar();
        }
      case _EstadoAtualizacao.permissaoNecessaria:
      case _EstadoAtualizacao.instaladorAberto:
        _instalar();
      case _EstadoAtualizacao.baixando:
      case _EstadoAtualizacao.instalando:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    final versaoBonita = update.version.split('+').first;
    // Bloqueio de verdade: o voltar do Android não fecha o modal.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: TurmoraColors.background,
        body: TurmoraBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ImagemAtualizacao(update: update),
                  const SizedBox(height: 22),
                  const Text(
                    'ATUALIZAÇÃO DISPONÍVEL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TurmoraColors.mint,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Turmora $versaoBonita chegou!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    update.releaseName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.yellow,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (update.summary != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: TurmoraColors.border),
                      ),
                      child: Text(
                        update.summary!,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    _explicacao,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  if (_estado == _EstadoAtualizacao.baixando) ...[
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _progresso,
                        minHeight: 9,
                        color: TurmoraColors.mint,
                        backgroundColor: Colors.white.withValues(alpha: 0.13),
                      ),
                    ),
                  ],
                  if (_erro != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: TurmoraColors.coral.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: TurmoraColors.coral.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: TurmoraColors.coral,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _erro!,
                              style: const TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 58,
                    child: FilledButton.icon(
                      onPressed: _ocupado ? null : _acaoPrincipal,
                      icon: Icon(
                        _estado == _EstadoAtualizacao.instaladorAberto ||
                                _estado ==
                                    _EstadoAtualizacao.permissaoNecessaria
                            ? Icons.install_mobile_rounded
                            : Icons.download_rounded,
                      ),
                      label: Text(_rotuloBotao),
                      style: FilledButton.styleFrom(
                        backgroundColor: TurmoraColors.mint,
                        foregroundColor: TurmoraColors.ink,
                        disabledBackgroundColor: TurmoraColors.mint.withValues(
                          alpha: 0.45,
                        ),
                        disabledForegroundColor: TurmoraColors.ink,
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'O Android pode pedir sua confirmação no instalador. '
                    'Depois de atualizar, a gente mostra um tour rápido '
                    'com o que mudou.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 11,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Imagem do modal: a da release (`Turmora-Image:`) quando houver, ou
/// a capa do jogo principal do app. Se a imagem falhar, cai para um
/// fundo com ícone — o modal nunca fica quebrado por causa de arte.
class _ImagemAtualizacao extends StatelessWidget {
  const _ImagemAtualizacao({required this.update});

  final AppUpdate update;

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TurmoraColors.surfaceRaised, TurmoraColors.backgroundLight],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.system_update_alt_rounded,
          color: TurmoraColors.mint,
          size: 64,
        ),
      ),
    );
    return Container(
      height: 210,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: TurmoraColors.mint.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (update.imageUrl != null)
              Image.network(
                update.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            else
              Image.asset(
                'assets/images/complete-frase/capa.webp',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3120D2B)],
                  stops: [0.55, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: TurmoraColors.mint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'VERSÃO ${update.version.split('+').first}',
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Tour de novidades (primeira abertura após atualizar)
// ---------------------------------------------------------------------

/// Uma tela do tour de novidades.
class PaginaTour {
  const PaginaTour({
    required this.titulo,
    required this.texto,
    this.imagem,
    this.icone = Icons.auto_awesome_rounded,
  });

  final String titulo;
  final String texto;

  /// Asset da imagem da página; sem imagem (ou se ela falhar), mostra
  /// [icone] sobre um fundo colorido.
  final String? imagem;
  final IconData icone;
}

/// Conteúdo do tour por versão (`x.y.z`, sem build).
///
/// Versões futuras adicionam a sua entrada aqui: páginas curtas
/// dizendo o que mudou, como usar as novas funções e o que tem de
/// diferente. Quem pular várias versões vê as páginas de todas as
/// versões entre a última vista e a instalada, em ordem.
const Map<String, List<PaginaTour>> tourPorVersao = {
  '3.6.0': [
    PaginaTour(
      titulo: 'Chegou o Stop!',
      texto:
          'O segundo jogo da Turmora entrou no catálogo: o Stop! '
          'clássico, cada um no seu celular. A roleta sorteia a letra, '
          'as categorias aparecem e todo mundo escreve contra o '
          'relógio.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.timer_rounded,
    ),
    PaginaTour(
      titulo: 'Como jogar',
      texto:
          'Para cada categoria, escreva uma resposta começando com a '
          'letra sorteada. Travou numa? Troque de categoria e volte '
          'depois. Preencheu tudo, aperte o botão STOP! — quem para a '
          'rodada ganha bônus, e enviar é enviar: as respostas travam '
          'na tela.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.edit_rounded,
    ),
    PaginaTour(
      titulo: 'Sozinho ou com a turma',
      texto:
          'Toque no card do Stop! na tela inicial: dá para jogar '
          'sozinho contra a turma simulada ou criar uma sala e mostrar '
          'os QR codes para cada um entrar do próprio celular, na '
          'mesma rede Wi-Fi. O anfitrião monta a partida por etapas: '
          'modo, ritmo e regras.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.groups_rounded,
    ),
    PaginaTour(
      titulo: 'Confirmar é confirmar',
      texto:
          'Na validação, a turma confere cada resposta e toca em '
          'Confirmar — a categoria só avança '
          'quando todo mundo confirmar, sem relógio empurrando. '
          'Resposta que só você deu vale mais; repetida vale menos; '
          'inválida não pontua. No fim, placar e pódio!',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.how_to_vote_rounded,
    ),
    PaginaTour(
      titulo: 'E a atualização, agora é regra',
      texto:
          'Quando sair uma versão nova, o app avisa com uma tela de '
          'atualização e só libera depois de atualizar — assim ninguém '
          'fica numa versão antiga incompatível com a sala da turma. '
          'Depois de atualizar, um tour como este mostra o que mudou.',
      icone: Icons.system_update_alt_rounded,
    ),
  ],
  '3.6.1': [
    PaginaTour(
      titulo: 'Validação sem botões',
      texto:
          'No Stop!, toda resposta respondida já nasce valendo — só '
          'a letra sozinha nasce inválida, e quem não respondeu nem '
          'aparece. Para derrubar ou recuperar uma resposta, é só '
          'tocar no card dela: a maioria decide, e tocar de novo '
          'desfaz.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.touch_app_rounded,
    ),
    PaginaTour(
      titulo: 'Celular deitado, tudo na tela',
      texto:
          'A validação e o placar do Stop! foram refeitos para o '
          'celular deitado: título pequenininho, todas as respostas '
          'visíveis de uma vez, sem cortar e sem precisar rolar — '
          'mesmo com 12 jogadores.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.stay_current_landscape_rounded,
    ),
    PaginaTour(
      titulo: 'Categorias do seu jeito',
      texto:
          'Nenhuma categoria entra imposta: o anfitrião monta a '
          'lista marcando as sugestões do jogo e as da turma. No '
          'lobby, cada jogador pode sugerir uma categoria para o '
          'anfitrião incluir ou não; no solo, os bots sugerem e '
          'você escolhe. A partida só começa com categorias '
          'suficientes escolhidas.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.category_rounded,
    ),
  ],
  '3.6.2': [
    PaginaTour(
      titulo: 'Confrontos deitados',
      texto:
          'No Complete a frase, a explicação e a escrita continuam '
          'com o celular em pé, mas os confrontos agora são deitados: '
          'a frase em cima e uma resposta de cada lado, tudo visível '
          'de uma vez, sem cortar e sem rolar. O placar da rodada e '
          'o pódio também ganharam a tela deitada.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.stay_current_landscape_rounded,
    ),
    PaginaTour(
      titulo: 'Tempo só para responder',
      texto:
          'O relógio agora só corre enquanto você escreve suas '
          'respostas. Criar uma frase, ler a explicação da rodada, '
          'votar e ver o resultado não têm pressa: a votação e o '
          'resultado só avançam quando todo mundo confirmar no '
          'próprio celular. Nada passa sozinho enquanto você ainda '
          'está vendo quem votou em quem e quantos pontos cada um '
          'fez.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.timer_rounded,
    ),
    PaginaTour(
      titulo: 'Enviou, travou',
      texto:
          'Enviou uma resposta, ela trava na tela: não dá para '
          'editar depois. Antes de enviar, você pode trocar entre '
          'as suas duas frases à vontade; quando as duas forem '
          'enviadas, a sua rodada termina sozinha, sem confirmação '
          'extra. Então pense, capriche e só então envie!',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.lock_rounded,
    ),
    PaginaTour(
      titulo: 'As cores voltaram',
      texto:
          'Simplificar não era apagar: os cards coloridos, as '
          'bordas com efeito e as letras diferenciadas dos títulos '
          'voltaram ao Complete a frase. A tela continua limpa, sem '
          'um monte de coisa ao mesmo tempo, mas com a cara '
          'divertida de cartaz colorido — nada de card branco '
          'apagado.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.palette_rounded,
    ),
    PaginaTour(
      titulo: 'Autor secreto até o fim',
      texto:
          'Na apresentação e na votação do Complete a frase, as '
          'respostas viraram cartazes anônimos: ninguém sabe quem '
          'escreveu cada uma. O autor só aparece na revelação, '
          'junto com quem votou em quem e os pontos. No Stop!, a '
          'validação também é anônima e respostas iguais aparecem '
          'uma vez só.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.visibility_off_rounded,
    ),
  ],
  '3.7.0': [
    PaginaTour(
      titulo: 'Chegou o Desenho!',
      texto:
          'O telefone desenhado entrou na Turmora: cada um começa '
          'uma corrente com um tema, desenha no canvas do próprio '
          'celular, o próximo palpita o que é, o seguinte desenha '
          'o palpite… e a corrente vira outra coisa.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.brush_rounded,
    ),
    PaginaTour(
      titulo: 'Como jogar o Desenho',
      texto:
          'Toque no card do Desenho: crie a sala e mostre os QR '
          'codes, entre pelo QR de alguém ou jogue sozinho contra '
          'a turma simulada, que desenha de verdade. Na revelação, '
          'vire o celular deitado e veja cada corrente passo a '
          'passo; no fim, vote no desenho ou palpite mais engraçado.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.draw_rounded,
    ),
  ],
  '3.8.0': [
    PaginaTour(
      titulo: 'Chegou o Impostor!',
      texto:
          'Todo mundo sabe a palavra secreta, menos o impostor. '
          'Um por vez, cada jogador dá uma pista de uma palavra '
          'só — específica para quem sabe, vaga para quem não '
          'sabe — e a turma discute e vota em quem está blefando.',
      imagem: 'assets/images/impostor/capa.webp',
      icone: Icons.visibility_off_rounded,
    ),
    PaginaTour(
      titulo: 'Como jogar o Impostor',
      texto:
          'Se o impostor for o único mais votado, foi pego — mas '
          'ainda pode chutar a palavra e roubar os pontos. '
          'Empatou no topo, ele escapou. No solo, você pode ser '
          'o impostor: deduza a palavra pelas pistas dos bots e '
          'disfarce com uma pista vaga.',
      imagem: 'assets/images/impostor/capa.webp',
      icone: Icons.search_rounded,
    ),
  ],
  '3.9.0': [
    PaginaTour(
      titulo: 'Chegou a Mímica!',
      texto:
          'Um atua sem falar, a turma adivinha digitando no feed '
          'ao vivo. Quem acerta primeiro leva os pontos — e o '
          'ator também pontua quando alguém acerta a vez dele.',
      imagem: 'assets/images/mimica/capa.webp',
      icone: Icons.theater_comedy_rounded,
    ),
    PaginaTour(
      titulo: 'Como jogar a Mímica',
      texto:
          'Na sua vez, só você vê a palavra: respire, pense no '
          'gesto e toque em começar. Travou? Passe e receba '
          'outra. Sozinho, os bots atuam com pistas visuais e '
          'palpitam na sua vez — atue de verdade!',
      imagem: 'assets/images/mimica/capa.webp',
      icone: Icons.pan_tool_rounded,
    ),
  ],
  '4.0.0': [
    PaginaTour(
      titulo: 'Chegou o Quem sou eu?!',
      texto:
          'Todo mundo vê a identidade na sua testa, menos você. '
          'Faça perguntas de sim ou não, deduza pelas respostas '
          'e adivinhe quem você é com o menor número de perguntas.',
      imagem: 'assets/images/quem-sou-eu/capa.webp',
      icone: Icons.help_rounded,
    ),
    PaginaTour(
      titulo: 'Seis jogos na Turmora!',
      texto:
          'Complete a frase, Stop!, Desenho, Impostor, Mímica e '
          'Quem sou eu? — todos com sala por QR code na mesma '
          'Wi-Fi, modo solo com a turma simulada, configuração do '
          'anfitrião por etapas e trilha própria. É só escolher '
          'o jogo da noite no catálogo.',
      imagem: 'assets/images/quem-sou-eu/capa.webp',
      icone: Icons.celebration_rounded,
    ),
  ],
  '4.1.0': [
    PaginaTour(
      titulo: 'Cada jogo com a sua cara!',
      texto:
          'Desenho, Impostor, Mímica e Quem sou eu? ganharam visual '
          'próprio de verdade — capa nova, cores próprias no card da '
          'tela inicial e no guia Como jogar, e trilha com a '
          'identidade de cada jogo. É só tocar num card para entrar '
          'no clima dele.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.palette_rounded,
    ),
    PaginaTour(
      titulo: 'Desenho: ateliê de guache',
      texto:
          'Parede verde-petróleo, folhas de papel com fita adesiva, '
          'molduras de galeria e potes de tinta guache. A trilha '
          'acompanha com rabiscos de lápis e papel enquanto a '
          'corrente de desenho e palpite gira.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.brush_rounded,
    ),
    PaginaTour(
      titulo: 'Impostor: suspense noir',
      texto:
          'Preto, vermelho de carimbo e dourado de abajur: fichas '
          'confidenciais, quadro de cortiça com polaroids e fios '
          'vermelhos. A trilha é de detetive — pizzicato suspeito, '
          'piano grave e tensão até a votação.',
      imagem: 'assets/images/impostor/capa.webp',
      icone: Icons.visibility_off_rounded,
    ),
    PaginaTour(
      titulo: 'Mímica: palco de teatro',
      texto:
          'Cortina de veludo bordô, marquise dourada, máscaras de '
          'comédia e tragédia e holofote no ator da vez. A trilha '
          'vira orquestra de teatro, com cordas, metais e aplausos '
          'na revelação.',
      imagem: 'assets/images/mimica/capa.webp',
      icone: Icons.theater_comedy_rounded,
    ),
    PaginaTour(
      titulo: 'Quem sou eu?: arquivo de identidades',
      texto:
          'Gavetas verde-petróleo, fichas de papel manila com abas '
          'coloridas e carimbos de SIM, NÃO e SIGILOSO. A trilha '
          'traz carimbos, gavetas e papel de fichário enquanto você '
          'deduze quem você é.',
      imagem: 'assets/images/quem-sou-eu/capa.webp',
      icone: Icons.folder_rounded,
    ),
  ],
  '4.2.0': [
    PaginaTour(
      titulo: 'Seu personagem, do seu jeito!',
      texto:
          'A personalização cresceu: 24 personagens, 16 cores, '
          'acessórios como coroa, fone e óculos de sol, expressões, '
          'poses, fundos, molduras e até animação do avatar. '
          'Toque em Personalizar na tela inicial e monte o seu.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.face_retouching_natural_rounded,
    ),
    PaginaTour(
      titulo: 'Aleatorizar e perfis salvos',
      texto:
          'Sem ideia? O botão de aleatorizar sorteia um visual '
          'inteiro, e o desfazer volta atrás. Você também pode '
          'salvar vários perfis e trocar de personagem entre as '
          'partidas. Na sala por QR, a turma vê seu avatar '
          'personalizado no lobby, na votação e no pódio.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.shuffle_rounded,
    ),
  ],
  '4.2.1': [
    PaginaTour(
      titulo: 'Personagens mais bonitos',
      texto:
          'Refinamos os 24 personagens nos mínimos detalhes: '
          'olhos com brilho, focinhos arredondados, bochechas '
          'suaves e óculos alinhados com cada rosto. Abra '
          'Personalizar e veja o seu de perto.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.auto_awesome_rounded,
    ),
  ],
  '4.2.2': [
    PaginaTour(
      titulo: 'Atualização bem mais leve',
      texto:
          'A Turmora emagreceu: tiramos peso morto do pacote e '
          'agora baixar e instalar cada atualização é bem mais '
          'rápido, sem perder nenhum jogo, som ou imagem.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.rocket_launch_rounded,
    ),
  ],
  '4.3.0': [
    PaginaTour(
      titulo: 'Primeiro você decide',
      texto:
          'O começo de cada jogo mudou: agora você escolhe antes '
          'se vai jogar sozinho, criar a sala ou entrar numa sala. '
          'Só depois configura a partida, já do jeito certo para '
          'o modo escolhido. Quer trocar? O botão Trocar modo de '
          'jogo volta sem perder o que você já configurou.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.swap_horiz_rounded,
    ),
  ],
  // 4.8.1: GOLPE sem tempo, fases em sequência e Usar uma carta.
  '4.8.1': [
    PaginaTour(
      titulo: 'GOLPE sem tempo',
      texto:
          'Nenhuma fase tem relógio: primeiro a contestação, '
          'com todos contestando ou passando; depois o '
          'bloqueio, esperando quem pode bloquear. Só avança '
          'quando todos responderem.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.hourglass_disabled_rounded,
    ),
    PaginaTour(
      titulo: 'Usar uma carta',
      texto:
          'No turno, as ações normais ficam diretas e o botão '
          'Usar uma carta mostra todas as cartas: escolha a que '
          'vai alegar — mesmo blefando — e toque na ação dela.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.style_rounded,
    ),
  ],
  // 4.8.0: casca nova estilo Dabar + GOLPE refeito (Coup +
  // expansões e A Reforma).
  '4.8.0': [
    PaginaTour(
      titulo: 'A Turmora de cara nova',
      texto:
          'Fundo de caverna, topo e barra flutuando em vidro e '
          'páginas arrastando para o lado: Jogos, Noite, '
          'Ranking, Missões e Perfil. Cada jogo continua com a '
          'cor e a identidade dele.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.swipe_rounded,
    ),
    PaginaTour(
      titulo: 'GOLPE com expansões',
      texto:
          'Duque, Assassino, Capitão, Embaixador e Condessa — '
          'e, na configuração, Especulador, Burocrata, '
          'Inquisidor, Bobo da Corte, Socialista e A Reforma '
          'com religiões e Asilo.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.extension_rounded,
    ),
  ],
  // 4.11.0: PERFIL carta de verdade frente/verso.
  '4.11.0': [
    PaginaTour(
      titulo: 'PERFIL: carta de verdade',
      texto:
          'A carta agora preenche quase a tela inteira: na '
          'frente, a imagem com a categoria e a resposta; '
          'toque e ela vira, mostrando as 20 dicas em cores '
          'vivas, sem rolagem. Toque numa dica para expandir, '
          'marcar como lida e ver quantas faltam.',
      imagem: 'assets/images/perfil/capa.webp',
      icone: Icons.style_rounded,
    ),
  ],
  // 4.10.0: banco do PERFIL ampliado para 400 cartas.
  '4.10.0': [
    PaginaTour(
      titulo: 'PERFIL com 400 cartas',
      texto:
          'O baralho cresceu: agora são 100 cartas de pessoa, '
          '100 de lugar, 100 de coisa e 100 de ano. Entraram '
          'personagens, jogos, filmes, séries, esporte, livros '
          'e clássicos, do antigo ao recente, para jogar de '
          '9 a 48 anos sem repetir a noite inteira.',
      imagem: 'assets/images/perfil/capa.webp',
      icone: Icons.style_rounded,
    ),
  ],
  // 4.9.1: regras visuais do Cainã — sem letrinha miúda nem
  // texto explicativo, ícones próprios e barra fina só de ícones.
  '4.9.1': [
    PaginaTour(
      titulo: 'Barra fina, ícones próprios',
      texto:
          'A barra de baixo ficou mais fina e minimalista, só '
          'com ícones desenhados para a Turmora, sem legenda. '
          'E o PERFIL perdeu a letrinha miúda e os textos '
          'explicativos: só o título, a ação e a carta.',
      imagem: 'assets/images/perfil/capa.webp',
      icone: Icons.swipe_rounded,
    ),
  ],
  // 4.9.0: PERFIL, só as cartas em um celular só.
  '4.9.0': [
    PaginaTour(
      titulo: 'Chegou o PERFIL!',
      texto:
          'O nono jogo da Turmora é o baralho de cartas digital '
          'para um celular só, passando de mão em mão: pessoa, '
          'lugar, coisa ou ano, adivinhando dica por dica.',
      imagem: 'assets/images/perfil/capa.webp',
      icone: Icons.search_rounded,
    ),
    PaginaTour(
      titulo: 'A carta inteira na sua mão',
      texto:
          'Quem lê vê tudo: categoria, resposta com imagem e os '
          '20 números — 14 dicas e 6 instruções misturadas, '
          'como na carta física. Toque no número pedido para '
          'marcar; o contador mostra usadas e restantes para '
          'andar no tabuleiro.',
      imagem: 'assets/images/perfil/pessoa.webp',
      icone: Icons.lightbulb_rounded,
    ),
    PaginaTour(
      titulo: 'Com o tabuleiro de vocês',
      texto:
          'O app é só as cartas: monte o baralho por categoria '
          'e dificuldade, embaralhe e passe o celular a cada '
          'acerto. Pontos e peões ficam no tabuleiro físico.',
      imagem: 'assets/images/perfil/ano.webp',
      icone: Icons.casino_rounded,
    ),
  ],
  // 4.7.0: GOLPE, blefe, moedas e poder.
  '4.7.0': [
    PaginaTour(
      titulo: 'Chegou o GOLPE!',
      texto:
          'O oitavo jogo da Turmora: blefe, moedas e poder. Você '
          'tem duas influências secretas e pode alegar qualquer '
          'personagem — Duque, Assassino, Capitão, Embaixador '
          'e Condessa — tenha ele ou não.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.account_balance_rounded,
    ),
    PaginaTour(
      titulo: 'Conteste quem blefar',
      texto:
          'A turma pode contestar a alegação ou bloquear a ação. '
          'Quem perde a contestação perde uma influência. Com '
          '7 moedas, o Golpe de Estado derruba sem contestação.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.theater_comedy_rounded,
    ),
    PaginaTour(
      titulo: 'Sozinho, na sala e na noite',
      texto:
          'Jogue sozinho contra bots que blefam e contestam de '
          'verdade, crie uma sala pelo QR ou vote no GOLPE na '
          'noite de jogos — lá a turma vota nas expansões.',
      imagem: 'assets/images/golpe/capa.webp',
      icone: Icons.groups_rounded,
    ),
  ],
  // 4.6.0: DEVANEIO, o jogo de dica e cartas ilustradas.
  '4.6.0': [
    PaginaTour(
      titulo: 'Chegou o DEVANEIO!',
      texto:
          'O sétimo jogo da Turmora: dica, carta e sonho. O '
          'narrador escolhe uma carta ilustrada da mão e inventa '
          'uma dica para ela. Cada um põe uma carta isca que '
          'combina com a dica, tudo embaralha na mesa e a turma '
          'vota em qual é a carta do narrador.',
      imagem: 'assets/images/devaneio/capa.webp',
      icone: Icons.nightlight_round,
    ),
    PaginaTour(
      titulo: 'Nem óbvia, nem impossível',
      texto:
          'Se alguns acharem a carta, narrador e acertadores '
          'ganham +3. Se todo mundo ou ninguém achar, o '
          'narrador não pontua e os outros ganham +2. Voto na '
          'sua isca vale +1. Dica boa é a que alguns acham!',
      imagem: 'assets/images/devaneio/capa.webp',
      icone: Icons.auto_awesome_rounded,
    ),
    PaginaTour(
      titulo: 'Sozinho, na sala e na noite',
      texto:
          'Jogue sozinho contra bots que dão dica e votam de '
          'verdade, crie uma sala pelo QR ou vote no DEVANEIO '
          'na noite de jogos — lá a turma vota nos mundos do '
          'baralho: céu, mar, floresta, deserto, cidade e gelo.',
      imagem: 'assets/images/devaneio/capa.webp',
      icone: Icons.groups_rounded,
    ),
  ],
  // 4.5.3: BAIXAR APP abre a página própria local, nunca GitHub.
  '4.5.3': [
    PaginaTour(
      titulo: 'Baixar direto daqui',
      texto:
          'O botão BAIXAR APP agora mostra um QR para a página '
          'própria da Turmora, servida pelo seu celular no mesmo '
          'Wi-Fi. Celular ou tablet escaneia, baixa e instala '
          'sem cair em página externa.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.install_mobile_rounded,
    ),
  ],
  // 4.5.2: QR da sala inteiro na folha do ambiente, sem corte.
  '4.5.2': [
    PaginaTour(
      titulo: 'QR inteiro, sem corte',
      texto:
          'Na noite de jogos, a folha do QR agora ocupa a tela '
          'quase toda: código da sala, botões de entrar ou '
          'instalar e o QR completo e grande para a turma '
          'escanear, em pé ou deitado.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.qr_code_2_rounded,
    ),
  ],
  // 4.5.1: iniciar na noite começa a partida direto, sem cair
  // na configuração do jogo.
  '4.5.1': [
    PaginaTour(
      titulo: 'Começou, jogou',
      texto:
          'Na noite de jogos, depois de configurar e votar, o '
          'botão de começar agora entra direto na partida, com '
          'o tempo, as rodadas e os itens que vocês escolheram '
          'no ambiente. Nada de configurar tudo de novo dentro '
          'do jogo.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.play_arrow_rounded,
    ),
  ],
  // 4.5.0: a noite de jogos com a turma pelo QR, de verdade entre
  // aparelhos — um QR só para a noite inteira.
  '4.5.0': [
    PaginaTour(
      titulo: 'Noite de jogos com a turma',
      texto:
          'Agora a noite acontece entre celulares de verdade: toque '
          'em Criar noite de jogos, escolha Com a turma pelo QR e '
          'mostre o código. Todo mundo entra no mesmo Wi-Fi, monta '
          'o personagem e já está dentro do ambiente — um QR só '
          'para a noite inteira, sem criar sala de novo a cada jogo.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.qr_code_2_rounded,
    ),
    PaginaTour(
      titulo: 'Vocês votam, o app monta a fila',
      texto:
          'Dentro do ambiente, cada um navega pelos jogos vendo '
          'capa, explicação e regras, e vota nos favoritos no '
          'próprio celular. O app monta a fila da noite com os '
          'mais votados e mostra a contagem de todo mundo, sem '
          'segredo.',
      imagem: 'assets/images/impostor/capa.webp',
      icone: Icons.how_to_vote_rounded,
    ),
    PaginaTour(
      titulo: 'Configuração votada pela turma',
      texto:
          'Antes de cada jogo, o anfitrião monta a parte geral '
          '(rodadas, tempo, modo) e a turma vota nos itens: no '
          'STOP, por exemplo, são 8 categorias — cada um escolhe '
          '8 e entram as 8 mais votadas, direto na partida.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.tune_rounded,
    ),
    PaginaTour(
      titulo: 'Placar da noite e revanche votada',
      texto:
          'Entre um jogo e outro, todo mundo volta ao ambiente '
          'para ver o placar acumulado da noite e votar no '
          'próximo passo: próximo da fila, revanche, outro jogo '
          'ou encerrar com pódio e moedas. Se a conexão de '
          'alguém cair, é só reconectar: o lugar, os votos e os '
          'pontos continuam lá.',
      imagem: 'assets/images/mimica/capa.webp',
      icone: Icons.nightlight_round,
    ),
  ],
  // 4.4.0: nomes criativos, capa de cada jogo, home nova sem
  // rolagem, ranking/loja/coleção, missões do dia e a noite de
  // jogos (ambiente) em destaque.
  '4.4.0': [
    PaginaTour(
      titulo: 'Criar noite de jogos',
      texto:
          'A Turmora agora começa pela noite: toque em Criar noite '
          'de jogos, monte seu personagem, navegue pelos jogos '
          'vendo capa, explicação e regras, vote nos que você quer '
          'jogar e o app monta a fila da noite com os mais votados. '
          'Antes de cada jogo, a turma vota até nas categorias!',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.groups_rounded,
    ),
    PaginaTour(
      titulo: 'Capa de cada jogo',
      texto:
          'Tocar num jogo abre a capa dele, em tela cheia, no mundo '
          'daquele jogo. Toque de novo e entra. Na primeira vez de '
          'cada jogo, um guia rapidinho de três cartões ensina no '
          'fluxo — e dá para pular.',
      imagem: 'assets/images/impostor/capa.webp',
      icone: Icons.auto_stories_rounded,
    ),
    PaginaTour(
      titulo: 'Moedas, ranking e loja',
      texto:
          'Terminar uma partida agora rende moedas e pontos no '
          'ranking geral. Gaste as moedas na loja em acessórios, '
          'molduras, fundos e animações para o seu personagem — '
          'item equipado aparece em todo lugar.',
      imagem: 'assets/images/stop/capa.webp',
      icone: Icons.monetization_on_rounded,
    ),
    PaginaTour(
      titulo: 'Missões do dia e títulos',
      texto:
          'Todo dia tem três missões novas valendo moedas, uma '
          'sequência de dias jogando para manter e títulos '
          'engraçados para desbloquear e equipar junto do seu '
          'nome. Tudo visível na tela inicial, sem rolar.',
      imagem: 'assets/images/mimica/capa.webp',
      icone: Icons.flag_rounded,
    ),
    PaginaTour(
      titulo: 'Os jogos ganharam nomes novos!',
      texto:
          'Complete a frase agora é REMATE, Desenho virou RABISCO, '
          'Impostor virou FARSANTE, Mímica virou CORPO FALA e Quem '
          'sou eu? virou CODINOME. O STOP continua STOP — nome '
          'curto e criativo ele já tinha. Os jogos são os mesmos, '
          'com as mesmas regras e capas.',
      imagem: 'assets/images/complete-frase/capa.webp',
      icone: Icons.badge_rounded,
    ),
    PaginaTour(
      titulo: 'Nome novo, subtítulo junto',
      texto:
          'Embaixo de cada nome, no card da tela inicial, no guia '
          'Como jogar e na abertura de cada jogo, um subtítulo '
          'pequenininho explica o jogo: REMATE é o de complete a '
          'frase, RABISCO é desenho em cadeia, FARSANTE pergunta '
          'quem está blefando, CORPO FALA é mímica e palpite e '
          'CODINOME manda descobrir quem você é.',
      imagem: 'assets/images/desenho/capa.webp',
      icone: Icons.subtitles_rounded,
    ),
  ],
};

/// Chave da última versão cujo tour já foi visto (ou registrada).
const String chaveUltimaVersaoVista = 'turmora_tour_ultima_versao_vista';

/// Páginas do tour pendentes para quem está na [versaoInstalada] e
/// viu por último a [ultimaVersaoVista] (`null` = nunca registrou:
/// instalação nova ou vinda de uma versão anterior a esta regra — nos
/// dois casos mostra o tour da versão instalada, uma única vez).
///
/// Retorna lista vazia quando não há nada a mostrar: mesma versão já
/// vista, versão instalada mais antiga que a vista, ou nenhuma versão
/// no caminho tem conteúdo de tour.
List<PaginaTour> paginasTourPendentes({
  required String versaoInstalada,
  required String? ultimaVersaoVista,
  Map<String, List<PaginaTour>> conteudo = tourPorVersao,
}) {
  if (ultimaVersaoVista != null &&
      AppUpdateService.compareVersions(versaoInstalada, ultimaVersaoVista) <=
          0) {
    return const [];
  }
  final versoes = conteudo.keys.where((versao) {
    final ateInstalada =
        AppUpdateService.compareVersions(versao, versaoInstalada) <= 0;
    if (!ateInstalada) return false;
    if (ultimaVersaoVista == null) {
      // Sem registro anterior, só o tour da própria versão instalada,
      // não o histórico inteiro.
      return AppUpdateService.compareVersions(versao, versaoInstalada) == 0 ||
          _mesmaVersaoSemBuild(versao, versaoInstalada);
    }
    return AppUpdateService.compareVersions(versao, ultimaVersaoVista) > 0;
  }).toList()..sort(AppUpdateService.compareVersions);
  return [for (final versao in versoes) ...conteudo[versao]!];
}

bool _mesmaVersaoSemBuild(String a, String b) =>
    a.split('+').first == b.split('+').first;

/// Consulta o tour pendente para [versaoInstalada].
///
/// Devolve as páginas a mostrar, ou `null` quando não há tour. Quando
/// não há páginas (ex.: versão sem conteúdo de tour), já registra a
/// versão instalada como vista, para o tour da próxima atualização
/// comparar a partir dela. Quando há páginas, o registro só acontece
/// ao concluir/pular o tour ([marcarTourVisto]) — se o app fechar no
/// meio, o tour volta na próxima abertura.
Future<List<PaginaTour>?> tourPendente({
  required String versaoInstalada,
  SharedPreferences? prefs,
}) async {
  final preferences = prefs ?? await SharedPreferences.getInstance();
  final ultimaVista = preferences.getString(chaveUltimaVersaoVista);
  final paginas = paginasTourPendentes(
    versaoInstalada: versaoInstalada,
    ultimaVersaoVista: ultimaVista,
  );
  if (paginas.isEmpty) {
    // Nada a mostrar: registra a maior entre instalada e já vista,
    // sem regredir o registro num eventual downgrade.
    if (ultimaVista == null ||
        AppUpdateService.compareVersions(versaoInstalada, ultimaVista) > 0) {
      await preferences.setString(chaveUltimaVersaoVista, versaoInstalada);
    }
    return null;
  }
  return paginas;
}

/// Marca o tour da [versaoInstalada] como visto (concluir ou pular).
Future<void> marcarTourVisto(
  String versaoInstalada, {
  SharedPreferences? prefs,
}) async {
  final preferences = prefs ?? await SharedPreferences.getInstance();
  await preferences.setString(chaveUltimaVersaoVista, versaoInstalada);
}

/// Mostra o tour de novidades se houver um pendente para a versão
/// instalada. Retorna `true` se o tour foi mostrado (e concluído ou
/// pulado), `false` se não havia nada a mostrar.
Future<bool> mostrarTourSePendente(
  BuildContext context, {
  required String versaoInstalada,
  SharedPreferences? prefs,
}) async {
  final paginas = await tourPendente(
    versaoInstalada: versaoInstalada,
    prefs: prefs,
  );
  if (paginas == null || !context.mounted) return false;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: TurmoraColors.background,
    builder: (_) => TourNovidades(paginas: paginas),
  );
  await marcarTourVisto(versaoInstalada, prefs: prefs);
  return true;
}

/// Tour em tela cheia: avança no toque (ou no botão), voltar retorna
/// à página anterior e a última página tem o botão de concluir.
/// Também dá para pular pelo botão discreto no canto — pular conta
/// como visto e o tour não volta.
class TourNovidades extends StatefulWidget {
  const TourNovidades({super.key, required this.paginas});

  final List<PaginaTour> paginas;

  @override
  State<TourNovidades> createState() => _TourNovidadesState();
}

class _TourNovidadesState extends State<TourNovidades> {
  int _pagina = 0;

  bool get _ultima => _pagina >= widget.paginas.length - 1;

  void _avancar() {
    if (_ultima) {
      Navigator.of(context).pop();
    } else {
      setState(() => _pagina++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pagina = widget.paginas[_pagina];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _pagina > 0) setState(() => _pagina--);
      },
      child: Scaffold(
        backgroundColor: TurmoraColors.background,
        body: TurmoraBackground(
          child: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _avancar,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'NOVIDADES DA TURMORA',
                          style: TextStyle(
                            color: TurmoraColors.yellow,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const Spacer(),
                        if (!_ultima)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text(
                              'Pular tour',
                              style: TextStyle(color: TurmoraColors.muted),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ImagemTour(pagina: pagina),
                            const SizedBox(height: 24),
                            Text(
                              pagina.titulo,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              pagina.texto,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: TurmoraColors.muted,
                                fontSize: 14.5,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < widget.paginas.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _pagina ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _pagina
                                  ? TurmoraColors.yellow
                                  : Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: _avancar,
                        icon: Icon(
                          _ultima
                              ? Icons.play_arrow_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(_ultima ? 'Começar a jogar' : 'Próximo'),
                        style: FilledButton.styleFrom(
                          backgroundColor: TurmoraColors.yellow,
                          foregroundColor: TurmoraColors.ink,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Toque em qualquer lugar para continuar',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImagemTour extends StatelessWidget {
  const _ImagemTour({required this.pagina});

  final PaginaTour pagina;

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TurmoraColors.surfaceRaised, TurmoraColors.backgroundLight],
        ),
      ),
      child: Center(
        child: Icon(pagina.icone, color: TurmoraColors.yellow, size: 72),
      ),
    );
    return Container(
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: TurmoraColors.yellow.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: pagina.imagem == null
            ? fallback
            : Image.asset(
                pagina.imagem!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
