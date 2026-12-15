import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// A child process in its own process group, so that a timeout stops the
/// command and every process it started, and nothing else.
public enum ChildProcess {
    public struct Outcome: Equatable, Sendable {
        /// The exit status, or the negated signal number for a signalled process.
        public var code: Int32
        public var timedOut: Bool
    }

    public struct ObservedOutcome: Sendable {
        public let outcome: Outcome
        /// OS-reported process/terminated-descendant RSS high water, including setup.
        /// This is not a sum of simultaneously resident process-tree memory.
        public let peakRSSBytes: Int
    }

    /// Like run, but retains wait4's process/descendant high-water memory value.
    public static func runObserved(_ command: [String], stdout: String, stderr: String,
                                   environment: [String: String]? = nil,
                                   timeout: Double, grace: Double = 2) throws -> ObservedOutcome {
        guard !command.isEmpty else { throw ToolError("empty command") }
        let pid = try spawn(command, stdout: stdout, stderr: stderr,
                            environment: environment ?? ProcessInfo.processInfo.environment, directory: nil)
        func observed(_ seconds: Double) -> (Int32, Int)? {
            let deadline = Date().addingTimeInterval(seconds.isFinite ? seconds : 1e9)
            var status: Int32 = 0, usage = rusage()
            while true {
                let result = wait4(pid, &status, WNOHANG, &usage)
                if result == pid {
                    let signal = status & 0x7f
                    let code = signal == 0 ? (status >> 8) & 0xff : -signal
                    return (code, max(0, Int(usage.ru_maxrss)) * (Host.isLinux ? 1024 : 1))
                }
                if result < 0 && errno != EINTR { return (-1, 0) }
                if Date() >= deadline { return nil }
                usleep(10_000)
            }
        }
        if let result = observed(timeout) {
            return .init(outcome: .init(code: result.0, timedOut: false), peakRSSBytes: result.1)
        }
        kill(-pid, SIGTERM)
        let result = observed(grace)
        kill(-pid, SIGKILL)
        let final = result ?? observed(.infinity)!
        return .init(outcome: .init(code: final.0, timedOut: true), peakRSSBytes: final.1)
    }

