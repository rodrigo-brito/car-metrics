# Painel TR4 (app Android em Flutter)

Computador de bordo da **Mitsubishi Pajero TR4 2010 2.0 flex** no celular. Mostra as mesmas
métricas e as mesmas páginas do painel ESP32 deste repositório, lendo o carro pelo
adaptador OBD2 **KONNWEI (ELM327 por Bluetooth Low Energy)** diretamente, sem passar pelo ESP32.

O adaptador aceita **um cliente BLE por vez**: enquanto o app estiver conectado, o painel
ESP32 perde a conexão (e vice-versa). Isso é esperado; o app substitui o painel quando
estiver em uso.

Sem o carro, o app roda em **modo simulação** (porte do `obd_mock.h`), com um ciclo
urbano/rodoviário e a luz de injeção acendendo aos 45 s para exercitar o alerta e a página
de diagnóstico.

## Telas

**Conexão** (inicial): `Procurar KONNWEI` varre por BLE e lista o que o firmware listaria no
serial (nome, endereço, sinal, se anuncia o serviço `FFF0`); toque no adaptador para conectar.
`Modo simulação` entra direto no painel com dados simulados.

**Dirigir**: velocímetro com arco de rpm em gradiente (ciano → verde → laranja → vermelho),
consumo instantâneo (km/l em movimento, l/h parado), média da viagem, temperatura do motor,
tensão da bateria, carga e borboleta, rodapé com distância, combustível gasto, l/h e
velocidade máxima. É o painel de fábrica; dá para trocar por um montado pela pessoa (abaixo).

**Motor**: carga e borboleta, MAP, temperatura de admissão, avanço de ignição, estado da
malha, trims de combustível de curto e longo prazo em barras centradas em zero, sondas
lambda 1 e 2 com mini gráfico da sonda 1.

**Diagnóstico**: luz de injeção, quantidade de falhas, distância com a luz acesa, códigos de
falha (modo 03), `Reler códigos`, `Apagar falhas` com diálogo de confirmação (modo 04), VIN,
norma OBD, protocolo, sinal BLE e último erro.

Barra de status em todas as páginas: ponto de estado (verde conectado, ciano simulação,
amarelo piscando conectando/sem ECU, vermelho erro), nome da página, fonte, selo
**INJEÇÃO** quando a luz está acesa, tempo de viagem e botão para desconectar.

**Alertas em tela cheia** por 4 s, uma vez por ocorrência, um toque dispensa: motor acima de
105 °C, bateria abaixo de 12 V com o motor ligado, luz de injeção acendendo.

Deslize para trocar de página ou toque nas abas embaixo. Dark mode sempre.

## Montar o painel

O lápis na barra de status, ou um toque longo na página Dirigir, abre o editor. A página é uma
grade de 4×8 células em pé e 8×4 deitado, com blocos de 1×1 a 4×4.

- **Segurar e arrastar** move o bloco ou o troca com o que estiver no lugar; a **alça do canto**
  muda o tamanho. Um **toque** abre a folha do bloco: métrica, formato, tamanho, setas e remover.
- Formatos: número, barra, arco, ponteiro, gráfico de 60 s e velocímetro do tema (só velocidade).
- São 54 métricas, com valor ao vivo na lista. A que o carro não declarou ter aparece desabilitada.
  PIDs, fórmulas e faixas: [METRICAS.md](docs/compositor/METRICAS.md).
- Quem monta só em pé vê as mesmas métricas deitado, em posições calculadas, e vice-versa. Cada
  orientação também pode ser montada à parte.
- `Restaurar padrão` volta ao painel de fábrica. Quem nunca abriu o editor não vê diferença.
- A edição trava acima de 5 km/h, exceto na simulação.

Métrica nova: uma linha em `lib/metrics/catalog.dart`, a conversão em `lib/obd/pids.dart` se o PID
for novo, e o nome nos três idiomas em `lib/l10n/metric_names.dart`. Os testes cobram o que faltar.

## Android Auto

