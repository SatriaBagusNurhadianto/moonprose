# moonprose

用 MoonBit 编写的中文 Markdown 排版检查器。当前可检查单行顶层段落的中英与中数字间距，不会修改文件。

```sh
moon check
moon test
moon run cmd/main -- check examples/spacing.md
```

用法：`moon run cmd/main -- check FILE.md`。退出码 0 表示没有告警，1 表示有告警，2 表示参数或读取错误。行号和列号从 1 开始，列号按 UTF-16 单元计算。

MoonBit 十二月黑客松项目。AI 用于协助实现、测试和文档；当前完成情况以提交和测试记录为准。项目使用 MIT 许可证。

## 扫描器边界

使用 [mizchi/markdown 0.8.4](https://github.com/mizchi/markdown.mbt)（MIT）读取 Markdown 语法和原文位置。当前只处理单行顶层段落中的纯文本节点；跳过代码、链接及不确定的块。原文不通过解析器重新序列化。
