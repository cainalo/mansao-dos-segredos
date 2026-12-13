# ROADMAP — A Mansão dos Segredos

Backlog compartilhado entre Cainã, Muse e ChatGPT. A prioridade é manter uma versão jogável e estável; cada item deve ser concluído e validado antes de avançar para o próximo. Antes de começar uma tarefa, confira novamente a `main` e este arquivo para evitar duplicar trabalho já enviado.

## Estado inicial auditado

- Auditoria em **13/12/2026**: a branch `main` contém `README.md`, `DESIGN.md` e `PROMPT_CHATGPT.md`.
- Último commit consultado: `f27c4599360fac4a5a8e0ba4355cb07dddc7402c` — “Documento de design do jogo e prompt de colaboração Muse + ChatGPT”.
- Ainda não foram encontrados na `main`: `pubspec.yaml`, `lib/main.dart`, testes Flutter ou `.github/workflows/flutter.yml`. O arquivo `ROADMAP.md` também não existia antes desta primeira organização.
- A primeira versão jogável mencionada no prompt está em desenvolvimento pelo Muse, mas ainda não aparece no histórico remoto consultado. **Não iniciar uma segunda implementação paralela**: quando a base do Muse chegar à `main`, revisar o que já foi feito e adaptar este backlog ao código real.

## P0 — Integrar e estabilizar a primeira versão

- [ ] Integrar a primeira base Flutter enviada pelo Muse, preservando sua arquitetura e decisões já implementadas.
- [ ] Conferir a estrutura Android e validar o `applicationId` `br.com.mansaodossegredos.mansao_dos_segredos`.
- [ ] Fazer uma auditoria funcional e técnica da base integrada; registrar bugs reproduzíveis e corrigir os bloqueadores de compilação ou de início de partida.
- [ ] Garantir que o fluxo mínimo possa ser jogado no mesmo celular, passando o aparelho entre 4 e 12 participantes, sem revelar informações privadas na tela errada.
- [ ] Configurar testes automatizados para as regras centrais e manter `flutter test` e `flutter analyze` sem falhas antes de cada envio.

## P1 — Consolidar o ciclo principal de investigação

- [ ] Validar o cadastro de 4 a 12 jogadores e a seleção da duração da partida.
- [ ] Validar o sorteio de cenário, objeto roubado, personagens, papéis, objetivos secretos, cartas e solução verdadeira, sem distribuir aos jogadores as cartas que compõem a solução.
- [ ] Validar mapas com 9 a 12 cômodos conectados e movimentação secreta do ladrão pelas conexões existentes.
- [ ] Completar as telas de passagem do celular e as revelações privadas da preparação e de cada noite.
- [ ] Implementar/validar ações específicas dos papéis, seus custos, limites, riscos e efeitos persistentes.
- [ ] Gerar pistas a partir dos movimentos e das ações efetivamente ocorridos, mantendo coerência temporal e espacial.
- [ ] Completar a fase diurna: discussão, interrogatório, acusação formal, refutação secreta, votação e consequências de reputação.
- [ ] Completar expulsão e participação dos fantasmas, perseguição final, condições de vitória, pontuação e revelação da partida.
- [ ] Validar o reinício com novo sorteio completo, sem reaproveitar acidentalmente estado ou informações da partida anterior.

## P2 — Ampliar o replay procedural

- [ ] Ampliar e diversificar o catálogo de personagens, profissões, segredos cotidianos e motivos.
- [ ] Ampliar cenários da mansão, objetos roubáveis e conjuntos de cômodos/mapas.
- [ ] Ampliar objetivos secretos pessoais e eventos surpresa com efeitos mecânicos verificáveis.
- [ ] Ampliar perguntas de interrogatório, respostas possíveis e registro de contradições.
- [ ] Ampliar fragmentos de pista verdadeiros e falsos, garantindo que sejam derivados dos eventos da partida e não contradigam a solução sem uma causa definida.
- [ ] Verificar variedade e equilíbrio das combinações para diferentes tamanhos de grupo e durações.

## P3 — Refinar apresentação e imersão

- [ ] Aplicar de forma consistente a direção de arte barroca definida em `DESIGN.md`: fundos escuros, vermelho profundo, dourado, molduras ornamentadas, tipografia serifada e luz de vela.
- [ ] Refinar hierarquia, simetria, centralização, legibilidade e adaptação a telas Android, sem aparência genérica de aplicativo.
- [ ] Criar/organizar retratos e elementos visuais dos personagens sem transformar o jogo numa galeria de pinturas.
- [ ] Adicionar transições dramáticas, efeitos sonoros e vibração em momentos de tensão, com opção de respeitar as configurações do aparelho.

## P4 — Distribuição Android confiável

- [ ] Criar/validar `.github/workflows/flutter.yml` para executar testes/análise e gerar APK release.
- [ ] Configurar assinatura estável com keystore recuperado de forma segura pelo cache/secrets do GitHub Actions, sem versionar credenciais.
- [ ] Publicar uma release identificável a cada versão e incrementar a versão em `pubspec.yaml`.
- [ ] Confirmar que uma atualização instala por cima da versão anterior, preservando os dados locais.

## Critérios de conclusão de cada envio

1. A alteração corresponde ao item priorizado e não duplica algo já implementado.
2. `flutter test` passa e `flutter analyze` não aponta problemas.
3. O fluxo afetado foi revisado para não expor segredos entre jogadores.
4. Mudanças de regras ou decisões de design são registradas em `DESIGN.md`.
5. Commits pequenos, com mensagem em português explicando o que mudou e por quê.
6. Quando houver release, APK e assinatura são produzidos pelo CI definido no projeto.
