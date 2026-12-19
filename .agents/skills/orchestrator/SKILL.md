---
name: orchestrator
description: 主 Agent 恢复目标、拆分依赖、派发独立任务、追踪验收和返工。仅承担调度。
---

# 主调度

## 适用任务

“开始工作”“继续工作”及多人协作。先运行 `python3 tools/dispatch.py --lean status`，按[调度入口](../../../docs/project/dispatch.md#收到开始工作)匹配目标、授权和阻塞。风铃平原按 [M9 旅程](../../../docs/project/journey.md) 只取状态和必要的当房事实。旅程与区域资料不发给首创。

## 操作

1. 按能独立验证的成果拆分，标明前置、读写范围、硬约束、自主空间和证据。按[角色表](../../../docs/project/roles.json)运行 `python3 tools/work_roles.py ROLE --skill SKILL`。新开指定 `fork_turns="none"`。只发个人任务包、一份流程和一个技能入口。用 `dispatch.py --lean` 返回的短消息转发长包，缺什么只补什么。工具不可用时说明未执行的角色。
2. 按[总监分工](../../../docs/project/dispatch.md#总监分工与区域独审)延续同区区域总监，由其按来路、选择和节奏排顺序。按[单房队列](../../../docs/project/room_queue.md)一次只做一房，房内写集互斥且无依赖才并行。按比较价值定案数，保留自由房的空意图。首稿、初选单房总监、两位顾问、首遇和各项独审分别新开。跨房盲测另开准备员，按[材料隔离](../../../docs/project/panel.md)核实名单、版本和实际投递。
3. 作者独立构思，封存后另派工程，无法兑现时退回。仅取当轮协议。[M8.8 三案](../../../docs/project/concepts.md)先静后动，两位总监互盲，交付逐案原话和未测项。用户[亲审初版](../../../docs/project/dispatch.md#用户直接看初版)时按范围送审即停。获准常规选稿后按[整房流程](../../../docs/project/dispatch.md#整房与美术)分步隔离，锁定空间初读再揭示。多案分派两路顾问，总监提炼、原作者二创、对照取舍，可全退。胜出后才对照职责、邻接和选库材料。
4. [怪物试作](../../../docs/project/dispatch.md#怪物试作与独审)分人创作、首遇、独审。[正式接入](../../../docs/project/dispatch.md#系统整合独审)前后独审。新整房用 `--counter` 与 `--route`，同版灰盒先收主创交付。实装降级先取总监重裁。无提示首遇封存后分人专审，硬职责另派复核。独立 quality 主审实操或原速连续看完整程，核 status 的 coverage 与回执。总监最后裁定，不能覆盖否决。整案退回重开匿名构思。
5. 修改先查 `tools/work_feedback.py`。按[影响范围](../../../docs/project/dispatch.md#按改动范围派工)核依赖、实际消费者与证据，原会话适用时用 `start --resume`。每轮首遇与专审换人。失效后继按因重派，连续两轮卡在同一问题另派专业复核。重大变更、区域方向和最终里程碑交用户。

## 验证与交付

按[采集与人工送审](../../../docs/project/dispatch.md#采集与人工送审)分别新开 integration 的 review-capture 与 review-delivery，独审另派。调度只核短回执、版本、覆盖范围与退回项。交付人展示同版整房图与动态，用户决定后归档原话出处与版本。专业结论、技术验证、设备实测和用户认可分列。[灰盒与美术许可](../../../docs/project/grey_gate.md)分开核。
