extends SceneTree

const Puzzle = preload("res://scripts/sim/poleas.gd")


func _init() -> void:
	var puzzle := Puzzle.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	for goal in [3,4,5]:
		# Independent breadth-first search from the goal using inverse turns.
		var initial := PackedInt32Array([goal,goal,goal,goal,goal,goal])
		var distance := {initial:0}
		var queue := [initial]
		while not queue.is_empty():
			var state: PackedInt32Array = queue.pop_front()
			puzzle.goal = goal
			puzzle.values = state.duplicate()
			var route := puzzle.solution()
			assert(route.size() == distance[state])
			for edge in route:
				puzzle.turn(edge)
			assert(puzzle.solved())
			while not puzzle.history.is_empty():
				puzzle.undo()
			assert(puzzle.values == state)
			for i in 6:
				var previous := state.duplicate()
				for index in [i,(i+1)%6]:
					previous[index] = goal if previous[index] == 1 else previous[index]-1
				if not distance.has(previous):
					distance[previous] = distance[state]+1
					queue.append(previous)
		assert(distance.size()==int(pow(goal,5)))
		print("Cycle ",goal," positions ",distance.size())
	for chapter in range(1,5):
		for trial in 250:
			puzzle.setup(rng,chapter,trial%12+1)
			assert(puzzle.optimum >= [2,4,5,6][chapter-1])
			for move in puzzle.optimum:
				var before := puzzle.solution()
				puzzle.turn(before[0])
				assert(puzzle.solution().size()==before.size()-1)
			assert(puzzle.solved())
	print("Pulleys OK")
	quit()
