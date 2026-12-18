# Phase 26: A4K Anime4K - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.

**Date:** 2026-12-01
**Phase:** 26-a4k-anime4k
**Areas discussed:** 自动档默认态, 模式默认变体（Shader 文件集与 HUD 折叠按既定归计划阶段/不折）

---

## 自动档位默认态

| Option | Description | Selected |
|--------|-------------|----------|
| 默认关 | 用户显式 opt-in；全系主流播放器先例；弱机零意外负载 | ✓ |
| 默认开 | 开箱即得超分；弱机静默负载 + 画质突变 | |

**User's choice:** 默认关
**Notes:** 自动档开启时由档位机制决定强度

---

## 模式默认变体

| Option | Description | Selected |
|--------|-------------|----------|
| 默认 Fast | 广兼容；60fps 预算更稳；一键升 HQ | ✓ |
| 默认 HQ | 画质优先；低配 60fps 预算可能爆 | |

**User's choice:** 默认 Fast
**Notes:** 只约束手动路径；自动档开启时档位机制决定

---

## Claude's Discretion

- 资产目录结构、typed API 签名层次、GPU 探测方式、面板细节、CI 编排、14 vs 36 文件集的逐文件核对

## Deferred Ideas

- example HUD 增强 todo 不折（与 A4K-05 共用面板但不互相包含）；其余渲染域 todo 不折
