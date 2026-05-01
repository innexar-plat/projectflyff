# DatabaseServer

> Caminho: `Source/Source/databaseserver/`
> Processo: `Resource/3. Database.exe`
> Porta: **5400**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Carrega e serve os dados est?ticos de recursos do jogo (itens, monstros, habilidades, NPC, mapas, drops) para os outros servidores. ? o primeiro servidor a iniciar ? todos os demais dependem dele estar UP. N?o lida com dados de personagem ou conta; esses ficam com o WorldServer/CacheServer via `_Database/DbManager.cpp`.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [_Common](./Common.md) | Tipos, scanner de props, estruturas de dados do jogo |
| [_Database](./DatabaseLayer.md) | OdbcQuery, gerenciamento de conex?es |
| [_Network](./Network.md) | Comunica??o com outros servidores |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [WorldServer](./WorldServer.md) | Consulta dados de itens, monstros, drops |
| [CacheServer](./CacheServer.md) | Sincroniza dados de recursos |
| [CoreServer](./CoreServer.md) | Distribui??o de dados de recursos |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `databaseserver.cpp/h` | Ponto de entrada e inicializa??o |
| `DPDatabaseSrvr.cpp/h` | Gerenciador de pacotes recebidos dos outros servidores |
| `DbManager.cpp/h` (em `_Database/`) | Queries de dados de personagem e conta (compartilhado) |

---

## Dados Carregados na Inicializa??o

```
propItem.txt      ¡æ propriedades de todos os itens
propMover.txt     ¡æ propriedades de todos os monstros/NPCs
propSkill.txt     ¡æ propriedades de habilidades
propCtrl.txt      ¡æ controles e par?metros gerais
define.h (texto)  ¡æ constantes e IDs do jogo
Lua scripts       ¡æ scripts de quests, NPCs, eventos
```

---

## Fluxo de Inicializa??o

```
1. Leitura de DatabaseServer.ini
2. Conex?o ODBC com bancos de recursos
3. Carregamento de todos os propXXX.txt em mem?ria
4. Carregamento dos scripts Lua
5. Abertura de socket de escuta na porta 5400
6. Sinaliza para outros servidores que dados est?o prontos
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `DatabaseServer.ini` | `PORT` | `5400` | Porta de escuta |
| `DatabaseServer.ini` | `DB_DSN` | `character01` | DSN ODBC para CHARACTER_01_DBF |
| `DatabaseServer.ini` | `LOG_DSN` | `log01` | DSN ODBC para banco de logs |

---

## Banco de Dados

| DSN | Database | Uso |
|---|---|---|
| `character01` | `CHARACTER_01_DBF` | Dados de personagem, invent?rio, guild |
| `log01` | (banco de logs) | Registro de a??es importantes |

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-001 | `_Database/DbManager.cpp:154` ? SQL injection via `sprintf` | ? Cr?tico | Etapa 1 |
| DT-005 | Sem connection pool ? abre/fecha ODBC por query | ? M?dio | Etapa 2 |
| DT-012 | Dados carregados em estruturas globais sem abstra??o | ? M?dio | Etapa 5 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | db | `MAIL_STR_REALTIME`: datas amb?guas corrigidas para formato ISO no SQL |
| 2026-05-01 | docs | Documenta??o inicial criada |
