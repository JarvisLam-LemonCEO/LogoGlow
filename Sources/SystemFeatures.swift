import Foundation
import Darwin
import IOKit.ps
import ServiceManagement

struct PowerSnapshot {
    var plugged = false
    var charging = false
    var sourceKnown = false
    var fullyCharged = false
    static func read() -> PowerSnapshot {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return .init() }
        for source in sources {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String:Any], d["Type"] as? String == "InternalBattery" else { continue }
            let source = d["Power Source State"] as? String
            return .init(plugged: source == "AC Power", charging: (d["Is Charging"] as? NSNumber)?.boolValue ?? false, sourceKnown: source == "AC Power" || source == "Battery Power", fullyCharged: (d["Is Charged"] as? NSNumber)?.boolValue ?? false)
        }
        return .init()
    }
}
final class CPUMeter {
    private var last: [UInt32]?
    func read() -> Double? {
        var info = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let capacity = Int(count)
        let result = withUnsafeMutablePointer(to: &info) { p in
            p.withMemoryRebound(to: integer_t.self, capacity: capacity) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count) }
        }
        guard result == KERN_SUCCESS else { return nil }
        let values = [info.cpu_ticks.0,info.cpu_ticks.1,info.cpu_ticks.2,info.cpu_ticks.3]
        defer { last = values }
        guard let last else { return nil }
        let d = zip(values,last).map { Double($0.0 &- $0.1) }
        let total = d.reduce(0,+)
        return total > 0 ? clamp(1-d[2]/total) : nil
    }
}
struct LocalControl {
    static let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/LogoGlow/Control", isDirectory: true)
    static func load<T: Decodable>(_ name: String, as type: T.Type) -> T? {
        let file = root.appendingPathComponent(name)
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: file.path), attrs[.type] as? FileAttributeType == .typeRegular, ((attrs[.size] as? NSNumber)?.intValue ?? 100000) < 16384, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    static func signal(_ name: String) -> ExternalSignal? {
        guard let s = load(name+".json",as:ExternalSignal.self), s.kind == name, s.valid(at:Date().timeIntervalSince1970) else { return nil }; return s
    }
}

// The helper is the sole owner of the global clamshell override. A pipe lease
// lets it clean up even if the UI is killed or stops responding.
final class LidLease {
    private var process: Process?
    private var input: FileHandle?
    private var output: FileHandle?
    private var response = ""
    private(set) var ready = false
    var running: Bool { process?.isRunning == true }
    var idle: Bool { process == nil }
    func start() -> Bool {
        guard idle, let exe = Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("LogoGlowLidGuard"), FileManager.default.isExecutableFile(atPath: exe.path) else { return false }
        let child = Process(), send = Pipe(), receive = Pipe()
        let writer = send.fileHandleForWriting, reader = receive.fileHandleForReading
        guard fcntl(writer.fileDescriptor, F_SETNOSIGPIPE, 1) != -1,
              fcntl(writer.fileDescriptor, F_SETFL, O_NONBLOCK) != -1,
              fcntl(reader.fileDescriptor, F_SETFL, O_NONBLOCK) != -1 else { return false }
        child.executableURL = exe; child.arguments = []; child.standardInput = send; child.standardOutput = receive
        do { try child.run() } catch { return false }
        try? send.fileHandleForReading.close(); try? receive.fileHandleForWriting.close()
        process = child; input = writer; output = reader; response = ""; ready = false
        return true
    }
    func heartbeat() -> Bool {
        guard running, let input, let output else { return false }
        var byte: UInt8 = 1
        guard Darwin.write(input.fileDescriptor, &byte, 1) == 1 else { return false }
        var buf = [UInt8](repeating: 0, count: 64)
        let n = buf.withUnsafeMutableBytes { Darwin.read(output.fileDescriptor, $0.baseAddress!, $0.count) }
        if n > 0 { response += String(decoding: buf.prefix(n), as: UTF8.self); if response.contains("READY\n") { ready = true } }
        return true
    }
    // A normal exit (0) performed cleanup; a crash or cleanup failure may
    // leave the global bit set. Restore it only after the child has exited.
    func reap() -> Bool {
        guard let child = process, !child.isRunning else { return true }
        let abnormal = child.terminationReason == .uncaughtSignal || child.terminationStatus == 5
        process = nil
        return !abnormal || LGRestoreClamshellSleep()
    }
    func stop() {
        // EOF asks the helper to restore sleep policy. Never SIGKILL it.
        try? input?.close(); input = nil; try? output?.close(); output = nil; ready = false
        // Keep the Process reference until it exits; avoid overlapping leases.
    }
    deinit { stop() }
}
