# Arquitetura Geral ? Flyff Private Server

> Vers?o: 1.0 | Atualizado: 2026-05-01  
> Plano detalhado de moderniza??o: [MODERNIZATION_PLAN.md](./MODERNIZATION_PLAN.md)  
> Hist?rico de mudan?as: [CONTEXT.md](./CONTEXT.md)

---

## ?ndice

1. [Vis?o Geral](#1-vis?o-geral)
2. [Diagrama de Arquitetura](#2-diagrama-de-arquitetura)
3. [M?dulos do Sistema](#3-m?dulos-do-sistema)
4. [Fluxo de Login Completo](#4-fluxo-de-login-completo)
5. [Modelo de Dados](#5-modelo-de-dados)
6. [Seguran?a](#6-seguran?a)
7. [Conven??es de C?digo](#7-conven??es-de-c?digo)
8. [Estrutura de Diret?rios](#8-estrutura-de-diret?rios)
9. [Como Buildar](#9-como-buildar)
10. [Como Iniciar os Servidores](#10-como-iniciar-os-servidores)

---

## 1. Vis?o Geral

Flyff ? um MMORPG coreano com arquitetura de servidor distribu?da em m?ltiplos processos. O servidor ? composto por 7 processos distintos que se comunicam via TCP usando um protocolo propriet?rio baseado em IOCP (Windows I/O Completion Ports). O cliente (Neuz) se conecta diretamente ao LoginServer e ao WorldServer.

**Tecnologias principais:**
- Linguagem: C++ (padr?o atual C++03/11, migrando para C++17)
- Build: MSBuild (Visual Studio 2022), migrando para CMake
- Banco: SQL Server via ODBC
- Scripting: Lua 5.x (migrando para 5.4)
- Render: DirectX 9 (migrando para DX11)
- OS alvo: Windows Server (migrando para Debian Linux)

---

## 2. Diagrama de Arquitetura

### Vis?o de processo (servidores)

```
                          忙式式式式式式式式式式式式式式式式式忖
                          弛   SQL Server    弛
                          弛  ACCOUNT_DBF   弛
                          弛  CHAR_01_DBF   弛
                          弛  log01         弛
                          戌式式式式式式式成式式式式式式式式式戎
                                  弛 ODBC
          忙式式式式式式式式式式式式式式式式式式式式式式式托式式式式式式式式式式式式式式式式式式式式式式式忖
          弛                       弛                       弛
          ∪                       ∪                       ∪
  忙式式式式式式式式式式式式式式忖      忙式式式式式式式式式式式式式式式式式式忖    忙式式式式式式式式式式式式式式忖
  弛 AccountServer弛      弛 DatabaseServer   弛    弛  Certifier   弛
  弛   :8888      弛      弛   :5400          弛    弛   :11980     弛
  弛  auth/senha  弛      弛  propItem.txt    弛    弛  certifica   弛
  弛  ACCOUNT_DBF 弛      弛  propMover.txt   弛    弛  sess?o      弛
  戌式式式式式式成式式式式式式式戎      弛  Lua scripts     弛    戌式式式式式式成式式式式式式式戎
         弛              戌式式式式式式式式成式式式式式式式式式戎           弛
         弛                       弛                     弛
         戌式式式式式式式式式式式成式式式式式式式式式式式戎式式式式式式式式式式式式式式式式式式式式式戎
                     弛
                     ∪
             忙式式式式式式式式式式式式式式式忖
             弛  CoreServer   弛
             弛    :5300      弛
             弛  roteamento   弛
             弛  hub central  弛
             戌式式式式式式式成式式式式式式式戎
                     弛
          忙式式式式式式式式式式托式式式式式式式式式式忖
          弛          弛          弛
          ∪          ∪          ∪
  忙式式式式式式式式式式忖 忙式式式式式式式式式式忖 忙式式式式式式式式式式式式式式忖
  弛LoginSrvr 弛 弛CacheSrvr 弛 弛 WorldServer  弛
  弛  :1232   弛 弛  :10468  弛 弛   :23000     弛
  弛cliente   弛 弛cache de  弛 弛  jogo vivo   弛
  弛bridge    弛 弛player    弛 弛  combate/AI  弛
  戌式式式式成式式式式式戎 戌式式式式式式式式式式戎 戌式式式式式式成式式式式式式式戎
       弛                            弛
       戌式式式式式式式式式式式式式式式式式式式式式式式式式式式式戎
                     弛
                     ∪
            忙式式式式式式式式式式式式式式式式式忖
            弛  Neuz.exe       弛
            弛  (cliente)      弛
            弛  DirectX 9      弛
            弛  WndNeuz UI     弛
            戌式式式式式式式式式式式式式式式式式戎
```

### Vis?o de dados

```
ACCOUNT_DBF
戌式式 ACCOUNT_TBL
    account, password (MD5), authority, isuse

CHARACTER_01_DBF
戍式式 CHARACTER_TBL     ⊥ nome, n?vel, classe, stats, posi??o
戍式式 ITEM_TBL          ⊥ invent?rio completo
戍式式 GUILD_TBL         ⊥ dados de guild
戍式式 GUILD_MEMBER_TBL  ⊥ membros da guild
戌式式 + ~40 tabelas adicionais
```

---

## 3. M?dulos do Sistema

| M?dulo | Doc | Porta | Tipo |
|---|---|---|---|
| [AccountServer](./modules/AccountServer.md) | ? | 8888 | Servidor |
| [Certifier](./modules/Certifier.md) | ? | 11980 | Servidor |
| [DatabaseServer](./modules/DatabaseServer.md) | ? | 5400 | Servidor |
| [CoreServer](./modules/CoreServer.md) | ? | 5300 | Servidor |
| [LoginServer](./modules/LoginServer.md) | ? | 1232 | Servidor |
| [CacheServer](./modules/CacheServer.md) | ? | 10468 | Servidor |
| [WorldServer](./modules/WorldServer.md) | ? | 23000 | Servidor |
| [_Network](./modules/Network.md) | ? | ? | Lib compartilhada |
| [_Database](./modules/DatabaseLayer.md) | ? | ? | Lib compartilhada |
| [_Common](./modules/Common.md) | ? | ? | Lib compartilhada |
| [Neuz (cliente)](./modules/Neuz.md) | ? | ? | Cliente |

---

## 4. Fluxo de Login Completo

```
1. Usu?rio digita login/senha no Neuz
2. Neuz calcula: hash = MD5("kikugalanet" + senha)  [salt em LodeConfig.h]
3. Neuz ⊥ LoginServer :1232 : envia {login, hash}

4. LoginServer ⊥ AccountServer :8888 : encaminha {login, hash}
5. AccountServer ⊥ SQL Server: SELECT FROM ACCOUNT_TBL WHERE account=? AND password=?
6. SQL Server ⊥ AccountServer: found / not found
7. AccountServer ⊥ LoginServer: resultado

8. (se ok) LoginServer ⊥ Certifier :11980 : solicita certificado de sess?o
9. Certifier ⊥ SQL Server: valida sess?o
10. Certifier ⊥ LoginServer: emite certificado

11. LoginServer ⊥ Neuz: lista de servidores/canais dispon?veis
12. Usu?rio seleciona servidor

13. Neuz ⊥ WorldServer :23000 : conecta com certificado
14. WorldServer ⊥ Certifier: valida certificado
15. (se v?lido) WorldServer carrega dados do personagem do SQL
16. Jogador entra no mundo
```

---

## 5. Modelo de Dados

### Hash de senha

```
Algoritmo : MD5
Salt       : NEUZ_PHASH = "kikugalanet"  (LodeConfig.h linha 8)
Formato    : MD5(salt + senha) ⊥ hex lowercase 32 chars
Exemplo    : MD5("kikugalanet" + "admin") = "73d5f87396b9b74e7ff227651c5c6f5b"
Gera??o    : Neuz/Neuz.cpp HashMD5() usando _Network/tools.cpp md5()
```

### Autoridade de conta (ACCOUNT_TBL.authority)

| Valor | Significado |
|---|---|
| `A` | Jogador normal |
| `Z` | Administrador (acesso a comandos GM) |

### Status de conta (ACCOUNT_TBL.isuse)

| Valor | Significado |
|---|---|
| `T` | Conta ativa (True) |
| `F` | Conta banida ou inativa (False) |

---

## 6. Seguran?a

### Modelo de confian?a

```
??  O cliente NUNCA ? confi?vel.
    Todo c?lculo de gameplay (dano, stats, drop) deve ser feito no servidor.
    O cliente recebe apenas o resultado.
```

### Vetores de ataque conhecidos

| Vetor | Status | Mitiga??o |
|---|---|---|
| SQL Injection (`_Database/DbManager.cpp`) | ? ATIVO | Etapa 1: SQLBindParameter |
| Buffer overflow (`sprintf` sem limite) | ? ATIVO | Etapa 1: snprintf |
| Pacotes de rede sem valida??o | ? ATIVO | Etapa 1: PACKET_SIZE_CHECK macro |
| Speed hack (client-side) | ? Parcial | Etapa 5: valida??o server-side de posi??o |
| Damage hack | ? Parcial | WorldServer valida, mas AttackArbiter precisa ser refor?ado |
| nProtect chave expirada | ? Presente | Etapa 1: desativar stub |
| Brute-force de login | ? B?sico | `LoginProtect.cpp` ? ampliar na Etapa 1 |

---

## 7. Conven??es de C?digo

### Nomea??o

```cpp
// Classes: PascalCase
class CAttackArbiter { ... };

// M?todos: PascalCase
void CAttackArbiter::CalcDamage(...);

// Vari?veis membro: prefixo m_
int m_nLevel;
char m_szName[MAX_NAME];

// Vari?veis globais: prefixo g_
extern CDbManager g_DbManager;

// Constantes/defines: UPPER_SNAKE
#define MAX_PLAYER 5000

// Strings: prefixo sz (char[]) ou str (std::string)
char szBuffer[256];
std::string strName;
```

### Coment?rios (PT-BR obrigat?rio)

```cpp
// Calcula o dano final aplicando redu??o de defesa e b?nus de elemento
int CalcFinalDamage(int atk, int def, int element)
{
    // F?rmula base: dano = ataque - (defesa / 2)
    int base = atk - (def / 2);

    // Garante dano m?nimo de 1 para evitar cura acidental
    if (base < 1) base = 1;

    return base;
}
```

### Arquivos de cabe?alho

```cpp
// Padr?o de include guard:
#ifndef __NOME_DO_ARQUIVO_H__
#define __NOME_DO_ARQUIVO_H__
// ... conte?do ...
#endif // __NOME_DO_ARQUIVO_H__

// Em c?digo novo: usar #pragma once
#pragma once
```

---

## 8. Estrutura de Diret?rios

```
c:\flyff\
戍式式 .github/
弛   戌式式 instructions/
弛       戌式式 flyff-cpp.instructions.md   ∠ regras do agente
弛
戍式式 docs/                                ∠ documenta??o do projeto
弛   戍式式 ARCHITECTURE.md                  ∠ este arquivo
弛   戍式式 CONTEXT.md                       ∠ registro de mudan?as
弛   戍式式 MODERNIZATION_PLAN.md            ∠ plano de moderniza??o
弛   戌式式 modules/
弛       戍式式 _TEMPLATE.md
弛       戍式式 AccountServer.md
弛       戍式式 Certifier.md
弛       戍式式 DatabaseServer.md
弛       戍式式 CoreServer.md
弛       戍式式 LoginServer.md
弛       戍式式 CacheServer.md
弛       戍式式 WorldServer.md
弛       戍式式 Network.md
弛       戍式式 DatabaseLayer.md
弛       戍式式 Common.md
弛       戌式式 Neuz.md
弛
戍式式 Source/
弛   戌式式 Source/
弛       戍式式 all/                         ∠ solution .sln
弛       戍式式 AccountServer/
弛       戍式式 CERTIFIER/
弛       戍式式 databaseserver/
弛       戍式式 CORESERVER/
弛       戍式式 LOGINSERVER/
弛       戍式式 CACHESERVER/
弛       戍式式 WORLDSERVER/
弛       戍式式 Neuz/                        ∠ cliente
弛       戍式式 _Common/                     ∠ lib compartilhada
弛       戍式式 _Network/                    ∠ lib de rede
弛       戍式式 _Database/                   ∠ lib de banco
弛       戍式式 _DirectX/                    ∠ abstra??o DX9
弛       戍式式 _Interface/                  ∠ UI do cliente (WndNeuz)
弛       戌式式 Lua/                         ∠ runtime Lua
弛
戍式式 Server/
弛   戌式式 Program/                         ∠ execut?veis + configs em runtime
弛       戍式式 AccountServer.exe
弛       戍式式 Certifier.exe
弛       戍式式 CoreServer.exe
弛       戍式式 LoginServer.exe
弛       戍式式 CacheServer.exe
弛       戍式式 Certifier.ini
弛       戌式式 ...
弛
戍式式 Database/
弛   戌式式 1. Database.sql                  ∠ schema completo + stored procedures
弛
戍式式 Client/                              ∠ arquivos do cliente (assets, Neuz.exe)
弛
戌式式 scripts/
    戍式式 Server-ControlPanel.ps1          ∠ iniciar/parar/status servidores
    戌式式 Deploy-Compiles.ps1              ∠ deploy de bin?rios compilados
```

---

## 9. Como Buildar

### Pr?-requisitos

```
- Visual Studio 2022 BuildTools
- MSBuild (inclu?do no VS2022)
- Windows SDK
- DirectX SDK (inclu?do em Source/Source/DX_SDK/)
```

### Build via MSBuild

```powershell
# Build completo (todos os m?dulos):
$msbuild = "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\MSBuild\Current\Bin\MSBuild.exe"
& $msbuild "Source\Source\all\all.sln" /p:Configuration="NoGameguard" /p:Platform="Win32" /t:Build /m

# Build de um m?dulo espec?fico:
& $msbuild "Source\Source\WORLDSERVER\WorldServer.vcxproj" /p:Configuration="NoGameguard" /p:Platform="Win32"
```

### Deploy de bin?rios compilados

```powershell
# Copia bin?rios compilados para Server/Program/:
.\scripts\Deploy-Compiles.ps1
```

---

## 10. Como Iniciar os Servidores

### Via painel de controle PowerShell

```powershell
# Iniciar todos os servidores (ordem correta autom?tica):
.\scripts\Server-ControlPanel.ps1 -Action start

# Parar todos:
.\scripts\Server-ControlPanel.ps1 -Action stop

# Status:
.\scripts\Server-ControlPanel.ps1 -Action status
```

### Ordem manual obrigat?ria

```
1. DatabaseServer  (Resource/3. Database.exe)  ? aguardar 25s
2. AccountServer   (AccountServer.exe)
3. Certifier       (Certifier.exe)
4. CoreServer      (CoreServer.exe)
5. LoginServer     (LoginServer.exe)
6. CacheServer     (CacheServer.exe)
7. WorldServer     (Resource/7. World.exe)
```

> ?? O DatabaseServer precisa de ~25 segundos para carregar todos os dados
> de recursos antes que outros servidores se conectem a ele.

### Verificar logs de erro

```powershell
# Ver erros recentes (?ltimas 2 horas):
$since = (Get-Date).AddHours(-2)
Get-ChildItem "c:\flyff\Server" -Recurse -File |
  Where-Object { $_.LastWriteTime -ge $since -and $_.Name -match 'error|log' } |
  Sort-Object LastWriteTime -Descending |
  Select-Object -First 20 FullName, LastWriteTime, Length
```
