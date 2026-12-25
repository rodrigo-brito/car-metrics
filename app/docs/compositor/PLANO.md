# Compositor do painel: plano para /loop

A pessoa monta a própria página **Dirigir**: escolhe as métricas, o formato de cada uma e
arrasta os blocos numa grade. Quem não mexer continua vendo exatamente o painel de hoje.

Comando que executa este plano (na raiz do repositório):

```
/loop Execute a próxima fase de app/docs/compositor/PLANO.md, seguindo o protocolo do arquivo
```

## Protocolo de cada volta

1. Leia este arquivo inteiro e `git log --oneline -5`. Confirme que está na branch
   `claude/compositor`.
2. Mudanças não commitadas são de uma volta interrompida: termine a fase a que pertencem.
3. Pegue a **primeira fase sem `[x]`** e faça só ela.
4. Rode a **verificação**. Vermelho: conserte antes de seguir. Teste existente só muda quando a
   fase manda; se um deles quebrar, o erro é do código novo.
5. Marque `[x]`, escreva uma linha no **Diário** (o que ficou, o que a próxima fase precisa saber)
   e faça um commit com código, testes e este arquivo juntos.
6. Ainda há fase aberta: agende a próxima volta. Todas marcadas: encerre o loop com o resumo final.

**Bloqueio.** Se a mesma verificação falhar após três correções diferentes, ou se faltar uma decisão
que este arquivo não responde, escreva `BLOQUEADO: <motivo>` no Diário, faça commit apenas do que
está verde, encerre o loop e pergunte à pessoa.

**Limite.** O loop termina em commits locais. Push, PR, merge, versão no `pubspec.yaml` e Google
Play ficam para a pessoa pedir depois.

### Verificação

Dentro de `app/`, em paralelo:

```bash
flutter analyze & flutter test & wait
```

O `wait` esconde o código de saída: leia o fim das duas saídas ("No issues found!" e "All tests passed!").

