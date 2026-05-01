# Camada de Rede (_Network)

> Caminho: `Source/Source/_Network/`
> Tipo: **Biblioteca compartilhada** (linkada em todos os servidores e no cliente)
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Fornece a infraestrutura de comunica??o de rede para todos os servidores e para o cliente Neuz. Implementa I/O ass?ncrono via IOCP (Windows), gerencia sess?es TCP, buffers de envio/recebimento, filas de pacotes e ferramentas utilit?rias como hash MD5.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| Win32 API (IOCP) | I/O ass?ncrono de alta performance |
| WinCrypt API | Implementa??o de MD5 em `tools.cpp` |

### ? usado por
| M?dulo | Motivo |
|---|---|
| Todos os servidores | Base de comunica??o inter-servidor |
| [Neuz (cliente)](./Neuz.md) | Comunica??o com servidores |

---

## Estrutura de Diret?rios

```
_Network/
戍式式 Net/              ⊥ implementa??o IOCP core (aceitar conex?es, I/O async)
戍式式 Net2/             ⊥ vers?o revisada do Net com melhorias
戍式式 Mcl/              ⊥ Mcl (Message Communication Layer) ? protocolo de pacotes
戍式式 Misc/             ⊥ utilit?rios de rede
戍式式 Objects/          ⊥ objetos de sess?o e conex?o
戍式式 tools.cpp/h       ⊥ utilit?rios: md5(), MakeTutorialStateString()
戍式式 ggsrv.h           ⊥ headers GameGuard Auth (servidor)
戍式式 ggsrv26.h         ⊥ headers GameGuard Auth v2.6
戍式式 ggauth.dll        ⊥ DLL do GameGuard Auth
戍式式 ggsrvlib.lib      ⊥ lib do GameGuard Auth
戌式式 dpmonitorclient.cpp/h ⊥ cliente de monitoramento de processo
```

---

## Componentes Principais

### IOCP (I/O Completion Ports)
```cpp
// Mecanismo Windows de I/O ass?ncrono de alta performance
// Permite tratar milhares de conex?es com poucos threads
// Fluxo:
//   1. CreateIoCompletionPort() ⊥ cria porto de conclus?o
//   2. Associar socket ao porto
//   3. Postar opera??es WSARecv/WSASend ass?ncronas
//   4. Threads de worker aguardam conclus?es via GetQueuedCompletionStatus()
//   5. Processar dados recebidos e despachar respostas
```

### Protocolo de Pacotes (Mcl)
```
Estrutura de pacote:
  [size: uint16] [type: uint16] [dados: vari?vel]

Tipos de pacote definidos em: _Network/MsgHdr.h
Cada servidor define seus pr?prios handlers de tipo
```

### MD5 (tools.cpp)
```cpp
// Fun??o: md5(char* out, const char* in)
// Implementa??o via WinCrypt API: CALG_MD5
// Sa?da: string hexadecimal lowercase de 32 caracteres
// Uso principal: hash de senha no cliente (Neuz) e valida??o no servidor
void md5(char* out, const char* in);
void md5(char* out, const BYTE* pbContent, DWORD cbContent);
```

### GameGuard Auth (ggsrv.h / ggauth.dll)
```
Sistema de autentica??o anti-cheat servidor-lado
Requer chave de licen?a da INCA Internet
Status: INATIVO (chave expirada/inv?lida para servidor privado)
A??o planejada: manter interface, substituir por anti-cheat pr?prio na Etapa 5
```

---

## Abstra??o de Plataforma Planejada (Etapa 4)

```cpp
// Interface alvo ? permite compilar no Linux sem alterar c?digo dos servidores:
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

// Implementa??o Windows (atual, encapsulada):
class IocpNetworkEngine : public INetworkEngine { ... };

// Implementa??o Linux (futura ? Etapa 7):
class EpollNetworkEngine : public INetworkEngine { ... };
```

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-003 | Valida??o de tamanho/range de pacotes inconsistente | ? Cr?tico | Etapa 1 |
| DT-009 | IOCP acoplado ao Win32 ? sem abstra??o para Linux | ? M?dio | Etapa 4 |
| DT-004 | GameGuard Auth com chave inv?lida ? c?digo morto | ? M?dio | Etapa 1 (desativar) |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Documenta??o inicial criada |
