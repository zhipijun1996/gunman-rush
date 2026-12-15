extends RefCounted
# id, x, foot y, width, silhouette. One continuous world, positive y down.
const DECKS=[
 ["wheat",-120,0,620,"field"],["belfry",10,-346,240,"arch"],
 ["vane",630,-140,136,"rail"],["sail",965,-172,180,"wood"],
 ["head",1320,-82,190,"rail"],["sluice",442,150,421,"wood"],
 ["bed",946,110,212,"field"],["bank",1236,55,300,"wood"],
 ["porch",1610,0,465,"field"],
 ["counter",2160,-50,170,"lift"],["hoist",2540,-390,175,"lift"],
 ["bins",2094,178,320,"wood"],["spindle",2497,140,229,"wood"],
 ["drive",2800,90,522,"wood"],["loft",3000,-66,183,"rail"],
 ["pawl",2380,-447,104,"rail"],["escape",2110,-510,218,"wood"],
 ["lintel",1620,-570,411,"arch"],["choir",1210,-602,300,"arch"],
 ["nest",1422,-758,127,"rail"],["echo",976,-571,139,"lift"],
 ["hush",568,-540,192,"arch"],["lookout",318,-462,173,"arch"],
 ["return",262,-9,115,"lift"],["link",816,-8,134,"lift"]]
const SEEDS=[Vector2(695,-177),Vector2(1048,74),Vector2(3090,-103),Vector2(1482,-795)]
const PERCH=[Vector2(1220,-215),Vector2(2395,24),Vector2(2237,-648)]
const ROOMS=["逆风收割场","倒悬磨坊","风止钟庭"]
const RUNE=Vector2(128,-382)
const WINCH=Vector2(3130,90)
const BELL=Vector2(1320,-602)
