"""Commercial Street, opposite the post office. The printed panel is added by Coast."""
from houses import House, MILK, SUN, GOLD, SLATE, PaintedType
import mesh

BLACK, RED, YELLOW = '1B1922', 'EC1734', 'FFDA13'

def front():
    shop = House()
    shop.shell(4.87, 'FFCC36', BLACK, RED, side_trim=BLACK)
    shop.roof(4.87, .74, SLATE, .54, ribs=13)
    shop.door(BLACK, YELLOW)
    shop.b(0, 3.86, 2.072, 6.42, 2.045, .24, BLACK)
    for y in (2.88, 4.84):
        shop.b(0, y, 2.205, 6.47, .079, .119, RED)
    for side in (-1, 1):
        for k in range(8):
            shop.dot(side*3.017, 3.082+k*.222, 2.235, .069, MILK if k%2 else YELLOW, .073, 8)
        x = side*2.014
        shop.bay(x, 1.518, 1.952, 1.913, trim=BLACK, split=2, warm=True)
        shop.awning(x, 2.467, 2.31, RED, 9, d=.655, rise=.311, alt=YELLOW)
        # Stepped window displays. Cans on the left, boxes on the right.
        shop.b(x, .388, 2.208, 1.807, .58, .498, BLACK)
        for level in range(2):
            y = .682+level*.39
            shop.b(x, y, 2.289, 1.842, .066, .502, RED)
            shop.rect(x, y, 2.547, 1.81, .035, YELLOW)
            for col in range(7):
                at = x+(col-3)*.243
                c = ('EC385C','3483D8','39B989','FE8C23')[(level*2+col//2)%4]
                if side<0:
                    shop.post(at, y+.192, 2.348, .095, .302, c, 8)
                    shop.post(at, y+.345, 2.348, .09, .028, MILK, 8)
                else:
                    shop.b(at, y+.191, 2.342, .215, .302, .193, c)
                shop.rect(at, y+.216, 2.448, .134, .056, MILK)
        shop.sign('SALE' if side<0 else 'OPEN', 1.852, 2.155, 1.391, .54, RED, YELLOW)
        shop.b(side*.883, 1.41, 2.10, .126, 2.654, .22, BLACK)
    shop.b(0, 2.621, 2.278, 1.83, .385, .604, BLACK)
    mesh.Model.text(PaintedType(shop.m), 'DONKI', (0,2.622,2.595), .224, YELLOW)
    return shop.m

if __name__ == '__main__':
    mesh.out = mesh.out.parent/'coast'/'mesh'
    print('Donki facade:', front().save('donki'), 'triangles')
