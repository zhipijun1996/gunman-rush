"""P11. Two counterclockwise circuits meet over a small fixed landing."""


def apply(doc):
    doc["camera"].update(zoom=1.14, offset=[0, 44])
    chest = doc["entities"]["lee_coins"]
    chest["properties"]["position"] = [1740, 702]
    doc["entities"] = {"lee_coins": chest}

    def rock(name, *points):
        doc["entities"][name] = {
            "id": name, "definition_id": "terrain.polygon", "definition_version": 1,
            "properties": {"points": list(points), "material": "ground"},
        }

    rock("basin", [-16,518], [770,518], [770,591], [724,653], [724,1105],
         [1674,1105], [1674,720], [1806,720], [1806,950], [2924,950],
         [2924,768], [3416,768], [3416,1210], [-16,1210])
    rock("western_hub", [1023,548], [1450,548], [1450,674], [1426,752],
         [1360,817], [1285,850], [1200,862], [1100,831], [1046,702], [1023,699])
    rock("western_cap", [1090,232], [1386,232], [1386,270], [1448,354],
         [1448,390], [1388,413], [1230,386], [1041,386], [1041,345], [1090,276])
    rock("eastern_hub", [2048,601], [2622,601], [2622,690], [2590,748],
         [2515,785], [2194,785], [2100,760], [2048,702])
