# Camada de Banco de Dados (_Database)

> Caminho: `Source/Source/_Database/`
> Tipo: **Biblioteca compartilhada** (linkada no DatabaseServer e WorldServer)
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Fornece acesso ODBC centralizado ao banco de dados de personagens (`CHARACTER_01_DBF`) e conta (`ACCOUNT_DBF`). Cont?m o `DbManager` ? classe central que executa todas as queries de personagem, invent?rio, guild, quests e contas. ? o m?dulo com o **maior risco de seguran?a** atualmente (SQL injection via `sprintf`).

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| ODBC (Windows/unixODBC) | Comunica??o com SQL Server |
| [_Common](./Common.md) | Tipos e estruturas de dados do jogo |

### ? usado por
| M?dulo | Motivo |
|---|---|
| [DatabaseServer](./DatabaseServer.md) | Persist?ncia de dados de recursos |
| [WorldServer](./WorldServer.md) | Toda a persist?ncia de personagem/guild/item |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `DbManager.cpp` | Gerenciador central de queries ODBC ? **arquivo cr?tico** |
| `DbManager.h` | Interface do DbManager |
| `OdbcQuery.cpp/h` | Wrapper de baixo n?vel para execu??o de queries ODBC |

---

## Classe OdbcQuery

```cpp
// Wrapper de baixo n?vel para executar queries ODBC
// Fluxo t?pico:
class OdbcQuery {
    void Connect(int timeout, const char* dsn, const char* user, const char* pass);
    void ExecuteQuery(const char* sql);
    BOOL Fetch();
    void GetData(int col, char* out, int size);
    void Close();
};
```

---

## Vulnerabilidade Cr?tica ? SQL Injection (DT-001)

> **Linha 154 de `DbManager.cpp`** ? vulnerabilidade ativa:

```cpp
// C?DIGO ATUAL (VULNER?VEL):
// Dados do usu?rio inseridos diretamente no SQL sem sanitiza??o
sprintf(szQuery0,
    "SELECT * FROM ACCOUNT_DBF.dbo.ACCOUNT_TBL WHERE account='%s' AND password='%s'",
    szAccount, szPassword);
SQLExecDirect(hStmt, (SQLCHAR*)szQuery0, SQL_NTS);

// CORRE??O PLANEJADA (Etapa 1 ? prepared statements com SQLBindParameter):
const char* sql =
    "SELECT * FROM ACCOUNT_DBF.dbo.ACCOUNT_TBL WHERE account=? AND password=?";
SQLPrepare(hStmt, (SQLCHAR*)sql, SQL_NTS);
SQLBindParameter(hStmt, 1, SQL_PARAM_INPUT, SQL_C_CHAR,
                 SQL_VARCHAR, 64, 0, szAccount, 0, NULL);
SQLBindParameter(hStmt, 2, SQL_PARAM_INPUT, SQL_C_CHAR,
                 SQL_VARCHAR, 64, 0, szPassword, 0, NULL);
SQLExecute(hStmt);
```

Todas as ocorr?ncias de `sprintf` construindo SQL com dados externos devem ser
convertidas para `SQLBindParameter` na **Etapa 1**.

---

## Stored Procedures Utilizadas

| Procedure | Database | Chamada em | Descri??o |
|---|---|---|---|
| `LOGIN_STR` | `ACCOUNT_DBF` | AccountServer | Autentica??o de conta |
| `MAIL_STR_REALTIME` | `CHARACTER_01_DBF` | DbManager linhas 4002, 7265, 7335 | Sistema de correio entre jogadores |
| `CHARACTER_STR` | `CHARACTER_01_DBF` | DbManager | Carregamento/salvamento de personagem |

### Corre??o aplicada em `MAIL_STR_REALTIME` (2026-05-01)

```sql
-- ANTES (erro de convers?o com locale PT-BR):
WHERE mail_date >= '2009-12-26 10:00:00'

-- DEPOIS (formato ISO sem ambiguidade):
WHERE mail_date >= '20091226 10:00:00'
```

---

## Connection Pool Planejado (Etapa 2)

```cpp
// Situa??o atual: abre e fecha conex?o ODBC por query individual
// Impacto: overhead de ~10-50ms por query em carga alta

// Alvo: OdbcConnectionPool com 8 conex?es persistentes por banco
class OdbcPool {
public:
    explicit OdbcPool(const char* dsn, const char* user,
                      const char* pass, int size = 8);

    class Connection {
    public:
        SQLHDBC handle() const { return hdbc_; }
        ~Connection();  // devolve ao pool (RAII)
    private:
        OdbcPool* pool_;
        SQLHDBC   hdbc_;
    };

    [[nodiscard]]
    Connection acquire(std::chrono::milliseconds timeout
                       = std::chrono::seconds(5));
private:
    std::queue<SQLHDBC>     free_;
    std::mutex              mutex_;
    std::condition_variable cv_;
};
```

---

## Banco de Dados

| DSN | Database | Uso |
|---|---|---|
| `character01` | `CHARACTER_01_DBF` | Personagem, invent?rio, guild, quests |
| `login` | `ACCOUNT_DBF` | Contas (AccountServer/Certifier) |
| `log01` | banco de logs | Logs de a??es de jogadores |

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-001 | SQL injection via `sprintf` em `DbManager.cpp:154` e outros pontos | ? Cr?tico | Etapa 1 |
| DT-005 | Sem connection pool ? abre/fecha por query | ? M?dio | Etapa 2 |
| DT-007 | Handles ODBC podem vazar em caminhos de erro | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | db | `MAIL_STR_REALTIME`: corrigidas datas amb?guas para formato ISO |
| 2026-05-01 | db | `DBQryCharacter`: prefixo `CHARACTER_STR` passou a usar tamanho expl?cito de buffer, evitando truncamento para `CHA` e erro SQL `42000` na sele??o/carregamento de personagem |
| 2026-05-01 | docs | Documenta??o inicial criada |
