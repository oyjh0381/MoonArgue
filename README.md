# MoonArgue

MoonBit 原生的有限抽象论证库：输入具有明确身份的理由与有向反驳关系，计算 grounded、complete、preferred、stable、semi-stable、stage、ideal 七类语义、可信／怀疑接受性，以及可独立核查的结构证据。

核心算法、格式解析、请求校验、命令行规划和解释均由 MoonBit 实现。核心库支持 wasm、wasm-gc、JS、Native；文件 CLI 使用 Node.js 的薄 I/O 绑定。正式命名空间为 `oyjh0381/moonargue`，本版为 `0.2.0`；[GitHub](https://github.com/oyjh0381/MoonArgue) · [Mooncakes](https://mooncakes.io/docs/oyjh0381/moonargue@0.2.0)。

## 主分支新增的方案复核接口

用 `index.rank_of(candidate)` 找回方案在当前条件下的序号，再用 `at` 复取。更换条件后要重新定位。`nearest_index(baseline)` 保留全部并列最少改动的方案，可继续查支持数、接受性或按序号读取。先限定再求最近会重新优化，先求最近再筛选只会缩小已有最优集。两个操作都复用已求解的分量。

在 `examples/portfolio` 中只配置前两个单元，其余 78 个单元各有两个等价选择，得到 2⁷⁸ 个并列解。JSON 和 CLI 的 `select` 返回字段见[协议](docs/protocol.md)。这些接口尚未随 0.2.0 发行。

## 快速运行

使用 MoonBit 1.0.0-rc1（CI 固定为 `1.0.0-rc1+3c0520448`）及 Node.js 22+。Native 后端另需 C 编译器。在已配置 MoonBit PATH 的终端执行以下命令。

```sh
moon check --target all --deny-warn
moon test --target all --deny-warn
moon build --target all --deny-warn
moon run examples/review
moon run cmd/main --target js -- solve examples/data/review.json --semantics preferred
```

Windows 构建可使用仓库内的扩展路径适配器。运行以下命令需要 MSVC Build Tools。适配器采用 Apache-2.0 许可证。

```powershell
./tools/check.ps1
./tools/windows/moon.ps1 test --target all --deny-warn
```

适配器只修改当前进程的工具路径，不替换安装的编译器，不参与核心算法。Linux 使用普通 Moon 命令。[验证说明](docs/testing.md)

## 库接口

安装时执行 `moon add oyjh0381/moonargue@0.2.0`，再在调用包的 `moon.pkg` 导入 `"oyjh0381/moonargue" @argue`。下方扩展索引从 0.2.0 起可用。文件 CLI 与示例可在 [v0.2.0 源码目录](https://github.com/oyjh0381/MoonArgue/tree/v0.2.0) 运行。

```moonbit
let model = @argue.NamedFramework::new(
  ["a", "b"], [("a", "b"), ("b", "a")],
)
let report = model.framework().solve(@argue.Preferred)
let answer = model.query_name(report, "a")
// 两个 preferred 扩展：{a}、{b}。
// answer.credulous() == Yes；answer.skeptical() == No。
```

命名模型校验身份、未知端点和预算，按首次声明顺序建立索引；重复边去重，自攻击合法。索引模型与紧凑位集合也可独立使用。公开图与结果保存不可变快照，数组访问器返回副本。完整 API 见 `pkg.generated.mbti`。

## 核心能力

- 线性 grounded、攻击／防御、冲突自由、可容许、完整与稳定性判定。
- 有界非递归搜索、冲突剪枝、见证早停、弱连通分量独立求解。Preferred 是集合包含意义下极大，不是节点数最多。
- 条件下的原语义扩展选择、语义比较、原子图修订、接受性版本比较与显式身份来源组合。
- Grounded 证书及独立校验、标签和扩展审查、限定大小的解释切片、攻击路径与 SCC 诊断。
- 严格 JSON、APX、identity-only TGF；确定性 JSON、DOT 和文本解释；有界 JSONL 会话与文本分块 framing。

| 接受性结果 | 含义 |
| --- | --- |
| yes | 已有充分证据证明所问接受性 |
| no | 已有充分证据反驳所问接受性 |
| unknown | 搜索预算不足，尚不能确定 |
| no-extensions | 完整求解确认该语义没有扩展，单独处理空全称情形 |

三节点攻击奇环没有 stable 扩展，这不是输入错误。WitnessFound 表示某个查询已证明，不表示扩展族已求尽。截断搜索中的 preferred 候选不会作为有效 preferred 扩展返回。

## 在大量互斥方案中找出改动最少的组合

80 个部署单元各有一对互斥方案，单元之间没有攻击。Preferred 共有 2⁸⁰ 个扩展。完整枚举在默认上限下返回 `extension-limit`。若只需评审候选或替换旧计划，可以用 `Framework::extension_index` 分别求出每个弱连通分量的扩展，再按需组合。

```moonbit
let index = model.framework().extension_index(@argue.Preferred)
let a = @argue.ArgumentSet::from_nodes(2, [0])
let selected = index.restrict(a, @argue.ArgumentSet::empty(2))
assert_eq(index.count(), Some(2N))
assert_eq(index.support_count(0), Some(1N))
assert_eq(selected.at(0N).unwrap().nodes(), [0])
assert_eq(index.nearest(a).unwrap().nodes(), [0])
```

这里的 `model` 沿用上文双节点例子。运行 `moon run examples/portfolio` 可复现 80 对方案的完整场景。要求选 1 且不能选 3 后，余下 2⁷⁸ 种组合。相对原先全部选偶数的方案，只要移除 0、加入 1。调用方可以继续叠加限制或回到原索引重选。

以下命令从申报案例的 stage 扩展中筛选含 d 的方案。唯一结果为 {c,d}，相对 {a} 需要三次成员增删。

```sh
moon run cmd/main --target js -- select examples/data/range-case.json --semantics stage --argument d --required '["d"]' --members '["a"]' --rank 0
```

计数和序号以十进制字符串跨 JSON 传递。未完成时计数为 null，已证明无方案时为 "0"。分量内部的搜索仍可能呈指数增长。[可复用索引与请求约定](docs/protocol.md#select)

## 其他应用场景

| 场景 | 上层输入与库的用途 | 运行 |
| --- | --- | --- |
| 配置策略评审 | 请求、默认限制、审核例外与撤销关系；比较撤销前后接受状态，交由配置系统审核 | `moon run examples/configuration` |
| 告警证据归并 | 故障主张、健康探针和校准失效；输出防御链和证书供值班人员核查 | `moon run examples/alarms` |
| 多来源知识核对 | 公告、纠正与撤回信息的显式共同身份；保留来源索引并输出可接受主张 | `moon run examples/knowledge` |
| 方案需求评审 | 快速原型、安全与维护评审之间的冲突；展示多个极大理由集合及条件选择 | `moon run examples/review` |

这些是可复现的合成输入，不是客户部署记录。调用方负责建立攻击关系、判断证据可靠性及执行业务动作；库不抽取自然语言，不判断事实真假，也不自动授权或修改配置。

## CLI

```sh
moon build --target js
node _build/js/debug/build/cmd/main/main.js --help
node _build/js/debug/build/cmd/main/main.js query examples/data/review.json --semantics preferred --argument security-review
node _build/js/debug/build/cmd/main/main.js solve examples/data/odd-cycle.apx --format apx --semantics stable
node _build/js/debug/build/cmd/main/main.js convert examples/data/diagnosis.tgf --format tgf --to dot
```

`-` 表示标准输入；输出为一个 JSON 响应，转换文本位于 result.source。退出码：0 已完成，1 参数／输入／I/O 错误，2 搜索未完成。业务结论“不可接受”或“无稳定扩展”本身不是程序错误。文件不会被覆盖。

request 命令接收 version=1 严格请求；jsonl 命令返回含逐行响应文本和汇总的单个 JSON envelope。JSONL 各记录预算独立，不是全局 CPU 时间限制。[请求协议与格式边界](docs/protocol.md)

## 性能与限制

Grounded 时间、空间为 O(V+E)，完全确定图可线性推出七语义的唯一扩展。一般精确扩展搜索最坏指数级；默认需要枚举的单个框架或弱连通分量上限 128 节点、1,000,000 个确定性步骤、10,000 个候选扩展。节点上限包含该框架内已由 grounded 确定的节点；只有整个框架的 grounded 已稳定时才跳过枚举。步骤不是墙钟时间，构图与预处理不由该计数限制。

构建硬上限 100,000 节点、1,000,000 输入边；身份最多 256 UTF-16 单位、合计 4,000,000 单位。文本请求最多 4,000,000 单位、嵌套 64 层；CLI 读入最多 16MB UTF-8。渲染报告最多 10,000 节点／100,000 边／100,000 扩展成员，总输出最多 16,000,000 UTF-16 单位。大图可使用索引库和单目标查询。

名称要求有效 Unicode，精确区分大小写和规范化形式。APX 支持 arg/att、百分号注释与单引号名称；TGF 仅支持无展示标签的身份及边，拒绝不能无损表示的名称。DOT 只供输出。确定性 JSON 不宣称符合 RFC 8785。

## 验证、来源与发布状态

`python tools/count_moonbit.py 4001` 单独统计有效生产 MoonBit，排除测试、示例、绑定、空行、注释与纯结构行。`python tools/verify_cli.py --stress` 使用独立 Python 集合定义做端到端对照，并验证大响应及十万节点分量场景。Linux/Windows 远程运行结果见 [GitHub Actions](https://github.com/oyjh0381/MoonArgue/actions)。

理论依据为 [Dung 1995](https://doi.org/10.1016/0004-3702(94)00041-X)。验证工具在独立进程调用 [TweetyProject 1.29](https://github.com/TweetyProjectTeam/TweetyProject/releases/tag/v1.29)，核心运行时无 Java 依赖。[来源与许可](THIRD_PARTY_NOTICES.md)

本地对照覆盖 41 张合成图、七语义共 287 组扩展族。逐成员比较，并检查每个论证的两种接受性和所有有效序号。复现步骤、测量范围与工具版本见 [验证说明](docs/testing.md)。

## 十二月核心扩展

ideal 扩展与可防御的共同结论。两个相互攻击的方案都能反驳一个自攻击的无效异议，共同保障也能反击该异议。Grounded 集合为空，ideal 集合仅包含共同保障。去掉保障的反击后，它仍可能在每个 preferred 扩展中，却不再属于 ideal。

入口为 Framework::ideal、IdealReport::extension、IdealReport::basis。实现边界、复杂度和相关项目差异见 [本期交付说明](docs/december-2026.md)。

有限检索中未发现同等 Dung 契约的直接替代。通用图、SAT/SMT 和参数解析不能替代多个扩展与其接受语义。其他生态已有 [TweetyProject](https://www.tweetyproject.org/)，不声称生态唯一。

    moon run examples/ideal_consensus --target wasm-gc --deny-warn

## 七语义交付与复现

以 [项目定义与交付合同](docs/delivery-contract.md) 为准：有限 Dung 图的七经典语义、接受性、明确预算状态与可核验证据。Stage 按 range 集合包含极大选择冲突自由集合，SemiStable 的候选必须 complete，Ideal 不能简单等同 preferred 交集。七语义已经贯通库、JSON 请求与 CLI。

    moon run examples/semantic_exchange --deny-warn
    moon run cmd/main --target js -- solve examples/data/range-case.json --semantics stage

标准模型输入及逐语义预期在 examples/data/range-case.json 与 range-case.expected.json。请使用 [v0.2.0 发行归档](https://github.com/oyjh0381/MoonArgue/releases/tag/v0.2.0) 中的同版样例与安装包核对。
