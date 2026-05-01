# CoreServer

> Caminho: `Source/Source/CORESERVER/`
> Processo: `CoreServer.exe`
> Portas: **4000**, **4001**, **4002**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Servidor de roteamento central. Atua como hub de comunica??o entre LoginServer, CacheServer e WorldServer. Gerencia o mapa de quais personagens est?o em quais mundos e roteia pacotes inter-servidor. N?o tem contato direto com o cliente.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [Certifier](./Certifier.md) | Deve estar UP antes do Core iniciar |
| [_Network](./Network.md) | Camada IOCP para roteamento de pacotes |
| [_Common](./Common.md) | Tipos e estruturas compartilhadas |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [LoginServer](./LoginServer.md) | Registra-se no Core para receber roteamento |
| [CacheServer](./CacheServer.md) | Idem |
| [WorldServer](./WorldServer.md) | Idem |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `CoreServer.cpp/h` | Ponto de entrada, tabela de roteamento |
| `DPCoreSrvr.cpp/h` | Gerenciador de pacotes recebidos dos servidores registrados |
| `DPCoreClient.cpp/h` | Conex?o de sa?da para outros servidores |

---

## Fluxo de Roteamento

```
1. Servidores (Login, Cache, World) conectam ao Core na inicializa??o
2. Cada servidor se registra com ID e tipo
3. Quando um pacote precisa ir de A para B, passa pelo Core
4. Core mant?m tabela: playerID ¡æ worldServer ¡æ channel
5. Core roteia pacotes sem inspecionar conte?do (layer de transporte)
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `CoreServer.ini` | `0101 { ... }` | `Key -> mundos` | Mapeia a inst?ncia de WorldServer e suas jurisdi??es de world IDs |
| `CoreServer` | `PN_CORESRVR + 0` | `4000` | Canal de registro/roteamento do WorldServer |
| `CoreServer` | `PN_CORESRVR + 1` | `4001` | Canal do CacheServer |
| `CoreServer` | `PN_CORESRVR + 2` | `4002` | Canal do LoginServer |

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-009 | IOCP sem abstra??o de plataforma ? Win32 only | ? M?dio | Etapa 4 |
| DT-006 | Logging sem estrutura | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Atualizadas as portas reais observadas em runtime (`4000`, `4001`, `4002`) e registrado que o Core aceitou `world:101` e repassou o descriptor para o Cache no ciclo funcional de login |
| 2026-05-01 | docs | Documenta??o inicial criada |
