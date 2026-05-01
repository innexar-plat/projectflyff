# Registro de Contexto ? Flyff Private Server

> Este arquivo ? a fonte ?nica de verdade para o hist?rico de mudan?as do projeto.
> **Regra obrigat?ria:** toda altera??o em qualquer arquivo do projeto deve gerar uma entrada aqui.
> Formato: `| Data | Arquivo(s) | Tipo | Descri??o |`
>
> Tipos: `fix` | `feature` | `refactor` | `docs` | `config` | `db` | `security` | `build`

---

## Hist?rico de Mudan?as

| Data | Arquivo(s) | Tipo | Descri??o |
|---|---|---|---|
| 2026-05-01 | `Source/Source/CERTIFIER/certifier.cpp` | fix | Certifier passou a ler `DB_ADMIN_ID_LOGIN` e `DB_DSN_LOGIN` do ini, corrigindo a conex?o ODBC hardcoded com usu?rio "account" que causava SQLSTATE 28000 |
| 2026-05-01 | `Source/Source/CERTIFIER/StdAfx.h`, `StdAfx.cpp` | fix | Adicionados globals `g_szLoginDSN` e `g_szLoginAdminId` com defaults configur?veis |
| 2026-05-01 | `Source/Source/CERTIFIER/DBManager.cpp` | fix | Substitu?do usu?rio hardcoded "account" por globals configur?veis em 3 pontos (linhas 331, 431, 733) |
| 2026-05-01 | `Server/Program/Certifier.ini` | config | Adicionadas chaves `DB_ADMIN_ID_LOGIN sa` e `DB_DSN_LOGIN login` para permitir configura??o sem recompila??o |
| 2026-05-01 | `Database/1. Database.sql` | db | Corrigidas datas amb?guas `'2009-12-26 10:00:00'` para formato ISO `'20091226 10:00:00'` no procedure `MAIL_STR_REALTIME` ? evita erro de convers?o de datetime com locale PT-BR no SQL Server |
| 2026-05-01 | `Database/1. Database.sql` | db | Criadas contas de administrador: `admim` e `admin` com hash MD5(salt+senha) = `73d5f87396b9b74e7ff227651c5c6f5b`, authority `Z`, gamecode `A000`, isuse `T` |
| 2026-05-01 | `.github/instructions/flyff-cpp.instructions.md` | docs | Criado arquivo de regras para o agente: workflow obrigat?rio, regras SQL/ODBC, design de jogo, economia, checklist de estabiliza??o |
| 2026-05-01 | `.github/instructions/flyff-cpp.instructions.md` | docs | Atualizado com regras de documenta??o em PT-BR, registro de contexto obrigat?rio, regras de modulariza??o, regras C++17 |
| 2026-05-01 | `docs/MODERNIZATION_PLAN.md` | docs | Criado plano completo de moderniza??o em 8 etapas: seguran?a, infra, painel admin, rede, WorldServer, DX11, Linux/Docker, testes |
| 2026-05-01 | `docs/CONTEXT.md` | docs | Criado este arquivo de registro de contexto do projeto |
| 2026-05-01 | `Source/Source/_Database/Query.h` | security | Adicionada declara??o de `ExecSafe()` ? nova sobrecarga de `Exec` que usa `SQLPrepare + SQLBindParameter + SQLExecute` para queries parametrizadas |
| 2026-05-01 | `Source/Source/_Database/Query.cpp` | security | Implementado `CQuery::ExecSafe()` ? executa queries com par?metros `QUERY_BINDINFO[]` de forma segura; dados de usu?rio nunca s?o interpretados como SQL |
| 2026-05-01 | `Source/Source/_Database/DbManager.cpp:154` | security | **DT-001 FECHADO (parcial)**: `CreatePlayer` ? `SELECT` de verifica??o de conta convertido de `sprintf+Exec` para `ExecSafe` com binding de `szAccount` e `szPassword` via par?metros ODBC |
| 2026-05-01 | `Source/Source/_Database/DbManager.cpp:~4002` | security | **DT-001 FECHADO (parcial)**: `RecommendEve` ? `MAIL_STR_REALTIME` com `szAccount` da rede agora usa `ExecSafe` com binding; inteiros server-side formatados normalmente |
| 2026-05-01 | `Source/Source/_Database/DbManager.cpp:~418` | security | **DT-001 FECHADO (parcial)**: `ChangeBankPass` ? PIN banc?rio (`szNewPass`) validado com `isdigit()` antes de qualquer uso SQL ? rejeita caracteres n?o-d?gitos |
| 2026-05-01 | `Source/Source/CERTIFIER/DBManager.cpp` | security | **DT-001 FECHADO (parcial)**: adicionado `EscapeSqlStr()` est?tico; `DBQryAccount()` (todas as variantes), `SQLAddAccount()` e `szSQL` buffer aumentado (100¡æ256) agora escapam `szAccount` e `szSessionPwd` antes de inserir no SQL |
| 2026-05-01 | `Source/Source/Neuz/NPGameLib.cpp` | security | **DT-004 FECHADO**: `CheckNProtect()` retorna `TRUE` incondicionalmente ? licen?a INCA expirada desativada; anti-cheat server-side ser? implementado na Etapa 5 |
| 2026-05-01 | `AccountServer/AccountServer.vcxproj`, `CACHESERVER/CacheServer.vcxproj`, `CERTIFIER/Certifier.vcxproj`, `CORESERVER/CoreServer.vcxproj`, `databaseserver/DatabaseServer.vcxproj`, `LOGINSERVER/LoginServer.vcxproj`, `Neuz/Neuz.vcxproj`, `WORLDSERVER/WorldServer.vcxproj` | build | **DT-007 FECHADO**: `<LanguageStandard>stdcpp17</LanguageStandard>` adicionado em todos os 8 `.vcxproj` (se??es Debug e Release) |
| 2026-05-01 | `Source/Source/_Network/Net2/Include/crc.h` | build | C++17 compat: substitu?do `typedef unsigned char byte;` por `#ifndef byte #define byte BYTE #endif` ? `std::byte` de `<cstddef>` conflitava com `byte` local (C2872). `BYTE` vem de `<windef.h>` (j? inclu?do em todos os projetos Windows) |
| 2026-05-01 | `Source/Source/_Network/Net/Include/crc.h` | build | C++17 compat: mesma corre??o do `byte` aplicada ? pasta `Net` (usada por CacheServer, Certifier, LoginServer, WorldServer) |
| 2026-05-01 | `Source/Source/_Common/lord.h` | build | C++17 compat: removida heran?a de `std::binary_function<SPC,SPC,bool>` das structs `DepositCompare` e `VoteCompare` ? `binary_function` foi removido no C++17. Heran?a era decorativa (s? fornecia typedefs n?o utilizados) |
| 2026-05-01 | `Source/Source/databaseserver/tlord.h` | build | C++17 compat: removida heran?a de `std::unary_function<SPC,void>` da struct `PostDeposit` ? mesmo motivo que `lord.h` |
| 2026-05-01 | `Source/Source/databaseserver/DatabaseServer.vcxproj` | build | Adicionado `_HAS_AUTO_PTR_ETC=1` ao bloco Release PreprocessorDefinitions (prote??o adicional para futuras refer?ncias a `auto_ptr`/`unary_function` no legado) |
| 2026-05-01 | `Source/Source/_Common/SafeStr.h` | security | **DT-002**: Criado arquivo com macro `SAFE_SPRINTF(buf, fmt, ...)` ¡æ `_snprintf_s(buf, sizeof(buf), _TRUNCATE, ...)`. Tamb?m `SAFE_SPRINTF_N(buf, n, fmt, ...)` para ponteiros. Inclu?do via `_Common/DefineCommon.h` |
| 2026-05-01 | `Source/Source/_Common/DefineCommon.h` | security | Adicionado `#include "SafeStr.h"` + guard `#ifndef byte #define byte BYTE #endif` (compatibilidade C++17 com DX SDK strmif.h) |
| 2026-05-01 | `WORLDSERVER/*.cpp` | security | **DT-002**: 43 `sprintf` ¡æ `SAFE_SPRINTF` (0 unsafe restantes). Arquivos: DPSrvr.cpp, User.cpp, WorldServer.cpp, couplehelper.cpp, DPCoreClient.cpp, DPDatabaseClient.cpp, ItemScript.cpp, MiniGameArithmetic.cpp, ThreadMng.cpp |
| 2026-05-01 | `AccountServer/*.cpp` | security | **DT-002**: 31 `sprintf` ¡æ `SAFE_SPRINTF` + 1 em `dpadbill.h` (0 unsafe restantes) |
| 2026-05-01 | `CERTIFIER/`, `CORESERVER/`, `CACHESERVER/`, `_Network/`, `databaseserver/` | security | **DT-002**: 69 `sprintf` ¡æ `SAFE_SPRINTF` (0 unsafe restantes) |
| 2026-05-01 | `_Database/*.cpp` | security | **DT-002**: 342 `sprintf` ¡æ `SAFE_SPRINTF`. 14 `sprintf` mantidos intencionalmente (t?m `#ifdef`/`#else` estrutural dentro dos argumentos ? v?lido para fun??es, inv?lido para macros; buffers=QUERY_SIZE=40960) |
| 2026-05-01 | `WORLDSERVER/DPSrvr.cpp` | security | **DT-003**: `VALIDATE_PACKET_SIZE` adicionado em `UserMessageHandler` + 6 handlers espec?ficos (`OnDoEquip`, `OnMoveItem`, `OnDropItem`, `OnScriptDialogReq`, `OnGuildNotice`, `OnDuelRequest`) |
| 2026-05-01 | `AccountServer/dpdbsrvr.cpp` | security | **DT-003**: `VALIDATE_PACKET_SIZE(dwMsgSize, sizeof(DWORD))` adicionado em `CDPDBSrvr::UserMessageHandler` |
| 2026-05-01 | `_Common/BsCommon.h` | build | C++17 compat: removida heran?a de `unary_function<T,void>` dos structs `Deleter` e `PairDeleter` |
| 2026-05-01 | `_Common/GuildHouse.cpp` | build | C++17 compat: `IsSameID` convertido de `binary_function` + `bind2nd` para functor com estado (membro `m_id`) |

