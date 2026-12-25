"""steps.py : what the bench asks for in each of the 240 steps of media-grid-fling, read from MediaScenarios.swift and Scenario.swift"""
def kind(f):
    step = f % 45
    scroll = step <= 10
    still = step == 10
    pick = f % 6 == 0
    return ("land" if still else "scroll" if scroll else "rest") + ("+pick" if pick else "")
if __name__ == "__main__":
    import collections
    print(collections.Counter(kind(f) for f in range(240)))
