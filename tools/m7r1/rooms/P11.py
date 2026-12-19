"""P11 isolated layout. All standing heights are at the soles."""

def apply(doc):
    def put(key, kind, **props):
        doc["entities"][key] = dict(
            id=key, definition_id=kind, definition_version=1, properties=props
        )

    def earth(key, *points, material="ground"):
        put(key, "terrain.polygon", points=[list(p) for p in points], material=material)

    # The concave banks have room to catch a missed boarding jump on either side.
    earth("west_bank",
          (0, 518), (510, 518), (510, 541), (464, 597), (445, 643),
          (448, 686), (720, 686), (720, 704), (690, 739), (690, 758),
          (1030, 758), (1030, 795), (1043, 900), (1043, 948),
          (1145, 948), (1145, 814), (1260, 814), (1260, 850),
          (1200, 896), (1200, 1044), (1610, 1044), (1610, 984),
          (1550, 940), (1550, 894),
          (1750, 894), (1750, 931), (1768, 1072), (1768, 1138),
          (1930, 1138), (1930, 970), (2110, 970), (2110, 1000),
          (2130, 1080), (2130, 1138), (2280, 1138), (2280, 896),
          (2430, 896), (2430, 950), (2400, 950), (2400, 1175),
          (0, 1175))
    earth("east_bank",
          (2400, 950), (2610, 950), (2610, 928), (3170, 928), (3170, 860),
          (3100, 790), (3100, 768), (3400, 768), (3400, 1175), (2400, 1175))
    # A horizontal lip on each side lets a rider separate under their own power.
    earth("saddle",
          (1700, 704), (1910, 704), (1910, 528), (2210, 528),
          (2210, 704), (2400, 704), (2400, 740), (2300, 750),
          (1840, 750), (1700, 740), material="masonry")
    earth("west_arch",
          (0, 0), (1200, 0), (1020, 11), (850, 42), (692, 95),
          (549, 169), (459, 230), (375, 300), (0, 300))
    earth("wind_cut",
          (1800, 0), (3400, 0), (3400, 550),
          (3070, 550), (2980, 476), (2840, 421), (2630, 400),
          (2350, 321), (2180, 295), (2070, 309), (1940, 365),
          (1850, 453), (1788, 474),
          (1788, 294))
    put("lee_coins", "interaction.coin_chest",
        cache_id="scatter22_P11", amount=0, position=[1100, 930])
