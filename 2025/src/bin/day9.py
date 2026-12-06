from itertools import combinations


with open("/Users/kdickerson/advent_of_code/2025/input/day09/input.txt", mode="r", encoding="utf-8") as f:
    coords = [tuple(map(int, row.split(","))) for row in f.read().splitlines()]

area_coords_index = sorted(
    [
        ((abs(c2[0] - c1[0]) + 1) * (abs(c2[1] - c1[1]) + 1), c1, c2, i)
        for (i, c1), (_, c2) in combinations(list(enumerate(coords)), 2)
    ],
    reverse = True,
)

print(f"Part 1: {area_coords_index[0][0]}")

n_coords = len(coords)
for area, coord1, coord2, index in area_coords_index:
    left, right = sorted((coord1[0], coord2[0]))
    lo, hi = sorted((coord1[1], coord2[1]))
    x2, y2 = coord1
    for i in range(n_coords):
        x1, y1, x2, y2 = x2, y2, *coords[(index + i) % n_coords]
        xmin, xmax = sorted((x1, x2))
        ymin, ymax = sorted((y1, y2))
        if (
            (left < x1 < right and lo < y1 < hi)
            or (lo < y1 < hi and xmin <= left < xmax and xmin < right <= xmax)
            or (left < x1 < right and ymin <= lo < ymax and ymin < hi <= ymax)
        ):
            break # try next 
    else:
        break # result found; halt search

print(f"Part 2: {area}")
