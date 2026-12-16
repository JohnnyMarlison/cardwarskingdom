import pygame as pg


def viewport(size):
    outer = pg.Rect((0, 0), size)
    box = pg.Rect(0, 0, 1280, 720).fit(outer)
    return box


def logical(pos, size):
    box = viewport(size)
    if not box.collidepoint(pos):
        return -1, -1
    return (pos[0] - box.left) * 1280 // box.width, (
        pos[1] - box.top
    ) * 720 // box.height


def present(surface, window):
    box = viewport(window.get_size())
    window.fill("#090f1d")
    if box.width and box.height:
        pg.transform.scale(surface, box.size, window.subsurface(box))
