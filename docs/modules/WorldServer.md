# WorldServer

> Caminho: `Source/Source/WORLDSERVER/`
> Processo: `Resource/7. World.exe`
> Porta: **2101** para `Key 0101` (`PN_WORLDSRVR + Key`)
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

O maior e mais complexo servidor do projeto. Gerencia a simula??o completa do mundo do jogo: movimenta??o de jogadores e monstros, combate, habilidades, invent?rio, quests, guilds, chat, eventos, drops e toda a l?gica de gameplay. ? o servidor com o qual o cliente Neuz se comunica diretamente durante a sess?o de jogo.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [DatabaseServer](./DatabaseServer.md) | Deve estar UP para dados de recursos (items, movers) |
| [CoreServer](./CoreServer.md) | Roteamento inter-servidor |
| [CacheServer](./CacheServer.md) | Cache de estado de personagem |
| [_Database](./DatabaseLayer.md) | Persist?ncia de personagem, invent?rio, guild |
| [_Network](./Network.md) | Comunica??o com clientes e outros servidores |
| [_Common](./Common.md) | Todos os tipos e estruturas do jogo |
| Lua runtime | Scripts de quests, NPCs, eventos, drops |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| Neuz (cliente) | Conecta diretamente para sess?o de jogo |

---

## Estrutura de Arquivos

| Arquivo | Responsabilidade |
|---|---|
| `WorldServer.cpp/h` | Ponto de entrada, inicializa??o, loop principal |
| `User.cpp/h` | Representa??o e l?gica do jogador online |
| `AttackArbiter.cpp/h` | ?rbitro de combate ? calcula e valida dano |
| `ItemScript.cpp/h` | L?gica de scripts de itens (uso, efeitos) |
| `ItemUpgrade.cpp/h` | Sistema de upgrade de itens (+1, +2, ...) |
| `ThreadMng.cpp/h` | Gerenciamento de threads do servidor |
| `DPSrvr.cpp/h` | Servidor de pacotes ? aceita conex?es de clientes |
| `DPDatabaseClient.cpp/h` | Conex?o com DatabaseServer para dados de recursos |
| `DPCoreClient.cpp/h` | Conex?o com CoreServer para roteamento |
| `DPAccountClient.cpp/h` | Verifica??o de conta com AccountServer |
| `WScript.cpp/h` | Engine de scripts do servidor (integra??o Lua) |
| `vmlog.cpp/h` | Log de a??es de jogadores (anticheat b?sico) |
| `Snapshot.cpp/h` | Snapshot de estado do mundo (debug/recovery) |
| `rangda.cpp/h` | Sistema de PvP (Rangda) |
| `slord.cpp/h` | Sistema de Lord do servidor |
| `npchecker.cpp/h` | Verifica??o anti-bot b?sica |

---

## Sistemas Internos

### Sistema de Combate
```
AttackArbiter.cpp
  ⊥ Calcula dano com base em: ataque do atacante, defesa do alvo,
    elementos, buffs ativos, habilidade usada, chance cr?tica
  ⊥ Autoridade do servidor: cliente declara inten??o de ataque,
    servidor calcula e aplica o resultado
  ⊥ Valida??o anti-hack: rejeita dano imposs?vel pela f?rmula
```

### Sistema de Items e Upgrade
```
ItemUpgrade.cpp
  ⊥ Upgrade +1 a +20 com probabilidades configuradas
  ⊥ Prote??o (Protect/Scroll): previne destrui??o em falha
  ⊥ Piercing: adiciona slots de gemas
  ⊥ Sistema de Set: b?nus de conjunto de pe?as

ItemScript.cpp
  ⊥ Itens consum?veis (po??es, scrolls, buff food)
  ⊥ Scripts Lua por item ID para comportamentos customizados
```

### Sistema de Quests e Scripts Lua
```
WScript.cpp
  ⊥ Carrega e executa scripts .lua de quests e NPCs
  ⊥ API exposta para Lua: player, npc, item, world, event
  ⊥ Hot-reload planejado para Etapa 5
```

### Sistema de Guild
```
GuildHouse, GuildWarehouse (via _Common/guild.cpp)
  ⊥ Criar/dissolver guild
  ⊥ Hierarquia de cargos
  ⊥ Warehouse compartilhado
  ⊥ Guerra de guild (GuildWar)
```

