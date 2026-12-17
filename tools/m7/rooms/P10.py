"""Keep the original crown lift, four hook anchors and all three door landings."""


def apply(doc):
    old = doc["entities"]
    keep = ("hook_shoe", "hook_yoke", "hook_fork", "hook_crown", "service_bay",
            "crown_winch", "crown_receiving_shelf", "crown_left_cheek", "crown_right_cheek")
    rows = doc["entities"] = {key: old[key] for key in keep}

    def add(key, kind, **properties):
        rows[key] = dict(id=key, definition_id=kind, definition_version=1, properties=properties)

    def rock(key, *points):
        add(key, "terrain.polygon", points=[list(p) for p in points], material="ground")

    # Clear the shaft swept by the existing winch and the hang on the last ring.
    rock("west_gable", (-16, 270), (325, 270), (325, 713),
         (478, 713), (478, 985), (377, 1117), (377, 1345), (488, 1345),
         (488, 1426), (361, 1492), (-16, 1492))
    rock("east_gable", (1010, 388), (1184, 388), (1184, 1492), (986, 1492),
         (986, 1101), (1049, 1101), (1049, 677), (1010, 620))
    rock("old_mill_east", (946, 2018), (1416, 2018), (1416, 2205), (1175, 2205),
         (1175, 2560), (1102, 2470), (1102, 2240), (1055, 2143), (946, 2082))
    rock("west_shoulder", (-16, 1650), (97, 1650), (97, 2100),
         (64, 2213), (64, 2488), (-16, 2560))
    add("alighting", "platform.timber", rect=[82, 1888, 274, 12], one_way=True)
    rock("axle_cap", (351, 1888), (704, 1888), (704, 1998), (510, 1998),
         (416, 1972), (351, 1937))
    rock("axle_sill", (351, 2148), (704, 2148), (704, 2240), (658, 2301),
         (532, 2342), (461, 2330), (366, 2253), (351, 2205))
    doc["sites"]["wr_P12_primary"]["at"] = [609, 2130]

    # The horizontal run shows the drain. Even an uncontrolled fall lands on
    # a shoulder and cannot carry the rider out of the room.
    rock("west_shoe", (-16, 2662), (494, 2662), (494, 2740), (450, 2775),
         (450, 2790), (-16, 2790))
    rock("east_shoe", (652, 2662), (1180, 2662), (1180, 2780), (1020, 2780),
         (956, 2738), (704, 2738), (652, 2715))
    rock("last_step", (434, 2810), (804, 2810), (804, 2886), (784, 2950),
         (784, 3015), (434, 3015))
    rock("return_sill", (886, 2945), (1060, 2945), (1060, 2780),
         (1180, 2780), (1180, 3015), (886, 3015))
