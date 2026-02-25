extends Node

# Persistent game data shared between scenes
var last_results: Array = []   # Array of {score, best_cluster, timestamp}
var max_results: int = 5

func add_result(score: int, best_cluster: int):
	var result = {
		"score": score,
		"best_cluster": best_cluster,
		"timestamp": Time.get_datetime_string_from_system()
	}
	last_results.push_front(result)
	if last_results.size() > max_results:
		last_results.resize(max_results)
