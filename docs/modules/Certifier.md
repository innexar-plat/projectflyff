# Certifier

> Caminho: `Source/Source/CERTIFIER/`
> Processo: `Certifier.exe`
> Porta: **11980**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Valida e certifica a sess?o de um jogador ap?s autentica??o bem-sucedida no AccountServer. Emite um token de certifica??o que permite ao cliente se conectar ao WorldServer. Atua como gateway de seguran?a entre o fluxo de login e o acesso ao mundo do jogo.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [AccountServer](./AccountServer.md) | Recebe tokens para valida??o |
| [_Common](./Common.md) | Scanner de .ini, tipos compartilhados |
| [_Network](./Network.md) | Comunica??o IOCP entre servidores |
| SQL Server (`ACCOUNT_DBF`) | Consulta direta para valida??o de sess?o |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [LoginServer](./LoginServer.md) | LoginServer solicita certifica??o antes de liberar acesso ao mundo |
| [WorldServer](./WorldServer.md) | WorldServer verifica certificado ao receber conex?o do cliente |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `StdAfx.h` | Headers pr?-compilados; define `__CERTIFIER`; declara globals `g_szLoginDSN`, `g_szLoginAdminId` |
| `StdAfx.cpp` | Define as vari?veis globais de configura??o de banco |
| `certifier.cpp` | Ponto de entrada, inicializa??o e parser de configura??o `.ini` |
| `DBManager.cpp` | Todas as queries ODBC do Certifier ? ponto cr?tico de seguran?a |
| `DPCertifier.cpp/h` | Gerenciador de pacotes e sess?es |

---

## Fluxo de Certifica??o

```
1. Cliente completa login no AccountServer
2. AccountServer emite token e o repassa ao Certifier
3. Certifier consulta ACCOUNT_DBF para confirmar validade da sess?o
4. Certifier emite certificado assinado
5. LoginServer recebe o certificado e autoriza conex?o ao WorldServer
6. WorldServer valida o certificado na conex?o inicial do cliente
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `Certifier.ini` | `PORT` | `11980` | Porta de escuta |
| `Certifier.ini` | `DB_DSN_LOGIN` | `login` | DSN ODBC para ACCOUNT_DBF |
| `Certifier.ini` | `DB_ADMIN_ID_LOGIN` | `sa` | Usu?rio SQL Server (**corrigido em 2026-05-01**) |
| `Certifier.ini` | `DB_PWD_LOGIN` | ? | Senha SQL Server |

> ?? Antes de 2026-05-01 o usu?rio SQL estava **hardcoded** como `"account"` em `DBManager.cpp`.
> Ap?s a corre??o, ? lido do `.ini` via globals `g_szLoginDSN` e `g_szLoginAdminId`.

---

## Banco de Dados

| DSN | Database | Tabela | Opera??es |
|---|---|---|---|
| `login` (configur?vel) | `ACCOUNT_DBF` | `ACCOUNT_TBL` | SELECT (valida??o de sess?o) |

---

## Globals de Configura??o (adicionadas em 2026-05-01)

```cpp
// Declaradas em StdAfx.h:
extern char g_szLoginDSN[64];      // DSN ODBC para o banco de login
extern char g_szLoginAdminId[64];  // Usu?rio SQL para autentica??o ODBC

// Inicializadas em StdAfx.cpp com valores padr?o:
char g_szLoginDSN[64]     = "login";
char g_szLoginAdminId[64] = "account";

// Sobrescritas pelo parser do ini em certifier.cpp:
if (!strcmp(szToken, "DB_DSN_LOGIN"))      strncpy(g_szLoginDSN, szData, 63);
if (!strcmp(szToken, "DB_ADMIN_ID_LOGIN")) strncpy(g_szLoginAdminId, szData, 63);
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-001 | `DBManager.cpp` pode usar `sprintf` para construir queries ? auditar | ? Cr?tico | Etapa 1 |
| DT-005 | Sem connection pool ODBC | ? M?dio | Etapa 2 |
| DT-006 | Logging sem estrutura | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | fix | Usu?rio SQL hardcoded `"account"` substitu?do por global `g_szLoginAdminId` lida do `.ini` |
| 2026-05-01 | fix | DSN hardcoded `"login"` substitu?do por global `g_szLoginDSN` lida do `.ini` |
| 2026-05-01 | config | `Certifier.ini` atualizado com `DB_ADMIN_ID_LOGIN sa` e `DB_DSN_LOGIN login` |
| 2026-05-01 | docs | Documenta??o inicial criada |
