# LoginServer

> Caminho: `Source/Source/LOGINSERVER/`
> Processo: `LoginServer.exe`
> Porta: **1232**
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Ponto de entrada da rede para os clientes. Recebe a conex?o TCP inicial do cliente Neuz, trata a autentica??o inicial (repassa ao AccountServer), aguarda a certifica??o (do Certifier) e ent?o conecta o cliente ao WorldServer via CoreServer. Tamb?m apresenta a lista de servidores/canais dispon?veis.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [AccountServer](./AccountServer.md) | Encaminha credenciais para valida??o |
| [Certifier](./Certifier.md) | Recebe certificado de sess?o |
| [CoreServer](./CoreServer.md) | Registra-se para roteamento |
| [_Network](./Network.md) | Aceita conex?es TCP de clientes |
| [_Common](./Common.md) | Tipos, pacotes compartilhados |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| Neuz (cliente) | Conecta diretamente na porta 1232 para fazer login |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `LoginServer.cpp/h` | Ponto de entrada, inicializa??o |
| `DPLoginSrvr.cpp/h` | Gerenciador de conex?es de clientes (IOCP) |
| `LoginProtect.cpp/h` | L?gica de prote??o anti-brute-force |

---

## Fluxo Completo de Login do Cliente

```
[Cliente Neuz]
    弛 TCP :1232
    ∪
[LoginServer] 式式式式 credenciais 式式式式? [AccountServer :8888]
    弛                                       弛
    弛                               consulta ACCOUNT_DBF
    弛                                       弛
    弛?式式式式式式式式 resultado (ok/fail) 式式式式式式式式式戎
    弛
    弛 (se ok) 式式式式 solicita certifica??o 式式式? [Certifier :11980]
    弛                                               弛
    弛?式式式式式式式式式式式式 certificado 式式式式式式式式式式式式式式式式式式式式式戎
    弛
    弛 (certificado) 式式? [CoreServer :5300] 式式? [WorldServer :23000]
    弛
    ∪
[Cliente conecta ao WorldServer e entra no jogo]
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `LoginServer.ini` | `PORT` | `1232` | Porta de escuta para clientes |
| `LoginServer.ini` | `CERTIFIER_IP` | `127.0.0.1` | IP do Certifier |
| `LoginServer.ini` | `CERTIFIER_PORT` | `11980` | Porta do Certifier |
| `LoginServer.ini` | `MAX_PLAYERS` | ? | M?ximo de conex?es simult?neas |

---

## Seguran?a

- `LoginProtect.cpp`: rastreia tentativas de login por IP
- Deve implementar rate limiting por IP na Etapa 1 (DT-003)
- Valida??o de tamanho de pacote obrigat?ria na Etapa 1

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-003 | Pacotes recebidos sem valida??o de tamanho/range | ? Cr?tico | Etapa 1 |
| DT-009 | IOCP sem abstra??o de plataforma | ? M?dio | Etapa 4 |
| DT-006 | Logging sem estrutura | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Documenta??o inicial criada |
