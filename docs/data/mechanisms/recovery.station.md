# 充电保存站

添加充电站位置与表现宿主。一间房内只允许一个 rest_point 的拥有者；存档与休息周期从已接受的休息流程提交。

[行为与字段合同](../../../production/config/world_elements/behaviors/WorldRoomFeature.json)

[版本和默认参数](../../../production/config/world_elements/definitions/recovery.station.json) · [机关目录](../world_objects.md)

## 区域外观

充电站的站台、立柱和灯座使用所在区域的材质，中央充电装置继续显示服务和蓄能状态。

新房默认使用共用运行时绘制的充电装置。房间原画已画好充电座时，可在 `scenery` 下设置 `illustrated_rest_station: true`。休息点与角色充电时的身体中心对齐。蓄能时显示电弧和恢复反馈，服务范围、装配、存盘和休息演出沿用共用流程。地图用电池标记复苏点，用圆环标记传送站。
