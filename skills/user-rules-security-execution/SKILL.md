---
name: user-rules-security-execution
description: 文件变更、带副作用的自动化、系统或软件调整、交付验证时使用。只读检查不触发执行流程。
---

以下分册位于 `%USERPROFILE%\.cursor\rules`，按需完整读取。

实现查 agent-exec-minimal.mdc，交付查 quality-gate-advisor.mdc。保密、确认范围、推送和清理以入口所载 security-confidentiality.mdc 为准。仅 Windows 独立脚本和计划任务另查 windows-automation.mdc。

维护个人规则先查 00-rule-index.mdc、rule-maintenance.mdc、清单和本次涉及的原文。冲突或完整审计再查 00-force-all-rules.mdc。安装副本不作为提交来源。
