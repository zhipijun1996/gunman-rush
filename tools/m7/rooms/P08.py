"""A flush three-stop deck between the sheltered station and the east span."""


def apply(doc):
    sites = doc["sites"]
    sites["town_arrival"]["at"] = [733, 850]
    sites["town_arrival"]["illustrated"] = True
    sites["npc20_town"]["at"] = [733, 850]
    sites["npc37_town_archivist"]["at"] = [1450, 850]
    sites["npc.freight_worker"]["at"] = [1640, 850]
    sites["read_sign_p08"]["at"] = [177, 850]
    doc["buildings"]["west_station"]["at"] = [560, 850]
    rows = doc["entities"]
    rest = rows["station_rest"]
    rest["properties"]["position"] = [429, 850]
    doc["entities"] = {k: rows[k] for k in (
        "station_rest", "north_left_cheek", "north_right_cheek")}

    def put(key, kind, **props):
        doc["entities"][key] = dict(id=key, definition_id=kind,
                                    definition_version=1, properties=props)

    def ground(key, *points):
        put(key, "terrain.polygon", points=list(points), material="ground")

    ground("west_street", [-40,868],[825,868],[825,938],[755,971],[627,985],
           [552,1017],[485,1070],[431,1134],[362,1270],[282,1360],[0,1440],[-40,1440])
    ground("station_roof", [0,600],[410,600],[410,400],[825,400],
           [825,491],[757,546],[591,593],[518,629],
           [457,695],[338,713],[258,699],[202,653],[0,633])
    ground("east_span", [1175,868],[2890,868],[2890,1047],[2500,1047],
           [2350,982],[2150,925],[1995,902],[1832,902],[1775,937],
           [1705,937],[1645,902],[1375,902],[1251,930],[1175,955])
    ground("east_head", [1175,355],[2390,355],[2390,500],[2850,500],
           [2850,650],[2598,650],[2470,594],[2300,494],[2110,425],[1890,393],
           [1640,415],[1440,470],[1310,545],[1175,690])
    for name, y in (("north_dock",72), ("south_dock",1677)):
        put(name, "platform.timber", rect=[825,y,350,10], one_way=True,
            illustrated=True, appearance="scenery")
