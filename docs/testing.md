# 当前验证方法

标准命令见README；CI已配置Linux的检查、构建、测试、示例和接口差异核对，尚未有远程运行记录。

Windows的MoonBit0.10.16构建驱动可能将扩展DOS路径传给不接受该前缀的OCaml工具。本工作区已有外部预编译路径适配器，本仓库未复制其源码或二进制。可显式传入其目录：

```powershell
./tools/check.ps1 -PathShimDirectory '<已有适配器所在目录>'
```

脚本仅在当前进程设置MOONC_OVERRIDE、MOONFMT_OVERRIDE、MOONINFO_OVERRIDE，并在结束后恢复。它不安装或修改全局工具链。新环境如无适配器，优先使用已解决此问题的官方工具链，或在Linux运行标准命令；不能把本机使用适配器的通过记录描述成所有Windows环境的裸命令均可通过。

`python tools/count_moonbit.py`分别输出有效生产、测试、示例行数。脚本采用保守的当前语法口径，遇到尚未覆盖的多行注释/字符串拒绝计数，需先补齐词法处理；不是通用MoonBit解析器。最终目标检查为 `python tools/count_moonbit.py 4001`，当前预计失败，这是诚实的未完工信号。

测试中的固定点预言机独立于生产代码的源消除算法。当前531张小图对照只验证grounded；不得推断尚未实现的complete/preferred/stable语义已通过。
