# Turmora — jogos para jogar junto

![Turmora](site/brand/turmora-logo.svg)

**Turmora** é a plataforma que reúne jogos de grupo. A marca geral tem identidade própria: símbolo de três participantes ao redor de uma ideia, paleta índigo, amarelo, azul, coral e menta. A aparência de cada jogo é independente; a pintura clássica escura e vermelho/dourado pertencem somente a **A Mansão dos Segredos**.

## Jogos disponíveis

- **Cidade Dorme** — partida rápida em um único celular, com papéis secretos, ações noturnas, discussão e votação.
- **A Mansão dos Segredos** — investigação com mapa, cartas de pista e dedução; o modo complexo está preparado para partidas em aparelhos separados pela rede Wi-Fi.
- **Complete a frase** — jogo de humor em grupo, com cada participante usando o próprio celular.

A tela inicial da Turmora é um catálogo de jogos, não uma tela do mistério. Cada título mantém seus próprios cenários, paleta, vídeos e ilustrações.

## Instalação e convite

A página própria de instalação fica em `site/instalar/index.html` e é publicada como site estático pelo Netlify (`netlify.toml`). Ela consulta a release mais recente e inicia o download direto do APK; não encaminha o jogador para a página de releases do GitHub.

O QR de instalação exibido pelo anfitrião usa `TURMORA_INSTALL_URL`, injetada no APK pelo build do GitHub Actions. Depois de publicar o site, configure a variável de repositório **TURMORA_INSTALL_URL** com a URL pública HTTPS da página (por exemplo, o endereço do site Netlify seguido de `/instalar/`) e gere uma nova release. Até lá, o QR de instalação fica oculto; o QR de entrada na sala continua usando o endereço local do anfitrião.

## Como funcionam os jogos

**Cidade Dorme** é a partida rápida de um celular: todos recebem um papel secreto, os personagens com ação acordam durante a noite, o grupo discute de dia e vota para eliminar alguém. O motor contempla Ladrão, Detetive, Guardião, Vidente, Caçador e Cidadãos; os detalhes e a distribuição de papéis variam conforme o tamanho do grupo.

**A Mansão dos Segredos** é o jogo de investigação: os participantes procuram o ladrão por meio de mapas, cartas e pistas, com votação, acusação e perseguição. A estética de pintura clássica escura e vermelho/dourado pertence a este jogo, não à marca geral Turmora.

**Complete a frase** é o jogo de humor: cada pessoa recebe uma frase incompleta, escreve uma resposta privada e a turma vota. Usa cartazes tipográficos coloridos, vídeos de transição, revelações e animações próprias.

A infraestrutura multiplayer local utiliza o celular do anfitrião como autoridade. Os convidados entram pela rede Wi-Fi, com QR de sala ou IP/código; o snapshot completo permanece no anfitrião e cada participante recebe apenas sua visão autorizada. O QR de instalação é separado do QR de sala e abre a página pública da Turmora.

## Desenvolvimento

App Flutter (Android), `applicationId`
`br.com.mansaodossegredos.mansao_dos_segredos`, interface em pt-BR.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Estrutura:

- `lib/main.dart` — entrada, retrato e modo imersivo.
- `lib/data/content.dart` — listas de conteúdo procedural.
- `lib/game/models.dart` — papéis, cartas, jogadores, ações.
- `lib/game/engine.dart` — motor do jogo (lógica pura, testável).
- `lib/ui/theme.dart` — tema pintura clássica, molduras e retratos.
- `lib/ui/screens.dart` — fluxo guiado de telas e mapa da mansão.
- `test/engine_test.dart` — testes do motor.

O CI (`.github/workflows/flutter.yml`) roda analyze e testes, builda o APK
release com assinatura fixa (keystore restaurado do cache do Actions, para
atualizações instalarem por cima preservando dados) e publica uma release no
GitHub a cada push na `main`.

Backlog e ideias futuras em [ROADMAP.md](ROADMAP.md).
