# Ficha da loja: Painel OBD2 (pt-BR)

Copie cada bloco para o campo do Play Console com o mesmo nome. Os limites de
caracteres estão entre parênteses.

## Nome do app (30)

```
Painel OBD2
```

## Descrição curta (80)

```
Computador de bordo no celular: velocidade, consumo e falhas via OBD2 Bluetooth.
```

## Descrição completa (4000)

```
Transforme o celular num computador de bordo. O Painel OBD2 se conecta por Bluetooth a um adaptador OBD2 ELM327 e mostra em tempo real o que o carro está fazendo, com telas grandes e escuras, fáceis de ler enquanto dirige.

DIRIGIR
• Velocímetro com arco de rotação colorido
• Consumo instantâneo (km/l em movimento, l/h parado) e média da viagem
• Temperatura do motor e tensão da bateria
• Carga do motor e posição da borboleta
• Resumo da viagem: distância, combustível gasto, tempo e velocidade máxima

MONTE SEU PAINEL
• Escolha o que aparece na tela, entre mais de 50 métricas
• Arraste os blocos e mude o tamanho com o dedo
• Mostre cada valor como número, barra, arco, ponteiro ou gráfico
• Um painel para o celular em pé e outro deitado, se quiser

MOTOR
• Pressão do coletor (MAP), temperatura de admissão e avanço de ignição
• Ajuste de combustível de curto e longo prazo
• Sondas lambda com gráfico ao vivo

DIAGNÓSTICO
• Luz de injeção e quantidade de falhas
• Leitura dos códigos de falha (DTC) e limpeza com confirmação
• VIN, norma OBD e protocolo do carro

INCLINÔMETRO
• Inclinação lateral e longitudinal para trilhas e off-road
• Máximas registradas e alerta por vibração
• Calibração "zerar no plano"
• Funciona até sem adaptador OBD

ALERTAS
• Motor quente, bateria fraca e luz de injeção acendendo aparecem em tela cheia

MAIS
• Lembra o último adaptador usado e conecta sozinho
• Modo simulação para conhecer o app sem estar no carro
• Retrato e paisagem
• Sem anúncios, sem cadastro e sem internet: nenhum dado sai do celular

REQUISITOS
Adaptador OBD2 ELM327 com Bluetooth Low Energy (BLE), como os da KONNWEI. Adaptadores só com Bluetooth clássico ou Wi-Fi não são compatíveis. Carro com OBD2 (no Brasil, praticamente todos os carros a partir de 2010).

Os dados disponíveis variam conforme o carro. Não mexa no celular enquanto dirige.
```

## Vídeo

```
https://www.youtube.com/watch?v=Qo54B-Mwhpw
```

## Notas da versão (500)

```
• Monte seu painel: toque no lápis, escolha as métricas e arraste os blocos
• Mais de 20 métricas novas, como óleo, potência, torque e turbo (se o carro informar)
• Seis formatos, incluindo ponteiro e gráfico
• A tela do Android Auto segue as métricas que você escolheu
```

## Categorização

- **Tipo:** App
- **Categoria:** Auto e veículos
- **Tags sugeridas:** OBD2, computador de bordo, diagnóstico automotivo

## Classificação de conteúdo (questionário IARC)

Responda **não** a tudo: sem violência, conteúdo sexual, linguagem imprópria,
drogas, apostas, interação entre usuários, compartilhamento de localização ou compras.
Resultado esperado: Livre / PEGI 3.

## Público-alvo

- Faixa etária: **18 ou mais**. Isso evita as regras de apps para crianças.
- O app não chama a atenção de crianças.

## Segurança dos dados

- O app coleta ou compartilha algum dos tipos de dados exigidos? **Não**
- O release não pede a permissão INTERNET, então nenhum dado sai do aparelho.

## Anúncios e acesso

- Contém anúncios: **Não**
- Acesso ao app: todas as funções estão disponíveis sem login. Para quem for
  revisar, informe: "Toque em Simulação na tela inicial para ver o app sem um
  adaptador OBD2."

## Arquivos de imagem

| Campo do Play Console | Arquivo |
|---|---|
| Ícone do app (512×512) | `store/icon-512.png` |
| Imagem de destaque (1024×500) | `store/feature-1024x500.png` |
| Capturas de tela do telefone (2 a 8) | `store/screenshots/{pt,es,en}/*.png` (1080×1920), uma pasta por idioma |

Os HTMLs em `store/src/` geram o ícone e a imagem de destaque. Para mudar
uma arte, edite o HTML e renderize de novo com o Chrome headless (comando no
`PLAY_STORE.md`).

As capturas saem das telas reais do app com dados de exemplo. Para gerar todas
de novo, rode em `app/`: `python3 store/src/capturas.py` (precisa do Flutter e
do Google Chrome).
