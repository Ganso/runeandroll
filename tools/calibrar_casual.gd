extends SceneTree

func _initialize() -> void:
	var sample: Array[int] = [1,2,3,4,5,6,7,8,9,10]
	for first in [31, 151, 301, 601, 901, 1186]:
		for offset in [0, 2, 4, 9, 14]:
			sample.append(first + offset)
	var counts := {}
	for n in sample:
		var definition := CasualLevels.generate(n)
		var group := "inicial" if n <= 10 else str(definition.etiqueta)
		if not counts.has(group):
			counts[group] = [0, 0]
		for attempt in 4:
			var seed := CasualLevels.attempt_seed(n, attempt)
			var board := CasualBoard.from_level(definition, seed)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			while board.state == "jugando":
				var next := CasualBot.choose(board, rng)
				if next.is_empty():
					break
				var move := board.tap(next.tap) if next.has("tap") else board.swap(next.swap[0], next.swap[1])
				if not move.ok:
					break
			counts[group][1] += 1
			counts[group][0] += int(board.state == "ganado")
			print("RESULT ", n, " ", attempt, " ", board.state, " ", board.score)
	print("SUMMARY ", JSON.stringify(counts))
	quit()
