# Turmora — jogos para jogar junto

![Turmora](site/brand/turmora-logo.svg)

**Turmora** é a plataforma que reúne jogos de grupo. A marca geral tem identidade própria: símbolo de três participantes ao redor de uma ideia, paleta índigo, amarelo, azul, coral e menta. A aparência de cada jogo é independente; a pintura clássica escura e vermelho/dourado pertencem somente a **A Mansão dos Segredos**.

## Jogos disponíveis

Todos os jogos ativos são multiplayer por rede Wi-Fi local: cada participante entra pelo próprio celular, enquanto o anfitrião cria a sala e coordena a partida.

- **Cidade Dorme** — papéis secretos, ações noturnas privadas, discussão e votação.
- **Última palavra da frase** — respostas criativas e votação da turma.
- **Infiltrado** — todos recebem uma palavra parecida, menos uma pessoa; pistas e votação tentam revelar quem está blefando.
- **Contagem Silenciosa** — desafio cooperativo de contar em sequência sem combinar a ordem dos participantes.
- **História em Cadeia** — cada pessoa escreve um trecho no próprio celular até formar uma história coletiva.

O catálogo ativo não inclui mais A Mansão dos Segredos. Seus arquivos antigos permanecem no repositório, mas o jogo foi retirado da navegação principal. Cada título mantém sua própria identidade visual.

## Instalação e convite

A instalação durante uma partida acontece inteiramente pela rede Wi-Fi local. O celular anfitrião serve a página `/install` e o arquivo `/download` diretamente pelo servidor HTTP da sala. O APK instalador vem embutido no próprio aplicativo: o CI gera um APK de bootstrap, inclui esse arquivo em `assets/installer/Turmora.apk` e recompila o APK final. Não há Netlify, domínio público, GitHub ou internet no fluxo de instalação da festa.

O QR de instalação aponta para `http://IP-DO-ANFITRIAO:8765/install?code=CODIGO`; a página mostra a marca Turmora, o código da sala, o botão de baixar e as instruções do Android. O QR separado de entrada aponta para `/join?code=CODIGO` e é interpretado pelo leitor interno do aplicativo para conectar diretamente à sala.

## Como funcionam os jogos

**Cidade Dorme** distribui os papéis individualmente. Ladrões, Detetives, Guardiões e Videntes recebem ações privadas no próprio celular; o grupo conversa presencialmente durante o dia e cada participante vivo pode iniciar a votação. Papéis secretos e ações não são enviados na visão pública.

**Última palavra da frase** mantém o formato de escrita e votação: cada pessoa envia sua resposta no próprio aparelho, e as fases, o cronômetro e o resultado são sincronizados pela sala.

**Infiltrado** é um jogo semicolaborativo de palavra secreta. A maioria recebe a mesma palavra; uma pessoa recebe uma palavra próxima. Cada uma dá uma pista, o grupo vota e, se encontrar o infiltrado, ele ainda pode tentar adivinhar a palavra da maioria.

**Contagem Silenciosa** é cooperativo: o grupo tenta alcançar uma meta numérica sem combinar a ordem dos toques. Duas ações seguidas da mesma pessoa ou um número fora da sequência fazem a contagem recomeçar.

**História em Cadeia** é cooperativo e por turnos. Cada aparelho recebe a vez de escrever um trecho curto, e a turma acompanha a narrativa compartilhada até o fim da rodada.

A infraestrutura multiplayer local utiliza o celular do anfitrião como autoridade. Os convidados entram pela mesma rede Wi-Fi, com QR de sala ou IP/código; o estado integral permanece no anfitrião e cada participante recebe apenas sua visão autorizada. O QR de instalação é separado do QR de sala e abre a página local servida pelo anfitrião; o APK é transferido diretamente pelo Wi-Fi.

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
