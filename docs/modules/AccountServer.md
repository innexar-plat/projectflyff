# AccountServer

> Caminho: `Source/Source/AccountServer/`
> Processo: `AccountServer.exe`
> Porta: **8888**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Gerencia as contas de jogadores: autentica??o de login, verifica??o de senha (MD5+salt), controle de sess?o ativa e bloqueio de conta. ? o primeiro servidor a receber a requisi??o de login vinda do cliente via LoginServer.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [DatabaseServer](./DatabaseServer.md) | Consulta tabelas de conta em ACCOUNT_DBF |
| [_Common](./Common.md) | Tipos compartilhados, scanner de configura??o |
| [_Network](./Network.md) | Camada IOCP de comunica??o entre servidores |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [Certifier](./Certifier.md) | Certifier valida tokens emitidos pelo AccountServer |
| [LoginServer](./LoginServer.md) | LoginServer encaminha credenciais ao AccountServer |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `StdAfx.h` | Headers pr?-compilados; define `__ACCOUNT` |
| `AccountServer.cpp` | Ponto de entrada principal, loop de processamento |
| `DPAccountSrvr.cpp/h` | Gerenciador de pacotes recebidos de clientes |
| `DbManager.cpp/h` | Acesso ODBC para consulta e atualiza??o de contas |

---

## Fluxo de Login

```
1. LoginServer recebe credenciais do cliente Neuz
2. LoginServer repassa account + senha hasheada ao AccountServer (porta 8888)
3. AccountServer consulta ACCOUNT_DBF.dbo.ACCOUNT_TBL via ODBC
4. Verifica: account existe? isuse = 'T'? senha confere (MD5)?
5. Em caso de sucesso: gera token de sess?o, envia ao Certifier
6. Em caso de falha: responde com c?digo de erro ao LoginServer
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `AccountServer.ini` | `PORT` | `8888` | Porta de escuta |
| `AccountServer.ini` | `DB_DSN_LOGIN` | `login` | DSN ODBC para ACCOUNT_DBF |
| `AccountServer.ini` | `DB_ADMIN_ID_LOGIN` | `sa` | Usu?rio SQL Server |
| `AccountServer.ini` | `DB_PWD_LOGIN` | ? | Senha SQL Server |

---

## Banco de Dados

| DSN | Database | Tabela | Opera??es |
|---|---|---|---|
| `login` | `ACCOUNT_DBF` | `ACCOUNT_TBL` | SELECT (autentica??o), UPDATE (last login, session) |

### Campos principais de ACCOUNT_TBL

| Campo | Tipo | Descri??o |
|---|---|---|
| `account` | `varchar(64)` | Nome de login ?nico |
| `password` | `varchar(32)` | Hash MD5 lowercase 32 chars: `MD5(salt + senha)` |
| `authority` | `char(1)` | `Z` = admin, `A` = jogador normal |
| `gamecode` | `varchar(8)` | C?digo do jogo/regi?o (ex: `A000`) |
| `isuse` | `char(1)` | `T` = conta ativa, `F` = banida/inativa |

---

## Hashing de Senha

```
Salt: NEUZ_PHASH definido em Source/Source/_Common/LodeConfig.h
Algoritmo: MD5
Formato: MD5( salt + senhaDoUsuario )
Implementa??o: Source/Source/_Network/tools.cpp ¡æ md5()
Exemplo: MD5("kikugalanet" + "admin") = "73d5f87396b9b74e7ff227651c5c6f5b"
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-001 | `sprintf` pode construir queries com dados do usu?rio | ? Cr?tico | Etapa 1 |
| DT-005 | Conex?o ODBC aberta/fechada por query (sem pool) | ? M?dio | Etapa 2 |
| DT-006 | Logging em `.txt` sem estrutura/rota??o | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Documenta??o inicial criada |
