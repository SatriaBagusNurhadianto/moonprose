# moonprose

用 MoonBit 编写的中文 Markdown 排版检查器。当前可检查单行顶层段落的中英与中数字间距，以及常见技术术语的大小写，不会修改文件。

```sh
moon update
moon check
moon test
moon run cmd/main -- check examples/spacing.md
```

用法：`moon run cmd/main -- check FILE.md`。退出码 0 表示没有告警，1 表示有告警，2 表示参数或读取错误。行号和列号从 1 开始，列号按 UTF-16 单元计算。

MoonBit 十二月黑客松项目。AI 用于协助实现、测试和文档；当前完成情况以提交和测试记录为准。项目使用 MIT 许可证。

## 扫描器边界

使用 [mizchi/markdown 0.8.4](https://github.com/mizchi/markdown.mbt)（MIT）读取 Markdown 语法和原文位置。当前只处理单行顶层段落中的纯文本节点；跳过代码、链接及不确定的块。原文不通过解析器重新序列化。

## 预览和导出修复

```sh
moon run cmd/main -- diff examples/spacing.md
moon run cmd/main -- fix examples/spacing.md /tmp/moonprose-fixed.md
```

`diff` 只显示拟议的排版改动，不修改原文件。`fix` 需要一个尚不存在的输出路径，不覆盖原文件。再次检查修复后的文件应无这些排版告警。

`diff` 按逻辑行输出统一差异。需要保留输入文件的 CRLF 或混合行尾时，请使用 `fix` 导出。

术语规则覆盖 GitHub、MoonBit、JavaScript、TypeScript 和 macOS。只修正文中的独立词，域名、路径、代码和链接不做术语替换。运行 `moon run cmd/main -- check examples/terminology.md` 可查看仅术语大小写不符的报告。

## 仅处理指定行或 PR 改动行

```sh
moon run cmd/main -- check examples/spacing.md --lines 1,3-5
git diff -U0 --output=pr.diff BASE...HEAD
moon run cmd/main -- diff examples/spacing.md --changed-from pr.diff
moon run cmd/main -- fix examples/spacing.md spacing-fixed.md --changed-from pr.diff
```

`--lines` 接受从 1 开始的行号和闭区间，最多选择 100 万个不同的行号。`--changed-from` 读取 UTF-8 统一 diff 中目标文件的新侧 `+` 行，包括替换后的行。请传入以 diff 路径根目录为基准的文件名，并使用与 diff 新侧对应的 UTF-8 Markdown。两个参数互斥。目标文件没有新增或修改行时，`check` 和 `diff` 无输出，`fix` 原样导出。
