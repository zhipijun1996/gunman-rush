# 开放房的基础玩法实验

适用于用户想单看基础设计能力的一次实验。[M8.6 实例](worklines/plains_m8/p05-m86.md)停在用户看图和动态评议。正式制作仍按[整房流程](dispatch.md)和[灰盒验收](grey_gate.md)执行。

## 创作从玩家能做什么开始

区域总监先核对各入口上游实际教过什么、路上可能玩过什么，写在调度侧。开放房保留空职责。作者独立看边界、进度、自然感受和获准的能力事实，自定哪里值得走近、落下、绕行或返回。先沿不同来向推演，试着把最抢眼的机制拿掉，看看地形和对手还让人做哪些决定。假如去哪里、何时跳、朝哪开枪都一样，再考虑改变空间关系或威胁行为。

一段空地能让人看清下一步、观察危险或缓口气。判断下层也一样，站在能选择的地方看，玩家为什么会去，去了能干什么，走出来对路线的认识有何变化。反过来试一次不去、不理敌人或只按前进。看哪次行动真的受影响，哪处压力只存在于说明里。按房间用途选择值得验证的问题，别把问题变成每房必填的设施、分支、敌人数或面积指标。常规制作可提议新玩法，已有生物和机关也能复用。

## 本轮怎么做

1. 仅本次采用已有成熟库单稿。调度在新建的 build 子目录放已核对的 contract.json、public.json 和 climate.txt。合同是开放玩法房、solo，公共文件只含“共同事实”，气候只含自然观感。调度核对事实来源和去暗示，工具能查文本和版本，不能判断一句话是否在暗示具体解法。
2. 区域总监的事前记录保存在 intent.md。全新作者只收 desk 下三件，不给房名、旧稿、区域推演、内部分工或用户对旧方案的批评。作者可先交 author/pitch.md，区域总监以 early.md 记下可能重复或遗漏的体验，只回传匿名疑问 response.txt，修法留给原作者。用户只看未干预初稿时跳过早评。author/room.svg 和 room.md 保留作者原件。授权动态实验后才另交 author/room.json，装配、采集和交付分工，复查成熟部件实装和搭配，禁止靠演出改动角色位置。
3. 看实走时，优先挑能看出动作后果差异的片段。可以让两段在同一点作不同决定，也可以展示一次失手或反向走。四段是本例的取舍。保持人物与镜头比例，标明真实回放、演示镜头及尚未接入的部分。不能以熟练路线代替初见测试。

## 同版独立评议

单房总监全新开，区域总监保留自己的旅程判断，已参与早评须记录。两人分别看同一无字整图、同版无解说动作，记录第一眼想去哪、实际看见的危险和疑惑。用抽帧就注明抽帧。封存双方初读后才发相同的 brief.md 规则与证据边界，各自交 player、evidence、risk。给玩家看的是能指到具体场面的一两句白话。保留分歧，调度不代写。封存防串版和误覆盖，读写隔离仍靠新会话和指定文件范围。

以下是本轮示例。相邻步骤之间由对应角色交件。media.json 将文件名映射到小写 SHA-256，媒体本体留交付目录。早评资料只在实际发生时一并封存。

```sh
d=build/april
python3 tools/work_study.py "$d" P05 prepare
python3 tools/work_study.py "$d" P05 verify
python3 tools/work_screen.py "$d" prepare sunny86 delta86 gale86
python3 tools/work_screen.py "$d" check-media "$media_dir"
python3 tools/work_screen.py "$d" first room sunny86
python3 tools/work_screen.py "$d" first region delta86
python3 tools/work_screen.py "$d" seal room sunny86
python3 tools/work_screen.py "$d" seal region delta86
python3 tools/work_screen.py "$d" verify
```

提交手机页前再次核对实际交付目录。页面先呈现放大图与演示，评议折叠。换版另开目录。此实验不改正式队列阶段，不替代专业独审或许可。收到用户决定再安排后续工作。
