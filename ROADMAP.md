# Roadmap — A Mansão dos Segredos

Direção atual do Cainã (2026-12-13): simplificar o ciclo do jogo, manter a identidade de pintura clássica escura com interface moderna e preparar multiplayer local por Wi-Fi, com o aparelho do anfitrião criando a sala e exibindo QR code. O modo de um aparelho continua disponível. A expansão de conteúdo está pausada.

## Fila de execução obrigatória

1. **Simplificação do motor** (ChatGPT): cortes e remoção física das estruturas legadas implementados; validação do CI em andamento.
2. **Motor pronto para multiplayer local** (ChatGPT, implementação principal concluída): IDs estáveis, RNG persistível, snapshot JSON completo host-only, projeções pública/privada, ações/acusações/votos/perseguição por jogador e persistência de envios pendentes. Testes já cobrem round-trip, isolamento e retomada. Muse implementa conexão local, sala, QR code e reconexão.
3. **Rebalanceamento** (ChatGPT, em execução): maioria absoluta reduziu o intervalo de vitórias dos investigadores para 46,4%–89,6% (casual) e 82,8%–99,6% (coordenado). Segunda alteração: cerco exige três investigadores no mesmo cômodo; simulação ajustada para uso completo dos papéis especiais. Reexecutar 18 cenários.

## Depois da base simplificada e multiplayer

- Redesenho visual moderno: cantos arredondados, cards e controles flutuantes, transparências e desfoque, mantendo a pintura clássica escura, vermelho profundo e dourado (Muse).
- Som ambiente e tensão.
- Retratos individuais e capas por cenário.
- Fonte serifada embutida e ícone do app.
- Testes reais de mesa com 4, 8 e 12 participantes.
- Publicar APK release quando `flutter analyze`, testes, build e assinatura forem validados.

## Pausado

- Novos cenários e papéis.
- Novos eventos, objetivos, sistemas de campanha e catálogos.
- Narração por voz e mecânicas extras.

