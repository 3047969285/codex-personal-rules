---
name: user-rules-architecture
description: 跨语言架构取舍、复用边界、设计模式、调用链、风险和证据审查时使用。简单实现和已有参数调值无需逐项选模式。
---

# 架构与证据

按任务从 `%USERPROFILE%\.cursor\rules` 完整读取对应分册。复用、技术选型或风险取舍查 `00-architect-stance.mdc`，说明方案或梳理调用链查 `solution-explanation-detail.mdc` 和 `code-first-facts.mdc`。证据或文档完整性审计另查 `reasoning-integrity.mdc`。

1. 核对目标、约束、不可变边界与验收条件。先读调用链、版本、配置和本次输出，区分已证实事实、推断和未知。
2. 仅比较真实可行的方案，数量按实际情况决定。按改动成本、性能、安全、兼容、维护、测试和回滚风险评估用户倾向与其他路径，给出依据。
3. Java 流程以 `java-12-pipeline.mdc` 为准，只有标准变更默认先确认方案。明确要求直接做仍保留范围检查和验证。
4. 按授权和依赖分工，不强制并行。阶段验收须独立复核并保留真实证据，不能代签或未经授权外发材料。
