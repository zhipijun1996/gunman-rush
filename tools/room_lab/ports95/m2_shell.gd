extends Node2D
const Ports = preload("res://m2/ports.gd")
const SIDES := [
	["d001",0,-1,359.7655,759.7655,695.7655,934.7655],
	["d002",2750,1,509.7655,909.7655,737.7655,1109.7655]
]
const WELLS := [["d009",400,1309.7655,48],["d330",1600,1409.7655,48]]
const FOOT := [
	[0,934.7655,200,1300], [600,1109.7655,675,1200],
	[1275,1385.7655,125,900], [1800,1385.7655,200,900],
	[2000,1109.7655,750,1200],
	[200,1297.7655,152,990], [448,1297.7655,152,990],
	[1400,1385.7655,152,903], [1648,1385.7655,152,903]
]
const RECEIVERS := [[448,1266,152,8],[1648,1366,152,8]]
const VAULT := [
    Vector2(-640,359.7655),
    Vector2(24,359.7655),
    Vector2(24,134.7655),
    Vector2(700.0,134.7655),
    Vector2(769.1405,108.1055),
    Vector2(839.0625,84.375),
    Vector2(909.7655,63.574),
    Vector2(981.25,45.703),
    Vector2(1053.5155,30.7615),
    Vector2(1126.5625,24),
    Vector2(1200.3905,24),
    Vector2(1275.0,24),
    Vector2(1350.3905,24),
    Vector2(1426.5625,24),
    Vector2(1503.5155,24),
    Vector2(1581.25,24),
    Vector2(1659.7655,24),
    Vector2(1739.0625,28.125),
    Vector2(1819.1405,42.4805),
    Vector2(1900.0,59.7655),
    Vector2(2350.0,59.7655),
    Vector2(2350.0,359.7655),
    Vector2(2726.0,359.7655),
    Vector2(2726,509.7655),
    Vector2(3390,509.7655),
    Vector2(3390,-640),
    Vector2(-640,-640)
]

func setup(lab:Node2D,data:Dictionary):
	Ports.install(lab,data,FOOT,SIDES,VAULT)
	var ledges:Array = data.get("ledges",[]).duplicate()
	ledges.append_array(data.get("receivers",RECEIVERS))
	data["ledges"] = ledges
