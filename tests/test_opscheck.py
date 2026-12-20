from opscheck import count_errors
from opscheck import count_errors, top_errors


def test_count_errors():
    lines = ["a ERROR x", "b ok", "c ERROR x"]
    assert count_errors(lines) == 2

def test_top_errors_removes_timestamps_and_counts():
    lines = [
        "2026-12-09T11:12 ERROR disk full",
        "2026-12-09T11:13 ok request",
        "2026-12-09T11:14 ERROR disk full",
        "2026-12-09T11:15 ERROR port in use",
    ]
    assert top_errors(lines) == [("ERROR disk full", 2), ("ERROR port in use", 1)]