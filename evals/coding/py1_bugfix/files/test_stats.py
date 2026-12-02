from stats import median, percentile, moving_average

assert median([1, 2, 3, 4]) == 2.5, median([1, 2, 3, 4])
assert median([5, 1, 3]) == 3
assert percentile([1, 2, 3, 4, 5], 100) == 5
assert percentile([1, 2, 3, 4, 5], 50) == 3
assert moving_average([1, 2, 3, 4], 2) == [1.5, 2.5, 3.5]
print("all tests passed")
