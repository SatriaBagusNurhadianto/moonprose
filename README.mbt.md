# moonprose

moonprose 是用 MoonBit 编写的中文 Markdown 排版检查器，适合在提交前或 PR 评审时发现正文中的间距和术语大小写问题。它用 Markdown 解析器定位原文，只对已确认的文本片段生成最小改动，不重新序列化文档。`check` 和 `diff` 只读，`fix` 把修复结果导出到新文件，拒绝覆盖已有路径。

## 当前支持范围

仅检查和修复 UTF-8 Markdown 中**顶层单行正文段落的直接纯文本**。间距规则在相邻汉字与 ASCII 英文字母或数字之间插入一个空格。术语规则只处理正文中可确认边界的 GitHub、MoonBit、JavaScript、TypeScript 和 macOS，保留域名、文件路径与复合标识符中的拼写。

标题、表格单元格、列表项（含嵌套列表）、引用块和多行折行段落均跳过。YAML / TOML frontmatter、围栏和缩进代码块、行内代码、链接及图片内容保持原样。含 `$`、`<`、反斜杠或竖线而可能混有数学公式、HTML、转义或表格语法的段落也会整段跳过。首部疑似 frontmatter 且没有闭合时，扫描会跳过整份文件。

`fix` 复制原文的其余片段，保留原有行尾，包括 CRLF 和混合行尾。`diff` 按逻辑行输出零上下文统一差异。

## CLI

从仓库根目录运行。三个子命令均支持按全文件或选定行处理。

```text
moon run cmd/main -- check FILE.md [--lines SPEC | --changed-from DIFF_FILE] [--format text|json | --json]
moon run cmd/main -- diff FILE.md [--lines SPEC | --changed-from DIFF_FILE]
moon run cmd/main -- fix FILE.md NEW_FILE.md [--lines SPEC | --changed-from DIFF_FILE]
```

| 参数 | 行为 |
| --- | --- |
| `--lines SPEC` | 选择从 1 开始的行号和闭区间，例如 `1,3-5`。最多选择 100 万个不同的行号。 |
| `--changed-from DIFF_FILE` | 从 UTF-8 统一 diff 中匹配目标文件，只选择新侧 `+` 行，包括替换后的行。全文仍参与 Markdown 解析。 |
| `--format text\|json` | 仅用于 `check`，默认为 `text`，每个问题输出一行。输入读取成功后，JSON 模式始终输出一个报告对象。 |
| `--json` | 等同于 `--format json`。仅用于 `check`。 |

两种行过滤参数互斥。`--format` 和 `--json` 合计最多指定一次。`--changed-from` 应使用与 diff 新侧对应的文件内容和相对路径。可用 `git diff -U0` 生成统一 diff。目标路径没有匹配的新增或修改行时，`check` 报告 0 个问题，`diff` 无输出，`fix` 原样导出。

| 退出码 | 含义 |
| --- | --- |
| `0` | `check` 没有发现问题，或 `diff` / `fix` 成功。 |
| `1` | `check` 发现问题，适用于 text 和 JSON 模式。 |
| `2` | 用法错误、非法行号范围、读取或写入文件失败，或 `fix` 拒绝覆盖已有路径。 |

JSON 报告含 `file`、`status`、`issue_count` 和 `issues`。每条问题含 `rule`（`cjk-spacing` 或 `terminology`）、`line`、`column`、`start`、`end`、`message` 和 `replacement`。`line` 和 `column` 从 1 开始，列号按 UTF-16 单元计数。`start` 和 `end` 是原文中从 0 开始的半开区间 `[start, end)`，也按 UTF-16 单元计数。插入空格时两者相等。没有问题时，`status` 为 `clean`、`issue_count` 为 `0`、`issues` 为 `[]`。有问题时，`status` 为 `issues`。退出码 `2` 的错误信息为文本。

## 本地复现

准备 MoonBit 工具链，再在仓库根目录执行。此处用 `moon 0.1.20261126` 验证过。

```sh
moon update
moon info
moon fmt --check
moon check --deny-warn
moon build --debug --target native
moon test
```

下面用 Bash 或 Windows Git Bash 运行三个示例。临时输出在 Git 忽略的 `_build/_tmp` 下。

```bash
expect_status() {
  local expected=$1 actual=0
  shift
  "$@" || actual=$?
  if [ "$actual" -ne "$expected" ]; then
    printf 'Expected exit %s, got %s\n' "$expected" "$actual" >&2
    return 1
  fi
}

cli="$PWD/_build/native/debug/build/cmd/main/main"
if [ -f "$cli.exe" ]; then cli="$cli.exe"; fi
mkdir -p _build/_tmp
tmp=$(mktemp -d "$PWD/_build/_tmp/moonprose-demo.XXXXXX")
patch_file="$PWD/examples/pr_demo.diff"

expect_status 1 "$cli" check examples/spacing.md --lines 1
expect_status 1 "$cli" check examples/terminology.md --json
expect_status 1 "$cli" check examples/pr_demo.md --changed-from "$patch_file" --format json
"$cli" diff examples/pr_demo.md --changed-from "$patch_file"

mkdir -p "$tmp/examples"
"$cli" fix examples/pr_demo.md "$tmp/examples/pr_demo.md" --changed-from "$patch_file"
(cd "$tmp" && "$cli" check examples/pr_demo.md --changed-from "$patch_file" --json)
expect_status 2 "$cli" fix examples/pr_demo.md "$tmp/examples/pr_demo.md" --changed-from "$patch_file"
```

PR 示例在第 14、16 行报告 10 个问题。第 19 行也在 diff 内，处于代码围栏中，导出时原样保留。第 10 行是 PR 未改动的历史段落，因此只在全文件检查时报告。导出后在临时目录中使用相同的相对路径 `examples/pr_demo.md` 复查，确保 diff 仍能匹配文件，报告变为 `clean`。

## 许可证与署名

| 项目或直接依赖 | 许可证和用途 |
| --- | --- |
| moonprose | MIT，见 [LICENSE](LICENSE)。 |
| `mizchi/markdown@0.8.4` | mizchi，MIT。解析 Markdown 和定位原文片段。[Mooncakes 发布页](https://mooncakes.io/docs/mizchi/markdown@0.8.4) |
| `moonbitlang/x@0.5.5` | MoonBit，Apache-2.0。CLI 文件读写和进程退出。[Mooncakes 发布页](https://mooncakes.io/docs/moonbitlang/x@0.5.5) |

## 开发与验证

本项目为 MoonBit 十二月黑客松作品。人工设定功能边界和验收标准，AI 辅助编写代码、测试与文档。上述检查和 CLI 断言已在本地 Windows 实测通过。GitHub Actions 工作流在 `ubuntu-latest` 配置了构建、测试和三份示例的真实 CLI 验收。此次本地提交尚无对应的 GitHub Actions 运行结果。[CI 工作流](.github/workflows/ci.yml)