Na tela do carro o app tem três abas, só de leitura: **Dirigir** (velocímetro com arco de rpm e as
métricas do painel montado; de fábrica, consumo, média, motor, bateria e carga), **Motor** (carga, borboleta, admissão, MAP e trims) e
**Status** (adaptador, luz de injeção, códigos de falha, viagem, `Reconectar` e `Adaptador`). Dirigir e Motor
são mostradores grandes (Car API 8), em quantidade que preenche a tela sem rolar: seis em 720p,
oito em 1080p, três ou quatro com o resto em texto nas telas baixas (800×480). Carros mais antigos
recebem uma versão mais simples.
O Google não permite tela livre neste tipo de app: a disposição é a dos modelos dele, e
`PainelArt.kt` desenha as imagens que vão dentro. As faixas de cor vêm de `lib/ui/levels.dart`,
as mesmas do celular. Para ver a tela no Desktop Head Unit sem adaptador nem toque no celular,
use `--dart-define=SIMULAR=true`.

- Conecta sozinho no adaptador padrão, sem abrir o app no celular, e tenta de novo a cada 10 s
  se falhar. A permissão de Bluetooth é dada antes, no celular.
- `Adaptador` (só com o carro parado) procura e lista os que estão por perto. O escolhido vira o
  padrão se a conexão funcionar. A busca roda uma vez por abertura, para não gastar a cota de telas.
- Celular e carro dividem a mesma conexão e a mesma viagem (`CarLink.kt` guarda o motor Flutter).
- Apagar falhas fica só no celular.
- As métricas da Dirigir são escolhidas quando o carro conecta e não mudam até a próxima conexão.
  Vêm da composição em pé, de cima para baixo, sem as de texto e as que o carro não tem; se forem
  menos de sete, as de fábrica completam.
- `lib/car/car_snapshot.dart` monta o que aparece, `lib/car/car_bridge.dart` conecta e envia,
  `PainelScreen.kt` desenha. Títulos e quantidade de itens não podem variar: o Android Auto
  contaria como tela nova e fecharia o app depois de cinco.