    /// The current environment without allocator interposition variables.
    public static func cleanEnvironment(removing names: [String] = ["LD_PRELOAD", "DYLD_INSERT_LIBRARIES"]) -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        for name in names { environment[name] = nil }
        return environment
    }

    /// Runs `command` (found through `PATH`) with output redirected to files;
    /// the same path for both interleaves them in one file.
    ///
    /// After `timeout` seconds the group receives SIGTERM, then SIGKILL once
    /// `grace` seconds have passed; the outcome is then marked as timed out.
    public static func run(_ command: [String], stdout: String, stderr: String,
                           environment: [String: String]? = nil, directory: String? = nil,
                           timeout: Double, grace: Double = 2) throws -> Outcome {
        guard !command.isEmpty else { throw ToolError("empty command") }
        let pid = try spawn(command, stdout: stdout, stderr: stderr,
                            environment: environment ?? ProcessInfo.processInfo.environment, directory: directory)
        if let status = wait(pid, seconds: timeout) { return Outcome(code: status, timedOut: false) }
        // Signal only the group created for this command; unrelated processes
        // are never enumerated.
        kill(-pid, SIGTERM)
        let status = wait(pid, seconds: grace)
        kill(-pid, SIGKILL)
        return Outcome(code: status ?? wait(pid, seconds: .infinity)!, timedOut: true)
    }

    /// Runs `command` and returns its output; a timeout or failure is an error.
    public static func capture(_ command: [String], environment: [String: String]? = nil, directory: String? = nil,
                               timeout: Double) throws -> (stdout: [UInt8], stderr: [UInt8]) {
        let scratch = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "setzer-tools-capture-")
        defer { try? Files.remove(scratch) }
        let out = Paths.join(scratch, "stdout"), err = Paths.join(scratch, "stderr")
        let outcome = try run(command, stdout: out, stderr: err, environment: environment, directory: directory, timeout: timeout)
        let result = (try Files.bytes(out), try Files.bytes(err))
        if outcome.timedOut { throw ToolError("\(command[0]) timed out after \(timeout) seconds") }
        guard outcome.code == 0 else {
            throw ToolError("\(command[0]) failed with status \(outcome.code): \(String(decoding: result.1, as: UTF8.self))")
        }
        return result
    }

    private static func spawn(_ command: [String], stdout: String, stderr: String,
                              environment: [String: String], directory: String?) throws -> pid_t {
        #if canImport(Darwin)
        var actions: posix_spawn_file_actions_t?
        var attributes: posix_spawnattr_t?
        #else
        var actions = posix_spawn_file_actions_t()
        var attributes = posix_spawnattr_t()
        #endif
        posix_spawn_file_actions_init(&actions)
        posix_spawnattr_init(&attributes)
        defer {
            posix_spawn_file_actions_destroy(&actions)
            posix_spawnattr_destroy(&attributes)
        }
        let flags = O_WRONLY | O_CREAT | O_TRUNC
        posix_spawn_file_actions_addopen(&actions, 0, "/dev/null", O_RDONLY, 0)
        posix_spawn_file_actions_addopen(&actions, 1, stdout, flags, 0o644)
        if stderr == stdout {
            posix_spawn_file_actions_adddup2(&actions, 1, 2)
        } else {
            posix_spawn_file_actions_addopen(&actions, 2, stderr, flags, 0o644)
        }
        if let directory { posix_spawn_file_actions_addchdir_np(&actions, directory) }
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETPGROUP))
        posix_spawnattr_setpgroup(&attributes, 0)

        var executable = command[0]
        if !executable.contains("/") {
            guard let found = Processes.which(executable) else { throw ToolError("\(executable) not found on PATH") }
            executable = found
        }
        if !executable.hasPrefix("/") { executable = Paths.absolute(executable) }
        let arguments = command.map { strdup($0) } + [nil]
        let variables = environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer {
            arguments.forEach { free($0) }
            variables.forEach { free($0) }
        }
        var pid: pid_t = 0
        let result = posix_spawn(&pid, executable, &actions, &attributes, arguments, variables)
        guard result == 0 else { throw ToolError("cannot start \(command[0]): \(String(cString: strerror(result)))") }
        return pid
    }

    /// The decoded status once the process ends, or `nil` after `seconds`.
    private static func wait(_ pid: pid_t, seconds: Double) -> Int32? {
        let deadline = Date().addingTimeInterval(seconds.isFinite ? seconds : 1e9)
        var status: Int32 = 0
        while true {
            let result = waitpid(pid, &status, WNOHANG)
            if result == pid {
                let signal = status & 0x7f
                return signal == 0 ? (status >> 8) & 0xff : -signal
            }
            if result < 0 && errno != EINTR { return -1 }
            if Date() >= deadline { return nil }
            usleep(10_000)
        }
    }
}

/// Facts about the measuring host, for receipts.
public enum Host {
    public static var machine: String { names().machine }
    public static var release: String { names().release }

    /// Operating system, release and architecture, such as `Darwin-25.2.0-arm64`.
    public static var platform: String {
        let name = names()
        return "\(name.system)-\(name.release)-\(name.machine)"
    }

    public static var logicalCPUs: Int { ProcessInfo.processInfo.processorCount }

    public static var isLinux: Bool {
        #if os(Linux)
        true
        #else
        false
        #endif
    }

    public static func loadAverage() -> JSON {
        var values = [Double](repeating: 0, count: 3)
        guard getloadavg(&values, 3) == 3 else { return .null }
        return .array(values.map(JSON.init))
    }

    /// The current UTC time as `2026-12-05T12:00:00Z`.
    public static func utcNow() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: Date())
    }

    /// Seconds from an arbitrary fixed point that never goes backwards.
    public static func monotonicSeconds() -> Double { ProcessInfo.processInfo.systemUptime }

    private static func names() -> (system: String, release: String, machine: String) {
        var name = utsname()
        #if canImport(Darwin)
        _ = Darwin.uname(&name)
        #else
        _ = Glibc.uname(&name)
        #endif
        func field<T>(_ value: T) -> String {
            withUnsafeBytes(of: value) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        }
        return (field(name.sysname), field(name.release), field(name.machine))
    }
}

