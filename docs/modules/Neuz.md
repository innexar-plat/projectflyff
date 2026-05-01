# Neuz ? Cliente do Jogo

> Caminho: `Source/Source/Neuz/` + `Source/Source/_Common/` + `Source/Source/_Interface/` + `Source/Source/_DirectX/`
> Processo: `Neuz.exe`
> Plataforma: **Windows only** (DirectX 9, Win32)
> ?ltima atualiza??o: 2026-05-01

---

## Responsabilidade

Cliente do jogo. Renderiza o mundo 3D via DirectX 9, gerencia a UI (WndNeuz framework), processa input do usu?rio, toca ?udio via FMOD, executa scripts Lua client-side e comunica com os servidores via pacotes TCP.

---

## Depend?ncias

### Depende de
| M?dulo | Motivo |
|---|---|
| DirectX 9 (DX9) | Renderiza??o 3D ? modelos, texturas, shaders, part?culas |
| FMOD | Engine de ?udio ? m?sica e efeitos sonoros |
| Lua runtime | Scripts de quests, eventos, anima??es client-side |
| [_Network](./Network.md) | Comunica??o TCP com LoginServer e WorldServer |
| [_Common](./Common.md) | Tipos e estruturas do jogo |
| [_Interface](./Interface.md) | WndNeuz ? framework de UI |
| Win32 GDI | Elementos de UI complementares |
| WinSock2 | Rede TCP/IP |

### Conecta em
| Servidor | Porta | Momento |
|---|---|---|
| [LoginServer](./LoginServer.md) | 28000 | Ao fazer login |
| [CacheServer](./CacheServer.md) | 5400 | Ap?s autentica??o e selecao de personagem |

---

## Arquivos Principais

| Arquivo | Descri??o |
|---|---|
| `Neuz.cpp/h` | WinMain, inicializa??o, loop principal do cliente |
| `Neuz.vcxproj` | Projeto Visual Studio (principal) |
| `NPGameLib.cpp` | Integra??o com nProtect GameGuard (anti-cheat) |
| `NPGameLib4.h` | Headers do GameGuard v4 |
| `DPClient.cpp/h` | Gerenciador de pacotes ? comunica??o com WorldServer |
| `DPLoginClient.cpp/h` | Comunica??o com LoginServer |
| `DPCertified.cpp/h` | Tratamento do certificado de sess?o |
| `Network.cpp/h` | Inicializa??o de rede do cliente |
| `TexturePool.cpp/h` | Cache e gerenciamento de texturas |
| `ScreenEffect.cpp/h` | Efeitos de tela (fade, flash, etc.) |
| `WebBox.cpp/h` | Janela web embutida (patcher, not?cias) |

---

## Hash de Senha no Cliente

```cpp
// Source/Source/Neuz/Neuz.cpp linha 1154:
// Calcula hash MD5 da senha antes de enviar ao servidor
void CNeuzApp::HashMD5(char* szResult, LPCTSTR szPWD)
{
    char szBuffer[512];
    // Concatena salt + senha antes de hashear
    sprintf(szBuffer, "%s%s", szKey, szPWD);
    md5(szResult, szBuffer);
}
// szKey = NEUZ_PHASH = "kikugalanet" (definido em LodeConfig.h)
// Resultado: string hex lowercase 32 chars
// Exemplo: HashMD5(result, "admin") ¡æ "73d5f87396b9b74e7ff227651c5c6f5b"
```

---

## Anti-Cheat (nProtect GameGuard)

```cpp
// Source/Source/Neuz/NPGameLib.cpp:
// GameGuard verifica integridade do processo a cada 10 segundos

BOOL CheckNProtect()
{
    if (g_timer.IsOver())
    {
        g_timer.Reset();
        return (GetNProtect()->Check() == NPGAMEMON_SUCCESS);
    }
    return TRUE;
}
```

