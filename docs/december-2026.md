# MoonArgue 十二月交付说明

2026-12-04 基础及 2026-12-10 增量。当前完整合同见 [delivery-contract.md](delivery-contract.md)。固定工具链为 compiler/Core 1.0.0-rc1+3c0520448。保留原始十一月历史，明确区分已有基础与本期增量，不改写创建月份。

## 核心增量

ideal 扩展与可防御的共同结论。入口为 Framework::ideal、IdealReport::extension、IdealReport::basis。

两个相互攻击的方案都能反驳一个自攻击的无效异议，共同保障也能反击该异议。Grounded 集合为空，ideal 集合仅包含共同保障。去掉保障的反击后，它仍可能在每个 preferred 扩展中，却不再属于 ideal。

    moon run examples/ideal_consensus --target wasm-gc --deny-warn

## 契约与边界

只有 preferred 搜索完整结束才返回 ideal；预算未完成时返回 None，并保留真实搜索完成状态。七语义现已贯通库、请求和 CLI；此处记录的 ideal 库基础继续保留。

## 算法和代价

preferred 求解最坏仍为指数级；交集构造随扩展成员规模增长，之后基于反击计数和队列的消除为 O(V+E) 时间、O(V+E) 空间。

## 生态差异

有限检索中未发现同等 Dung 契约的直接替代。通用图、SAT/SMT 和参数解析不能替代多个扩展与其接受语义。其他生态已有 [TweetyProject](https://www.tweetyproject.org/)，不声称生态唯一。

本次为有限检索和固定版本源码对照，不证明整个生态永久没有相近实现。核心新增源文件、回归和可运行场景都在项目目录。

## 申报与复现

[十二月官方活动](https://moonbitlang.github.io/Hackathon2026/) 接受已有项目的本期实质新增。正式命名空间为 `oyjh0381/moonargue`，公开仓库为 [oyjh0381/MoonArgue](https://github.com/oyjh0381/MoonArgue)。本期实质增量和既有基础分别记录；公开发行与本地测试均不能代替初审结论。

执行 moon check/build/test --target all --deny-warn、moon fmt --check、moon info、moon package。Windows 可用 tools/windows/moon.ps1。CI 已配置 Ubuntu/Windows 与本期场景，远程运行状态见 [GitHub Actions](https://github.com/oyjh0381/MoonArgue/actions)。
