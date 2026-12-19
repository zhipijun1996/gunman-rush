---
name: project-integration
description: 管理跨模块接口、依赖、隔离构建、验证与获授权的发布。
---

# 工程与交付集成

## 适用任务

从派发的工作线、基线、写集、授权及受影响消费者开始。核 Git 状态，保护其他工作。按需查[模块导航](../../../docs/project/module_map.md)和[协作规则](../../../docs/project/cloud_production.md)。

## 操作

1. 变更接口时核版本、单写者、生产者及直接消费者。移动或清理前查动态加载、UID、导出路径和许可。系统职责和状态归属按[架构](../../../docs/project/architecture.md)维护。
2. 按范围运行 `python3 tools/check_docs.py`、`python3 tools/check_ordinary_rooms.py`、`python3 tools/check_content_channel.py` 和[专项检查](../../../docs/project/harness.md)。重做工程核工具链和 rebuild，冻结根工程用 `tools/ci.py`。首遇用[独立目录与封存流程](../godot-room-playtest-review/review.md)，不把答案传给试玩者。
3. 试玩优先复用同源已验 Web 包，通过现有 prepared 工作流核公开 build-info、PCK 和实际入口。独立预览隔离目标，合并与发布分别按授权。

## 验证与交付

需要交接时可用[工作线模板](../../../docs/project/templates/cloud_workline.md)。交差异、来源提交与未提交改动、实际命令和退出码、未覆盖项、删除依据及恢复命令。证据对应同一构建，失效结果退回复验。