**Status atual:** as chaves de licen?a (`"Flyff"`, `"FlyffBR"`, etc.) s?o registradas
junto ? INCA Internet (Coreia) e est?o vinculadas ao Flyff original. Para servidor
privado, **n?o h? chave v?lida dispon?vel**.

**A??o necess?ria (Etapa 1):**
```cpp
// Desativar GameGuard com stub seguro:
BOOL CheckNProtect() {
    return TRUE;  // sem GameGuard ? anti-cheat server-side na Etapa 5
}
```

---

## Caminho de Moderniza??o Gr?fica (Etapa 6)

### Fase A ? Render Abstraction Layer
```cpp
// Isolar chamadas DX9 atr?s de interface:
class IRenderDevice {
public:
    virtual bool Init(HWND hwnd, int width, int height, bool fullscreen) = 0;
    virtual void Clear(DWORD color) = 0;
    virtual void BeginScene() = 0;
    virtual void EndScene() = 0;
    virtual void Present() = 0;
    virtual ITexture* LoadTexture(const char* path) = 0;
    virtual ~IRenderDevice() = default;
};
class DX9RenderDevice  : public IRenderDevice { ... };  // encapsula c?digo atual
class DX11RenderDevice : public IRenderDevice { ... };  // implementa??o nova
```

### Fase B ? DX11
- Portar shaders HLSL de Shader Model 2/3 ¡æ Shader Model 4+
- Manter DX9 como fallback via `--dx9` flag

### Fase C ? Efeitos modernos
- HDR rendering, bloom, shadow maps, SSAO

### Fase D ? Resolu??es modernas
- Remover limite hardcoded de resolu??o em `HwOption.cpp`
- Suporte a 1080p, 1440p, 4K, widescreen 21:9
- Escala de UI proporcional ? resolu??o

---

## Configura??o

| Arquivo | Chave | Padr?o | Descri??o |
|---|---|---|---|
| `WinMain.rc` | `IDS_ENCRYPTPWD` | `"1"` | `1` = usa MD5 na senha, `0` = texto puro |
| `WinMain.rc` | `IDS_CERTIFIER` | IP do servidor | IP do Certifier para conex?o |
| `Neuz.ini` | `WIDTH`, `HEIGHT` | 1024, 768 | Resolu??o inicial |

---

## Problemas Conhecidos / D?vida T?cnica

| ID | Descri??o | Gravidade | Etapa |
|---|---|---|---|
| DT-004 | nProtect GameGuard com chave inv?lida ? falha silenciosa | ? M?dio | Etapa 1 |
| DT-002 | `sprintf` sem limite em `HashMD5` e outras fun??es | ? Cr?tico | Etapa 1 |
| DT-011 | DirectX 9 ? sem suporte a DX11/resolu??es modernas | ? Baixo | Etapa 6 |
| DT-007 | Padr?o C++03/11 no cliente | ? M?dio | Etapa 2 |

---

## Hist?rico de Mudan?as

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | fix | Corrigido o identificador de canal enviado no `SendJoin`: a selecao de servidor em `_Interface/WndTitle.cpp` agora normaliza ids no formato `0101` para `1`, compatibilizando o cliente com a regra `key % 100` usada por Core/Cache/World e eliminando a falha final "Cannot connect to the game" apos a selecao do personagem |
| 2026-05-01 | docs | Atualizado o fluxo de conexao real do cliente: login em `28000` e entrada no jogo via `CacheServer` em `5400`, enquanto o `WorldServer` escuta em `PN_WORLDSRVR + Key` (para `0101`, `2101`) e e alcançado pelo roteamento interno Core/Cache |
| 2026-05-01 | docs | Adicionados launchers auxiliares `Abrir-Cliente.cmd` na raiz e em `Client/` para abrir `Neuz.exe` com o argumento `sunkist` e diret?rio de trabalho correto sem depender do patcher legado |

| Data | Tipo | Descri??o |
|---|---|---|
| 2026-05-01 | docs | Documenta??o inicial criada |
