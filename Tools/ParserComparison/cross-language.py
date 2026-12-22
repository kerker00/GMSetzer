"""Same-input comparison, with output verification required before sampling.

Config JSON maps parser names to command arrays (including the parser argument).
Commands implement parse|html|emit FILE commonmark ITERATIONS. Run without
--run-all to verify only. Raw samples and original HTML stay outside Git.
"""
import argparse
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import statistics
import subprocess
import time


class CanonicalHTML(HTMLParser):
    """Ignore block indentation only; preserve inline/preformatted Unicode text."""
    void = set("area base br col embed hr img input link meta param source track wbr".split())
    structural = set("root ul ol blockquote table thead tbody tr".split())

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack = ["root"]
        self.events = []

    def handle_starttag(self, tag, attrs):
        if (self.stack[-1] == "li" and tag in ("ul", "ol") and self.events
                and self.events[-1][0] == "text" and self.events[-1][1].isspace()):
            self.events.pop()
        self.events.append(("start", tag, sorted(attrs)))
        if tag not in self.void:
            self.stack.append(tag)

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
        if tag not in self.void:
            self.handle_endtag(tag)

    def handle_endtag(self, tag):
        if tag in self.void:
            return
        if self.stack[-1] != tag:
            raise ValueError(f"mismatched HTML close: {tag}")
        self.stack.pop()
        self.events.append(("end", tag))

    def handle_data(self, text):
        if not text or (text.isspace() and self.stack[-1] in self.structural):
            return
        if self.events and self.events[-1][0] == "text":
            self.events[-1] = ("text", self.events[-1][1] + text)
        else:
            self.events.append(("text", text))

    def handle_comment(self, text):
        self.events.append(("comment", text))

    @classmethod
    def canonical(cls, text):
        parser = cls()
        parser.feed(text)
        parser.close()
        if parser.stack != ["root"]:
            raise ValueError("unclosed HTML")
        return parser.events


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def write(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--config", required=True, type=Path)
    cli.add_argument("--corpus", required=True, type=Path)
    cli.add_argument("--output", required=True, type=Path)
    cli.add_argument("--run-all", action="store_true")
    args = cli.parse_args()
    config = json.loads(args.config.read_text())
    commands = config["parsers"]
    parse_only = config.get("parse_only", [])
    if any(name not in commands for name in parse_only):
        raise ValueError("unknown contextual parser")
    inputs = sorted(args.corpus.glob("mixed-*.md"), key=lambda p: p.stat().st_size)
    if not inputs or "gmsetzer" not in commands:
        raise ValueError("missing corpus or GMSetzer reference")
    args.output.mkdir(parents=True, exist_ok=False)
    identities = {str(p): digest(p) for p in inputs}
    # Caller records compiler/dependency/source provenance in its build receipt.
    for command in commands.values():
        for item in command:
            path = Path(item)
            if path.is_file():
                identities[str(path)] = digest(path)
    write(args.output / "identities.json", identities)
    verification = []
    for source in inputs:
        expected = None
        for name in ["gmsetzer", *[n for n in commands if n != "gmsetzer"]]:
            result = subprocess.run([*commands[name], "emit", str(source), "commonmark", "1"],
                                    check=True, capture_output=True, timeout=180)
            (args.output / f"{source.stem}-{name}.html").write_bytes(result.stdout)
            events = CanonicalHTML.canonical(result.stdout.decode("utf-8"))
            if expected is None:
                expected = events
            same = events == expected
            verification.append(dict(parser=name, input=source.name, matches=same,
                                     contextual_parse_only=name in parse_only,
                                     bytes=len(result.stdout), sha256=hashlib.sha256(result.stdout).hexdigest()))
            write(args.output / "verification.json", verification)
            if not same and name not in parse_only:
                raise ValueError(f"HTML output differs: {name} / {source.name}; no timing started")
    if not args.run_all:
        return
    cases = [(name, mode, source) for source in inputs for mode in ("parse", "html")
             for name in commands if mode == "parse" or name not in parse_only]
    samples, iterations = [], {}

    def run(case, count):
        name, mode, source = case
        result = subprocess.run([*commands[name], mode, str(source), "commonmark", str(count)],
                                check=True, capture_output=True, timeout=180)
        value = json.loads(result.stdout)
        if (value.get("iterations") != count or any(type(value.get(k)) is not int or value[k] <= 0
                for k in ("elapsed_ns", "observed"))):
            raise ValueError("invalid timing result")
        return value

    for case in cases:
        trial = run(case, 1)
        iterations[(case[0], case[1], case[2].name)] = max(1, min(100_000, round(200_000_000 / trial["elapsed_ns"])))
    # Eight complete cyclic rotations; parser position advances each round.
    names = list(commands)
    for round_index in range(8):
        order = names[round_index % len(names):] + names[:round_index % len(names)]
        for source in inputs:
            for mode in ("parse", "html"):
                for name in order:
                    if mode == "html" and name in parse_only:
                        continue
                    case = (name, mode, source)
                    result = run(case, iterations[(name, mode, source.name)])
                    samples.append(dict(parser=name, mode=mode, input=source.name, bytes=source.stat().st_size,
                                        round=round_index, **result,
                                        milliseconds=result["elapsed_ns"] / result["iterations"] / 1e6))
                    write(args.output / "samples.json", samples)
        print(f"Round {round_index + 1}/8 complete", flush=True)
    for name, old in identities.items():
        if digest(Path(name)) != old:
            raise ValueError(f"input or executable changed: {name}")
    summary = []
    for name, mode, source in cases:
        values = [s["milliseconds"] for s in samples if (s["parser"], s["mode"], s["input"]) == (name, mode, source.name)]
        summary.append(dict(parser=name, mode=mode, input=source.name, bytes=source.stat().st_size,
                            median_ms=statistics.median(values), minimum_ms=min(values), maximum_ms=max(values), samples=len(values)))
    write(args.output / "summary.json", summary)
    write(args.output / "complete.json", dict(samples=len(samples), cases=len(cases),
          completed_unix=time.time(), identities_unchanged=True, html_verified=True,
          contextual_parse_only=parse_only))


if __name__ == "__main__":
    main()
