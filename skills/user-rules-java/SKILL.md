---
name: user-rules-java
description: 实际变更 Java、Spring 或 MyBatis 工程时使用，按风险决定方案、测试和复核。只读查看和普通 XML、YAML 文件不触发开发流水线。
---

# Java 工程变更

先完整读取 `%USERPROFILE%\.cursor\rules\java-12-pipeline.mdc`。判级、阶段、测试和验证以该分册为准。以下文件名均相对同一规则目录。

- 单文件也先检查接口、数据库或 SQL 行为、事务、并发、跨模块和外部对接风险。标准变更按 `java-08-workflow.mdc` 确认真实可行的方案，依次完成需求、接口、测试、实现和终审。
- 仅不涉及数据、无上述风险的单文件微调可判极简。默认只执行编译，不建任务、不新增测试或过程文件。
- 其余单模块变更为小型，按需求、测试、实现和终审推进。范围变化立即重新判级。
- 根据改动读取 `java-01-arch.mdc`、`java-02-controller-service.mdc`、`java-03-mapper-xml.mdc`、`java-04-naming-constants.mdc`、`java-05-code-style.mdc` 和 `java-06-error-log-security.mdc`。改方法读 `java-07-javadoc.mdc`，配置查 `java-10-config-boundary.mdc`，产出物查 `java-11-artifact-boundary.mdc`，交付按 `java-09-checklist.mdc` 核查。

按产品需求说明书、接口文档、测试组织工作，没有接口时标明“不适用”。小型和标准允许必要回归测试，先红再绿、跑全套并逐阶段独立只读复核，文档放 DevDocs。默认本地评审，不代签、不自动外发。用户明确要求直接做时按第 12 分册登记，结束立即关闭临时豁免。最后一次变更后核实对应工程编译成功，区分编译、测试和实机结果。