extension Files {
    /// SHA-256 of a file's bytes.
    public static func digest(_ path: String) throws -> String { SHA256.hex(try bytes(path)) }

    /// Files below `base` with `suffix`, as paths relative to `root`, sorted.
    public static func sources(_ root: String, below base: String, suffix: String = ".swift") -> [String] {
        find(below: Paths.join(root, base), suffix: suffix).map { "\(base)/\($0)" }
    }

    /// `relative` paths sorted component by component.
    public static func sortedPaths(_ paths: [String]) -> [String] {
        paths.sorted { lhs, rhs in
            lhs.split(separator: "/").map(String.init).lexicographicallyPrecedes(rhs.split(separator: "/").map(String.init), by: Paths.precedes)
        }
    }

    /// Digests of `relative` paths below `root`, in the given order.
    public static func digests(_ root: String, _ relative: [String]) throws -> JSON {
        .object(JSONObject(try relative.map { ($0, JSON.string(try digest(Paths.join(root, $0)))) }))
    }

    /// Fails when any recorded digest no longer matches.
    public static func verifyDigests(_ root: String, _ recorded: JSON?, message: String) throws {
        for (name, value) in recorded?.object?.members ?? [] where try digest(Paths.join(root, name)) != value.string {
            throw ToolError("\(message): \(name)")
        }
    }

    /// The trimmed content of a small text file, or `nil`.
    public static func optionalText(_ path: String) -> String? {
        guard let data = FileManager.default.contents(atPath: path), let text = String(data: data, encoding: .utf8) else { return nil }
        return text.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "\0"))
    }
}

/// Exact decimal text, as benchmark tables display it.
public enum DecimalText {
    /// `(digits, fraction digit count)` of a plain finite decimal, or `nil`.
    static func parse(_ text: String) -> (negative: Bool, digits: String, fraction: Int)? {
        guard let match = text.wholeMatch(of: /([+-]?)([0-9]*)(?:\.([0-9]*))?/) else { return nil }
        let whole = String(match.output.2), fraction = String(match.output.3 ?? "")
        guard !(whole + fraction).isEmpty else { return nil }
        return (match.output.1 == "-", whole + fraction, fraction.count)
    }

    /// Whether `text` is a plain decimal number.
    public static func isNumber(_ text: String) -> Bool { parse(text) != nil }

    /// Whether `text` is a plain decimal number greater than zero.
    public static func isPositive(_ text: String) -> Bool {
        guard let value = parse(text) else { return false }
        return !value.negative && value.digits.contains { $0 != "0" }
    }

    /// Whether `text` is a plain decimal number equal to zero.
    public static func isZero(_ text: String) -> Bool { parse(text).map { !$0.digits.contains { $0 != "0" } } ?? false }

    /// The canonical spelling: no superfluous leading zeros, fraction kept.
    public static func normalized(_ text: String) -> String {
        guard let value = parse(text) else { return text }
        return spell(negative: value.negative, digits: value.digits, fraction: value.fraction)
    }

    /// `text` divided by 1000, exactly, keeping at least the original
    /// fraction digits (`1234` → `1.234`, `1200` → `1.2`, `1.50` → `0.0015`).
    public static func thousandth(_ text: String) -> String {
        guard var value = parse(text) else { return text }
        let minimum = value.fraction
        value.fraction += 3
        var digits = value.digits
        while value.fraction > minimum, digits.hasSuffix("0") {
            digits.removeLast()
            value.fraction -= 1
        }
        return spell(negative: value.negative, digits: digits, fraction: value.fraction)
    }

    private static func spell(negative: Bool, digits: String, fraction: Int) -> String {
        var digits = digits
        if digits.count <= fraction { digits = String(repeating: "0", count: fraction - digits.count + 1) + digits }
        var whole = String(digits.dropLast(fraction))
        while whole.count > 1, whole.hasPrefix("0") { whole.removeFirst() }
        let sign = negative && digits.contains(where: { $0 != "0" }) ? "-" : ""
        return sign + whole + (fraction > 0 ? "." + digits.suffix(fraction) : "")
    }
}
