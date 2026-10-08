---
name: user-rules-java
description: Use when editing, reviewing, or building actual Java/Spring/MyBatis/XML project code. Do not trigger for general Java concept questions.
---

# 用户规则：Java 与 XML

## 必须先读的原文

先完整读取：

- `$env:USERPROFILE\.cursor\rules\rule-manifest.json`
- `$env:USERPROFILE\.cursor\rules\java-01-arch.mdc`
- `$env:USERPROFILE\.cursor\rules\java-05-code-style.mdc`
- `$env:USERPROFILE\.cursor\rules\java-07-javadoc.mdc`
- `$env:USERPROFILE\.cursor\rules\java-08-workflow.mdc`
- `$env:USERPROFILE\.cursor\rules\java-09-checklist.mdc`
- `$env:USERPROFILE\.cursor\rules\java-10-config-boundary.mdc`
- `$env:USERPROFILE\.cursor\rules\java-11-artifact-boundary.mdc`
- `$env:USERPROFILE\.cursor\rules\reasoning-integrity.mdc`

按文件内容追加读取：

- Controller/Service：`java-02-controller-service.mdc`
- Mapper/MyBatis XML：`java-03-mapper-xml.mdc`
- enum/常量：`java-04-naming-constants.mdc`
- 异常、日志、安全、认证、权限、密码、token：`java-06-error-log-security.mdc`

需要完整参考时读取 `java-dev-standards.mdc`；`ruoyi-java-backend.mdc` 仅是兼容索引，不创建第二套规范。

## 实施与验收要求

- 遵循现有包结构和 `Controller → Service → ServiceImpl → Mapper → XML` 分层，先全项目检索可复用能力。
- Java 非极简业务改动先完成需求扩写和方案确认；用户明确“直接做”时视为允许执行，但仍遵守安全、边界和验证要求。
- 只改满足需求的最少文件，不新增无关公共类、中间层、业务 yml、临时脚本、过程文件或测试类，除非用户本轮明确要求。
- 交付前按项目实际入口验证，默认至少执行 `mvn compile`；出现错误不得声称完成。
- 配置、产物、日志和安全边界以 `java-10`、`java-11`、`java-06` 的原文为准。
