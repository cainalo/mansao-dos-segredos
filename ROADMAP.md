# Roadmap — Turmora

Direção atual do Cainã (2026-12-13): **app completo de jogos de festa em
grupo, com várias opções de jogos divertidos e competitivos**, sem jogos
clichês meio adultos ("Eu nunca" e "Verdade ou desafio" fora). **Cada jogo
com direção artística própria**, dentro de um app coeso. Tela inicial como
catálogo de jogos, jogadores reaproveitados e placar geral da noite.

## Jogos

1. **Cidade Dorme** — modo simples, um celular, papéis e ações variadas.
   Arte: céu noturno azul-marinho, luz de lua e acentos celestes. (Motor e estilo próprios construídos.)
2. **A Mansão dos Segredos — investigação complexa** — mapa, cartas, acusação e perseguição, cada
   um no seu celular com QR code na rede Wi-Fi. Arte: pintura clássica
   escura. (Motor pronto; anfitrião/QR com o Muse.)
3. **Stop** — adedonha com letra e categorias contra o tempo.
   Arte: papel pautado, tinta e carimbos.
4. **Desenho** — desenhar e adivinhar, telefone sem fio desenhado.
   Arte: caderno de esboços em aquarela.
5. **Complete a frase** — respostas criativas e votação na mais engraçada,
   cada um no seu celular via QR code. Arte: cartazes tipográficos
   coloridos, com vídeos, imagens e animações próprios. (Construído pelo
   Muse em 2026-12-13, versão 1.4.0; primeiro jogo novo do catálogo.)
6. **Impostor** — palavra secreta, um não sabe e blefa. Arte: noir.
7. **Quem sou eu?** — personagem secreto, perguntas de sim/não.
   Arte: retratos em cores vivas.
8. **Mímica** — charadas com cronômetro e placar por equipes.
   Arte: palco de teatro.
9. **Quiz** — conhecimentos gerais por equipes.
   Arte: programa de auditório dourado.

A ordem dos jogos novos é a que o Cainã escolher.

## Identidade geral e distribuição

- [x] Nome geral do aplicativo separado do jogo de mistério: **Turmora**.
- [x] Símbolo/wordmark de plataforma, ícone adaptativo Android e home de catálogo independentes da arte dos jogos.
- [x] Página de instalação local `/install`, servida pelo celular anfitrião na mesma rede Wi-Fi.
- [x] QR de instalação `/install` e QR de entrada `/join` separados; o leitor do app rejeita o caminho de instalação.
- [x] Workflow em dois builds: gera o APK de bootstrap, embute-o como asset e recompila o APK final para compartilhar pela rede local.
- [ ] Validar no CI o download HTTP do APK e instalar em outro Android conectado ao mesmo Wi-Fi; verificar que a atualização conserva applicationId e assinatura.

Cada jogo preserva sua própria identidade. Não aplicar a pintura clássica da Mansão à home da Turmora nem forçar a paleta da Turmora dentro das telas narrativas de cada jogo.

## Próximas fases

1. **Catálogo de jogos + refinamento de estilo**.
2. **Ligar a investigação complexa à sala multiplayer** (motor pronto;
   falta o adaptador e as telas por jogador).
3. **Novos jogos um a um**, cada um com motor testado, arte própria e
   vídeos/animações/imagens no seu estilo, todos cada um no seu celular
   via QR code.

ChatGPT e Muse trabalham em frentes coordenadas; a marca geral é Turmora e cada jogo preserva a própria direção artística.
4. **Som ambiente e tensão**; mais retratos; fonte serifada embutida;
   ícone do app.
5. **Balanceamento com testes reais** em todos os jogos, 4 a 12 jogadores.
