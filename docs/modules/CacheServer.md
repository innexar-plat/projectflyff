# CacheServer

> Caminho: `Source/Source/CACHESERVER/`
> Processo: `CacheServer.exe`
> Porta: **5400**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Mant?m em mem?ria os dados de personagens que est?o em tr?nsito entre mundos (troca de canal, teleporte inter-mundo, logout/login r?pido). Evita acessos desnecess?rios ao banco de dados em opera??es frequentes de entrada/sa?da de mundo. Tamb?m sincroniza estado de personagem entre inst?ncias de WorldServer.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [CoreServer](./CoreServer.md) | Registra-se no Core para roteamento |
| [_Network](./Network.md) | Comunica??o inter-servidor |
| [_Common](./Common.md) | Estruturas de dados de personagem |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [WorldServer](./WorldServer.md) | Consulta cache antes de buscar no banco |
| [CoreServer](./CoreServer.md) | Usa o Cache para sincronizar estado entre worlds |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `CacheServer.cpp/h` | Ponto de entrada, estrutura de cache em mem?ria |
| `DPCacheSrvr.cpp/h` | Gerenciador de pacotes de cache |
| `DPCacheClient.cpp/h` | Conex?o com WorldServer |

---

## Fluxo de Cache de Personagem

```
Jogador entra no jogo:
  WorldServer ¡æ Cache: "tenho dados do player X?"
  Cache ¡æ WorldServer: dados em mem?ria OU "n?o tenho"
  WorldServer ¡æ Banco (se cache miss)

Jogador troca de mapa/canal:
  WorldServer A ¡æ Cache: "salva estado do player X"
  Cache: armazena em mem?ria
  WorldServer B ¡æ Cache: "carrega player X"
  Cache ¡æ WorldServer B: dados atualizados

Jogador sai do jogo:
  Cache ¡æ Banco: persiste dados finais
  Cache: limpa entrada do player
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `CacheServer.ini` | `PORT` | `5400` | Porta de escuta |
| `CacheServer.ini` | `CORE_IP` | `127.0.0.1` | IP do CoreServer |
| `CacheServer.ini` | `CORE_PORT` | `4001` | Canal do Core usado pelo CacheServer |

---

## Alvo de Moderniza??o (Etapa 3)

Na Etapa 3, parte das responsabilidades do CacheServer pode ser migrada para **Redis**:

```
Atual:  CacheServer customizado em C++ (processo separado)
Futuro: Redis 7 (in-memory data store) + pub/sub para eventos

Benef?cios do Redis:
- Persist?ncia configur?vel (AOF/RDB)
- Cluster nativo para alta disponibilidade
- Pub/Sub para notifica??es do painel admin em tempo real
- Menor c?digo para manter
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-009 | IOCP sem abstra??o de plataforma | ? M?dio | Etapa 4 |
| DT-006 | Logging sem estrutura | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Atualizada a porta real do Cache (`5400`) e registrado o ciclo funcional confirmado em log: `CDPClientArray.Connect: connected key:101 channel:1 addr:127.0.0.1 port:2101`, mostrando o encaminhamento correto do login para o WorldServer |
| 2026-05-01 | docs | Documenta??o inicial criada |
