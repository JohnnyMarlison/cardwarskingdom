from core.game import Battle, starter

# Each step requires a successful engine command, not just a click.
LESSONS = [
    (
        ("play", 0, 0),
        "Перетащите первую карту Cool Dog на первую нижнюю ячейку. Старт бесплатный.",
        (76, 493, 151, 155),
    ),
    (
        ("drag", 0, 0),
        "Перетащите Cool Dog на ячейку прямо над ним: удар даст заклинание.",
        (38, 269, 200, 140),
    ),
    (
        ("play", 4, 0),
        "Перетащите Corn Growth на Cool Dog. За 1 энергию он получит +2 ATK.",
        (724, 493, 151, 155),
    ),
    (
        ("end",),
        "Завершите ход. Энергия восстановится, а боец снова будет готов.",
        (947, 433, 300, 46),
    ),
    (
        ("flip", 0, 0),
        "Нажмите «Флюп», затем дважды Cool Dog: он усилит себя вместо атаки.",
        (670, 433, 110, 46),
    ),
]


def training():
    b = Battle(0, 0, starter(0), seed=11)
    b.s[0].hand = ["C01", "S03", "SP01", "I04"]
    return b
