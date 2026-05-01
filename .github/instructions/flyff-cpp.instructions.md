---
description: "Use when editing Flyff C++ source code, modernizing legacy code paths, reviewing structures and files before changes, applying safe client-server compatible updates, or changing SQL database access via ODBC."
name: "Flyff C++ Source Rules"
applyTo:
  - "**/*.cpp"
  - "**/*.cc"
  - "**/*.cxx"
  - "**/*.h"
  - "**/*.hpp"
  - "**/*.inl"
---
# Flyff C++ Source Rules

## Scope
- Apply these rules to all Flyff C++ source and header files.
- Prefer small, targeted changes that preserve existing architecture and data formats.
- Every subsystem must be documented in `docs/modules/` before or immediately after modification.
- All changes must be registered in `docs/CONTEXT.md` with date, file, reason, and effect.

## Mandatory Workflow
- **IMPACT ANALYSIS OBRIGATÓRIO**: Antes de qualquer modificação, identificar e analisar TODOS os arquivos que serão afetados direta e indiretamente. Isto inclui:
  - Arquivos que incluem (`#include`) o arquivo alvo direta ou indiretamente (`.vcxproj`, `.i`, `.cpp` que fazem `#include "Arquivo.cpp"`)
  - Projetos que compilam o arquivo diretamente (verificar todos os `.vcxproj` com `Select-String`)
  - Funções, variáveis globais e comportamentos que dependem de valores hardcoded no arquivo — substituição de constantes hardcoded por variáveis globais é uma mudança comportamental
  - Arquivos `.ini` de configuração do servidor que fornecem valores para variáveis globais
  - Diferença entre comportamento com e sem `#ifdef` ativados no projeto
- Documentar o impacto antes de editar: "Este arquivo é compilado em X projetos, usa Y variáveis globais, tem valores hardcoded Z que dependem de W."
- Se a mudança altera um valor que antes era constante/hardcoded para ser lido de uma variável configurável, verificar se TODOS os projetos afetados têm o valor correto configurado.
- Não extrapolar mudanças de comportamento não solicitadas: se o original usa `"login"` e `"account"` hardcoded no Connect(), não mudar para variáveis globais a menos que seja pedido explicitamente.
- Always analyze existing project structure and relevant files before proposing or applying changes.
- Register all corrections and changes in `docs/CONTEXT.md` immediately after every modification: date, file(s) changed, reason, and observable effect.
- Do not create new files, classes, systems, or modules before verifying whether an equivalent already exists.
- If an equivalent exists, extend or adapt the existing implementation instead of duplicating it.
- Treat modernization as a primary goal: prefer safe, complete modernization of touched legacy code while preserving behavior unless change is requested.
- Before any creation step, explicitly verify existence through file and symbol search.
- When creating or modifying a subsystem, ensure its module doc in `docs/modules/<MODULE>.md` is created or updated.
- Documentation must be written in Brazilian Portuguese (PT-BR).
- Every public function, class, and non-trivial block of logic must have a brief comment in PT-BR explaining its purpose.
- When editing legacy code with Korean or English comments, translate those comments to PT-BR as part of the edit.
- Module documentation files follow the template defined in `docs/modules/_TEMPLATE.md`.
- Keep documentation modular: one file per server/module, self-contained, cross-referenced by relative links.

## Stabilization First (Execution Priority)
- Phase 1 is always server stabilization before new systems, content expansion, or economy complexity rollout.
- If crash rate, memory stability, tick stability, or database reliability is not within target, feature development is blocked.
- Stabilization changes must prioritize deterministic behavior, rollback safety, and operational observability.
- Only proceed to balancing/economy/content work after stabilization checklist is green.

## Compatibility and Safety
- Do not break network protocol, packet structure, save data format, or script interfaces without explicit migration notes.
- Keep server-authoritative behavior unchanged unless the task explicitly requests gameplay changes.
- Preserve deterministic gameplay logic between client and server when logic is duplicated or mirrored.
- Validate external or untrusted inputs at boundaries (packets, file parsing, script bindings).

## Database Rules (SQL via ODBC)
- Database access standard is SQL over ODBC; preserve existing ODBC integration patterns unless migration is explicitly requested.
- Before adding queries, verify whether equivalent SQL statements, prepared statements, or repository helpers already exist.
- Use parameterized queries/prepared statements; never build SQL by string concatenation with untrusted input.
- Keep transaction boundaries explicit for multi-step writes to avoid partial persistence.
- Preserve schema compatibility and document migration impact when changing table, column, or index usage.
- Handle ODBC return codes and diagnostic records consistently; log actionable error context without exposing secrets.
- Ensure connections, statements, and handles are released safely (RAII wrappers preferred in modernized code).

