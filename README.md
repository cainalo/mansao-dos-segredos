# A Mansão dos Segredos

Jogo de festa de investigação para **4 a 12 jogadores num único celular**,
passando de mão em mão. Uma mistura de **Cidade Dorme** (papéis secretos,
noite e dia, votação), **Scotland Yard** (o ladrão se move em segredo por um
mapa de cômodos e o cerco vai fechando) e **Detetive** (cartas de pista,
acusação quem/onde/com o quê, refutação secreta e anotações no caderno físico).

Visual imersivo em estilo de pintura a óleo clássica: escuro, vermelho
profundo e dourado, molduras ornamentadas e retratos emoldurados.

## Como jogar

Durante uma festa na mansão, um objeto valioso desapareceu. Um dos convidados
é o ladrão — e, em grupos grandes, há um cúmplice que o ajuda sem saber quem
ele é.

1. **Cadastro** — escrevam os nomes (4 a 12) e escolham a duração
   (3, 5 ou 7 noites). Peguem papel e caneta: o caderno físico é parte do jogo.
2. **Revelação secreta** — o celular passa de mão em mão. Cada jogador conhece
   seu personagem, papel secreto, objetivo pessoal e cartas de pista.
   Quem está na sua mão **não** faz parte do trio do crime.
3. **Noite** — cada um lê suas notícias secretas e age conforme o papel:
   - **Detetive**: investiga um jogador (suspeito/inocente; o cúmplice parece
     inocente; não pode repetir o alvo) ou um cômodo (rastros do ladrão).
   - **Guardião**: protege um jogador de ser silenciado.
   - **Mordomo**: vigia um cômodo e descobre quem esteve lá.
   - **Testemunha**: recebe um fragmento de pista verdadeiro a cada noite.
   - **Jornalista**: publica uma carta para todos e ganha pontos.
   - **Cúmplice** (8+ jogadores): uma vez por partida desvia a investigação.
   - **Convidados**: vasculham um cômodo (faz barulho e o ladrão fica
     sabendo), seguem um suspeito (descobrem onde ele esteve, com risco de
     serem silenciados) ou descansam em segurança.
   - **Ladrão**: move-se em segredo pelo mapa (mais longe conforme as noites
     passam), planta pista falsa, silencia um jogador ou rouba outro objeto.
4. **Manhã** — o jogo anuncia o que aconteceu e sorteia um **evento surpresa**
   com efeito real: apagão, carta anônima, passagem secreta, troca de cartas,
   desmaio, tempestade, segundo roubo...
5. **Dia** — discussão com cronômetro, até 2 **interrogatórios** (mentir é
   permitido, mas contradições podem explodir depois), 1 **acusação formal**
   (quem, onde e com qual objeto; quem tiver carta que desmente mostra em
   segredo) e **votação** para expulsar um suspeito. Acusar ou votar errado
   custa reputação, e reputação baixa faz o voto valer menos. Quem é expulso
   vira **fantasma da mansão**: continua jogando, envia dicas anônimas à noite
   e vota com peso menor.
6. **Perseguição final** — se o ladrão sobreviver até o fim da última noite,
   ele foge pelo mapa e os investigadores cercam cômodos para pegá-lo.

**Os investigadores vencem** com a acusação formal exata, expulsando o ladrão
na votação, encurralando-o (dois vasculhando o cômodo dele na mesma noite) ou
cercando-o na perseguição final. **O ladrão vence** escapando.

Cada partida é sorteada do zero — cenário, objeto, personagens, profissões,
segredos, motivos, papéis, objetivos, cartas, eventos e pistas geradas a
partir dos movimentos reais do ladrão. Dá para jogar infinitas vezes sem
repetir a história.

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
