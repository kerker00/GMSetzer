"""Original markdown-it-py adapter; imports and input I/O precede the timer."""
import json
from pathlib import Path
import sys
import time

from markdown_it import MarkdownIt


def main():
    name, mode, filename, profile, count = sys.argv[1:]
    iterations = int(count)
    if name != "markdown-it-py" or profile != "commonmark" or not 1 <= iterations <= 100_000:
        raise ValueError("invalid arguments")
    text = Path(filename).read_text(encoding="utf-8")
    parser = MarkdownIt("commonmark")
    if mode == "emit":
        sys.stdout.write(parser.render(text))
        return
    if mode not in ("parse", "html"):
        raise ValueError("invalid mode")

    def operation():
        # Returning only a count releases the result before the next iteration.
        if mode == "parse":
            tokens = parser.parse(text)
            return len(tokens)
        output = parser.render(text)
        return len(output.encode("utf-8"))

    for _ in range(3):
        operation()
    observed = 0
    start = time.perf_counter_ns()
    for _ in range(iterations):
        observed += operation()
    elapsed = time.perf_counter_ns() - start
    print(json.dumps(dict(elapsed_ns=elapsed, iterations=iterations, observed=observed)))


if __name__ == "__main__":
    main()