Para instalar no carro, veja [PLAY_STORE.md](PLAY_STORE.md). Para testar sem carro, use o
[Desktop Head Unit](https://developer.android.com/training/cars/testing/dhu) com o APK de depuração
e a `Simulação` aberta no celular. Teste da sessão do carro, com um emulador ligado:

```bash
cd android && ./gradlew :app:connectedDebugAndroidTest
```

## Estrutura

Mesma separação do firmware: transporte, protocolo e interface.

| arquivo | conteúdo | equivale a |
|---|---|---|
| `lib/config.dart` | AFR, densidade, cilindrada, VE, intervalos, limites de alerta | `config.h` |
| `lib/data/vehicle_data.dart` | `VehicleData`, `TripData`, `ObdState`, nomes, `deriveAndIntegrate()` | `obd_data.h` |
| `lib/obd/obd_source.dart` | interface `ObdSource` (begin, update, requestDtcs, clearDtcs) | `ObdSource` |
| `lib/obd/mock_source.dart` | simulação de condução | `obd_mock.h` |
| `lib/obd/elm_link.dart` | interface do link bruto (conectar, escrever, receber bytes, RSSI) | `linkConnect/linkWrite/linkRead` |
| `lib/obd/elm_source.dart` | protocolo ELM327: `cmd()`, `parse()`, init, PIDs, modo 03/04, VIN | `obd_elm.h` |
| `lib/obd/ble_link.dart` | transporte BLE com `flutter_blue_plus` (serviço `FFF0`, `FFF1` notify, `FFF2` write) | `obd_ble.h` |
| `lib/obd/ble_scanner.dart` | permissões em tempo de execução e varredura | varredura em `obd_ble.h` |
| `lib/app/vehicle_controller.dart` | o `loop()`: um passo da fonte por vez, derivação, viagem, páginas, alertas | `eps32.ino` |
| `lib/obd/agenda.dart` | escolhe a próxima leitura entre as que estão na tela e as obrigatórias | rodízio em `obd_elm.h` |
| `lib/obd/pids.dart` | conversão dos PIDs que só o painel montado usa | — |
| `lib/metrics/` | catálogo de métricas (nome, unidade, faixa, cor, PIDs), o que cada página usa e histórico do gráfico | — |
| `lib/layout/` | grade, blocos, regras de mover e redimensionar, rascunho do editor com desfazer | — |
| `lib/app/layout_prefs.dart` | guarda o painel montado | — |
| `lib/car/` | o que vai para a tela do Android Auto | — |
| `lib/ui/pages/editor_page.dart` | editor; a lista é `metric_picker_page.dart` e o painel pronto, `panel_page.dart` | — |
| `lib/ui/` | tema, formatação, widgets (gauge, cards, barras, sparkline, barra de status, alerta) e páginas | `ui.h` |
| `test/` | testes de protocolo (com um ELM de mentira), derivação, mock, controlador e widgets | — |

### Protocolo (porte fiel do firmware)

- Sequência de inicialização `ATZ`, `ATE0`, `ATL0`, `ATS0`, `ATH0`, `ATSP0`, `ATAT1`, depois
  `0100` com 10 s de timeout (força a busca de protocolo), `0120` a `01A0` para a máscara de PIDs
  suportados e `ATDPN` para o protocolo. Se `0100` não responde, fica em "sem ECU" e tenta de
  novo a cada 5 s (ignição desligada).
- Cada comando termina em `\r`; a resposta termina no prompt `>`. **Um comando por vez**:
  `ElmSource.cmd()` enfileira; nunca há dois comandos em voo.
- Rápidos em rodízio (`0C` rpm, `0D` velocidade, `10` MAF ou `0B` MAP), rodada mínima a cada
  150 ms. Cada rodada leva também até duas leituras da **agenda** (`agenda.dart`), que só pede o
  que está na tela do celular ou do carro, mais o obrigatório para alertas e consumo: `05`, `ATRV`,
  `01` (luz/falhas) e `0F`. Vence primeiro quem tem o menor prazo: 3,5 s para o que muda rápido
  (cresce quando há muitas) e 8 a 12 s para o que muda devagar. A 200 ms por comando, no teste:
  rpm a cada 1 s e nenhuma leitura lenta acima de 14 s.
- Uma vez: `1C` (norma) e `0902` (VIN multi-quadro CAN). Só pede os PIDs que a ECU declarou.
- Modo `03` com o byte de contagem em CAN (protocolos 6-9, A, B, C); modo `04` para apagar.
- Consumo: `L/h = MAF × 3600 ÷ (AFR × densidade)`. Sem MAF (caso da TR4), speed-density:
  `MAF ≈ rpm/60 ÷ 2 × cilindrada × ρ(MAP, IAT) × VE`, com AFR 13.2, densidade 750 g/L,
  2.0 L e VE 0.85 em `lib/config.dart`. Com etanol, troque para 9.0 / 790.

## Requisitos

- **Flutter SDK** estável (desenvolvido e compilado com o 3.47; a pasta `android/` foi gerada
  pelo template dele, com Gradle 9.3.1, AGP 9.1.0 e Kotlin 2.4.0). Instalação:
  <https://docs.flutter.dev/get-started/install/macos/mobile-android> ou `brew install --cask flutter`.
  Depois `flutter doctor`.
- **Android SDK** com platform-tools (este Mac já tem em `~/Library/Android/sdk`) e um JDK 17+
  (o do Android Studio serve: `flutter config --jdk-dir "/Applications/Android Studio.app/Contents/jbr/Contents/Home"`).
- Celular com **Android 5.0+** e Bluetooth LE. Para instalar pelo cabo, ative a depuração USB.

## Compilar, instalar e rodar

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

O APK fica em `build/app/outputs/flutter-apk/app-debug.apk`. Instalar no celular conectado:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Ou, com o celular (ou um emulador) ligado, `flutter run` instala e abre com hot reload.
Para um APK menor e mais rápido: `flutter build apk --release` (assinado com a chave de
depuração; basta para uso próprio).

Se a sua versão do Flutter reclamar das versões do Gradle, do AGP ou do Kotlin em
`android/`, apague essa pasta e gere de novo com a versão instalada, preservando o
manifesto de permissões, os estilos (fundo preto na abertura) e os ícones:

```bash
cp -R android /tmp/android-antigo && rm -rf android
flutter create --platforms=android --org br.com.brito --project-name painel_tr4 .
cp /tmp/android-antigo/app/src/main/AndroidManifest.xml android/app/src/main/
cp -R /tmp/android-antigo/app/src/main/res/ android/app/src/main/res/
```

`gradlew`, `gradle-wrapper.jar` e `local.properties` não são versionados: o Flutter os gera
no primeiro build.

## Alternar entre simulação e KONNWEI

É uma escolha na tela inicial, não uma opção de compilação:

- **Modo simulação**: dados gerados no celular. Serve para mexer na interface e para
  conhecer as páginas. A luz de injeção acende aos 45 s; em Diagnóstico aparece `P0171` e
  `Apagar falhas` a apaga.
- **Procurar KONNWEI**: pede as permissões de Bluetooth, liga o adaptador se preciso e varre
  por 6 s. O KONNWEI aparece pelo nome (ou sem nome, anunciando `FFF0`), destacado com um
  ícone de carro. Toque nele. A barra de status passa por conectando → inicializando →
  conectado (ou "sem ECU (ignição?)" até você ligar a ignição).

Para voltar à tela inicial e trocar de fonte, toque no botão de desligar na barra de status
(ou use o botão voltar do Android).

## Permissões

Declaradas em `android/app/src/main/AndroidManifest.xml` e pedidas em tempo de execução na
primeira varredura:

| Android | permissões |
|---|---|
| 12 ou posterior (API 31+) | `BLUETOOTH_SCAN` (com `neverForLocation`) e `BLUETOOTH_CONNECT`, mostradas ao usuário como "Dispositivos por perto" |
| 11 ou anterior | `ACCESS_FINE_LOCATION` (o Android exige localização para varrer BLE), mais `BLUETOOTH`/`BLUETOOTH_ADMIN` |

Se negar, a tela inicial explica o que falta; conceda em Configurações → Apps → Painel TR4.

## No carro

1. Encaixe o adaptador no conector OBD2 (embaixo do painel, lado do motorista) e ligue a
   ignição. O ELM327 só responde com a ECU acordada.
2. Desligue o painel ESP32 (ou aceite que ele vai cair enquanto o app estiver conectado) e não
   deixe outro app de OBD conectado no adaptador.
3. Abra o app, `Procurar KONNWEI`, toque no adaptador.

| sintoma | causa provável |
|---|---|
| varredura não mostra o adaptador | adaptador sem energia (ignição desligada), ou outro cliente (ESP32, outro app) já conectado nele |
| "sem ECU (ignição?)" | adaptador respondeu mas a ECU está dormindo; ligue a ignição, o app tenta a cada 5 s |
| algum valor fica `--` | a ECU não expõe aquele PID (a TR4 não tem MAF nem nível de tanque) |
| "reconectando" | BLE perdido; o app tenta de novo sozinho (1, 3, 5 e depois a cada 10 s). Diagnóstico mostra quantas quedas e o motivo |
| sinal abaixo de -85 dBm | celular longe do conector; aproxime |

## Publicar na Google Play

Chave de upload, bundle e textos da loja: ver [PLAY_STORE.md](PLAY_STORE.md).

## Pendências

- Não testado no carro ainda: o protocolo é o mesmo do firmware validado, mas a camada
  BLE do Android (`flutter_blue_plus`) precisa ser conferida com o KONNWEI real.
- Persistir os acumulados da viagem entre aberturas do app.
- Seguir lendo com o app em segundo plano no celular (hoje a tela fica acesa com o painel aberto,
  mas ao trocar de app o Android pode suspender; exigiria um serviço em primeiro plano).
- Ajustar `engineVe` comparando a média com o consumo real abastecido.
