# Roadmap — Turmora

Direção atual: catálogo de jogos de festa em que **cada participante usa o próprio celular**. Uma pessoa cria a sala; os demais entram por QR/código na mesma rede Wi-Fi. O aparelho anfitrião mantém o estado autoritativo e cada celular recebe apenas a informação autorizada para aquele participante.

## Disponíveis no catálogo

1. **Cidade Dorme** — jogo de dedução com papéis secretos, ações noturnas, conversa e votação. Multiplayer por aparelho individual, 4 a 12 jogadores.
2. **Última palavra da frase** — todos recebem o mesmo começo de frase, enviam finais privados e votam nas respostas mais engraçadas. Multiplayer por aparelho individual, 3 a 12 jogadores. O motor interno mantém o identificador técnico legado `complete-a-frase` para preservar a compatibilidade do protocolo.
3. **Sintonia** — cooperativo para exatamente 2 jogadores, com respostas privadas simultâneas e pontuação por coincidências.
4. **Duelo de Pistas** — competitivo para exatamente 2 jogadores, com alternância entre dar pistas e adivinhar palavras secretas.

O antigo jogo de investigação **A Mansão dos Segredos** está retirado do catálogo. Não criar novas telas ou fluxos para esse título.

## Atualização pelo próprio aplicativo

- [x] Consultar a release oficial mais recente no GitHub ao abrir o catálogo.
- [x] Comparar versão e build instalados com os metadados da release.
- [x] Baixar o APK para o cache privado do aplicativo com progresso.
- [x] Abrir o instalador Android com URI segura de FileProvider.
- [x] Solicitar a permissão especial de instalação apenas quando o Android exigir.

## Em desenvolvimento — ainda não publicar no catálogo

1. **Infiltrado** — semi-colaborativo, com palavras secretas próximas, pistas, blefe, votação e uma chance final do infiltrado.
2. **Contagem Silenciosa** — cooperativo: o grupo tenta alcançar uma contagem-alvo sem combinar a ordem e sem repetir consecutivamente a pessoa que enviou o número anterior.
3. **História em Cadeia** — colaborativo: todos escrevem trechos numa ordem circular e formam uma história coletiva.

Esses três protótipos têm adaptadores de sala e interfaces iniciais. Antes de disponibilizar: completar testes automatizados, validar reconexão e abandono, definir tempos/limites de rodada, revisar o equilíbrio e testar partidas com vários aparelhos.

## Próximos jogos para pesquisa e implementação

- **Stop** — competitivo, resposta simultânea por categorias e letra.
- **Desenho em cadeia** — cooperativo/semi-cooperativo, alternância entre desenho e interpretação.
- **Sintonize** — cooperativo ou equipes, com pista para localizar um alvo secreto numa escala.
- **Quiz em equipes** — semi-colaborativo, perguntas privadas, discussão em equipe e resultado coletivo.

Critérios para aprovar um novo jogo: regras que cabem numa explicação curta, pouco tempo parado, decisões simultâneas quando possível, visão privada por participante quando necessário, motor testável e identidade visual própria.

## Plataforma e multiplayer

- [x] Marca geral Turmora separada da identidade visual de cada jogo.
- [x] Catálogo como tela inicial da aplicação.
- [x] QR de instalação `/install` e QR de entrada `/join` separados.
- [x] Página `/install` servida pelo celular anfitrião na rede local.
- [x] APK de instalação offline embutido no build final.
- [x] Adaptador multiplayer para Cidade Dorme.
- [x] Adaptador multiplayer para Última palavra da frase (identificador interno legado preservado).
- [x] Adaptadores de Sintonia e Duelo de Pistas para exatamente dois celulares, com testes de privacidade e fluxo de rodada.
- [x] Protótipos de adaptadores e telas para Infiltrado, Contagem Silenciosa e História em Cadeia.
- [ ] Testes de integração de todos os novos jogos com quatro ou mais aparelhos.
- [ ] Testar reconexão, desconexão e retomada de partida em todos os jogos.
- [ ] Validar instalação local pelo QR numa rede doméstica real.
- [ ] Corrigir assinatura Android para keystore permanente e idêntica em todas as releases.
- [ ] Testar instalação da atualização pelo app em dispositivos Android com diferentes versões do sistema.

Cada jogo deve manter sua direção artística própria. A interface da plataforma usa índigo, roxo, amarelo, azul, coral e menta; cada experiência pode ter paleta e linguagem independentes.
