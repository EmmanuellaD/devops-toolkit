import sys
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

def main():
    if len(sys.argv) != 3 or sys.argv[1] != "logs":
        print("Usage: python3 opscheck.py logs <log_file>")
        sys.exit(1)

    path = sys.argv[2]
    summary = summarize_log(path)


    print(f"Log report for {path}")
    print(f"Total lines: {summary['total']}")
    print(f"Errors:      {summary['errors']}")
    print("Top errors:")
    for message, count in summary["top_errors"]:
        print(f"  {count:>4}  {message}")


if __name__ == "__main__":
    main()