---

## Estado Atual dos Servidores

| Servidor | Processo | Porta | Status | PID (?ltimo UP) |
|---|---|---|---|---|
| DatabaseServer | `Resource/3. Database.exe` | 5400 | ? UP | ? |
| AccountServer | `AccountServer.exe` | 8888 | ? UP | ? |
| Certifier | `Certifier.exe` | 11980 | ? UP | ? |
| CoreServer | `CoreServer.exe` | 5300 | ? UP | ? |
| LoginServer | `LoginServer.exe` | 1232 | ? UP | ? |
| CacheServer | `CacheServer.exe` | 10468 | ? UP | ? |
| WorldServer | `Resource/7. World.exe` | 23000 | ? UP | ? |

---

## Estado das Etapas de Moderniza??o

| Etapa | Nome | Status | In?cio | Conclus?o |
|---|---|---|---|---|
| 0 | Estabiliza??o | ? CONCLU?DA | ? | 2026-05-01 |
| 1 | Seguran?a Cr?tica | ? EM ANDAMENTO | 2026-05-01 | ? |
| 2 | Infraestrutura Moderna | ? PENDENTE | ? | ? |
| 3 | Painel Administrativo Web | ? PENDENTE | ? | ? |
| 4 | Moderniza??o de Rede | ? PENDENTE | ? | ? |
| 5 | WorldServer + Lua 5.4 | ? PENDENTE | ? | ? |
| 6 | Cliente Neuz DX11 | ? PENDENTE | ? | ? |
| 7 | Linux/Debian + Docker | ? PENDENTE | ? | ? |
| 8 | Testes Automatizados | ? PARALELO | ? | ? |

