# MoonArgue 项目定义与预交付合同

复核日期：2026-12-10。固定验证 compiler/Core 1.0.0-rc1+3c0520448。本页是可核验的软件交付规格；保留十一月基础及十二月增量的真实历史。

## 定义、依据与申报价值

本期交付 MoonBit 原生的有限 Dung 抽象论证求解库。输入是显式论证身份集合 A 和有向攻击集合 R，输出为 grounded、complete、preferred、stable、semi-stable、stage、ideal 七类经典语义下的扩展、接受性和可检查证据。重点是解决同一图存在多个合理扩展、没有 stable 扩展以及求解资源不足时应如何使用结果。

定义依据是 [Dung 1995](https://doi.org/10.1016/0004-3702(94)00041-X) 与 [ICCMA 2021 七语义定义](https://argumentationcompetition.org/2021/rules.html)。这是数学模型合同，不是“所有论证标准认证”。本实现为独立 MoonBit 代码；定义和测试不等于提出新的论证理论。

2026-12-10 对 MoonBit 官方包、Mooncakes 与 GitHub 的有限检索未发现直接替代该完整合同的 MoonBit 求解器。通用图、SMT/BDD、规则引擎和命令行参数库不自动具备这些语义；其他语言已有 [TweetyProject](https://www.tweetyproject.org/javadoc/org/tweetyproject/arg/dung/reasoner/package-summary.html) 等成熟实现。因此仍具备申报价值，但不声称整个生态唯一。

此前 EXR 的核心能力不足、SDMX 的决定性语义缺失、AMQP 的未完整状态误判和 BACnet 的终点不清，都要求本项目先交付上述完整语义及使用路径。图统计、DOT 和说明文本仅是辅助，不单独作为结项主体。

## 不可省略的语义

冲突自由表示集合内部无攻击；可容许表示冲突自由且防御其所有成员。Complete 恰包含其防御的全部论证；Preferred 按包含关系极大，不是最大基数。Stable 还必须攻击所有集合外论证；Grounded 为特征函数的最小不动点。

range(S)=S 加上 S 所攻击的节点。SemiStable 从 complete 扩展中选择 range 按集合包含极大的集合；Stage 从所有冲突自由集合中选择相同意义的极大 range，不能额外要求可容许。不同大小但不可包含的 range 必须同时保留。Ideal 是所有 preferred 共有部分内最大的可容许集合，不能直接输出 preferred 交集。

构造允许自攻击，重复边去重，身份唯一且必须声明。七语义在空图上均有一个空扩展；stable 在某些图上可以没有扩展。有一个空扩展和零个扩展必须区分。API 在零扩展时返回 no-extensions，这是显式的接口约定，不偷偷采用空全称的 yes。

枚举、极大性判定与分量组合计入步骤预算；range 构造、grounded、图分解与排序另有成本。Preferred、Stage、SemiStable 和 Ideal 的最终性未证明时不公开临时候选为有效扩展；query/decide 保守返回 unknown。Complete/Stable 的完整见证可用于查询早停，但不意味着整个扩展族已枚举完。

## 输入与预期输出

[range-case.json](../examples/data/range-case.json) 定义 a→c、a→d、b→b、b→d、c→a。逐项预期在 [range-case.expected.json](../examples/data/range-case.expected.json)：preferred 为 {a}、{c}；semi-stable 仅 {a}；stage 为 {a}、{c,d}；stable 为零扩展；ideal 为一个空扩展。Stage 的 d 可以可信接受，但没有完整防御，这是语义区别而非错误。

运行：

    moon run examples/semantic_exchange --deny-warn
    moon run cmd/main --target js -- solve examples/data/range-case.json --semantics semi-stable
    moon run cmd/main --target js -- query examples/data/range-case.json --semantics stage --argument d
    moon run cmd/main --target js -- solve examples/data/range-case.json --semantics ideal --max-steps 1

最后一项输出未完成并退出 2；不能解释成“ideal 不存在”。成功计算但无 stable 扩展仍退出 0。非法格式或身份退出 1。完整场景还包括配置评审、故障证据、来源组合和 ideal 共识；这些输入都是合成案例，不冒充真实部署。

## 预交付清单

清单共有十项。2026-12-19 在 0.2.0 源码上复核前八项并完成第九项独立对照。第十项按实际发行版本分别核对。

1. 已实现并有回归：不可变命名/索引模型、构造预算、Unicode 身份、重复边和自攻击规则。
2. 已实现并有回归：七语义统一 Semantics、解析、求解、直接与弱连通分量策略；困难语义未因预算而被删除。
3. 已实现并有回归：可信/怀疑接受、四值状态、证据早停、预算截断与无扩展区分。
4. 已实现并有回归：扩展审查、外部扩展族核对、grounded 证书及篡改/错图拒绝。极大性核对仍依赖有界重算，不能声称所有语义都有多项式证书。
5. 已实现并有回归：原图条件筛选、原子图修订、语义/版本对比和来源组合，新增语义通过相同接口使用。
6. 已实现并有回归：JSON/APX/identity-only TGF、JSON 请求/JSONL、Node CLI，七语义全路径与明确退出码。
7. 已实现并有回归：独立集合定义核对全部 531 张至多三节点图、四节点抽样、多分量对照、CLI 独立 Python 预言机和完整案例。
8. 已实现并已完成本地复核：Native/JS/Wasm/Wasm-GC 严格检查、构建、测试、格式/API、包源码与独立消费者。实际次数见本轮私有执行记录，CI 配置不等于远程运行成功。
9. 已本地复核。固定 TweetyProject 1.29，使用独立 JVM 和 Node.js CLI 对照 41 张不同的图，覆盖自攻击、奇环、多分量、非空 ideal 和 preferred 交集不可容许。287 组完整扩展族、2,016 个论证的两种接受性及 1,614 次索引请求核对通过，未完成和失败均为 0。每组保存规模、预算、时间、内存及退出码。[复现方法和测量口径](testing.md)。样本为合成图，实际调用经过文件 CLI 和 JSONL。生产负载仍需按使用场景另测。
10. 公开交付：GitHub 所有者、当前提交身份和 Mooncakes 发布者均为 `oyjh0381`，模块 `oyjh0381/moonargue@0.2.0`。验收入口为 [默认分支与代码](https://github.com/oyjh0381/MoonArgue)、[远程 CI](https://github.com/oyjh0381/MoonArgue/actions)、[注册表版本](https://mooncakes.io/docs/oyjh0381/moonargue@0.2.0) 和从注册表安装后的独立消费者；不得仅以配置文件替代运行结果。

0.2.0 的新增交付包括精确计数、按论证统计支持数、条件索引复用、按序号选取以及最少改动方案。合法图超过搜索节点上限时返回 `argument-limit`，直接求 ideal 采用原图上的 preferred 基础，分量策略分别应用节点上限。版本核对以 [v0.2.0](https://github.com/oyjh0381/MoonArgue/releases/tag/v0.2.0) 的提交、同一提交的 Actions 结果和注册表安装源码为准。

## 边界、算法与代价

输入域是有限无权攻击图；自然语言抽取、事实真假、支持边、概率/偏好、ASPIC+/ABA、无限框架和业务自动授权不属于本期模型。APX/TGF 支持的是文档中的严格语法，未承诺 ICCMA 全部命令行或所有文件变体。

Grounded 为 O(V+E)；一般精确枚举最坏指数级。对 K 个候选，range 预计算为 O(K(V+E))，极大性比较最坏 O(K² ceil(V/32))，并受步骤和候选数限制；Ideal 基于完整 preferred 结果再做交集与线性消除。分量策略可能减轻搜索，但全局扩展数仍会指数增长。

默认待枚举框架/分量最多 128 论证、1,000,000 步、10,000 候选；硬构造和文本限制沿用 README/protocol。步骤不是墙钟时限或整体内存保证。Stage 不能一般性地用 grounded 已定节点剪枝；只有 grounded 本身已证 stable 的快路径才复用其唯一结果。

正式提交需按 [十二月活动](https://moonbitlang.github.io/Hackathon2026/) 如实说明已有基础和本期实质新增。“前八项本地可验收”不表示已通过赛事初审或最终验收。
