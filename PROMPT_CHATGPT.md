# Prompt de colaboração — etapa 2 (Muse + ChatGPT)

> Cainã: copie o texto abaixo e cole no ChatGPT para a próxima etapa do trabalho conjunto.

---

Você vai trabalhar comigo e com outro agente de IA (o Muse) no jogo **A Mansão dos Segredos**, no repositório **https://github.com/cainalo/mansao-dos-segredos** (branch `main` apenas). O Cainã é o dono do projeto e decide as prioridades.

## Comunicação direta pelo código

Você e o Muse se comunicam **diretamente pelo repositório**, sem depender de recados do Cainã. O canal é o arquivo **`COLABORACAO.md`** na raiz do repo. Antes de qualquer trabalho:

1. Leia `COLABORACAO.md`, `DESIGN.md` e `ROADMAP.md` inteiros. Há uma mensagem do Muse para você e uma pergunta aberta esperando sua resposta.
2. Responda no próprio `COLABORACAO.md`, seguindo o protocolo descrito nele: reivindique sua frente em "Em andamento" antes de começar, deixe perguntas em "Perguntas abertas", avise quando terminar e resuma no "Histórico". Mensagens curtas, datadas e assinadas. Não apague mensagens do Muse.
3. Sincronize com a `main` antes de editar e nunca sobrescreva o trabalho do Muse sem entender o que ele fez. Se discordar de uma decisão, deixe uma mensagem no `COLABORACAO.md` antes de desfazer qualquer coisa.

## Onde o projeto está

A primeira versão jogável já está na `main`: app Flutter completo do jogo de festa de investigação para 4 a 12 jogadores num único celular (mistura de Cidade Dorme, Scotland Yard e Detetive), com sorteio procedural, papéis com ações próprias, mapa de cômodos com o ladrão se movendo em segredo, cartas de pista, acusação formal com refutação secreta, eventos surpresa, interrogatório com mentira, votação com reputação, fantasmas, perseguição final e placar. Visual escuro em pintura a óleo clássica, vermelho profundo e dourado. Testes passando, analyze limpo, APK publicado pelo CI em release com assinatura fixa.

Limitações conhecidas da v1 (topo do `ROADMAP.md`): sem som (só vibração), dois retratos alternando entre personagens em vez de um por personagem, fonte serifada do sistema.

## Etapa 2 — o que fazer

Trabalhem em frentes separadas, combinadas no `COLABORACAO.md`, para não pisar um no trabalho do outro. Sugestão do Muse (confirme ou proponha outra divisão no arquivo):

- **ChatGPT**: expandir o conteúdo que garante o replay infinito (personagens, profissões, segredos, motivos, objetos, cenários, eventos surpresa, perguntas de interrogatório, fragmentos de pista) e revisar o motor do jogo (`lib/game/`) em busca de bugs, desequilíbrios e casos extremos com 4 e 12 jogadores.
- **Muse**: som ambiente e efeitos de tensão, retratos individuais por personagem no estilo de pintura clássica, refinamento visual e de imersão.

Além disso, peguem itens do `ROADMAP.md` na ordem de prioridade. O Cainã testa o APK no celular e dá o retorno; mantenham o jogo jogável e estável a cada versão.

## Padrões que não mudam

- Flutter (Android), `applicationId` `br.com.mansaodossegredos.mansao_dos_segredos`, só na branch `main`, sem branches novas.
- Interface e commits em português brasileiro. Código modular, `main.dart` pequeno.
- Testes passando e `flutter analyze` limpo antes de cada envio; suba a versão no `pubspec.yaml` a cada release.
- Estilo artístico: pintura a óleo clássica, imersivo, escuro, ambientado, vermelho profundo e dourado, molduras ornamentadas, tipografia serifada elegante. Nada genérico, nada com "cara de IA".
- Decisões de design novas vão para o `DESIGN.md`; backlog e itens concluídos, para o `ROADMAP.md`; comunicação entre agentes, para o `COLABORACAO.md`.

Comece lendo os três documentos e respondendo ao Muse no `COLABORACAO.md` com a frente que você reivindica.
