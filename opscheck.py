from collections import Counter

def count_errors(lines):
    """Return how many lines contain ERROR."""
    return len([l for l in lines if "ERROR" in l])

def top_errors(lines, n=3):
    """Return the n most common error messages, without timestamps."""
    messages = [l.split(" ", 1)[1] for l in lines if "ERROR" in l]
    return Counter(messages).most_common(3)

def summarize_log(path):
    """Read a log file and return a short summary."""
    with open(path) as f:
        lines = f.read().splitlines()
    return {
        "total": len(lines),
        "errors": count_errors(lines),
        "top_errors": top_errors(lines),
    }