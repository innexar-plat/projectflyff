# _Common ? C?digo Compartilhado

> Caminho: `Source/Source/_Common/`
> Tipo: **Biblioteca compartilhada** (linkada em todos os m?dulos)
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Cont?m todos os tipos, estruturas e algoritmos compartilhados entre servidores e cliente. ? o n?cleo do modelo de dados do jogo: defini??es de itens, monstros, habilidades, personagens, c?mera, f?sica, anima??o, IA, scripting, e muito mais. Qualquer mudan?a aqui pode afetar todos os outros m?dulos.

---

## ?? Regra de ouro

> **Nunca adicionar l?gica server-only ou client-only em `_Common`.**
> `_Common` deve conter apenas c?digo que funciona corretamente nos dois contextos.
> L?gica espec?fica vai no m?dulo correto.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| Lua runtime | Script de quests, eventos, NPCs |
| Win32 API | Tipos e I/O b?sicos |

### ? usado por
| M?dulo | Motivo |
|---|---|
| Todos | Tipos e estruturas fundamentais do jogo |

---

## Arquivos Cr?ticos

| Arquivo | Descri??o |
|---|---|
| `LodeConfig.h` | Constantes globais do servidor: salt de senha (`NEUZ_PHASH`), flags de feature |
| `DefineCommon.h/cpp` | Todos os IDs e constantes de jogo (item IDs, skill IDs, classe IDs) |
| `Mover.cpp/h` | Entidade base para jogadores, monstros, NPCs ? a classe mais central do jogo |
| `Item.cpp/h` | Estrutura e l?gica de itens |
| `scanner.cpp/h` | Parser de arquivos de configura??o do jogo (propItem.txt, etc.) |
| `Script.cpp/h` | Engine de scripts de di?logo e quests |
| `Chatting.cpp/h` | Sistema de chat e comandos GM |
| `World.cpp/h` | Representa??o do mundo e mapas |
| `Camera.cpp/h` | Sistema de c?mera (cliente) |
| `Particle.cpp/h` | Sistema de part?culas (cliente) |
| `guild.cpp/h` | Estrutura de dados de guild |
| `party.cpp/h` | Estrutura de dados de party |
| `quest.cpp/h` (via EventLua) | Sistema de quests |

---

## Configura??o Global de Seguran?a (LodeConfig.h)

```cpp
// Source/Source/_Common/LodeConfig.h linha 8:
// Salt utilizado no hash MD5 de senhas
#define NEUZ_PHASH "kikugalanet"   // salt MD5 da senha

// Flag que ativa criptografia de senha no cliente:
// (definida em Neuz/WinMain.rc)
// IDS_ENCRYPTPWD = "1"  ⊥ ativa MD5 com salt
// IDS_ENCRYPTPWD = "0"  ⊥ senha em texto puro (NUNCA usar em produ??o)
```

---

## Classe Mover ? Entidade Central

```
CMover ? a classe base de TODAS as entidades m?veis:
  戍式式 CUser   ⊥ jogador (servidor)
  戍式式 CMover  ⊥ monstro/NPC gen?rico
  戌式式 CObj    ⊥ objeto est?tico

Cont?m:
  - Posi??o (X, Y, Z) e orienta??o
  - Stats (HP, MP, ATK, DEF, SPD, etc.)
  - Estado de AI (idle, combat, flee, dead)
  - Invent?rio de buffs ativos
  - Refer?ncia ao mapa atual
```

---

## Sistema de Scripting Lua

```
LuaBase.cpp/h    ⊥ inicializa??o do runtime Lua, registro de fun??es C++
ScriptLib.cpp    ⊥ biblioteca de fun??es expostas para scripts
EventLua.cpp/h   ⊥ bridge entre eventos do servidor e scripts Lua
Script.cpp/h     ⊥ executor de scripts de di?logo de NPC

API Lua exposta (exemplos):
  player.GetLevel(pid)
  player.GiveItem(pid, itemid, count)
  player.GiveExp(pid, amount)
  npc.SetDialog(npcid, "texto")
  world.Announce("mensagem global")
  event.Schedule(delay_ms, callback)
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-002 | `sprintf` sem limite em dezenas de fun??es utilit?rias | ? Cr?tico | Etapa 1 |
| DT-007 | Padr?o C++03/11 ? macros em vez de enum class, raw arrays | ? M?dio | Etapa 2 |
| DT-010 | Lua 5.0/5.1 ? inteiros truncam IDs > 2^31 | ? Baixo | Etapa 5 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Documenta??o inicial criada |