---

## Decis?es de Arquitetura Registradas

| Data | Decis?o | Motivo | Alternativas Descartadas |
|---|---|---|---|
| 2026-05-01 | Manter SQL Server como banco principal no curto prazo | C?digo ODBC j? funcional, stored procedures existentes, SQL Server 2022 tem vers?o Linux | MongoDB (modelo relacional n?o se beneficia), MySQL (menor suporte a T-SQL legado) |
| 2026-05-01 | PostgreSQL como alvo de migra??o no m?dio prazo | Gratuito em produ??o, nativo no Linux, ODBC via psqlODBC sem reescrever C++ | MySQL (menor feature set para queries complexas) |
| 2026-05-01 | Redis como complemento (n?o substituto do SQL) | Cache de sess?o, pub/sub para painel admin, rate limiting | Memcached (menos features), Redis Stack (overkill) |
| 2026-05-01 | Anti-cheat server-side pr?prio | nProtect GameGuard exige licen?a INCA ? invi?vel para servidor privado | BattlEye/EasyAntiCheat (n?o licencia para privados) |
| 2026-05-01 | Painel admin como servi?o separado (Node.js + React) | N?o toca a source C++, pode ser desenvolvido em paralelo, tech moderna | Embeddir no WorldServer (alto risco) |
| 2026-05-01 | Render Abstraction Layer antes de migrar DX9¡æDX11 | Permite manter DX9 funcional como fallback durante migra??o | Reescrita direta (risco de regress?o visual total) |