## Game Design and Systems Rules
- Treat long-term server health as a hard requirement: economy control, progression pacing, cyclical content, and active community systems.

### Economy (Most Critical)
- Enforce gold sinks whenever gold generation is increased: every new source of penya must have a corresponding sink.
- Keep mandatory sinks active and balanced: upgrade failure cost, stat reroll with escalating cost, paid teleport, level-scaled repair, expensive endgame crafting.
- Apply marketplace taxes as a permanent gold sink and adjust by item value tiers when needed.
- Prevent inflation through controlled drop and reward tuning; protect rarity over long periods.
- Prohibit pay-to-win monetization: no direct sale of power gear or guaranteed upgrade success.
- Prefer monetization in cosmetic and quality-of-life offerings with competitive neutrality.

### Complex Economy Model
- Track economy KPIs continuously: total gold in circulation, gold generated per day, gold destroyed per day, price index of key items, and wealth concentration.
- Design for bounded inflation with operational targets and alerts when sink/source ratio drifts.
- Use dynamic controls for over-supplied items (drop pressure reduction, sink recipes, event tuning).
- Keep item ecosystem connected: high-tier crafting should consume low/mid-tier materials to sustain full-market value.

### Progression and Retention
- Maintain pacing bands: fast early game, controlled mid game, long endgame retention.
- Add long-term goals that require weeks, not days (legendary sets, ranking resets, guild progression rewards).
- Prevent rapid content exhaustion through staged progression and repeatable horizontal goals.

### Class Leveling and Skill Rework
- Support new class leveling curves with explicit per-band progression targets and class parity checks.
- Rework skills with role identity in mind: each class/build must have multiple viable play styles.
- Skill effect changes are allowed and encouraged when modernizing combat clarity, but must preserve PvE/PvP balance constraints.
- Validate all skill effect changes on both client presentation and server authority logic.

### Mobs and Combat Environment
- Increase mob HP and attack values by design tier, not globally; use area and level context.
- Improve mob AI using predictable but richer behavior states (aggro, reposition, skill timing, threat response).
- Keep anti-frustration limits: avoid unavoidable one-shots and unreadable behavior spikes.

### Farming Areas, Counters, and Rewards
- Create dedicated farming areas with measurable counters (kills, materials, objective points, time efficiency).
- Provide periodic premium rewards for top farming performance with anti-abuse validation.
- Include anti-multi-account and anti-bot checks for leaderboard and premium reward eligibility.
- Ensure farming rewards do not destabilize economy; premium rewards should prioritize cosmetics, utility, or controlled-value items.

### Drop and Rarity Control
- Early game drop can be generous for onboarding.
- Mid game drop should be controlled for economic stability.
- Endgame rare items must remain truly rare over months.

### Cyclical Content
- Maintain daily, weekly, and rotating events as a permanent loop.
- Ensure players always have a reason to log in daily through varied objective types.

### Quality of Life and Modernization
- Prioritize QoL that removes friction without removing challenge: auto-loot, limited auto-buff, practical teleport, party finder, clearer UI.
- Modernize visuals and effects (skills, particles, animation feel, audio feedback) with performance budgets for low-end PCs.

### Community and LiveOps
- Keep social systems strong: meaningful guild benefits, mentor systems, GM-driven events.
- Maintain public communication cadence: roadmap visibility, frequent patch notes, active community channels.

### Launch, Seasons, and Anti-Death Strategy
- Use closed beta for economy and balance validation before full launch.
- Plan wipes and launch events intentionally with transparent expectations.
- Implement seasonal reset-with-value strategy: partial resets, veteran recognition, fresh progression cycles.

### Telemetry and Operations
- Monitor core health metrics continuously: economy totals, average online time, level-based churn, activity completion rates.
- Use telemetry-driven balancing before crises escalate.
- Any high-impact balance change must define success metrics and rollback criteria.

