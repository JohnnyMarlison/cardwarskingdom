"""Compare player-built sample decks, separately from starter tuning."""

from collections import Counter
from core.catalog import valid, heroes
from simulate import simulate

DECKS = {
    "Натиск": "I04 S03 SP01 I02 B03 S02 C03 SP10 C02 B01",
    "Контроль": "I04 I01 SP10 SP04 SP01 SP05 S03 B03 S02 S05",
    "Редкости": "I05 I04 I02 S05 S02 C06 C02 B03 N03 SP10",
    "Кукуруза": "C01 C02 C03 C04 C05 C06 SP03 SP09 N02 SP01",
    "Лёд": "I01 I02 I03 I04 I05 SP04 SP10 N02 SP01 N03",
    "Конфеты": "S01 S02 S03 S04 S05 SP02 SP06 SP11 SP01 N02",
    "Болото": "B01 B02 B03 B04 B05 SP05 SP07 SP01 N02 N03",
}


def report():
    # Аудит (docs/review.md): одна колода у трёх героев не учитывает, что
    # Джейку нужна кукуруза — печатаем состав кукурузы и сноску к столу.
    print("Побед из 100:", *heroes)
    print("Сноска: Джейк тянет к кукурузе — его колонка ниже у колод без неё.")
    for name, keys in DECKS.items():
        deck = keys.split() * 2
        if not valid(deck, Counter(deck)):
            raise ValueError(name)
        corn = sum(1 for k in deck if k.startswith("C"))
        print(
            name,
            "(кукуруза: %d)" % corn,
            *[
                sum(simulate(7, h, i, deck=deck)[1] for i in range(100, 200))
                for h in range(3)
            ]
        )


if __name__ == "__main__":
    report()
