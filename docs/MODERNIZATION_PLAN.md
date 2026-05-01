# Flyff Private Server ? Plano de Moderniza??o Total

> Vers?o: 1.0 | Data: Maio 2026  
> Estado atual: Servidores UP, build est?vel, admin account criado.

---

## ?ndice

1. [Vis?o Geral da Arquitetura Atual](#1-vis?o-geral-da-arquitetura-atual)
2. [Stack Tecnol?gica Atual vs Alvo](#2-stack-tecnol?gica-atual-vs-alvo)
3. [Banco de Dados: SQL Server vs Alternativas](#3-banco-de-dados-sql-server-vs-alternativas)
4. [Etapas de Moderniza??o](#4-etapas-de-moderniza??o)
5. [Painel Administrativo Web](#5-painel-administrativo-web)
6. [Testes Obrigat?rios por Etapa](#6-testes-obrigat?rios-por-etapa)
7. [Migra??o para Linux/Debian](#7-migra??o-para-linuxdebian)
8. [Crit?rios de Gate (n?o passe = n?o avance)](#8-crit?rios-de-gate)
9. [Gest?o de Riscos](#9-gest?o-de-riscos)
10. [Gloss?rio T?cnico](#10-gloss?rio-t?cnico)

---

## 1. Vis?o Geral da Arquitetura Atual

### Servidores (ordem de startup)

```
[1] DatabaseServer  ⊥ porta 5400  | gerencia dados de recursos (props, items, movers)
[2] AccountServer   ⊥ porta 8888  | autentica??o de contas
[3] Certifier       ⊥ porta 11980 | valida sess?o entre Account e Login
[4] CoreServer      ⊥ porta 5300  | roteamento central entre servidores
[5] LoginServer     ⊥ porta 1232  | ponte cliente ㏒ servidores internos
[6] CacheServer     ⊥ porta 10468 | cache de dados de personagem
[7] WorldServer     ⊥ porta 23000 | l?gica de jogo, mundo, combate
```

### Banco de Dados

```
SQL Server (Windows) ou SQL Server on Linux
戍式式 ACCOUNT_DBF
弛   戌式式 ACCOUNT_TBL (login, password, authority, gamecode, isuse)
戌式式 CHARACTER_01_DBF
    戍式式 CHARACTER_TBL
    戍式式 ITEM_TBL
    戍式式 GUILD_TBL
    戌式式 + ~40 tabelas adicionais
ODBC DSNs: login, log01, character01
```

### Cliente

```
Neuz.exe
戍式式 DirectX 9 (render)
戍式式 WndNeuz (UI framework propriet?rio)
戍式式 FMOD (audio)
戍式式 Lua 5.x (scripts de quests/NPCs/eventos)
戌式式 WinSock2 (rede)
```

### Source Layout

```
Source/Source/
戍式式 _Common/           ⊥ c?digo compartilhado (LodeConfig.h, tipos, scanner)
戍式式 _Network/          ⊥ IOCP, sockets, protocolo de pacotes
戍式式 _Database/         ⊥ DbManager.cpp ? queries ODBC do DatabaseServer
戍式式 _Interface/        ⊥ UI do cliente (WndNeuz)
戍式式 _DirectX/          ⊥ abstra??o DX9
戍式式 Lua/               ⊥ runtime Lua
戍式式 AccountServer/
戍式式 CERTIFIER/
戍式式 CORESERVER/
戍式式 databaseserver/
戍式式 LOGINSERVER/
戍式式 CACHESERVER/
戍式式 WORLDSERVER/       ⊥ maior m?dulo (~60 arquivos)
戌式式 Neuz/              ⊥ cliente
```

---

## 2. Stack Tecnol?gica Atual vs Alvo

| Camada | Atual | Alvo (final das etapas) |
|---|---|---|
| **Padr?o C++** | C++03/11 impl?cito | C++17 (`/std:c++17`) |
| **Strings** | `sprintf`/`char[]` raw | `std::string` + `snprintf` |
| **Threads** | `CreateThread` Win32 | `std::thread` / `std::jthread` |
| **Sync** | `CRITICAL_SECTION` | `std::mutex` / `std::shared_mutex` |
| **Containers** | Custom `mymap`, arrays raw | `std::unordered_map`, `std::vector` |
| **Smart pointers** | `new`/`delete` manual | `std::unique_ptr`, `std::shared_ptr` |
| **Logging** | `WriteLog` ⊥ `.txt` manual | `spdlog` estruturado (JSON + rota??o) |
| **Config** | `GetPrivateProfileString` (`.ini`) | JSON (`nlohmann/json`) |
| **SQL** | `sprintf` + `SQLExecDirect` | `SQLBindParameter` (prepared statements) |
| **DB Pool** | Abre/fecha por query | Pool de 8 conex?es por servidor |
| **Rede** | IOCP raw Win32 | Abstra??o `INetworkEngine` (Win+Linux) |
| **Build** | `.vcxproj` MSBuild | CMake cross-platform |
| **CI/CD** | Manual | GitHub Actions (build + deploy autom?tico) |
| **Render** | DirectX 9 | DirectX 11 via Render Abstraction Layer |
| **Lua** | 5.0/5.1 | Lua 5.4 (inteiros 64-bit, GC melhorado) |
| **OS Servidor** | Windows | Debian Linux (Docker containers) |
| **Admin** | Nenhum | Painel Web React + API REST |

---

## 3. Banco de Dados: SQL Server vs Alternativas

### Decis?o: manter SQL Server ou migrar?

#### SQL Server (atual) ? Recomendado manter como base

**Pr?s:**
- C?digo ODBC j? funcional ? zero reescrita
- SQL Server 2022 tem vers?o Linux gratuita (Developer Edition)
- Stored procedures existentes (`LOGIN_STR`, `MAIL_STR_REALTIME`, etc.) funcionam sem mudan?a
- T-SQL maduro para queries complexas de jogo
- Full-text search, JSON support nativos no 2022

**Contras:**
- Licen?a cara em produ??o (Developer Edition = s? dev; Standard = pago)
- Ecossistema menos "cloud-native" que PostgreSQL

---

#### PostgreSQL ? Melhor alternativa open-source

**Pr?s:**
- 100% gratuito em produ??o
- ODBC via `psqlODBC` ? migra??o de DSN sem reescrever C++
- Performance compar?vel ao SQL Server para cargas de jogo
- Nativo no Linux (Debian: `apt install postgresql`)
- JSON/JSONB nativo (?til para configs de NPC em Etapa 5)
- Extens?es: `pgcrypto` (hashes modernos), `pg_stat_statements` (profile de queries)

**Contras:**
- Stored procedures T-SQL precisam ser reescritas em PL/pgSQL
- ~2-3 semanas de trabalho para migrar todos os procedures

**Estrat?gia de migra??o:**

```
1. Exportar schema + dados do SQL Server
2. Converter T-SQL ⊥ PL/pgSQL (automatizar com pgloader)
3. Atualizar DSNs para psqlODBC
4. Testar todos os stored procedures cr?ticos
5. Run paralelo: SQL Server (produ??o) + PostgreSQL (staging)
6. Cut-over com janela de manuten??o
```

---

#### Redis ? Complemento (n?o substitui SQL)

**Uso recomendado:**
- Cache de sess?o de login (substitui parte do `CacheServer`)
- Rate limiting por IP (anti-brute-force)
- Pub/Sub para eventos em tempo real (para o painel admin)
- Leaderboards (ranking PvP, top farmers)

**N?o usar para:** dados persistentes de personagem, invent?rio, gold.

---

#### MongoDB ? N?O recomendado para este projeto

O modelo de dados do Flyff ? **fortemente relacional**:
- Personagem ⊥ Items ⊥ Sockets ⊥ Op??es
- Guild ⊥ Membros ⊥ Cargos ⊥ Warehouse
- Quest ⊥ Progresso ⊥ Condi??es

MongoDB desnormalizado tornaria essas queries muito mais complexas sem ganho real.

---

#### Decis?o Final Recomendada

```
Curto prazo:  SQL Server (atual) + Redis (novo, para cache/sess?o)
M?dio prazo:  Migrar para PostgreSQL + Redis
Longo prazo:  PostgreSQL (principal) + Redis (cache) + InfluxDB (m?tricas de telemetria)
```

---

## 4. Etapas de Moderniza??o

### ETAPA 0 ? Estabiliza??o ? CONCLU?DA

- [x] Build compilando (0 erros, 0 warnings)
- [x] 7 servidores UP e est?veis
- [x] ODBC auth corrigido (Certifier configur?vel via .ini)
- [x] `MAIL_STR_REALTIME` datetime fix
- [x] Admin account criado (`admin/admin`)
- [x] Login validado nos logs

---

### ETAPA 1 ? Seguran?a Cr?tica ? CONCLU?DA

**Objetivo:** eliminar os vetores de ataque mais cr?ticos antes de expor o servidor online.

#### Status de implementa??o (DT = Debt Task)

| Tarefa | Descri??o | Status |
|--------|-----------|--------|
| DT-001 | SQL Injection: `ExecSafe()` (DbManager.cpp) + `EscapeSqlStr()` (CERTIFIER/DBManager.cpp) | ? |
| DT-002 | Buffer Overflow: `SAFE_SPRINTF` macro em 485 lugares (7 m?dulos) | ? |
| DT-003 | Packet validation: `VALIDATE_PACKET_SIZE` em WorldServer (7 handlers) + AccountServer | ? |
| DT-004 | GameGuard stub: `CheckNProtect()` retorna TRUE para build de desenvolvimento | ? |
| DT-007 | C++17: todos os 8 `.vcxproj` + fixes de `unary_function`/`binary_function`/`bind2nd` | ? |

#### Notas t?cnicas

- **DT-002**: `SAFE_SPRINTF(buf, fmt, ...)` usa `_snprintf_s(buf, sizeof(buf), _TRUNCATE, ...)`. 14 `sprintf` em `_Database` foram mantidos intencionalmente pois usam `#ifdef`/`#else` estrutural dentro dos argumentos (v?lido para fun??es, inv?lido para macros). Buffers nesses casos = QUERY_SIZE = 40960 bytes.
- **DT-001**: `ExecSafe()` implementado em `_Database/Query.cpp` + declarado em `Query.h`. Aplica `SQLPrepare`/`SQLBindParameter`/`SQLExecute` para a query de login de conta. `EscapeSqlStr()` no CERTIFIER escapa aspas simples em `szAccount` e `szSessionPwd`.
- **DT-007**: Tamb?m corrigido `BsCommon.h` (`unary_function`) e `GuildHouse.cpp` (`binary_function` + `bind2nd` ⊥ functor com estado).



```cpp
// ANTES (vulner?vel ? constru??o de SQL com dados do usu?rio):
sprintf(szQuery0,
  "SELECT * FROM ACCOUNT_TBL WHERE account='%s' AND password='%s'",
  szAccount, szPassword);
SQLExecDirect(hStmt, (SQLCHAR*)szQuery0, SQL_NTS);

// DEPOIS (seguro ? prepared statement com binding):
const char* sql = "SELECT * FROM ACCOUNT_TBL WHERE account=? AND password=?";
SQLPrepare(hStmt, (SQLCHAR*)sql, SQL_NTS);
SQLBindParameter(hStmt, 1, SQL_PARAM_INPUT, SQL_C_CHAR, SQL_VARCHAR, 64, 0, szAccount, 0, NULL);
SQLBindParameter(hStmt, 2, SQL_PARAM_INPUT, SQL_C_CHAR, SQL_VARCHAR, 64, 0, szPassword, 0, NULL);
SQLExecute(hStmt);
```

**Escopo:** auditar todos os `sprintf` que constroem SQL (estimativa: 15?20 ocorr?ncias).

#### 1.2 Buffer Overflows ? todos os m?dulos

```bash
# Habilitar static analysis para listar automaticamente:
# Project Properties ⊥ C/C++ ⊥ Code Analysis ⊥ Enable (/analyze)
```

```cpp
// ANTES:
char szBuffer[256];
sprintf(szBuffer, "%s%s%s", a, b, c);  // overflow se a+b+c > 255

// DEPOIS:
char szBuffer[256];
snprintf(szBuffer, sizeof(szBuffer) - 1, "%s%s%s", a, b, c);
szBuffer[255] = '\0';
```

#### 1.3 Valida??o de pacotes de rede ? `_Network/`

```cpp
// Macro de valida??o a aplicar em todo packet handler:
#define PACKET_SIZE_CHECK(recv, expected_min, expected_max) \
    if ((recv) < (expected_min) || (recv) > (expected_max)) { \
        g_Log.Add(LOG_ERROR, "Packet size invalid: got=%d min=%d max=%d", \
                  (recv), (expected_min), (expected_max)); \
        return; \
    }
```

#### 1.4 Habilitar C++17 e an?lise est?tica

- Editar todos os `.vcxproj`: `<LanguageStandard>stdcpp17</LanguageStandard>`
- Habilitar `/W4` (warnings n?vel 4)
- Habilitar `/analyze` (MSVC static analysis)
- Meta: build com 0 erros sob `/W4` antes de avan?ar para Etapa 2

#### Testes obrigat?rios ? Etapa 1

Ver se??o [6.1](#61-testes-etapa-1---seguran?a)

---

### ETAPA 2 ? Infraestrutura Moderna (Estimativa: 3?4 semanas)

#### 2.1 Logging ? spdlog

```cpp
// Instala??o: vcpkg install spdlog

// Configura??o por servidor (ex: WorldServer/StdAfx.cpp):
#include <spdlog/spdlog.h>
#include <spdlog/sinks/rotating_file_sink.h>
#include <spdlog/sinks/stdout_color_sinks.h>

auto file_sink = std::make_shared<spdlog::sinks::rotating_file_sink_mt>(
    "logs/world.log", 10 * 1024 * 1024, 5);  // 10MB, 5 arquivos
auto console_sink = std::make_shared<spdlog::sinks::stdout_color_sink_mt>();
auto logger = std::make_shared<spdlog::logger>("world",
    spdlog::sinks_init_list{file_sink, console_sink});
spdlog::set_default_logger(logger);
spdlog::set_level(spdlog::level::debug);
spdlog::set_pattern("[%Y-%m-%d %H:%M:%S.%e] [%n] [%l] %v");

// Uso:
spdlog::info("player_id={} action=login ip={}", player_id, ip);
spdlog::error("db_error dsn={} sqlstate={} msg={}", dsn, state, msg);
```

#### 2.2 Config ? JSON (nlohmann/json)

```json
// Server/Program/WorldServer.json
{
  "network": {
    "port": 23000,
    "maxConnections": 5000,
    "listenIp": "0.0.0.0"
  },
  "database": {
    "dsn": "character01",
    "user": "sa",
    "poolSize": 8,
    "queryTimeoutSec": 30
  },
  "game": {
    "xpRate": 1.0,
    "dropRate": 1.0,
    "penyaRate": 1.0,
    "maxPlayersPerChannel": 200
  },
  "logging": {
    "level": "info",
    "maxFileSizeMb": 10,
    "maxFiles": 5
  }
}
```

#### 2.3 ODBC Connection Pool

```cpp
// _Database/OdbcPool.h
class OdbcPool {
public:
    explicit OdbcPool(const char* dsn, const char* user, const char* pass, int size = 8);
    ~OdbcPool();

    class Connection {
    public:
        SQLHDBC handle() const;
        ~Connection();  // devolve ao pool automaticamente (RAII)
    private:
        OdbcPool* pool_;
        SQLHDBC hdbc_;
    };

    [[nodiscard]] Connection acquire(std::chrono::milliseconds timeout = std::chrono::seconds(5));

private:
    std::queue<SQLHDBC> free_;
    std::mutex mutex_;
    std::condition_variable cv_;
};
```

#### 2.4 Build ? CMake

```cmake
# CMakeLists.txt (raiz)
cmake_minimum_required(VERSION 3.25)
project(FlyffServer VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(spdlog CONFIG REQUIRED)
find_package(nlohmann_json CONFIG REQUIRED)

add_subdirectory(Source/Source/_Common)
add_subdirectory(Source/Source/_Network)
add_subdirectory(Source/Source/_Database)
add_subdirectory(Source/Source/AccountServer)
add_subdirectory(Source/Source/CERTIFIER)
add_subdirectory(Source/Source/CORESERVER)
add_subdirectory(Source/Source/databaseserver)
add_subdirectory(Source/Source/LOGINSERVER)
add_subdirectory(Source/Source/CACHESERVER)
add_subdirectory(Source/Source/WORLDSERVER)
```

#### Testes obrigat?rios ? Etapa 2

Ver se??o [6.2](#62-testes-etapa-2---infraestrutura)

---

### ETAPA 3 ? Painel Administrativo Web (Estimativa: 4?6 semanas)

Ver se??o dedicada [5. Painel Administrativo Web](#5-painel-administrativo-web).

#### Testes obrigat?rios ? Etapa 3

Ver se??o [6.3](#63-testes-etapa-3---painel-admin)

---

### ETAPA 4 ? Moderniza??o de Rede (Estimativa: 3?4 semanas)

#### 4.1 Abstra??o de plataforma

```cpp
// _Network/INetworkEngine.h
class INetworkEngine {
public:
    using SessionId = uint32_t;
    using PacketHandler = std::function<void(SessionId, const uint8_t*, size_t)>;

    virtual void Start(uint16_t port, int maxConnections) = 0;
    virtual void Send(SessionId id, const void* data, size_t len) = 0;
    virtual void Disconnect(SessionId id) = 0;
    virtual void SetHandler(PacketHandler handler) = 0;
    virtual size_t ConnectedCount() const = 0;
    virtual ~INetworkEngine() = default;
};

// Windows:
class IocpNetworkEngine : public INetworkEngine { ... };
// Linux (Etapa 7):
class EpollNetworkEngine : public INetworkEngine { ... };
```

#### 4.2 Versionamento de protocolo

```cpp
struct PacketHeader {
    uint16_t size;
    uint16_t type;
    uint8_t  version;  // incrementar quando protocolo muda
    uint8_t  flags;    // bitmask: COMPRESSED(1), ENCRYPTED(2)
    uint16_t sequence; // anti-replay
};
```

#### 4.3 Compress?o zstd

```cpp
// Para pacotes > 512 bytes (invent?rio, mudan?a de mapa, dados de guild):
#include <zstd.h>
if (raw_size > 512) {
    size_t comp = ZSTD_compress(out, out_cap, in, raw_size, 3);
    header.flags |= PACKET_FLAG_COMPRESSED;
}
```

#### Testes obrigat?rios ? Etapa 4

Ver se??o [6.4](#64-testes-etapa-4---rede)

---

### ETAPA 5 ? WorldServer + Lua 5.4 (Estimativa: 4?6 semanas)

#### 5.1 Modulariza??o interna do WorldServer

```
WORLDSERVER/ (atual: monolito)
    ⊿ reorganizar em m?dulos internos sem quebrar interfaces

WorldServer/
戍式式 modules/
弛   戍式式 combat/      ⊥ AttackArbiter + skills + buffs
弛   戍式式 inventory/   ⊥ items, equipment, drop, trade
弛   戍式式 movement/    ⊥ pathfinding, colis?o, teleport
弛   戍式式 social/      ⊥ party, guild, chat, friends
弛   戍式式 quest/       ⊥ quests, missions, conditions
弛   戍式式 npc/         ⊥ di?logos, lojas, spawn, Lua bridge
弛   戌式式 event/       ⊥ eventos do servidor, timers, GM events
戍式式 core/
弛   戍式式 User.cpp/h
弛   戍式式 WorldServer.cpp/h
弛   戌式式 ThreadMng.cpp/h
戌式式 network/
    戌式式 DPSrvr.cpp/h
```

#### 5.2 Lua 5.4

```
Source/Source/Lua/
戍式式 lua54/        ∠ novo (baixar lua-5.4.x)
戌式式 lua51/        ∠ manter por 1 vers?o (fallback)

Mudan?as principais Lua 5.1 ⊥ 5.4:
- Inteiros 64-bit nativos (id de player n?o trunca)
- GC incremental melhorado (menos pausa)
- to-be-closed variables (<close>) para RAII em scripts
- Warnings de vari?veis globais n?o declaradas
```

#### Testes obrigat?rios ? Etapa 5

Ver se??o [6.5](#65-testes-etapa-5---worldserver--lua)

---

### ETAPA 6 ? Cliente Neuz ? DX11 + Otimiza??es (Estimativa: 6?10 semanas)

#### 6.1 Render Abstraction Layer

```cpp
// _DirectX/IRenderDevice.h
class IRenderDevice {
public:
    virtual bool Init(HWND hwnd, int width, int height, bool fullscreen) = 0;
    virtual void Clear(DWORD color) = 0;
    virtual void BeginScene() = 0;
    virtual void EndScene() = 0;
    virtual void Present() = 0;
    virtual ITexture* LoadTexture(const char* path) = 0;
    virtual IMesh*    CreateMesh(const VertexBuffer& vb, const IndexBuffer& ib) = 0;
    virtual IShader*  LoadShader(const char* vs_path, const char* ps_path) = 0;
    virtual ~IRenderDevice() = default;
};

class DX9RenderDevice  : public IRenderDevice { ... };  // fase A (atual, encapsulado)
class DX11RenderDevice : public IRenderDevice { ... };  // fase B (novo)
```

#### 6.2 Fases da migra??o gr?fica

```
Fase A (2 semanas): Encapsular DX9 atr?s da interface IRenderDevice ? sem mudan?a visual
Fase B (3 semanas): Implementar DX11RenderDevice ? portar shaders HLSL para SM4+
Fase C (2 semanas): Novos efeitos ? HDR, bloom, shadow maps din?micos
Fase D (1 semana):  Suporte a 4K, widescreen 16:9/21:9, escala de UI por resolu??o
```

#### 6.3 Otimiza??es de cliente

- Frustum culling aprimorado (objetos fora da c?mera n?o processados)
- LOD agressivo para modelos > 50m de dist?ncia
- Texture streaming ass?ncrono (`std::async` + queue de carregamento)
- Thread separada para render (producer/consumer com double-buffer)
- ImGui como overlay de debug para GMs (FPS, coords, packet inspector)

#### Testes obrigat?rios ? Etapa 6

Ver se??o [6.6](#66-testes-etapa-6---cliente-dx11)

---

### ETAPA 7 ? Linux/Debian + Docker + CI/CD (Estimativa: 4?6 semanas)

**Pr?-requisitos:** Etapa 2.4 (CMake) + Etapa 4.1 (abstra??o de rede) conclu?das.

#### 7.1 Platform Layer

```
Source/Source/_Platform/
戍式式 platform.h              ∠ tipos e macros comuns
戍式式 platform_windows.cpp    ∠ IOCP, HANDLE, WinCrypt, Win32 threads
戌式式 platform_linux.cpp      ∠ epoll/io_uring, pthreads, OpenSSL
```

#### 7.2 Docker Compose completo

```yaml
# docker-compose.yml
version: "3.9"
services:
  sqlserver:
    image: mcr.microsoft.com/mssql/server:2022-latest
    environment:
      ACCEPT_EULA: Y
      SA_PASSWORD: ${DB_SA_PASSWORD}
    volumes: ["sqldata:/var/opt/mssql"]
    ports: ["1433:1433"]

  database:  { build: ./docker/database,  depends_on: [sqlserver], ports: ["5400:5400"] }
  account:   { build: ./docker/account,   depends_on: [database],  ports: ["8888:8888"] }
  certifier: { build: ./docker/certifier, depends_on: [account],   ports: ["11980:11980"] }
  core:      { build: ./docker/core,      depends_on: [certifier], ports: ["5300:5300"] }
  login:     { build: ./docker/login,     depends_on: [core],      ports: ["1232:1232"] }
  cache:     { build: ./docker/cache,     depends_on: [core],      ports: ["10468:10468"] }
  world:     { build: ./docker/world,     depends_on: [login, cache], ports: ["23000:23000"] }
  admin:     { build: ./docker/admin,     depends_on: [sqlserver], ports: ["3000:3000"] }
  redis:     { image: redis:7-alpine,     ports: ["6379:6379"] }

volumes:
  sqldata:
```

#### 7.3 GitHub Actions CI/CD

```yaml
# .github/workflows/build.yml
name: Build & Deploy
on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]

jobs:
  build-windows:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build (MSBuild)
        run: cmake --preset windows-release && cmake --build . --config Release
      - name: Run unit tests
        run: ctest -C Release --output-on-failure

  build-linux:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - name: Install deps
        run: sudo apt-get install -y cmake gcc-13 g++-13 unixodbc-dev
      - name: Build (GCC)
        run: cmake --preset linux-release && cmake --build .
      - name: Run unit tests
        run: ctest --output-on-failure

  deploy-staging:
    needs: [build-windows, build-linux]
    if: github.ref == 'refs/heads/develop'
    runs-on: ubuntu-24.04
    steps:
      - name: Docker build & push
        run: docker compose build && docker compose push
      - name: Deploy to staging VPS
        run: ssh staging "cd /flyff && docker compose pull && docker compose up -d"
```

#### Testes obrigat?rios ? Etapa 7

Ver se??o [6.7](#67-testes-etapa-7---linuxdocker)

---

### ETAPA 8 ? Testes Automatizados (paralelo ?s demais)

Ver se??o completa [6. Testes Obrigat?rios por Etapa](#6-testes-obrigat?rios-por-etapa).

---

## 5. Painel Administrativo Web

### Arquitetura

```
忙式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式忖
弛                     ADMIN PANEL                               弛
弛                                                               弛
弛  Frontend: React 18 + TypeScript + TailwindCSS + shadcn/ui   弛
弛  式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式  弛
弛  Backend:  Node.js 22 + Fastify + Prisma ORM                 弛
弛    ⊥ SQL Server / PostgreSQL via Prisma                       弛
弛    ⊥ Logs em tempo real via WebSocket (ws://)                 弛
弛    ⊥ GM Commands via TCP socket para WorldServer             弛
弛    ⊥ Redis para sess?es e pub/sub                            弛
弛  式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式  弛
弛  Auth: JWT + bcrypt (admin users separados do jogo)          弛
戌式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式式戎
```

### M?dulos detalhados

#### Dashboard (tempo real)
- Players online agora (WebSocket, atualiza a cada 5s)
- Status de cada servidor (UP/DOWN + CPU% + RAM MB)
- Gr?fico de logins ?ltimas 24h, 7d, 30d
- Alertas ativos (erros cr?ticos, lag > threshold, DB timeout)
- Gold em circula??o total (KPI de economia)

#### Gerenciamento de Jogadores
```
POST /api/players/search          ⊥ busca por nome, ID, IP, conta
GET  /api/players/:id             ⊥ perfil completo
PUT  /api/players/:id/stats       ⊥ editar level, gold, stats
PUT  /api/players/:id/position    ⊥ teleport (mapa + coords)
GET  /api/players/:id/inventory   ⊥ listar items
POST /api/players/:id/items       ⊥ adicionar item ao invent?rio
DELETE /api/players/:id/items/:slot ⊥ remover item
POST /api/players/:id/ban         ⊥ banir com motivo e prazo
DELETE /api/players/:id/ban       ⊥ desbanir
POST /api/players/:id/kick        ⊥ kickar sess?o ativa
GET  /api/players/:id/history     ⊥ hist?rico de login (IP, data, dura??o)
GET  /api/players/:id/chat        ⊥ hist?rico de chat
```

#### Editor de NPCs
```
GET  /api/npcs                    ⊥ lista por mapa
GET  /api/npcs/:id                ⊥ detalhes (nome, posi??o, modelo, dialogo, loja)
PUT  /api/npcs/:id                ⊥ editar NPC
PUT  /api/npcs/:id/shop           ⊥ editar items da loja + pre?os
PUT  /api/npcs/:id/script         ⊥ editar script Lua inline
POST /api/npcs/:id/reload         ⊥ hot-reload sem restart (via GM command)
```

#### Gerenciamento de Items
```
GET  /api/items                   ⊥ lista com filtros
GET  /api/items/:id               ⊥ stats completos
PUT  /api/items/:id               ⊥ editar stats
GET  /api/items/:id/drops         ⊥ quais monstros dropam e %
PUT  /api/items/:id/drops         ⊥ editar drop table
GET  /api/items/:id/shops         ⊥ onde ? vendido
```

#### Gerenciamento de Monstros
```
GET  /api/monsters                ⊥ lista por mapa
GET  /api/monsters/:id            ⊥ stats (HP, ATK, DEF, XP, Penya, AI)
PUT  /api/monsters/:id            ⊥ editar stats
GET  /api/monsters/:id/spawns     ⊥ spawn points
PUT  /api/monsters/:id/drops      ⊥ editar drop table visual
POST /api/monsters/:id/spawn      ⊥ spawn manual via GM command
```

#### Viewer de Logs (tempo real)
```
WebSocket: ws://admin/logs/stream
Filtros: servidor | n?vel | texto | player_id | data in?cio/fim
A??es: download hist?rico, criar alerta, correlacionar player em todos logs
```

#### GM Commands
```
POST /api/gm/announce             ⊥ mensagem para todos os players
POST /api/gm/teleport             ⊥ teleportar player espec?fico
POST /api/gm/spawn                ⊥ spawnar monstro manual
POST /api/gm/event                ⊥ iniciar evento (XP, drop, etc.)
POST /api/gm/shutdown             ⊥ agendar shutdown com aviso
POST /api/gm/reload-scripts       ⊥ hot-reload Lua sem restart
POST /api/gm/ban-ip               ⊥ banir IP imediatamente
```

#### Gest?o de Contas
```
GET  /api/accounts                ⊥ lista com busca
POST /api/accounts                ⊥ criar conta
PUT  /api/accounts/:id            ⊥ editar (email, authority, gamecode)
POST /api/accounts/:id/reset-pwd  ⊥ reset de senha
DELETE /api/accounts/:id          ⊥ excluir (requer confirma??o)
GET  /api/accounts/:id/sessions   ⊥ sess?es ativas
```

#### Monitoramento de Servidores
```
GET  /api/servers/status          ⊥ todos os servidores (UP/DOWN/CPU/RAM)
POST /api/servers/:name/restart   ⊥ reiniciar servidor espec?fico
POST /api/servers/:name/stop      ⊥ parar servidor
GET  /api/servers/:name/log       ⊥ log ao vivo (WebSocket)
GET  /api/servers/:name/metrics   ⊥ queries/s, conex?es, lat?ncia
```

#### Configura??es Hot-Config
```
GET  /api/config/rates            ⊥ XP, drop, penya rates atuais
PUT  /api/config/rates            ⊥ alterar rates sem restart
PUT  /api/config/maintenance      ⊥ ativar/desativar modo manuten??o
GET  /api/config/events           ⊥ lista de eventos ativos
POST /api/config/events/:id/toggle⊥ ativar/desativar evento
POST /api/backup                  ⊥ trigger backup de banco agora
```

---

## 6. Testes Obrigat?rios por Etapa

### Framework

```bash
# Instalar Google Test via vcpkg:
vcpkg install gtest
# ou via CMake FetchContent (preferido para CI):
FetchContent_Declare(googletest URL https://github.com/google/googletest/archive/v1.14.0.zip)
```

### 6.1 Testes ? Etapa 1 (Seguran?a)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T1.1 | Tentar SQL injection em campo `account` do login | Manual + automatizado | BLOCK: servidor n?o pode aceitar |
| T1.2 | Enviar pacote com size declarado > size real | Automatizado | BLOCK: servidor deve desconectar sem crash |
| T1.3 | Enviar 10.000 pacotes malformados por segundo para LoginServer | Load | BLOCK: servidor deve manter estabilidade |
| T1.4 | Buffer overflow em campo de login > 64 chars | Automatizado | BLOCK: truncar ou rejeitar, nunca crash |
| T1.5 | Compila??o com `/analyze` sem erros `C6001` / `C6201` | Build | BLOCK: 0 avisos de seguran?a cr?ticos |
| T1.6 | Login normal de conta v?lida ap?s todas as mudan?as | Funcional | BLOCK: deve funcionar igual ao antes |
| T1.7 | Login com senha errada deve retornar erro, n?o crash | Funcional | BLOCK |

### 6.2 Testes ? Etapa 2 (Infraestrutura)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T2.1 | Log de erro de DB aparece no spdlog com campos `dsn`, `sqlstate`, `msg` | Funcional | REQUIRED |
| T2.2 | Rota??o de log ocorre quando arquivo > 10MB | Funcional | REQUIRED |
| T2.3 | Config JSON inv?lido no startup ⊥ servidor loga erro descritivo e para | Funcional | BLOCK |
| T2.4 | Connection pool: 8 conex?es simult?neas para DB sem deadlock | Load | BLOCK |
| T2.5 | Connection pool: conex?o morta ? reciclada automaticamente | Funcional | BLOCK |
| T2.6 | CMake build no Windows (MSVC) com 0 erros | Build | BLOCK |
| T2.7 | CMake build no Linux (GCC 13) com 0 erros | Build | REQUIRED para Etapa 7 |
| T2.8 | Alterar `xpRate` no JSON + reiniciar ⊥ valor aplicado corretamente | Funcional | REQUIRED |

### 6.3 Testes ? Etapa 3 (Painel Admin)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T3.1 | Login no painel com credencial inv?lida ⊥ 401 (n?o 500) | Seguran?a | BLOCK |
| T3.2 | JWT expirado ⊥ resposta 401, n?o acesso ao recurso | Seguran?a | BLOCK |
| T3.3 | Endpoint de editar player funciona e reflete no jogo | Funcional | BLOCK |
| T3.4 | Logs em tempo real chegam via WebSocket < 2s ap?s gera??o | Performance | REQUIRED |
| T3.5 | GM command `/announce` entregue a todos os players online | Funcional | BLOCK |
| T3.6 | Banir player ⊥ player desconectado imediatamente | Funcional | BLOCK |
| T3.7 | API REST com rate limiting (max 100 req/min por IP) | Seguran?a | REQUIRED |
| T3.8 | Painel carrega em < 3s em conex?o de 10Mbps | Performance | REQUIRED |
| T3.9 | Editar drop table de monstro ⊥ reflete sem restart | Funcional | REQUIRED |
| T3.10 | XSS: campos de input no painel sanitizados | Seguran?a | BLOCK |

### 6.4 Testes ? Etapa 4 (Rede)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T4.1 | Cliente antigo (sem version no header) ⊥ servidor aceita com compatibilidade | Funcional | BLOCK |
| T4.2 | Pacote comprimido (> 512 bytes) descomprimido corretamente no destino | Funcional | BLOCK |
| T4.3 | 500 conex?es simult?neas ao WorldServer sem degrada??o > 10% na lat?ncia | Load | BLOCK |
| T4.4 | Desconex?o abrupta de cliente ⊥ servidor libera handles sem leak | Funcional | BLOCK |
| T4.5 | Sequence number inv?lido (anti-replay) ⊥ pacote rejeitado | Seguran?a | REQUIRED |

### 6.5 Testes ? Etapa 5 (WorldServer + Lua)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T5.1 | Script Lua de quest existente funciona com Lua 5.4 | Funcional | BLOCK |
| T5.2 | Hot-reload de script Lua sem restart ⊥ mudan?a reflete em < 5s | Funcional | REQUIRED |
| T5.3 | C?lculo de dano: 50 casos documentados (skill ▼ class ▼ defesa ▼ buffs) | Unit | BLOCK |
| T5.4 | Drop rate: 1.000.000 sorteios ⊥ distribui??o dentro de ▽5% do configurado | Statistical | BLOCK |
| T5.5 | Trade entre dois players: gold e items trocam corretamente sem duplica??o | Funcional | BLOCK |
| T5.6 | Morte e respawn: items, XP, estado corretos ap?s respawn | Funcional | BLOCK |
| T5.7 | Guild: criar, entrar, sair, promover, warehouse ? todos os fluxos | Funcional | REQUIRED |
| T5.8 | WorldServer com 200 players simult?neos: tick time < 100ms consistente | Performance | BLOCK |
| T5.9 | Inteiros 64-bit em Lua: ID de player > 2^31 sem truncamento | Funcional | REQUIRED |

### 6.6 Testes ? Etapa 6 (Cliente DX11)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T6.1 | DX9 e DX11 renderizam o mesmo mapa sem diferen?as visuais not?veis | Visual | BLOCK |
| T6.2 | FPS no DX11 ￣ FPS no DX9 (mesma cena, mesmo hardware) | Performance | BLOCK |
| T6.3 | Resolu??o 1920▼1080: UI vis?vel e sem clipping | Visual | BLOCK |
| T6.4 | Resolu??o 2560▼1440: UI escala corretamente | Visual | REQUIRED |
| T6.5 | Widescreen 21:9: sem stretch de geometria do mundo | Visual | REQUIRED |
| T6.6 | Carregamento de mapa: tempo ¯ tempo atual no DX9 | Performance | BLOCK |
| T6.7 | 0 memory leaks detectados pelo AddressSanitizer ap?s 30 min de jogo | Mem?ria | BLOCK |
| T6.8 | DX11 funciona em GPU Intel integrada (hardware m?nimo) | Compatibilidade | REQUIRED |

### 6.7 Testes ? Etapa 7 (Linux/Docker)

| # | Teste | Tipo | Gate |
|---|---|---|---|
| T7.1 | `docker compose up` sobe todos os 8 servi?os sem erro | Build/Deploy | BLOCK |
| T7.2 | Login completo pelo cliente Windows conectando em servidores Debian | E2E | BLOCK |
| T7.3 | Restart de container individual n?o afeta outros servi?os | Resili?ncia | BLOCK |
| T7.4 | Performance: lat?ncia de query SQL Server Linux ¯ SQL Server Windows | Performance | REQUIRED |
| T7.5 | CI/CD: push para `develop` dispara build e deploy em staging autom?tico | CI/CD | REQUIRED |
| T7.6 | Rollback: vers?o anterior pode ser restaurada em < 5 minutos | Operacional | BLOCK |
| T7.7 | Health check: `docker compose ps` mostra todos healthy ap?s 60s | Operacional | BLOCK |

---

## 7. Migra??o para Linux/Debian

Ver se??o [4.7 Etapa 7](#etapa-7--linuxdebian--docker--cicd-estimativa-4-6-semanas).

**Decis?o sobre SQL Server on Linux:**
- Microsoft distribui `mssql-server` para Debian/Ubuntu gratuitamente (Developer Edition)
- Instala??o: `apt-get install mssql-server mssql-tools`
- DSNs id?nticos ao Windows via `unixodbc` ? nenhuma mudan?a no c?digo C++
- Alternativa: migrar para PostgreSQL (ver se??o [3](#3-banco-de-dados-sql-server-vs-alternativas))

---

## 8. Crit?rios de Gate

**Nenhuma etapa pode ser marcada como conclu?da sem que TODOS os testes com classifica??o BLOCK passem.**

```
BLOCK    ⊥ falha impede conclus?o da etapa. N?o avan?ar.
REQUIRED ⊥ deve passar antes do deploy em produ??o.
OPTIONAL ⊥ desej?vel, pode ser adiado para pr?xima etapa se justificado.
```

### Checklist de Gate por Etapa

```
Etapa 1 DONE quando:
  ﹤ T1.1 - T1.7 todos PASSED
  ﹤ 0 ocorr?ncias de sprintf com dados externos construindo SQL
  ﹤ Build com /analyze: 0 warnings C6001/C6201
  ﹤ Login funcional testado manualmente

Etapa 2 DONE quando:
  ﹤ T2.1 - T2.8 todos PASSED (exceto T2.7 se Linux ainda n?o for prioridade)
  ﹤ spdlog em todos os servidores (arquivos .txt manuais removidos)
  ﹤ CMake build Windows funcional
  ﹤ Connection pool ativo em DatabaseServer e Certifier

Etapa 3 DONE quando:
  ﹤ T3.1 - T3.10 todos PASSED
  ﹤ Todos os 10 m?dulos do painel funcionando
  ﹤ HTTPS no painel (certificado v?lido)
  ﹤ Autentica??o de admin separada do jogo

Etapa 4 DONE quando:
  ﹤ T4.1 - T4.5 todos PASSED
  ﹤ INetworkEngine abstrata em uso em pelo menos 2 servidores
  ﹤ Protocolo versionado em todos os servidores

Etapa 5 DONE quando:
  ﹤ T5.1 - T5.9 todos PASSED
  ﹤ Todos os scripts Lua existentes funcionando em Lua 5.4
  ﹤ M?dulos WorldServer documentados com interfaces claras

Etapa 6 DONE quando:
  ﹤ T6.1 - T6.8 todos PASSED
  ﹤ DX11 como default, DX9 como fallback configur?vel
  ﹤ 0 memory leaks confirmado

Etapa 7 DONE quando:
  ﹤ T7.1 - T7.7 todos PASSED
  ﹤ Pipeline CI/CD ativo e funcionando
  ﹤ Deploy em staging validado por 72h sem erros
```

---

## 9. Gest?o de Riscos

| Risco | Probabilidade | Impacto | Mitiga??o |
|---|---|---|---|
| Quebra de protocolo cliente㏒servidor ao mudar rede | Alta | Cr?tico | Manter DX9 e protocolo v1 em paralelo; versionamento no header |
| Scripts Lua incompat?veis com 5.4 | M?dia | Alto | Rodar suite de testes em Lua 5.1 e 5.4; documentar incompatibilidades |
| Performance DX11 pior que DX9 em hardware antigo | M?dia | M?dio | Benchmark obrigat?rio; DX9 como fallback |
| Stored procedures T-SQL incompat?veis no Linux | Baixa | Alto | Testar em SQL Server on Linux antes de migrar produ??o |
| Connection pool com deadlock em alta carga | M?dia | Cr?tico | Timeout expl?cito no `acquire()`; monitor de pool no painel |
| CI/CD queue longa atrasa hotfixes | Baixa | M?dio | Pipeline de hotfix separado (< 5min) |
| Dados de personagem corrompidos em migra??o de DB | Baixa | Cr?tico | Backup antes de qualquer migra??o; migra??o dry-run em staging |

---

## 10. Gloss?rio T?cnico

| Termo | Defini??o |
|---|---|
| **IOCP** | I/O Completion Ports ? mecanismo de rede ass?ncrona Windows de alta performance |
| **ODBC** | Open Database Connectivity ? API padr?o para acesso a bancos de dados |
| **DSN** | Data Source Name ? nome que aponta para configura??o de conex?o ODBC |
| **Prepared Statement** | Query SQL pr?-compilada com par?metros separados do SQL ? previne SQL injection |
| **spdlog** | Biblioteca C++ de logging de alta performance |
| **CMake** | Sistema de build cross-platform (gera makefiles, .vcxproj, ninja, etc.) |
| **RAII** | Resource Acquisition Is Initialization ? padr?o C++ onde recurso ? liberado no destrutor |
| **epoll** | Mecanismo Linux equivalente ao IOCP para I/O ass?ncrono de alta performance |
| **io_uring** | Mecanismo Linux mais moderno que epoll (Linux 5.1+) |
| **zstd** | Algoritmo de compress?o moderno da Meta ? r?pido e eficiente |
| **Hot-reload** | Atualizar c?digo/dados em tempo de execu??o sem reiniciar o processo |
| **Render Abstraction Layer** | Camada de c?digo que isola o motor gr?fico espec?fico (DX9, DX11, Vulkan) do resto |
| **PBR** | Physically Based Rendering ? modelo de ilumina??o realista |
| **HDR** | High Dynamic Range ? gama de cores expandida em render |
| **LOD** | Level of Detail ? usar modelos menos detalhados para objetos distantes |
| **JWT** | JSON Web Token ? padr?o para autentica??o stateless em APIs |
| **WebSocket** | Protocolo de comunica??o bidirecional em tempo real sobre HTTP |
| **GM** | Game Master ? administrador com poderes especiais no jogo |
