extends Node2D
const Ports = preload("res://m3/ports.gd")
const SIDES := [
	["d003",0,-1,50,450,268,2050],
	["d002",0,-1,2050,2450,2278,2850],
	["d017",1400,1,1250,1650,1468,1650]
]
const WELLS := []
const FOOT := [[0,600,175,1300],[1075,1650,965,1840],[0,2826,1075,640]]
const VAULT := [
	Vector2(-640,50), Vector2(24,50),
	Vector2(24,24), Vector2(400,24), Vector2(449.121,24), Vector2(496.4845,24),
	Vector2(542.09,24), Vector2(585.9375,24), Vector2(628.0275,24),
	Vector2(668.3595,28.125), Vector2(706.9335,38.281), Vector2(743.75,50),
	Vector2(778.8085,63.281), Vector2(812.1095,78.125), Vector2(843.6525,94.531),
	Vector2(873.4375,112.5), Vector2(901.465,132.031), Vector2(927.7345,153.125),
	Vector2(952.246,175.7815), Vector2(975,200), Vector2(975,750), Vector2(1376,750),
	Vector2(1376,1250), Vector2(2040,1250), Vector2(2040,-640), Vector2(-640,-640)
]

func setup(lab:Node2D,data:Dictionary):
	Ports.install(lab,data,FOOT,SIDES,VAULT)