### Sistema de Monstros e Spawn
```
CreateMonster.cpp (_Common)
  ⊥ Spawn por ?rea, timer, evento
  ⊥ AI via estados: idle, aggro, combat, retreat
  ⊥ Drop de itens baseado em propMover.txt + tabelas de drop
```

---

## Fluxo de Tick do Servidor

```
Thread principal (WorldServer.cpp)
  ⊥ Timer tick a cada ~50ms (20 ticks/segundo)
  ⊥ Para cada mapa ativo:
      ⊥ Processar movimenta??o de monstros
      ⊥ Processar regenera??o (HP/MP)
      ⊥ Verificar aggro e combate
      ⊥ Processar habilidades com delay
      ⊥ Processar spawns de respawn
  ⊥ Processar pacotes recebidos da fila
  ⊥ Enviar atualiza??es para clientes afetados
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `WorldServer.ini` | `Key` | `0101` | Identificador da inst?ncia; a porta real vira `PN_WORLDSRVR + Key` |
| `WorldServer.ini` | `DB_DSN` | `character01` | DSN ODBC para CHARACTER_01_DBF |
| `WorldServer.ini` | `CORE_IP` | `127.0.0.1` | IP do CoreServer |
| `WorldServer.ini` | `MAX_PLAYER` | ? | M?ximo de jogadores por inst?ncia |
| `WorldServer.ini` | `EXP_RATE` | `1` | Multiplicador de experi?ncia |
| `WorldServer.ini` | `DROP_RATE` | `1` | Multiplicador de drop |

---

## Banco de Dados

| DSN | Database | Tabelas principais | Opera??es |
|---|---|---|---|
| `character01` | `CHARACTER_01_DBF` | `CHARACTER_TBL` | SELECT, INSERT, UPDATE (save) |
| `character01` | `CHARACTER_01_DBF` | `ITEM_TBL` | Invent?rio completo |
| `character01` | `CHARACTER_01_DBF` | `GUILD_TBL` | Dados de guild |
| `log01` | log database | Tabelas de log | INSERT (a??es de jogador) |

---

## Modulariza??o Planejada (Etapa 5)

```
Atual: ~60 arquivos em um ?nico processo sem separa??o clara

Alvo:
WORLDSERVER/
戍式式 modules/
弛   戍式式 combat/        ⊥ AttackArbiter, skills, buffs
弛   戍式式 inventory/     ⊥ items, equipment, drop, trade
弛   戍式式 movement/      ⊥ pathfinding, colis?o, teleport
弛   戍式式 social/        ⊥ party, guild, chat, friends
弛   戍式式 quest/         ⊥ quests, missions, conditions
弛   戍式式 npc/           ⊥ di?logos, lojas, spawn, Lua bridge
弛   戍式式 event/         ⊥ eventos, timers, GM events
弛   戌式式 anticheat/     ⊥ speed hack, damage validator, bot detector
戍式式 core/
弛   戍式式 User.cpp/h
弛   戍式式 WorldServer.cpp/h
弛   戌式式 ThreadMng.cpp/h
戌式式 network/
    戌式式 DPSrvr.cpp/h
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-001 | Queries SQL com `sprintf` em `_Database/DbManager.cpp` | ? Cr?tico | Etapa 1 |
| DT-003 | Pacotes de clientes sem valida??o robusta | ? Cr?tico | Etapa 1 |
| DT-004 | nProtect GameGuard referenciado mas chave expirada | ? M?dio | Etapa 1 |
| DT-005 | Sem connection pool ODBC | ? M?dio | Etapa 2 |
| DT-010 | Lua 5.0/5.1 sem inteiros 64-bit | ? Baixo | Etapa 5 |
| DT-012 | C?digo monol?tico sem m?dulos claros | ? M?dio | Etapa 5 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Corrigida a documentacao da porta real: para `Key 0101`, o WorldServer escuta em `2101`, nao em `23000`. O ciclo funcional confirmado em runtime mostrou o World registrado no Core como `world:101` e conectado pelo Cache em `127.0.0.1:2101` |
| 2026-05-01 | docs | Documenta??o inicial criada |
