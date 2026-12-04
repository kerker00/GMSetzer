#!/usr/bin/env python3
"""Run the approved nine-case lint baseline with the existing Release driver."""
import argparse
from decimal import Decimal
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import signal
import subprocess
import time


def result_metrics(text, expected):
    if re.findall(r"^### (.+)$", text, re.MULTILINE) != [expected]:
        raise RuntimeError("Missing, duplicate or unexpected benchmark output; no valid timing sample")
    metrics = {}
    for line in text.splitlines():
        cells = [cell.strip() for cell in line.strip("|").split("|")]
        if not cells[0].startswith(("Time (wall clock)", "Malloc (total)", "Malloc (bytes total)")):
            continue
        if len(cells) != 9 or cells[0] in metrics:
            raise RuntimeError("Invalid/duplicate metric row")
        value, samples = Decimal(cells[3]), int(cells[8])
        if not value.is_finite() or value < 0 or samples <= 0:
            raise RuntimeError("Unsupported metric or empty samples")
        metrics[cells[0]] = {"p50": str(value), "samples": samples}
    wall = [key for key in metrics if key.startswith("Time (wall clock)")]
    if len(metrics) != 3 or len(wall) != 1 or "(μs)" not in wall[0]:
        raise RuntimeError("Expected wall time in microseconds and both allocation metrics")
    value = Decimal(metrics[wall[0]]["p50"])
    return {"wallMillisecondsP50": str(value / 1000), "wallP50DisplayRoundedToZero": value == 0, "metrics": metrics}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tool", required=True, type=Path)
    parser.add_argument("--binary", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--run", action="store_true", help="Measure all nine cases; obtain owner authorization first")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    tool, binary, output = args.tool.resolve(), args.binary.resolve(), args.output.resolve()
    if not tool.is_file() or not binary.is_file():
        parser.error("Build Release BenchmarkTool and LintBenchmarks first")
    status = subprocess.check_output(["git", "status", "--short"], cwd=root, text=True).splitlines()
    sources = [p for base in [root / "Sources", root / "Tools/Benchmarks/LintBenchmarks", root / "Tools/Sources/BenchmarkCorpus"]
               for p in base.rglob("*.swift")]
    sources += [root / p for p in ["Package.swift", "Tools/Package.swift", "Tools/Package.resolved", "Tools/run_lint_benchmarks.py"]]
    receipt = {
        "startedUTC": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "revision": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip(),
        "workingTreeStatusBeforeOutput": status,
        "sourceSHA256": {str(p.relative_to(root)): sha(p) for p in sorted(sources)},
        "binarySHA256": {"tool": sha(tool), "benchmark": sha(binary)},
        "allocatorSHA256": {p.name: sha(p) for p in binary.parent.iterdir() if p.suffix in [".dylib", ".so"]},
        "system": {"os": platform.platform(), "architecture": platform.machine(), "logicalCPUs": os.cpu_count(),
                   "loadBefore": os.getloadavg(),
                   "swift": subprocess.check_output(["swift", "--version"], text=True).strip()},
        "sampling": {"warmupIterations": 1, "maximumIterations": 10000, "maximumDurationSeconds": 5,
                     "units": "microseconds", "timeoutSecondsPerProcess": 60},
        "scope": "Pure analysis, GFM, frozen mixed-v1, pre-parsed immutable documents. Fresh direct-driver process per case. "
                 "Setup includes configuration, parse and report preflight. Malloc metrics are gross requests/bytes, not live heap. "
                 "A finding-limit result is partial and cannot satisfy the full-document acceptance gate.",
        "cases": [], "status": "listing",
    }
    if platform.system() == "Darwin":
        receipt["system"]["cpu"] = subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip()
        receipt["system"]["memoryBytes"] = int(subprocess.check_output(["sysctl", "-n", "hw.memsize"], text=True))
        receipt["system"]["xcode"] = subprocess.check_output(["xcodebuild", "-version"], text=True).strip()
    output.mkdir(parents=True, exist_ok=False)
    env = dict(os.environ, GMSETZER_LINT_INVENTORY=str(output / "inventory.json"))
    common = ["--baseline-storage-path", str(output), "--format", "markdown", "--grouping", "benchmark",
              "--time-units", "microseconds", "--no-progress", "--targets", "LintBenchmarks",
              "--benchmark-executable-paths", str(binary)]

    def save():
        (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")

    def execute(command, stem):
        with (output / (stem + ".stdout")).open("w") as stdout, (output / (stem + ".stderr")).open("w") as stderr:
            process = subprocess.Popen(command, stdout=stdout, stderr=stderr, env=env, start_new_session=True)
            try:
                code = process.wait(timeout=60)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
                raise RuntimeError(f"Timed out: {stem}; retained output is not a timing sample")
        if code:
            raise RuntimeError(f"Exit {code}: {stem}; inspect retained output")

    save()
    try:
        execute([str(tool), "--command", "list", *common], "list")
        names = [line for line in (output / "list.stdout").read_text().splitlines() if line.startswith("GMSetzer ")]
        if len(names) != 9 or len(set(names)) != 9:
            raise RuntimeError(f"Expected nine distinct cases, found {len(names)}")
        receipt["listedCases"] = names
        for number, name in enumerate(names if args.run else [], 1):
            case = {"name": name, "ordinal": number, "status": "running"}
            receipt["cases"].append(case); receipt["status"] = "running"; save()
            # The pinned driver filters baseName; list/export append tags.
            base = name.split(" (bytes: ", 1)[0]
            pattern = re.sub(r"([\\.^$*+?{}\[\]|()])", r"\\\1", base)
            execute([str(tool), "--command", "run", *common, "--filter", pattern], f"case-{number:02d}")
            stdout = output / f"case-{number:02d}.stdout"
            case.update(result_metrics(stdout.read_text(), name))
            case.update(status="completed", stdoutSHA256=sha(stdout), stderrSHA256=sha(output / f"case-{number:02d}.stderr"))
            save()
            print(f"Completed {number}/9: {name.split(' (')[0]}", flush=True)
        if any(sha(root / path) != digest for path, digest in receipt["sourceSHA256"].items()):
            raise RuntimeError("Measurement source changed during execution")
        if sha(tool) != receipt["binarySHA256"]["tool"] or sha(binary) != receipt["binarySHA256"]["benchmark"]:
            raise RuntimeError("Measurement executable changed during execution")
        receipt["sourceAndBinaryHashesUnchanged"] = True
        receipt["status"] = "completed" if args.run else "listed-only"
    except Exception as error:
        receipt["status"] = "failed"; receipt["error"] = str(error)
        raise
    finally:
        receipt["finishedUTC"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        receipt["loadAfter"] = os.getloadavg(); save()


if __name__ == "__main__":
    main()