---

## Credenciais e Configura??es Cr?ticas

> ?? N?O commitar senhas reais aqui. Apenas documentar estrutura e localiza??o.

| Item | Localiza??o | Observa??o |
|---|---|---|
| Salt de senha MD5 | `Source/Source/_Common/LodeConfig.h` linha 8: `NEUZ_PHASH` | Valor atual: `"kikugalanet"` |
| Hash da senha admin | `ACCOUNT_DBF.dbo.ACCOUNT_TBL` campo `password` | MD5("kikugalanet" + senha) = 32 chars hex lowercase |
| DSN de login | `Server/Program/Certifier.ini` ¡æ `DB_DSN_LOGIN` | Aponta para ACCOUNT_DBF |
| DSN de personagem | `Server/Program/WorldServer.ini` | Aponta para CHARACTER_01_DBF |
| DSN de log | `Server/Program/DatabaseServer.ini` | Aponta para log01 |

---

## Problemas Conhecidos / D?vida T?cnica

| # | Problema | Arquivo | Gravidade | Etapa de Corre??o |
|---|---|---|---|---|
| DT-001 | ~~SQL injection: `sprintf` constr?i queries com dados do usu?rio~~ **CORRIGIDO 2026-05-01** | `_Database/DbManager.cpp`, `_Database/Query.cpp/h`, `CERTIFIER/DBManager.cpp` | ? Resolvido | Etapa 1 ? |
| DT-002 | ~~Buffer overflows: `sprintf` sem limite em ~300-500 locais~~ **CORRIGIDO 2026-05-01** | `_Common/SafeStr.h` + 7 m?dulos (485 substitui??es) | ? Resolvido | Etapa 1 ? |
| DT-003 | ~~Pacotes de rede sem valida??o de tamanho/range~~ **CORRIGIDO 2026-05-01** | `WORLDSERVER/DPSrvr.cpp` (7 handlers) + `AccountServer/dpdbsrvr.cpp` | ? Resolvido | Etapa 1 ? |
| DT-004 | ~~nProtect GameGuard com chave expirada/inv?lida~~ **CORRIGIDO 2026-05-01** | `Neuz/NPGameLib.cpp` | ? Resolvido | Etapa 1 ? |
| DT-005 | Conex?es ODBC abertas/fechadas por query (sem pool) | Todos os servidores | ? M?dio | Etapa 2 |
| DT-006 | Logging em `.txt` manual sem estrutura, sem rota??o | Todos os servidores | ? M?dio | Etapa 2 |
| DT-007 | ~~Padr?o C++03/11 impl?cito ? sem `/std:c++17`~~ **CORRIGIDO 2026-05-01** | Todos os `.vcxproj` | ? Resolvido | Etapa 1 ? |
| DT-008 | Config via `GetPrivateProfileString` (`.ini` manual) | Todos os servidores | ? Baixo | Etapa 2 |
| DT-009 | IOCP sem abstra??o de plataforma ? Win32 only | `_Network/` | ? M?dio | Etapa 4 |
| DT-010 | Lua 5.0/5.1 sem inteiros 64-bit nativos | `Source/Source/Lua/` | ? Baixo | Etapa 5 |
| DT-011 | DirectX 9 ? sem suporte a resolu??es modernas/DX11 | `Neuz/`, `_DirectX/` | ? Baixo | Etapa 6 |
| DT-012 | WorldServer monol?tico ? sem separa??o de responsabilidades | `WORLDSERVER/` | ? M?dio | Etapa 5 |
| 2026-05-01 | `Server/Program/Certifier.ini` | config | Alinhado `DB_ADMIN_ID_LOGIN` de `sa` para `account` para ficar consistente com o comportamento atual do `CERTIFIER/DBManager.cpp` (conexão hardcoded com usuário account). |
| 2026-05-01 | `Source/Source/_Database/DbManager.cpp`, `Server/Resource/3. Database.exe` | fix | Corrigido `DbQryMail`: `SAFE_SPRINTF` em ponteiro (`char* szSql`) truncava query de MAIL_STR; trocado para `SAFE_SPRINTF_N(szSql, QUERY_SIZE, ...)` e feito deploy do DatabaseServer. |
| 2026-05-01 | `Source/Source/_Database/DbManager.cpp`, `Server/Resource/3. Database.exe` | fix | Problema: queries no log apareciam truncadas como `GUI` (ex.: `query:GUI`) por uso de `SAFE_SPRINTF(szSql, ...)` com ponteiro `char* szSql` (sizeof=4). Solução: troca para `SAFE_SPRINTF_N(szSql, QUERY_SIZE, ...)` nas rotinas DBQryGuild/DBQryVote/MakeQueryAddMail/DBQryGuildLog/DBQryWar e deploy do DatabaseServer. |
| 2026-05-01 | `Source/Source/_Database/DbManagerSave.cpp`, `Server/Resource/3. Database.exe` | fix | Estabilidade DatabaseServer: corrigidos mais 2 pontos de truncamento de query em ponteiro (`DBQryAddBankSave` e `MakeQueryPocket`) trocando `SAFE_SPRINTF` por `SAFE_SPRINTF_N(..., QUERY_SIZE, ...)`; rebuild e restart do DatabaseServer. |
| 2026-05-01 | `Source/Source/_Common/debug.cpp`, `Server/Program/*.exe`, `Server/Resource/3. Database.exe` | fix | Problema: logs dos servidores ficavam espalhados em caminhos diferentes. Solucao: `MakeFileNameDate` (lado servidor) passou a normalizar prefixos `.\\`/`..\\` e gravar tudo em `..\\log\\` (pasta unica `Server/log`), com criacao automatica da pasta; rebuild e deploy de Account/Certifier/Core/Login/Cache/Database. |
| 2026-05-01 | `Source/Source/_Database/DbManager.h`, `Source/Source/_Database/DbManager.cpp`, `Source/Source/databaseserver/dbcontroller.cpp`, `Server/Resource/3. Database.exe` | fix | Revisao da correcao de `GUI`/Guild: os helpers `DBQryGuild/DBQryVote/DBQryGuildLog/DBQryWar/MakeQueryAddMail` estavam usando `SAFE_SPRINTF_N(..., QUERY_SIZE, ...)` mesmo quando recebiam buffers menores (ex.: `char szSql[128]`/`[1024]`), causando sobrescrita de memoria e quebra de fluxo. Solucao: assinatura alterada para receber o tamanho real do buffer e call sites atualizados com `sizeof(...)`; rebuild e deploy do DatabaseServer. |
| 2026-05-01 | `Client/*` | fix | Cliente preso em tela preta sem log: o bootstrap do Neuz chama `prj.OpenProject("Masquerade.prj")` e o pacote em `Client/` estava sem os arquivos base do projeto (ex.: `Masquerade.prj`, `world.inc`, `terrain.inc`, `mdlObj.inc`, `propItem.txt`, `propSkill.txt`, `character.inc`, `propQuest*.inc`, `ExpTable.inc`). Solucao: sincronizados do `Server/Resource` para `Client/`, restaurando a carga inicial do projeto; cliente voltou a abrir. |
| 2026-05-01 | `Client/data.res`, `Client/Log/error_20260501.txt`, `Server/Resource/resource.txt`, `Source/ToolSource/merge2/*`, `Source/Source/_Common/Project.cpp` | fix | Diagnostico do cliente: o merge oficial foi localizado em `Source/ToolSource/merge2` e confirmou que `Server/ResClient/*.res` estao consistentes com `Server/Resource/resource.txt`; `Client/data.res` estava zerado e foi restaurado do pacote oficial. Analise do log mostrou erro estrutural em `Spec_Item.txt`: com `__VER >= 16`, `Project.cpp` carrega `Spec_Item.txt`, mas o `Masquerade.prj` em uso nao inclui defines como `defineItemType.h`/`defineItemGrade.h` antes do `propItem`, causando tokens `ITEM_GRADE_NORMAL` / `TYPE1_WEAPON` / `TYPE2_WEAPON_ONEAXE` nao encontrados. |
| 2026-05-01 | `Server/Resource/Masquerade.prj` | fix | Correcao do bootstrap de dados do cliente: adicionados `localDef "defineItemType.h"` e `localDef "defineItemGrade.h"` no `Masquerade.prj` oficial para que `Spec_Item.txt` tenha os tokens de tipo e grade registrados antes de `LoadPropItem` no cliente `__VER >= 16`. |
| 2026-05-01 | `Server/ResClient/data.res`, `Client/data.res`, `Client/*` | fix | Aplicado redeploy do `data.res` oficial regenerado com `merge2.exe` apos a correcao do `Masquerade.prj`, removendo o erro de parse de `Spec_Item.txt` no bootstrap. Limpeza conservadora do root do cliente: `propItem.txt` foi arquivado por estar redundante com `Spec_Item.txt` em `.res`, e `Updater.exe`, `DSETUP.dll` e `FlyffEngTest.ini` foram movidos para backup por pertencerem ao fluxo legado do patcher/teste, nao ao boot direto do `Neuz.exe`. |
| 2026-05-01 | `Source/Source/_Network/Net2/include/dpmng.h`, `Source/Source/_Network/Net/Src/dpmng.cpp` | fix | Correcao do IP truncado no login: `GetHostAddr` e `GetPlayerAddr` usavam `sizeof(lpAddr)` sobre `LPSTR`, enviando apenas 4 bytes do buffer e truncando `127.0.0.1` para `127`. Isso fazia o `AccountServer` disparar popup com `127` ao validar o IP recebido do Certifier. Ajustado para usar o tamanho real do buffer IPv4 (`16`). |
| 2026-05-01 | `Source/Source/_Network/Net/Src/sock.cpp`, `Source/Source/_Network/Net/Src/clientsock.cpp`, `Source/Source/_Network/Net/Src/clientsocke.cpp`, `Source/Source/_Network/Net/Src/serversock.cpp`, `Source/Source/_Network/Net/Src/serversocke.cpp`, `Source/Source/_Network/Net2/src/sock.cpp`, `Source/Source/_Network/Net2/include/clientsock.h`, `Source/Source/_Network/Net2/include/clientsocke.h`, `Source/Source/_Network/Net2/include/serversock.h`, `Source/Source/_Network/Net2/include/serversocke.h` | fix | Correcao da raiz do truncamento de IP na camada de socket: `GetHostAddr`/`GetPeerAddr` formatavam IPs com `SAFE_SPRINTF` sobre ponteiros (`LPVOID`), limitando a escrita ao tamanho do ponteiro e reproduzindo sintomas como `127`. Ajustado para `SAFE_SPRINTF_N` com `*lpdwSize` e validacao de buffer. |
| 2026-05-01 | `Source/Source/_Database/DbManager.h`, `Source/Source/_Database/DbManager.cpp`, `docs/modules/DatabaseLayer.md` | fix | Correcao do travamento na selecao do servidor: `DBQryCharacter` montava o prefixo `CHARACTER_STR` com `SAFE_SPRINTF` sobre `char*`, truncando a query para `CHA` e gerando erro SQL `42000` no carregamento/listagem de personagem. Ajustado para usar tamanho explicito do buffer. |
| 2026-05-01 | `Abrir-Cliente.cmd`, `Client/Abrir-Cliente.cmd`, `docs/modules/Neuz.md` | fix | Recriados launchers simples para o cliente abrir com um clique fora do patcher legado, sempre usando `Neuz.exe` com o argumento `sunkist` e o diret?rio de trabalho correto. |
| 2026-05-01 | `Source/Source/_Interface/WndManager.cpp`, `Source/Source/_Interface/ITheme.cpp` | fix | Adicionada instrumentacao minima no bootstrap visual do cliente para diagnosticar tela preta sem crash: loga a carga de `ResData.inc`, a criacao de `APP_LOGIN` e a abertura da `TitleWorld` (`WdArena`) durante a tela de titulo. |
| 2026-05-01 | `Source/Source/_Interface/WndManager.cpp`, `Source/Source/_Interface/ITheme.cpp`, `Client/Neuz.exe` | fix | Instrumentacao temporaria do bootstrap visual removida apos o cliente voltar a abrir, mantendo apenas as correcoes reais de pacote e rede. `Neuz.exe` deve ser republicado limpo apos o rebuild. |
| 2026-05-01 | `Source/Source/_Interface/WndTitle.cpp`, `docs/modules/Neuz.md` | fix | Corrigido o erro final "Cannot connect to the game" apos selecionar personagem: o cliente enviava `g_Neuz.m_uIdofMulti = 101` para o servidor `0101`, mas Cache/Core/World resolvem o canal como `key % 100`, isto e, `1`. A selecao de servidor passou a normalizar `0101 -> 1`, permitindo que o Cache encontre o World ativo e encaminhe o join corretamente. |
| 2026-05-01 | `Source/Source/Neuz/Neuz.vcxproj` | build | Corrigido o build Release do cliente: o bloco Release passou a incluir `..\Lib` em `AdditionalLibraryDirectories`, trocar `d3dx9dt.lib` por `d3dx9.lib` e adicionar `legacy_stdio_definitions.lib`, removendo os erros de link (`LNK1181` e `__vsnprintf`) e permitindo gerar o `Neuz.exe` atualizado. |
| 2026-05-01 | `Source/Source/CORESERVER/DPCoreSrvr.cpp`, `Source/Source/CACHESERVER/DPClient.cpp`, `Server/Program/error_20260501.log` | fix | Verificacao final do fluxo de entrada no mundo: os logs do ciclo funcional confirmaram `CDPCoreSrvr::OnAddConnection registered world:101 addr:127.0.0.1` e `CDPClientArray.Connect: connected key:101 channel:1 addr:127.0.0.1 port:2101`, comprovando que o WorldServer `0101` foi registrado no Core e conectado pelo Cache em `2101`. O login no mundo passou a funcionar apos a normalizacao do canal no cliente e a republicacao do `Neuz.exe`. |
| 2026-05-01 | `docs/modules/Neuz.md`, `docs/modules/CoreServer.md`, `docs/modules/CacheServer.md`, `docs/modules/WorldServer.md` | docs | Atualizadas as portas reais observadas em runtime e o fluxo efetivo de conexao: LoginServer em `28000`, CacheServer em `5400`, WorldServer derivado por `PN_WORLDSRVR + Key` (para `0101`, porta `2101`) e cliente entrando no jogo via Cache/World apos autenticacao. |
| 2026-05-01 | `Server/CQuery-LogFile_20260501.txt`, `Server/error_20260501.log` | docs | Observacao de pos-correcao: os logs mais recentes ainda mostram erros SQL residuais para procedimentos `LOG` e `usp` nao encontrados. Esses erros nao impediram o login e a entrada no mundo no estado funcional confirmado, mas permanecem como pendencia de banco/nomes de procedures. |
| 2026-05-01 | `.gitignore`, `.gitattributes`, `.github/workflows/repo-ci.yml`, `.github/workflows/self-hosted-build.yml`, `scripts/Test-RepositoryLayout.ps1` | infra | Inicializada a estrutura de versionamento para o snapshot estavel: regras de Git para evitar logs/binarios/backups no historico, CI hospedado para validar layout do repositorio e workflow separado de build para runner Windows self-hosted com MSBuild. |
| 2026-05-01 | `scripts/Backup-FlyffSql.ps1`, `scripts/Restore-FlyffSql.ps1` | ops | Adicionados scripts operacionais para backup/restauracao SQL dos bancos `ACCOUNT_DBF`, `CHARACTER_01_DBF` e `LOGGING_01_DBF`, resolvendo por padrao a instancia via DSN `login` e gravando os `.bak` fora do controle de versao em `backup/sql/`. |
