# moonprose 库示例

命令行用法和完整示例见 [项目 README](README.md)。

把 moonprose 作为库使用时，可以检查正文并把修复结果交给调用方处理。

```mbt check nocheck
///|
test {
  let source = "用github发布"
  assert_eq(@moonprose.fix_prose(source), "用 GitHub 发布")
}
```
