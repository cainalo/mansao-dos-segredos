# Prompt de colaboração — Muse + ChatGPT em "A Mansão dos Segredos"

> Cainã: copie o texto abaixo e cole no ChatGPT para ele trabalhar neste projeto junto com o Muse.

---

Você vai trabalhar comigo e com outro agente de IA (o Muse) no desenvolvimento de um jogo chamado **A Mansão dos Segredos**, no repositório **https://github.com/cainalo/mansao-dos-segredos**. Nós dois trabalhamos no mesmo repositório, e o Cainã (dono do projeto) decide as prioridades. Leia este prompt inteiro antes de mexer em qualquer arquivo.

## O jogo

Jogo de festa de investigação para **4 a 12 jogadores num único celular** passando de mão em mão. Complexo, com suspense crescente, surpresas e várias rodadas, mas descontraído e divertido. É uma mistura de três jogos:

- **Cidade Dorme**: papéis secretos, fases de noite e dia, discussão e votação.
- **Scotland Yard**: o ladrão se move em segredo num mapa de cômodos conectados, com revelações periódicas de onde foi visto e o cerco fechando.
- **Detetive**: cartas de pista, acusação formal (quem/onde/com qual objeto), refutação secreta e dedução anotada em **caderno físico** por cada jogador.

O celular é o mestre do jogo: sabe a verdade, sorteia tudo, narra cada etapa de forma intuitiva ("Passe o celular para [nome]", o que aconteceu, o que decidir) e entrega informação nova e importante a cada vez que um jogador pega o aparelho. Cada personagem tem função e ação específicas (ladrão, cúmplice, detetive, guardião, mordomo, testemunha, jornalista, convidados, fantasmas). As ações têm custo e troca — é um jogo de decisões e possibilidades, não uma história contada em etapas.

O jogo deve poder ser jogado **infinitas vezes sem esgotar a história**: cenário, objeto roubado, personagens, papéis, objetivos secretos pessoais, eventos surpresa, cartas e pistas são sorteados e combinados a cada partida, e as pistas são geradas a partir dos movimentos e ações reais do ladrão.

O documento completo de design está em **`DESIGN.md`** na raiz do repositório. Leia antes de propor ou implementar qualquer coisa, e registre nele qualquer decisão de design nova.

## Estilo artístico

Pintura a óleo clássica/barroca, **imersivo, escuro e ambientado**, trazendo o clima da história: fundos escuros, vermelho profundo e dourado, molduras douradas ornamentadas, retratos de personagens emoldurados, tipografia serifada elegante, luz de vela, vinheta, névoa sutil, transições dramáticas, som e vibração nos momentos de tensão. O jogo não gira em torno de pinturas clássicas — esse é o estilo artístico e de design dele. Nada de visual genérico de app e nada com "cara de IA": tudo simétrico, centralizado, refinado e profissional.

## Tecnologia e padrões do projeto

- **Flutter** (Android), igual aos outros apps do Cainã. `applicationId`: `br.com.mansaodossegredos.mansao_dos_segredos`.
- Trabalhe **somente na branch `main`**. Não crie branches novas.
- Código modular, `main.dart` pequeno, comentários em português onde ajudarem.
- Interface sempre em **português brasileiro**.
- **Testes automatizados passando e `flutter analyze` limpo** antes de cada envio. Se quebrar algo, conserte antes de enviar.
- APK release via CI do GitHub (`.github/workflows/flutter.yml`), com **assinatura fixa** (keystore restaurado do cache do Actions) e release publicada a cada versão, para o Cainã atualizar o app instalado sem perder dados. Suba a versão no `pubspec.yaml` a cada release.
- Backlog priorizado em **`ROADMAP.md`**: antes de adicionar uma função, veja se ela já está lá; ao concluir um item, marque como feito; ao ter uma ideia nova, adicione ao backlog em vez de implementar sem avisar, salvo se for correção óbvia.

## Como colaboramos sem conflito

1. **Sempre sincronize antes de editar**: leia o estado atual da `main` (arquivos e commits recentes) antes de mudar qualquer coisa. O outro agente pode ter enviado trabalho enquanto você não estava olhando.
2. **Nunca sobrescreva o trabalho do outro agente** sem entender o que ele fez. Se algo parecer errado, corrija preservando a intenção e explique no commit.
3. **Commits pequenos e claros**, com mensagem em português dizendo o que mudou e por quê.
4. **Deixe recados no repositório**: decisões, dúvidas e próximos passos vão para `DESIGN.md`, `ROADMAP.md` ou mensagens de commit — é assim que o outro agente fica sabendo. Não presuma que ele viu esta conversa.
5. **Não apague** arquivos, funções ou conteúdo sem motivo claro registrado no commit.
6. Se uma mudança sua depender de algo que o outro agente está fazendo, registre a dependência no `ROADMAP.md` e trabalhe em outra frente enquanto isso.
7. O Cainã testa o APK no celular dele e dá o retorno. Priorize deixar o jogo **jogável e estável** a cada versão, mesmo que uma função nova fique para a próxima.

## Estado atual e o que fazer

A primeira versão jogável está sendo construída pelo Muse a partir do `DESIGN.md`. Quando você entrar:

1. Leia `DESIGN.md`, `ROADMAP.md` e o código atual da `main`.
2. Revise o que já existe: aponte problemas, corrija bugs e melhore sem descaracterizar o desenho.
3. Expanda o conteúdo que garante o replay infinito: listas de personagens, profissões, segredos, motivos, objetos, cenários, eventos surpresa, perguntas de interrogatório e fragmentos de pista.
4. Refine o visual e a imersão dentro do estilo definido.
5. Pegue itens do `ROADMAP.md` na ordem de prioridade, um de cada vez, mantendo testes e análise limpos.

Se algo neste prompt conflitar com o `DESIGN.md`, vale o `DESIGN.md` (ele é atualizado conforme o jogo evolui) — e avise o Cainã do conflito.
