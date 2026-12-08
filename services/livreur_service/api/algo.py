from math import radians, sin, cos, asin, sqrt


def distance(a, b):                      # Haversine بالكيلومتر
    lat1, lng1, lat2, lng2 = map(radians, (a["lat"], a["lng"], b["lat"], b["lng"]))
    h = sin((lat2 - lat1) / 2) ** 2 + cos(lat1) * cos(lat2) * sin((lng2 - lng1) / 2) ** 2
    return 2 * 6371 * asin(sqrt(h))


def total(depart, ordre):                # طول الجولة
    points = [depart] + ordre
    return sum(distance(a, b) for a, b in zip(points, points[1:]))


def optimiser(depart, stops):
    restants, ordre, pos = list(stops), [], depart
    while restants:                      # 1) أقرب جار
        pos = min(restants, key=lambda s: distance(pos, s))
        restants.remove(pos)
        ordre.append(pos)
    mieux = True
    while mieux:                         # 2) تحسين 2-opt: اعكس مقطع إذا بيقصّر
        mieux = False
        for i in range(len(ordre) - 1):
            for j in range(i + 2, len(ordre) + 1):
                essai = ordre[:i] + ordre[i:j][::-1] + ordre[j:]
                if total(depart, essai) < total(depart, ordre) - 1e-9:
                    ordre, mieux = essai, True
    return ordre
