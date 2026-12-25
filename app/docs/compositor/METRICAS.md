# Métricas do compositor

Fórmulas do modo 01 (SAE J1979), conferidas na [tabela de PIDs da Wikipédia](https://en.wikipedia.org/wiki/OBD-II_PIDs).
`A`, `B`, `C`, `D` são os bytes depois de `41 <pid>`. A coluna **ritmo** é usada na fase 3 do plano.

O carro de referência (Pajero TR4 2010) declara só
`01 03 04 05 06 07 0B 0C 0D 0E 0F 11 13 14 15 1C 20 21`. Nele, tudo da tabela "Novas" fica
indisponível, e das calculadas só `boost` funciona (com motor aspirado, mostra o vácuo). As demais
servem a outros carros e só se testam com bytes de exemplo e simulação.

## Já existem

| id | origem | unidade | faixa | ritmo |
|---|---|---|---|---|
| speed | 0D | km/h | 0–`dialMaxSpeed` | sempre |
| rpm | 0C | rpm | 0–`dialMaxRpm` | sempre |
| map | 0B | kPa | 0–110 | sempre sem MAF; com MAF, vivo |
| maf | 10 | g/s | 0–200 | sempre |
| coolant | 05 | °C | 40–130 | lento, obrigatório |
| battery | ATRV | V | 11–16 | lento, obrigatório |
| intake | 0F | °C | 0–80 | lento, obrigatório |
| load | 04 | % | 0–100 | vivo |
| throttle | 11 | % | 0–100 | vivo |
| timing | 0E | ° | -20–60 | vivo |
| trimShort | 06 | % | ±25, centrada | vivo |
| trimLong | 07 | % | ±25, centrada | vivo |
| o2s1 | 14 | V | 0–1,2 | vivo |
| o2s2 | 15 | V | 0–1,2 | vivo |
| fuelLevel | 2F | % | 0–100 | lento |
| distMil | 21 | km | 0–1000 | lento |
| fuelLoop | 03 | texto | — | lento |
| consumption | calculada | km/l ou l/h | 0–20 ou 0–10 | — |
| kmPerL | calculada | km/l | 0–20 | — |
| fuelLph | calculada | l/h | 0–10 | — |
| avgKmPerL | viagem | km/l | 0–20 | — |
| avgSpeed | viagem | km/h | 0–`dialMaxSpeed` | — |
| maxSpeed | viagem | km/h | 0–`dialMaxSpeed` | — |
| tripDistance | viagem | km | 0–500 | — |
| tripFuel | viagem | L | 0–60 | — |
| tripTime | viagem | texto (h:mm:ss) | — | — |

A luz de injeção (`01`) já tem selo e alerta próprios e não vira métrica. `21` hoje só é lido quando
`2F` não existe; com a agenda, cada um é lido por conta própria.

## Novas

| id | PID | fórmula | unidade | faixa | ritmo |
|---|---|---|---|---|---|
| oilTemp | 5C | A − 40 | °C | 40–150 | lento |
| ambientTemp | 46 | A − 40 | °C | -10–50 | lento |
| catalystTemp | 3C | (256A + B)/10 − 40 | °C | 0–1000 | lento |
| fuelRate | 5E | (256A + B)/20 | l/h | 0–30 | vivo |
| ethanol | 52 | 100A/255 | % | 0–100 | lento |
| fuelPressure | 0A | 3A | kPa | 0–765 | vivo |
| railPressureRel | 22 | 0,079(256A + B) | kPa | 0–5200 | vivo |
| railPressure | 23 | 10(256A + B) | kPa | 0–200000 | vivo |
| barometer | 33 | A | kPa | 60–110 | lento |
| lambda | 24, senão 34 | 2(256A + B)/65536 | λ | 0,7–1,3 | vivo |
| lambdaTarget | 44 | 2(256A + B)/65536 | λ | 0,7–1,3 | vivo |
| trimShort2 | 08 | (A − 128)·100/128 | % | ±25, centrada | vivo |
| trimLong2 | 09 | (A − 128)·100/128 | % | ±25, centrada | vivo |
| absLoad | 43 | 100(256A + B)/255 | % | 0–200 | vivo |
| throttleRel | 45 | 100A/255 | % | 0–100 | vivo |
| throttleCmd | 4C | 100A/255 | % | 0–100 | vivo |
| pedal | 49, senão 5A | 100A/255 | % | 0–100 | vivo |
| egr | 2C | 100A/255 | % | 0–100 | vivo |
| evapPurge | 2E | 100A/255 | % | 0–100 | vivo |
| ecuVoltage | 42 | (256A + B)/1000 | V | 11–16 | lento |
| torquePct | 62 | A − 125 | % | -25–100 | vivo |
| torqueRef | 63 | 256A + B | N·m | só para cálculo, fora do catálogo | lento |
| engineTime | 1F | 256A + B | texto (h:mm:ss, a partir de s) | — | lento |
| distCleared | 31 | 256A + B | km | 0–65535 | lento |
| hybridBattery | 5B | 100A/255 | % | 0–100 | lento |
| odometer | A6 | (A·2²⁴ + B·2¹⁶ + C·2⁸ + D)/10 | km | 0–500000 | lento |

## Novas calculadas

| id | cálculo | precisa de | unidade | faixa |
|---|---|---|---|---|
| boost | (map − barometer)/100; sem `33`, usa 101,3 | 0B | bar | -1–2 |
| torque | torquePct/100 × torqueRef | 62, 63 | N·m | 0–500 |
| power | torque × rpm / 7023,5 | 62, 63, 0C | cv | 0–300 |

Uma métrica calculada só está disponível se o carro informar todos os PIDs de que ela precisa.
Com MAF o carro pode não informar MAP: aí `boost` fica indisponível.
Quando o carro informa `5E`, o consumo do app continua vindo do MAF/MAP; trocar a fonte mudaria a
média de quem já usa e está fora deste plano.
