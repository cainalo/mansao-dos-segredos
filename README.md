# Turmora — para jogar junto

![Turmora](site/brand/turmora-logo.svg)

**Turmora** é um app de jogos de festa para grupos, construído **um jogo
de cada vez** (decisão do Cainã em 2026-12-17). O jogo atual é o
**Complete a frase** — e ele define o padrão de qualidade do app. Novos
jogos só entram depois da aprovação do Cainã, um por vez.

## Complete a frase

De 3 a 12 jogadores, cada um no próprio celular, na mesma rede Wi-Fi.
A partida é um **programa de TV**: cada rodada é um **quadro/desafio
diferente**, anunciado pelo apresentador **Turi**, que guia a turma por
todas as etapas — abertura, escrita, votação, suspense, revelação,
placar e pódio — com vinhetas, cenas, luz de palco, parallax, vídeos de
transição, trilha e efeitos, sempre puláveis, sem travar o fluxo.

Todo mundo recebe o mesmo começo de frase — frases engraçadas e
polêmicas leves, por categoria —, escreve o final mais engraçado contra
o relógio e a turma vota nas respostas anônimas mais engraçadas. O
anfitrião escolhe o **clima da noite** (família, polêmico ou misto), o
número de rodadas e os tempos; cada jogador entra com nome e identidade
própria, que aparecem no lobby, no placar e no pódio. Pontos por voto,
bônus para a resposta mais votada, quadro final valendo o dobro, pódio
com celebração e "jogar de novo" na mesma sala.

Guia visual "Como jogar" na tela inicial, sem precisar decorar manual.

## Salas e conexão

Uma pessoa cria a sala e os demais entram pelo código ou QR, cada um
no seu celular, pela rede Wi-Fi local. O celular anfitrião coordena a
partida e envia a cada aparelho apenas a visão que aquele participante
pode ver; respostas e votos privados não são compartilhados
indevidamente. Quem cai da rede reconecta com o token e volta como o
mesmo jogador, mesmo no meio da partida.

A página de instalação `/install` e o APK `/download` são servidos pelo
próprio celular anfitrião. O QR de instalação é separado do QR de
entrada `/join`. O download local não depende de Netlify ou de um
domínio público.

## Atualizações do aplicativo

A Turmora consulta a release oficial do GitHub ao abrir a tela inicial.
Quando encontra uma versão mais recente, mostra o número da versão e
permite baixar o APK dentro do app. Depois do download, o app abre o
instalador do Android; na primeira atualização, o sistema pode pedir
autorização para instalar aplicativos desta fonte.

## Desenvolvimento

App Flutter (Android), `applicationId`
`br.com.mansaodossegredos.turmora`, interface em português brasileiro.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

O CI executa análise estática e testes, compila o APK Android e publica
uma release quando o workflow conclui com sucesso. A chave de
assinatura Android precisa permanecer estável entre as versões para
permitir atualizações sem remover a instalação anterior.

O antigo catálogo de 25 jogos foi excluído em 2026-12-17; o histórico
do git preserva o que foi removido, e os registros da auditoria estão
em `AUDITORIA_JOGOS.md`, `BALANCEAMENTO.md` e `GUIAS_REVISAO.md`.
