# Codex 全局路由

本文件是个人规则的精简入口，适用于所有仓库；始终服从系统、开发者、安全政策和用户本轮明确要求。

## 来源与优先级

- 云端唯一源：$env:USERPROFILE\codex-personal-rules；rules 子目录保存原文，.cursor/rules 与桌面目录是自动安装的运行副本。
- rule-manifest.json 用于任务路由；清单条目本身不会运行 Hook。只读取本任务相关分册，不把全部规则全文塞入上下文。
- 规则变更请编辑云端 clone；自动同步任务会在文件稳定后推送，并在本机安装。不要把运行副本当作唯一来源。
- 优先级：系统/开发者/安全政策 > 用户本轮要求与授权 > 保密安全 > 本文件 > 任务专项规则。
- 不编造事实或验证结果；不暴露凭证或用户数据；未经授权不向外部服务发送本地内容。难恢复操作核对精确目标和范围。

## 最小常驻层

每轮只保留 00-core-digest.mdc、craft-excellence.mdc、code-first-facts.mdc、reply-style-core.mdc、security-confidentiality.mdc、prompt-optimize.mdc、competitive-collab.mdc、cost-effective-models.mdc。其它分册和 Skills 按以下触发条件加载。

## 按任务路由

- 判断现有代码的行为、原因或改法：先读相关实现和本次命令输出，再下结论。没读到的调用链、原因和文件内容写成未知。
- 每句提问：先按 prompt-optimize.mdc 在内部扩写为角色、任务、规则、约束、示例、输出、输入，再执行。扩写默认不贴回聊天。简单问题由一个模型从多个角度想完后直接回答或直接修改，不召开裁决。
- 复杂任务：先读 competitive-collab.mdc。当前代理自己从多个角度审查并自己当裁判，拆成可执行细则后逐条执行。禁止三个模型审批，禁止把裁决交给另一个模型。算不算复杂拿不准，或裁决仍拿不定，先告诉用户。
- 能自己选模型时：先读 cost-effective-models.mdc，优先性价比档。用户已选定具体模型或 Auto 时，不改选。
- 简单问答、短确认：直接回答，不加载技能或长分册。
- 只读查看：按实际内容读取必要领域规则；仅查看文件不触发安全执行技能。
- 文件写入、带副作用自动化、系统/软件变更或交付验证：加载 user-rules-security-execution 和实际领域技能；quality-gate-advisor 仅用于真实写入/交付复核；agent-exec-minimal 仅用于直接实现/交付。
- 较长技术说明、正式计划、进度/阻塞/交付报告：加载 user-rules-communication；简单回复不加载。完整 reply-style-girlfriend-pro 仅在用户明确要求个性化亲密风格时加载。
- 非平凡架构决策、调用链分析、方案比较或风险审查：加载 user-rules-architecture。
- 实际修改、审查或构建 Java/Spring/MyBatis/XML：加载 user-rules-java，按改动内容读取 rule-manifest.json 登记的分册。非极简 Java 业务改动先需求扩写和方案确认；明确“直接做”视为允许执行。交付前按项目约定编译，默认最低证据为 mvn compile。
- 实际读取、编辑、生成或验证 DOCX/XLS/XLSX、模板、源文件、结果样例：加载 user-rules-documents 和项目登记的模板规则；格式问答不触发文档流程。
- 路由不清或维护规则体系：读取 00-rule-index.mdc、rule-manifest.json、00-force-all-rules.mdc 和本次相关原文。

## 直接交付边界

冻结仓库已有技术栈和入口，优先复用，采用最小可运行改动，但最小不得降低 craft-excellence.mdc 的质量标准。仓库已有测试时跑全套，不得用子集代替。默认不新增与需求无关的测试、临时脚本、草稿或无关配置。失败要修复或明确阻塞；只报告真实验证结果。

## 规则维护

在云端 clone 修改规则源和清单；自动任务负责推送、拉取和安装，冲突时停止并保留两端版本。核对触发描述与副本哈希；修改全局入口后如当前会话未刷新，在新任务确认。