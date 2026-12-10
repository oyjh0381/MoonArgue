# Changelog

## 0.1.0 — 2026-12-10

- 新增 semi-stable、stage，并将 ideal 统一纳入七语义 solve/query/decide/audit/verify-family/条件筛选与 CLI；补充独立集合与端到端对照。
- 明确项目定义、十项预交付验收单元和公共交付余项，见 docs/delivery-contract.md。

### 十二月前置开发 — 2026-12-04

- 适配 compiler/Core 1.0.0-rc1+3c0520448。
- ideal 扩展与可防御的共同结论；详见 docs/december-2026.md。

### 首次发行包含的基础实现

- Four argumentation semantics, bounded iterative search, decisive queries and
  linear grounded propagation with well-founded evidence.
- Immutable named/indexed graphs, packed sets, SCC analysis, influence paths,
  atomic revisions, explicit source composition and family comparisons.
- Strict JSON/APX/TGF, readonly Node CLI, DOT/text diagnostics and bounded JSONL.
- Independent small-graph, certificate, cross-backend and CLI oracle checks;
  large-output and component-scaling regressions; four runnable scenarios.
- Source accounting, CI and an attributed optional Windows path adapter.
- Update the compiler and CI pin to 0.10.20. Preserve UTF-16 chunk split
  behavior when replacing deprecated string views.

Public module: `oyjh0381/moonargue@0.1.0`. Repository, commit identity and registry publisher use `oyjh0381`; CI and installation entry points are documented in README.