Nas fases que tocam Kotlin (9 e 10), também, com o emulador `android_16` ligado e o Desktop Head
Unit fechado (os dois disputam a sessão do carro):

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_SERIAL=emulator-5554   # sem isto o teste pode ir para o celular da pessoa
cd android && ./gradlew :app:connectedDebugAndroidTest
```

Desligue o emulador se foi você quem ligou.

## Decisões tomadas

| assunto | decisão |
|---|---|
| Onde | Só a página Dirigir. Motor, Diagnóstico e Inclinação ficam como estão |
| Padrão | Sem personalização salva, a `DrivePage` atual roda intocada. "Restaurar padrão" apaga a personalização |
| Grade | Retrato 4 colunas × 8 linhas; paisagem 8 × 4. Ocupa a tela toda, sem rolagem, uma página |
| Orientações | A paisagem é derivada da retrato pelo empacotador até a pessoa editar em paisagem; daí cada uma guarda a sua |
| Colisão ao soltar | Área livre: move. Ocupada por um único bloco que cabe na origem: troca. Qualquer outro caso: volta para a origem |
| Edição em movimento | Bloqueada acima de 5 km/h, com aviso. Liberada na simulação, que está sempre andando |
| Métrica que o carro não tem | Aparece no fim da lista, desabilitada, com "seu carro não informa". Antes da primeira conexão todas podem ser escolhidas |
| Unidades | Métricas, como no resto do app |
| Dependências | Nenhuma nova: arrastar usa os gestos do próprio Flutter |
| PIDs de fabricante (modo 22) | Fora: variam por modelo e não há como validar |
| Vários PIDs por comando | Fora: nem todo protocolo ou adaptador aceita |

## Vocabulário

- **Métrica**: um valor que se pode mostrar. Tem um `id` estável, gravado nas preferências; um `id`
  publicado nunca é renomeado.
- **Formato**: como o bloco desenha a métrica.
- **Bloco**: métrica + formato + posição e tamanho em células.
- **Composição**: a lista de blocos de uma orientação.

| formato (`id`) | desenho | tamanho mínimo (col × lin) |
|---|---|---|
| `number` | rótulo, valor e unidade; também mostra métrica de texto | 1×1 |
| `bar` | número com barra; sai do centro quando a métrica é centrada | 2×1 |
| `arc` | mostrador em arco com o número no meio | 2×2 |
| `needle` | mostrador com ponteiro e marcas | 2×2 |
| `graph` | número com o gráfico dos últimos 60 s | 2×1 |
| `speedo` | o velocímetro com rpm do tema (`SpeedGauge`); só para a métrica `speed` | 3×3 |

O maior bloco é 4×4, para caber nas duas orientações. Métrica de texto só aceita `number`.

Composição inicial, a que o editor abre para quem nunca personalizou (retrato, `col,lin tamanho`).
Ela preenche as 32 células, e o empacotador a converte em 8×4 com o velocímetro à esquerda:

| bloco | formato | posição |
|---|---|---|
| speed | speedo | 0,0 4×4 |
| consumption · avgKmPerL | number | 0,4 2×1 · 2,4 2×1 |
| coolant · battery | bar · number | 0,5 2×1 · 2,5 2×1 |
| load · throttle | bar | 0,6 2×1 · 2,6 2×1 |
| tripDistance · tripFuel · fuelLph · maxSpeed | number | 0,7 · 1,7 · 2,7 · 3,7, todos 1×1 |

## O que o código não conta

- **Um comando por vez.** Cada comando ao adaptador leva de 100 a 300 ms. Toda métrica a mais
  atrasa as outras; por isso só se lê o que está na tela (fase 3).
- **Velocidade, rpm e MAF/MAP são lidos sempre**, mesmo fora da tela: a viagem e o consumo
  dependem deles. Os alertas dependem de temperatura (`05`), tensão (`ATRV`) e luz (`01`), e o
  consumo sem MAF usa a admissão (`0F`).
- **Android Auto fecha o app depois de cinco telas novas**, e conta como tela nova qualquer mudança
  de título ou de quantidade de itens. Valores mudam à vontade.
- **O tema redesenha sem remontar** (`_onTheme` em `main.dart`): todo `CustomPainter` novo compara o
  tema em `shouldRepaint` e lê as cores de `Palette`.
- **Tablet amplia tudo** (`ScreenScale`): converta a posição do dedo com `globalToLocal` da grade.
- O `PageView` do painel captura o arrasto horizontal; o editor é uma rota própria, como a `ThemePage`.
- `layout_test.dart` prova que nada estoura em 10 janelas, 3 idiomas e fonte até 2×. Código novo de
  tela entra nele.

## Fases

### [x] 0. Linha de base

Rode a verificação sem mudar código e anote no Diário quantos testes passam. Commit deste plano.

**Pronto quando:** análise limpa, testes verdes, número anotado.

### [x] 1. Catálogo de métricas

`lib/metrics/metric.dart` e `lib/metrics/catalog.dart`: tudo o que o app já lê ou calcula, conforme
a tabela "Já existem" de [METRICAS.md](METRICAS.md). Cada métrica traz `id`, grupo, rótulo curto
e nome completo (via `tr`, nos três idiomas), unidade, casas decimais, faixa do mostrador, se é
centrada, `Level` e uma função que lê o valor de `VehicleData` e `TripData`. Reaproveite `levels.dart`.

`consumption` troca de unidade: km/l andando, l/h parado, como na `DrivePage`; unidade, faixa e nível
dependem da leitura.

**Pronto quando:** um teste percorre o catálogo inteiro (ids únicos, rótulos preenchidos nos três
idiomas, faixa válida, `null` vira `--`) e outro confere que as métricas da Dirigir dão o mesmo texto
e cor da página atual.

### [x] 2. PIDs novos

- As métricas da tabela "Novas" de METRICAS.md entram no catálogo. O valor bruto fica num mapa por
  PID em `VehicleData`, zerado em `reset()` e em `clearReadings()`.
- `ElmSource` lê a máscara de suporte até `01A0` (hoje para em `0140`), seguindo a corrente: só
  pede o bloco seguinte se o bit dele estiver ligado.
- `ObdSource` expõe os PIDs suportados (`null` = ainda não sabe). O conjunto do último carro fica
  nas preferências, para o editor funcionar desconectado.
- `MockSource` gera valores plausíveis e declara alguns PIDs como ausentes, para exercitar esse caso.

Nesta fase os PIDs novos têm conversão e suporte, mas ainda não entram na leitura.

**Pronto quando:** cada PID novo tem um teste com bytes de exemplo e valor esperado calculado pela
fórmula, mais um teste de resposta curta (dá `null`, sem exceção) e um da corrente de máscaras.

### [x] 3. Ler primeiro o que está na tela

Troca o rodízio fixo de 13 posições (`_readSlow`) por uma agenda. O controlador informa o conjunto de
métricas **desejadas**: as da página aberta e, com o carro ligado, as das abas Dirigir e Motor.

Cada rodada são os três comandos rápidos de hoje mais até dois lugares para o resto, preenchidos por
**prazo**: a leitura que vence primeiro passa na frente. Lentas (temperaturas, tensão, tanque,
distâncias, luz) vencem em 12 s, incluindo as que os alertas e o consumo exigem, desejadas ou não;
vivas desejadas (carga, borboleta, trims, sondas, avanço...) vencem em 3,5 s, ou mais se forem muitas.
Prioridade fixa foi tentada e deixava as vivas até 6,8 s sem leitura quando as lentas venciam juntas.

Métrica calculada pede os PIDs de que depende. A tensão continua lendo o RSSI junto.

**Pronto quando:** com relógio falso e 200 ms por comando, quatro vivas e seis lentas desejadas, um
teste de 60 s simulados mostra rpm a cada 1,2 s no máximo, temperatura, tensão e luz a cada 14 s no
máximo e cada viva a cada 4 s no máximo. PID não suportado nunca é pedido. Os testes atuais do
`ElmSource` que fixam a ordem do rodízio podem ser reescritos aqui.

### [x] 4. Composição: modelo, empacotador e preferências

`lib/layout/`: blocos, regras de validade (dentro da grade, sem sobreposição, tamanho mínimo do
formato, formato aceito pela métrica), operações de mover, trocar, redimensionar, incluir e remover
como funções puras, e o empacotador retrato→paisagem (ordem de leitura, primeiro lugar livre; se não
couber, encolhe até o mínimo do formato, começando pelo último bloco; se ainda não couber, omite).

JSON versionado (`{"v":1,...}`) na chave `painel_layout`, com `ValueNotifier` global como o tema.
JSON corrompido vira padrão. `id` de métrica ou formato desconhecido descarta só aquele bloco.

**Pronto quando:** testes cobrem cada operação e cada caso de colisão da tabela de decisões, ida e
volta do JSON, JSON corrompido, e um teste com 500 composições aleatórias (semente fixa) em que o
empacotador sempre devolve composição válida. A composição inicial entra inteira nas duas grades.

### [x] 5. Formatos

`lib/ui/widgets/metric_block.dart`: um widget que recebe métrica, formato e dados e preenche o
espaço que ganhar. `number` e `bar` partem do `ValueTile`; `speedo` usa o `SpeedGauge`. O controlador
guarda o histórico de 60 s apenas das métricas em `graph`.

**Pronto quando:** testes montam cada formato no tamanho mínimo e em 4×4, nos seis temas, com fonte
1,3×, no maior valor da faixa, em negativo e sem leitura, sem estouro. Gere uma imagem de conferência
com todos os formatos em todos os temas, **olhe a imagem** e corrija texto cortado ou ilegível.

### [x] 6. A página Dirigir usa a composição

Com composição salva, a página desenha a grade da orientação atual; sem ela, a `DrivePage` de hoje.
As métricas da página passam a ser as desejadas da fase 3.

**Pronto quando:** `layout_test.dart` roda também com a composição inicial e com uma composição
de 32 blocos 1×1, sem estouro nem rolagem; e um teste prova que sem personalização a árvore é a antiga.

### [x] 7. Editor: escolher métrica e formato

Rota própria, aberta por um lápis na `StatusBar` (só na página Dirigir) e por toque longo na página.
Mostra a grade com valores ao vivo e marcas de célula vazia.

- Toque num bloco: folha com métrica, formato, tamanho, setas para mover e remover. As setas são
  o caminho de quem usa leitor de tela.
- Toque numa célula vazia ou em "+": catálogo com busca, por grupo, cada item com o valor atual.
- Trocar a métrica mantém o formato se for aceito; senão passa a `number`.
- Concluir grava; voltar com mudanças pergunta se descarta; Restaurar padrão pede confirmação.

**Pronto quando:** testes de widget fazem o caminho inteiro (abrir, incluir, trocar formato, mover por
seta, remover, concluir, reabrir o app e ver salvo), o descarte, o restaurar, o bloqueio acima de
5 km/h, a métrica ausente desabilitada, e o editor passa nas 10 janelas e nos 3 idiomas sem estouro.

### [x] 8. Editor: arrastar e redimensionar

Segurar e arrastar move com encaixe na célula: o bloco acompanha o dedo, o destino fica realçado em
verde se for válido e em vermelho se não for, e solta com animação curta. A alça do canto redimensiona,
respeitando mínimo, máximo e vizinhos. Vibração leve ao pegar e ao encaixar. Desfazer a última ação.

**Pronto quando:** testes com gestos cobrem mover, trocar, soltar em lugar inválido (volta),
redimensionar e desfazer, em retrato, em paisagem e numa janela de tablet, onde o `ScreenScale` age.

### [x] 9. Android Auto

A aba Dirigir do carro segue a composição: velocímetro primeiro, depois as métricas na ordem de
leitura, sem repetir, completadas com as de hoje até a quantidade que cada tela já espera. O formato
do bloco não vai ao carro: lá são sempre os mostradores grandes.

`carSnapshot` passa a montar os itens pelo catálogo e a mandar em `drive` sete itens: os cinco de hoje
e os dois que a tela de 1080p busca hoje na aba Motor. A seleção é **congelada em `carOn`**; mudanças
feitas no celular valem na próxima conexão. Métrica de texto fica de fora.

**Pronto quando:** sem personalização o retrato enviado ao carro tem os mesmos itens de hoje; testes
cobrem composição com uma métrica só, com mais de sete, e mudança no meio da sessão (títulos e
quantidades iguais); testes nativos verdes.

### [x] 10. Fechamento

- No emulador, em simulação: montar um painel do zero arrastando, girar a tela, trocar de tema, fechar
  e reabrir o app. Repita em espanhol e numa janela de tablet. Olhe as capturas de tela.
- `app/README.md`: seção do compositor, a agenda de leitura no lugar do rodízio de 13 e os arquivos novos.
- Texto das três fichas em `store/` e notas da versão, dentro dos limites que os arquivos indicam.
- Rode `/code-review high` sobre `git diff origin/main...` e corrija o que for confirmado.

**Pronto quando:** verificação completa verde e o resumo final diz o que foi visto no emulador e o que
só dá para conferir no carro: velocidade real de leitura e PIDs novos.

## Diário


- **Fase 0** (2026-12-25): análise limpa e **201 testes** verdes sobre `b67fdff` (1.3.0+7). Nenhum código mudou. Os testes nativos não rodaram aqui; ficam para a fase 9.
- **Fase 1** (2026-12-25): catálogo com 26 métricas em `lib/metrics/`, 8 testes novos (209 no total). `metricById(id)!.read(data, trip, elapsedMs:)` devolve uma `Reading` (texto, unidade, faixa, nível, `part`). Para a fase 2: métrica nova = uma linha em `catalog.dart` e o nome nos três mapas de `lib/l10n/metric_names.dart`; o teste cobra os dois. `tripTime` precisa de `elapsedMs` (`controller.tripElapsedMs`). O retrato do carro ainda não usa o catálogo (fase 9).
- **Fase 2** (2026-12-25): 28 métricas novas (54 no catálogo), 220 testes. Conversões em `lib/obd/pids.dart` (`extraPids[pid]!.decode(bytes)`), valores em `VehicleData.extra[pid]`. `Metric.needs` lista os PIDs exigidos, com alternativas em ordem de preferência; `Metric.uses`, os opcionais (`33` no `boost`); `availableWith(pids)` diz se o carro tem. `controller.supportedPids` vale também desconectado; a simulação declara tudo menos `2F 23 5B A6`. Para a fase 3: nada em `extra` é pedido ao carro ainda, e `boost` com MAF exige ler `0B`, que hoje só se lê sem MAF.
- **Fase 3** (2026-12-25): `lib/obd/agenda.dart` no lugar do rodízio de 13, 228 testes. Medido a 200 ms por comando, quatro vivas e seis lentas: rpm 1,0 s, vivas até 4,0 s, lentas até 12,8 s. Com 19 vivas, cada uma leva até 14,8 s: avisar no editor não estava previsto, mas vale lembrar na fase 7. `VehicleController.driveMetrics` diz o que a página Dirigir mostra; a fase 6 troca por ids da composição. `carActive` é ligado pela `CarBridge`. O `README.md` ainda fala do rodízio (fase 10).
- **Fase 4** (2026-12-25): `lib/layout/` (`Block`, `Composition`, `PanelLayout`) e `lib/app/layout_prefs.dart`; 251 testes. As operações (`move`, `resize`, `add`, `remove`, `withMetric`, `withFormat`) devolvem composição nova ou `null` = não permitido. `painelLayout.value == null` é o painel de fábrica; `forGrid(grid)` dá a composição da orientação. A derivação vale nos dois sentidos: quem edita só deitado vê as mesmas métricas em pé. Sem blocos a orientação volta a ser derivada, então a fase 7 não deve deixar concluir com a grade vazia. O `main` já carrega as preferências; nenhuma tela usa ainda.
- **Fase 5** (2026-12-25): `lib/ui/widgets/metric_block.dart` (`MetricBlock(metric, format, controller)`) e `lib/metrics/history.dart`; 260 testes, mais a prévia, que só roda com `--dart-define=PREVIA=/pasta`. O histórico só existe para o que for passado a `controller.keepHistoryOf({...})`: a fase 6 deve chamá-lo com as métricas em `graph`. O gráfico não amplia além de um quinto da faixa da métrica, para ruído não parecer oscilação, e deixa falha onde não houve leitura. Imagem conferida nos seis temas, sem corte.
- **Fase 6** (2026-12-25): `lib/ui/pages/panel_page.dart` (`PanelPage`, `CellGeometry` para o editor reaproveitar); 282 testes. O controlador escuta `painelLayout` e deriva `driveMetrics` e os históricos; a página informa a orientação em `driveGrid`. O gráfico só guarda amostras com a página Dirigir aberta e mostra falha no intervalo. **Para a fase 9:** com `carActive` o app pede sempre as métricas de fábrica (`drivePageMetrics`), porque a tela do carro ainda é a fixa; troque pelas da composição quando ela mudar. A prévia (`PREVIA`) também grava o painel em pé e deitado.
- **Fase 7** (2026-12-25): `editor_page.dart`, `metric_picker_page.dart`, `block_sheet.dart` e `lib/layout/panel_draft.dart` (o rascunho; toda mudança passa por `PanelDraft.apply`, onde o desfazer da fase 8 deve entrar); 303 testes, mais as prévias. As setas usam `Composition.nudge`, que anda até o primeiro lugar permitido: na grade cheia, um passo só quase nunca serve. Com a lista aberta (`controller.browsing`) o app lê tudo o que o carro tem, para mostrar valores. Se o carro passar de 5 km/h, a folha fecha e o editor trava, sem perder o rascunho. Girar com a folha aberta também a fecha. Ao concluir com mais de 10 leituras rápidas, avisa que fica mais lento. Os testes de janela ficam em `editor_windows_test.dart`, à parte, para rodar em paralelo.
- **Fase 8** (2026-12-25): arrasto e alça em `editor_page.dart` (`_Drag`), desfazer em `PanelDraft.undo`; 329 testes, mais as prévias. O gesto usa as posições locais do Flutter, que já vêm na escala do `ScreenScale`. Desfazer vai até o começo da edição e é por orientação: nunca mexe na que não está na tela. Girar ou o carro sair no meio do arrasto larga o bloco onde estava. A vibração e a sensação do gesto só dá para julgar num aparelho (fase 10). Próxima: a fase 9 toca Kotlin e precisa do emulador `android_16`.
- **Fase 9** (2026-12-25): `carDriveSelection` escolhe as sete métricas e a `CarBridge` as congela em `carOn`; `carSnapshot` lê tudo pelo catálogo. Sem personalização, os valores são idênticos aos de antes (comparados em quatro estados; um ficou fixo no teste). O carro usa a composição em pé, ou a deitada se só ela existir, e pula velocidade, texto e o que o carro já declarou não ter. A aba Motor ganhou `engineExtra` (motor e bateria em 1080p), para não depender da escolha. Falta ver no simulador de carro ou no carro. Próxima: a fase 10 usa o emulador `android_16`, que foi desligado.
- **Fase 10** (2026-12-25): painel montado do zero no emulador (incluir pela busca, arrastar, trocar dois de lugar, alça, girar, tema, fechar e reabrir), repetido em espanhol e em 1600×2560. A revisão achou sete problemas, corrigidos com teste: fila da agenda depois de fechar a lista, bloco na mão ao desfazer, dois dedos, teclado confundido com giro, toque duplo em Concluir, máscara sem resposta gravada como "o carro não tem" e alerta escondido pela lista. 341 testes e 7 nativos. README e fichas atualizados; as capturas da loja ainda mostram o painel de fábrica. Falta conferir no carro: velocidade real de leitura, PIDs novos e a tela do Android Auto; e, num aparelho, a sensação do arrasto e a vibração. Publicar fica para quando for pedido.
