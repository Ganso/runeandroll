"""Compara el porcentaje de impactos bloqueados, sin gastar maná en ataques."""

import random


def cobertura(intervalo, coste):
    rng = random.Random(72)
    impactos = bloqueos = 0
    for _ in range(10_000):
        mana = 2
        for turno in range(1, 13):
            if turno % intervalo == 0:
                mana = min(10, mana + 3)
            dado = rng.randint(1, 20)
            # El enemigo suma 4 al ataque contra una armadura de 13.
            if dado + 4 < 13:
                continue
            impactos += 1
            if coste is None and dado + 4 >= 17:
                continue  # La versión anterior solo añadía 4 de armadura.
            if mana >= (coste or 2):
                mana -= coste or 2
                bloqueos += 1
    return 100 * bloqueos / impactos


if __name__ == "__main__":
    for intervalo in (2, 3, 4):
        for coste in (None, 2, 3, 4, 5):
            print(f"Recarga cada {intervalo} ataques, coste {coste or 'anterior'}"
                  f" → {cobertura(intervalo, coste):.1f} % de impactos bloqueados.")
