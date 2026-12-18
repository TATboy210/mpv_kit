# Phase 23: VENDOR 换基座 - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-29
**Phase:** 23-VENDOR 换基座
**Areas discussed:** Bundle 发布形态, Vendor 来源策略, 2.6 期望姿态, 待办折叠

---

## Bundle 发布形态

| Option | Description | Selected |
|--------|-------------|----------|
| A 预发布 pin | Phase 23 出预发布 tag 并 pin，CI 全程跑发布形态，Phase 28 转正 + pub.dev | ✓ |
| B 23 就正式发 | Phase 23 直接正式 Release，后续补丁则再发 | |
| C 28 一次成型 | 中间用 CI 临时产物，28 才第一次做真 bundle——需改下载逻辑且风险后置 | |

**User's choice:** A 预发布 pin（先要求大白话解释 bundle/pin 概念后再决策）
**Notes:** 用户确认"测的就是发的那份"优先于发布次数

---

## Vendor 来源策略

| Option | Description | Selected |
|--------|-------------|----------|
| 树入 git | Downloads 源码一次性复制入 native/mpv 提交，tarball 指纹记 UPSTREAM.md，CI 不联网，PATCH-DRIFT 零改动 | ✓ |
| 树入 git + CI 校验步 | 同左，CI 另下载官方 tarball 校验指纹一致（每次 +~20MB） | |
| 构建时下载 | git 只存补丁，构建时 URL 下载源码——需重构 PATCH-DRIFT 门禁 | |

**User's choice:** 树入 git（推荐）
**Notes:** 与"拒绝大范围重写"约束一致

---

## 2.6 期望姿态

| Option | Description | Selected |
|--------|-------------|----------|
| a 维持现状 | 运行时只记录 stamp 不拦截；CI 严格 2.6；零改动 | ✓ |
| b 最低 2.6 + 警告 | <2.6 拒绝启动，>2.6 可用但警告"未验证" | |
| c 严格精确匹配 | ≠2.6 一律拒绝启动 | |

**User's choice:** a 维持现状（先要求大白话解释"遥控器 vs 引擎/插头型号"模型后决策）
**Notes:** "严格 open"哲学管文件路径不管版本号；向上兼容由 mpv client API 承诺背书

---

## 待办折叠

| Option | Description | Selected |
|--------|-------------|----------|
| 都不折叠 | 4 条 v3.0 遗留均为关键词误命中（GTX960 软渲染 / D3D11 慢于 Vulkan / 二控制器首帧停滞 / example HUD） | ✓ |
| 折部分 | 用户自选折叠哪些 | |

**User's choice:** 都不折叠（先要求大白话解释"待办折叠"概念后决策）
**Notes:** 4 条纸条留 pending，已记入 CONTEXT.md Reviewed Todos

---

## Claude's Discretion

- bundle 预发布 tag 命名、目录再生成时机、0004 恢复验证深度、RESZ-01 归档明细、并行轨道交错点

## Deferred Ideas

- 无新增（讨论未越出阶段范围；4 条 reviewed todos 记录于 CONTEXT.md）
