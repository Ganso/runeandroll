extends RefCounted

# Edge i turns weight i and its clockwise neighbor. All turns commute.
var values := PackedInt32Array()
var goal := 3
var history: Array[int] = []
var optimum := 0


func setup(rng: RandomNumberGenerator, chapter: int, tide: int) -> void:
	goal = 3 if chapter < 3 else (5 if chapter >= 5 or (chapter == 4 and tide >= 3) else 4)
	history.clear()
	values.resize(6)
	# Scramble backwards from the solution. Reject shortcuts and solved starts.
	var minimum: int = [2,4,5,6,6][chapter-1]
	var maximum := minimum + (2 if chapter >= 3 else 1)
	for attempt in 32:
		values.fill(goal)
		for step in rng.randi_range(minimum,maximum):
			_shift(rng.randi_range(0,5),-1)
		optimum = solution().size()
		if optimum >= minimum:
			return
	# A run of identical random draws should still yield a useful puzzle.
	values.fill(goal)
	for edge in [0,1,2,3,2,3].slice(0,minimum):
		_shift(edge,-1)
	optimum = solution().size()


func _shift(edge: int, amount: int) -> void:
	for i in [edge,(edge+1)%6]:
		values[i] = 1 + posmod(values[i]-1+amount,goal)


func turn(edge: int) -> void:
	if edge < 0 or edge >= 6 or solved():
		return
	history.append(edge)
	_shift(edge,1)


func undo() -> void:
	if not history.is_empty():
		_shift(history.pop_back(),-1)


func solved() -> bool:
	return values.count(goal) == 6


func solution() -> Array[int]:
	# Once the first turn count is fixed, each weight determines the next.
	# Full cycles cancel, so at most five starting counts need checking.
	var best: Array[int] = []
	for first in goal:
		var path: Array[int] = []
		var count := first
		for i in 6:
			if i > 0:
				count = posmod(goal-values[i]-count,goal)
			for j in count:
				path.append(i)
		if (values[0]+first+count)%goal == 0:
			if path.is_empty():
				return path
			if best.is_empty() or path.size() < best.size():
				best = path
	return best
