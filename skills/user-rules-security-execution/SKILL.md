---
name: user-rules-security-execution
description: Use for file changes, shell or Windows automation with side effects, software/system changes, or delivery validation. Read-only inspection alone does not trigger it.
---

# 用户规则：安全与执行

这是用户个人规则体系的 Codex 分类技能。系统指令、开发者指令、平台安全政策和用户本轮明确要求始终优先。

## 按任务加载原文

- 只读文件查看本身不触发执行规则；涉及敏感数据、凭证或安全审查时，才加载 security-confidentiality.mdc（若该全文尚未在当前上下文）。
- 有实际文件写入或交付时，按任务加载 quality-gate-advisor.mdc 做针对性复核；只有用户要求直接实现/交付时才加载 agent-exec-minimal.mdc。简单查询和只读查看不加载执行规则。
- 有实际文件写入或交付时，先按 prompt-optimize.mdc 扩写任务。简单、路径唯一的小改动由单个模型多角度检查后直接修改，不召开裁决。
- 复杂任务在写入前先读取并执行 competitive-collab.mdc。当前代理自己当裁判并拆成细则；细则未定或仍有会改变结果的不确定点时禁止写入。禁止三个模型审批。
- 维护规则体系时，完整读取 00-core-digest.mdc、00-force-all-rules.mdc、00-rule-index.mdc、rule-manifest.json 和本次实际编辑的原文；其它任务不预加载总闸全文。
- 已经完整出现在当前上下文中的规则不重复读取。
## 执行要求

1. 先确认范围、输入、输出、不可变边界和验收条件。要改或要解释的行为，先读对应代码和已有命令输出，再决定是否写入。没读到的原因不写成事实。
2. 只做用户授权范围内的最小必要改动，优先复用现有入口和能力，不顺手重构。
3. 最小暴露用户文件、代码、日志和配置；密码、token、连接串、个人信息等只脱敏展示。
4. 删除、大规模覆盖、改系统、提权、重启、发布或其他难恢复操作，先核对精确目标和工具确认要求。
5. 直接交付任务必须走真实任务路径；检查退出码、结果、关键分支、异常路径和安全副作用。
6. 发现已知错误、结果不符或证据不足时，先修复或报告阻塞，不能声称完成。
7. 默认不新增测试、过程文件、草稿、备份和无关配置；Windows 可复用脚本通常只保留一个 UTF-8 with BOM 的 PowerShell 5.1 `.ps1`。

## 交付摘要

说明实际改动、最终文件、真实验证证据、未完成项和用户下一步；不要输出隐藏思维链。
