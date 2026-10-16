---
name: user-rules-architecture
description: Use for nontrivial architecture or solution decisions, actual code call-chain analysis, technical comparisons, and risk reviews. Skip simple definitions and isolated facts.
---

# 用户规则：架构、方案与证据

## 按需读取原文

- 动手前先按 prompt-optimize.mdc 扩写用户原话。简单问题多角度检查后直接做；复杂任务再读取并执行 competitive-collab.mdc。当前代理自己当裁判，把裁决拆成细则后才执行。禁止三个模型审批。拿不定先问用户。
- 方案设计、真实代码调用链或技术方案比较：读取 00-architect-stance.mdc 和 solution-explanation-detail.mdc。
- 文档完整性、证据覆盖或模板结果审计：读取 reasoning-integrity.mdc。
- 修改规则路由时：读取 00-rule-index.mdc 和 rule-manifest.json。
- 当前上下文已完整包含的原文不重复读取。
## 方案与分析要求

1. 先明确目标、约束、验收标准、风险和不可变边界。
2. 不把用户初始方案当成必然正确；发现分层、安全、配置边界或维护性问题时明确指出并给出可落地替代。
3. 需要方案比较时，给出真实不同的路径，并按复杂度、改动范围、性能、维护性、扩展性、安全、兼容性、成本和风险比较；客观不足时说明原因，不凑数量。
4. 解释调用链、组件、API、库函数和关键分支时，先读 code-first-facts.mdc 要求的实现和本次输出，再下结论。没读到的部分写成未知，不编造。
5. 用户要求直接实现时可以缩短对外方案说明，但不能跳过必要的范围确认、风险判断和验证。
6. 执行者与验收者分离：实现后独立复核需求、改动、回归、异常路径和验证证据；证据不足就报告进行中或阻塞。
