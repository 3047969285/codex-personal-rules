---
name: user-rules-documents
description: Use when actually reading, editing, creating, or verifying DOCX/XLS/XLSX files, templates, source materials, or result artifacts. Do not trigger for format questions.
---

# 用户规则：文档、模板与结果文件

## 必须先读的原文

匹配本技能后，完整读取：

- `$env:USERPROFILE\.cursor\rules\reasoning-integrity.mdc`
- `$env:USERPROFILE\.cursor\rules\00-rule-index.mdc`
- `$env:USERPROFILE\.cursor\rules\rule-manifest.json`

随后查找并完整读取当前项目登记的模板、源文件和结果规则。清单中记录的项目规则包括：

- `$env:USERPROFILE\.cursor\project-rules-hold\PlagiarismChecking-server\template-source-result-accuracy.mdc`

如果适用的项目规则或用户提供的模板/源文件无法完整读取，暂停并说明，不能用文件名、截图、局部内容或猜测补全。

## 处理要求

1. 先区分模板、源文件、结果样例和最终输出，建立可核对的输入—输出关系。
2. 保留模板约束、结构、样式、字段、公式和链接语义；不凭截图重建原文。
3. 只写入用户要求的最终产物，不生成过程草稿、临时副本或无关说明文件。
4. 使用适用的文档或表格技能完成创建/编辑，并在交付前执行结构读取、渲染或等价验证。
5. 说明实际读取范围、改动范围、输出路径和验证证据；验证不足时不得声称完成。
