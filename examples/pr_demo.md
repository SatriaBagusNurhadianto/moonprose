---
title: 发布流水线迁移手册
owner: release-team
---

# 发布流水线迁移手册

本文供值班人员在合并更新后核对构建与归档流程。

历史任务用github归档了12份旧报告。

## 更新发布流程

在github上查看3个检查项。

用moonbit构建工具生成2份产物。

```bash
echo "github产物2份"
```

| 阶段 | 仪表盘状态 |
| --- | --- |
| 构建 | moonbit任务运行中 |
| 归档 | github产物已保存 |

- 发布值班
  - 查看github流水线的最新一轮运行。
  - 记录2份产物的校验值。

本地复现时，执行 `echo github产物2份`，然后查看[github流水线说明](https://example.org/ci/github)。

复核通过率 $r = p / n$ 时，以同一批次的任务总数为分母。

> 历史告警中的github字段由旧版监控系统生成。

值班人员先核对github运行日志，
再将2份产物的校验值写入发布记录。
