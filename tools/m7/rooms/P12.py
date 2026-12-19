"""P12 • Keep the three original thresholds and crown reward."""
def apply(doc):
    entities = doc["entities"]
    entities.clear()

    def add(key, kind, **props):
        entities[key] = dict(id=key, definition_id=kind, definition_version=1,
                             properties=props)

    def rock(key, *points):
        add(key, "terrain.polygon", material="ground", points=list(points))

    def deck(key, x, y, w):
        add(key, "platform.timber", rect=[x, y, w, 12], one_way=True)

    # The continuous upper grade crosses the mouth on a drop-through deck.
    # The shaft's first landing is visible through it from the east approach.
    rock("west_crown", [0,1568],[207,1568],[207,1696],[177,1760],[177,1888],
         [875,1888],[875,2300],[0,2300])
    rock("west_span", [375,1568],[898,1568],[898,1600],[816,1630],
         [612,1640],[431,1620],[375,1600])
    deck("west_skin",207,1568,168)
    deck("west_step",177,1732,200)
    deck("shaft_deck",898,1568,334)
    rock("tower_gorge", [1232,1568],[1712,1568],[1712,1740],[2075,1740],
         [2075,2300],[1225,2300],[1225,1648],[1232,1648])
    deck("throat",875,1724,205)
    deck("landing",1048,1888,177)
    deck("shelf",875,2074,183)
    deck("town_sill",1077,2244,148)

    # The suspended central mass provides an uninterrupted wall for wall kicks.
    # Keep the tested takeoff and double-jump span of the locked equipment.
    rock("belfry_support",[1100,824],[1376,824],[1376,1080],[1324,1196],
         [1222,1296],[1170,1338],[1100,1356])
    deck("suspended_bracket",686,540,132)
    rock("west_arch",[200,0],[1400,0],
         [1400,302],[1177,211],[845,208],[608,299],[445,455],
         [362,736],[306,1050],[393,1320],[393,1488],[200,1488])
    rock("east_arch",[1400,375],[1600,375],[1600,950],[1615,1059],
         [1663,1137],[1663,1200],[2075,1200],[2075,1350],
         [1818,1350],[1766,1390],[1666,1390],[1666,1488],[1646,1488],[1646,1405],[1596,1405],[1596,1488],[1580,1488],
         [1580,1282],[1512,1168],[1512,696],[1400,640])
    doc["camera"] = {"zoom":1.33}