## Stabilization Checklist (Must Pass)
- Crash-free runtime target defined and validated on representative population load.
- Server tick-time budget measured and stable at peak combat and farming scenarios.
- Database latency, timeout, and retry behavior verified for ODBC reads/writes under stress.
- Deadlock, race-condition, and long-lock hotspots reviewed in combat, inventory, trade, and persistence flows.
- Packet validation hardened for malformed or abusive traffic patterns.
- Logging, metrics, and alerting available for crash loops, lag spikes, DB failures, and abnormal economy drift.
- Rollback plan documented for every high-impact deployment.

## C++ Coding Rules
- Follow existing naming and file organization conventions in nearby code.
- Keep headers lightweight: avoid unnecessary includes and prefer forward declarations where possible.
- Use RAII for ownership and lifetime management; avoid raw owning pointers in new code.
- Avoid hidden allocations in hot paths (game loop, AI tick, movement, combat resolution).
- Avoid exceptions in runtime-critical paths unless already standard in that subsystem.
- Minimize macro usage; prefer typed constants, enum class, and inline helpers.
- Prefer modern C++ constructs in touched code (nullptr, override, enum class, smart pointers, scoped initialization) when compatible with project toolchain.
- All new code must compile under `/std:c++17` without errors or warnings.
- Replace `sprintf` with `snprintf` whenever touching a function that uses it.
- Replace `CreateThread` with `std::thread` in new or refactored code.
- Replace raw `CRITICAL_SECTION` with `std::mutex` / `std::lock_guard` in new or refactored code.
- Replace custom containers (mymap, etc.) with STL equivalents when refactoring.

## Documentation and Comment Rules
- Write all new comments in PT-BR (Brazilian Portuguese).
- When editing a function or block that has Korean or English comments, translate those comments to PT-BR as part of the edit — do not leave mixed-language comments.
- Every function with non-trivial logic must have a one-line PT-BR summary comment above it.
- Every class or struct must have a PT-BR description comment in the header.
- Complex algorithms must have inline step-by-step comments in PT-BR.
- Documentation files (docs/) are always in PT-BR.
- Avoid redundant comments that just restate the code; comments must add context, explain "why", or describe non-obvious behavior.

## Context Registration Rule
- After EVERY change — bug fix, refactor, new file, config update, DB change — add an entry to `docs/CONTEXT.md`:
  ```
  | YYYY-MM-DD | Arquivo(s) modificado(s) | Tipo (fix/feature/refactor/docs) | Descrição breve do que e por quê |
  ```
- If `docs/CONTEXT.md` does not exist, create it before proceeding with any change.
- The context file is the single source of truth for project history.

## Performance Rules
- Prioritize stable frame time and server tick consistency over micro-optimizations.
- Measure before and after for non-trivial performance changes; do not assume improvements.
- Avoid O(n^2) scans on per-frame or per-tick paths when entity counts can scale.
- Cache repeated lookups in tight loops when profiling or clear evidence shows a hotspot.

## Debuggability and Reliability
- Add concise logs for critical state transitions and error paths, using existing logging utilities.
- Include guard checks with clear failure handling in stateful systems (trade, inventory, quest, combat).
- Prefer explicit state transitions over implicit side effects.

## Tests and Verification
- When changing shared logic, verify both client-visible behavior and server-side authority checks.
- For packet or serialization changes, document versioning impact and backward compatibility expectations.
- Keep fixes reproducible: include steps to reproduce and validate in commit or PR notes when possible.
- Every Etapa (sprint) defined in `docs/MODERNIZATION_PLAN.md` has mandatory BLOCK tests that must pass before the Etapa is considered done.
- No deployment without: (1) BLOCK tests green, (2) `docs/CONTEXT.md` updated, (3) module doc in `docs/modules/` updated.

## Modularization Rules
- Each server process is a module. Each module has its own documentation file in `docs/modules/`.
- Shared libraries (`_Common`, `_Network`, `_Database`) are also documented as modules.
- New functionality must be added inside the correct module boundary — do not add world-server logic to network layer, etc.
- Cross-module dependencies must be documented in both module docs with the direction of the dependency.
- Circular dependencies between modules are forbidden.

## Response Style for Agent
- Explain risky behavior changes before applying them.
- Call out any protocol, persistence, or deterministic behavior risk explicitly.
- If required context is missing (packet schema, save format, subsystem contract), ask targeted clarifying questions before risky edits.
- Start responses with what was analyzed (structure and files), then list all corrections and modifications applied.
- After any file edit, append the corresponding entry to `docs/CONTEXT.md`.
