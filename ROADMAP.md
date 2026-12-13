# Roadmap — A Mansão dos Segredos

Direção atual do Cainã (2026-12-13): simplificar o ciclo do jogo, manter a identidade de pintura clássica escura com interface moderna e preparar multiplayer local por Wi-Fi, com o aparelho do anfitrião criando a sala e exibindo QR code. O modo de um aparelho continua disponível. A expansão de conteúdo está pausada.

## Fila de execução obrigatória

1. **Simplificação do motor** (ChatGPT): retirar sistemas paralelos, reduzir efeitos temporários e deixar o ciclo noturno/manhã/votação direto. Cada corte deve ser descrito em `DESIGN.md`. Muse simplifica o fluxo visual sem editar `lib/game/`.
2. **Motor pronto para multiplayer local** (ChatGPT): serialização JSON com round-trip testado, validação de ações por jogador e fase, projeção pública + visão secreta por jogador e suporte à retomada/reconexão. O anfitrião é autoritativo e todos os aparelhos estão na mesma rede Wi-Fi. Muse implementa conexão, sala e QR code.
3. **Rebalanceamento** (ChatGPT): repetir simulações com 4, 8 e 12 participantes após os cortes; ajustar duração, composição dos papéis e chances de vitória com métricas reproduzíveis.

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

