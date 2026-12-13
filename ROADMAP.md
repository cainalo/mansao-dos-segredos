# Roadmap — A Mansão dos Segredos

Direção atual do Cainã (2026-12-13): simplificar o ciclo do jogo, manter a identidade de pintura clássica escura com interface moderna e preparar multiplayer local por Wi-Fi, com o aparelho do anfitrião criando a sala e exibindo QR code. O modo de um aparelho continua disponível. A expansão de conteúdo está pausada.

## Fila de execução obrigatória

1. **Simplificação do motor** (ChatGPT): cortes implementados em `lib/game/engine.dart` e documentados em `DESIGN.md`. A validação integral ainda depende de Muse concluir as telas legadas e o CI passar; os testes foram reorganizados para executar antes da análise visual.
2. **Motor pronto para multiplayer local** (ChatGPT, em implementação): IDs estáveis, RNG persistível, snapshot JSON completo, projeções pública/privada e submissão de ações, acusações, votos e perseguição por jogador; testes de round-trip, isolamento e reconexão em execução no CI. O anfitrião é autoritativo na mesma rede Wi-Fi. Muse implementa conexão, sala e QR code.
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

