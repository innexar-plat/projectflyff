# [NOME DO M?DULO]

> Caminho: `Source/Source/NOMEDAPASTA/`
> Processo: `NomeDoExecutavel.exe`
> Porta: XXXX
> ?ltima atualiza??o: YYYY-MM-DD

---

## Responsabilidade

> Uma ou duas frases descrevendo o que este m?dulo faz e por que existe.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| [ModuloX](./ModuloX.md) | Descri??o do porqu? depende |

### ? requerido por
| M?dulo | Motivo |
|---|---|
| [ModuloY](./ModuloY.md) | Descri??o de quem usa este m?dulo |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `StdAfx.h` | Headers pr?-compilados e globals do m?dulo |
| `NomeMain.cpp` | Ponto de entrada e inicializa??o |
| `DBManager.cpp` | Acesso ao banco de dados (se aplic?vel) |

---

## Fluxo de Inicializa??o

```
1. main() / WinMain()
2. Leitura de configura??o (.ini ou .json)
3. Inicializa??o de conex?es (ODBC, sockets)
4. Loop principal / thread de processamento
5. Shutdown e limpeza
```

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `Servidor.ini` | `CHAVE` | `valor` | Descri??o da chave |

---

## Banco de Dados

| DSN | Database | Tabelas principais | Opera??es |
|---|---|---|---|
| `nome_dsn` | `NOME_DBF` | `TABELA_TBL` | SELECT, INSERT, UPDATE |

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-XXX | Descri??o do problema | ?/?/? | Etapa N |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| YYYY-MM-DD | fix/feature/refactor | Descri??o |
