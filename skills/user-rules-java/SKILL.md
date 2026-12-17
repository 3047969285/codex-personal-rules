---
name: user-rules-java
description: 实际变更 Java、Spring 或 MyBatis 工程时使用，按风险决定方案、测试和复核。只读查看和普通 XML、YAML 文件不触发开发流水线。
---

以下分册位于 `%USERPROFILE%\.cursor\rules`，按需完整读取。

实际变更先查 java-12-pipeline.mdc，按其风险分级、测试、阶段和授权边界执行。标准方案查 java-08-workflow.mdc。只读分析不创建任务。

按改动选择 java-01-arch、java-02-controller-service、java-03-mapper-xml、java-04-naming-constants、java-05-code-style、java-06-error-log-security。改方法必读 java-07-javadoc，配置查 java-10-config-boundary，产物查 java-11-artifact-boundary，交付查 java-09-checklist。以上文件扩展名为 .mdc。
