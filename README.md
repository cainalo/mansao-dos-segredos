# Turmora — jogos para jogar junto

![Turmora](site/brand/turmora-logo.svg)

**Turmora** reúne jogos de festa para grupos. Cada jogo tem sua própria experiência, mas todos usam a mesma sala: uma pessoa cria a partida e os demais entram pelo código ou QR, cada um no seu celular, pela rede Wi-Fi local.

## Jogos disponíveis

- **Cidade Dorme** — papéis secretos, ações noturnas, conversa e votação. De 4 a 12 participantes; cada pessoa recebe seu papel e toma suas decisões no próprio aparelho.
- **Última palavra da frase** — todos recebem o mesmo começo de frase, escrevem um final inesperado em seus celulares e votam nas respostas mais engraçadas. De 3 a 12 participantes.
- **Sintonia** — jogo cooperativo para exatamente 2 pessoas. Os dois respondem às mesmas perguntas em segredo; cada combinação soma um ponto para a dupla.
- **Duelo de Pistas** — jogo competitivo para exatamente 2 pessoas. Um jogador recebe uma palavra e cria uma pista; o outro tem até três tentativas. Os papéis alternam a cada rodada.

O antigo jogo de investigação **A Mansão dos Segredos** foi retirado do catálogo e não faz parte da experiência atual.

## Jogos em desenvolvimento

Estes protótipos permanecem fora do catálogo enquanto passam por implementação e testes:

- **Infiltrado** — jogo semi-colaborativo de blefe e dedução. Quase todos recebem uma palavra; uma pessoa recebe uma palavra próxima e tenta acompanhar as pistas sem ser descoberta.
- **Contagem Silenciosa** — desafio cooperativo em que o grupo precisa contar em sequência sem combinar a ordem dos participantes.
- **História em Cadeia** — criação colaborativa: cada pessoa acrescenta um trecho e a turma lê a história completa no final.

## Ideias priorizadas para próximas versões

- **Stop** — categorias e letra sorteada, respostas privadas simultâneas, pontuação por respostas válidas e diferentes.
- **Desenho em cadeia** — uma pessoa recebe uma palavra e desenha; a seguinte interpreta o desenho e escreve uma descrição; a próxima desenha essa descrição. A rodada revela a transformação até o final.
- **Sintonize** — jogo semi-cooperativo de pistas: uma pessoa conhece um alvo secreto numa escala, dá uma pista e a equipe tenta posicionar sua resposta o mais perto possível.
- **Quiz em equipes** — perguntas simultâneas nos celulares, equipes combinam respostas e pontuam em conjunto.

As próximas implementações serão avaliadas por clareza das regras, tempo de espera, variedade de decisões e possibilidade de jogar com cada participante em seu próprio telefone.

## Atualizações do aplicativo

A Turmora consulta a release oficial do GitHub ao abrir o catálogo. Quando encontra uma versão mais recente, mostra o número da versão e permite baixar o APK dentro do app. Depois do download, o app abre o instalador do Android; na primeira atualização, o sistema pode pedir autorização para instalar aplicativos desta fonte.

## Salas e conexão

O celular anfitrião coordena a partida. Os convidados entram pela mesma rede Wi-Fi com QR code ou código. O servidor envia a cada aparelho apenas a visão que aquele participante pode ver; papéis, palavras e decisões privadas não são compartilhados indevidamente.

A página de instalação `/install` e o APK `/download` são servidos pelo próprio celular anfitrião. O QR de instalação é separado do QR de entrada `/join`. O download local não depende de Netlify ou de um domínio público.

## Desenvolvimento

App Flutter (Android), `applicationId`
`br.com.mansaodossegredos.mansao_dos_segredos`, interface em português brasileiro.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

O CI executa análise estática e testes, compila o APK Android e publica uma release quando o workflow conclui com sucesso. A chave de assinatura Android precisa permanecer estável entre as versões para permitir atualizações sem remover a instalação anterior.

O backlog técnico e as próximas ideias estão em [ROADMAP.md](ROADMAP.md).
