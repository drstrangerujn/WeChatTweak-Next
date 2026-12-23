//
//  Patcher.swift — verified, idempotent Mach-O patching
//
//  Every non-legacy entry is checked against `expected` before writing,
//  recognises the already-patched state to stay idempotent, and re-reads
//  the window after writing to confirm the patch landed cleanly.
//

import Darwin
import Foundation
import MachO

public struct Patcher {
    public enum Error: LocalizedError, Equatable {
        case invalidFile
        case not64BitMachO(magic: UInt32)
        case vaNotFound(arch: String, va: UInt64)
        case noArchMatched
        case byteMismatch(arch: String, va: UInt64, expected: Data, actual: Data)
        case patchOutOfWindow(arch: String, va: UInt64)
        case postWriteVerificationFailed(arch: String, va: UInt64, expected: Data, actual: Data)

        public var errorDescription: String? {
            switch self {
            case .invalidFile:
                return "Invalid Mach-O file"
            case .not64BitMachO(let m):
                return "Not a 64-bit Mach-O (magic 0x\(String(m, radix: 16)))"
            case .vaNotFound(let a, let va):
                return "[\(a)] VA 0x\(String(va, radix: 16)) not within any segment filesize"
            case .noArchMatched:
                return "No architecture slice matched the target patch entries"
            case .byteMismatch(let a, let va, let e, let act):
                return "[\(a)] 0x\(String(va, radix: 16)) bytes differ: expected \(e.hexString), found \(act.hexString)"
            case .patchOutOfWindow(let a, let va):
                return "[\(a)] 0x\(String(va, radix: 16)) replacement exceeds expected window"
            case .postWriteVerificationFailed(let a, let va, let e, let act):
                return "[\(a)] 0x\(String(va, radix: 16)) post-write verification failed: expected \(e.hexString), found \(act.hexString)"
            }
        }
    }

    public enum State: String, Sendable {
        case pristine = "pristine"
        case patched = "already patched"
        case mismatch = "MISMATCH"
        case blind = "blind (legacy)"
    }

    public struct Report: Sendable {
        public var patched = 0
        public var already = 0
        public var skipped = 0

        public init(patched: Int = 0, already: Int = 0, skipped: Int = 0) {
            self.patched = patched
            self.already = already
            self.skipped = skipped
        }
    }

    public struct InspectRow: Sendable {
        public let target: Config.Target
        public let entry: Config.Entry
        public let state: State
        public let detail: String
    }

    // MARK: - Public

    public static func patch(
        binary: URL,
        config: Config,
        binaryName: String,
        features: Set<String>?,
        dryRun: Bool
    ) throws -> Report {
        let targets = filteredTargets(config: config, binaryName: binaryName, features: features)
        guard !targets.isEmpty else { return Report() }
        guard FileManager.default.fileExists(atPath: binary.path) else { throw Error.invalidFile }

        let fh = dryRun ? try FileHandle(forReadingFrom: binary)
                        : try FileHandle(forUpdating: binary)
        defer { try? fh.close() }

        var report = Report()
        var matchedEntries = 0
        let slices = try readSlices(file: fh)

        for target in targets {
            for entry in target.entries {
                guard let slice = slices.first(where: { $0.cpu == entry.arch.cpu }) else { continue }
                matchedEntries += 1
                let windowLength = entry.expected?.count ?? entry.replacement.count
                let offset = try fileOffset(forVA: entry.addr, windowLength: windowLength, in: slice, file: fh)
                report = try apply(entry: entry, target: target, file: fh, fileOffset: offset, dryRun: dryRun, into: report)
            }
        }

        if matchedEntries == 0 {
            throw Error.noArchMatched
        }
        return report
    }

    public static func inspect(
        binary: URL,
        config: Config,
        binaryName: String,
        features: Set<String>?
    ) throws -> [InspectRow] {
        let targets = filteredTargets(config: config, binaryName: binaryName, features: features)
        guard !targets.isEmpty else { return [] }
        guard FileManager.default.fileExists(atPath: binary.path) else { throw Error.invalidFile }

        let fh = try FileHandle(forReadingFrom: binary)
        defer { try? fh.close() }

        let slices = try readSlices(file: fh)
        var rows: [InspectRow] = []

        for target in targets {
            for entry in target.entries {
                guard let slice = slices.first(where: { $0.cpu == entry.arch.cpu }) else { continue }
                let windowLength = entry.expected?.count ?? entry.replacement.count
                let offset = try fileOffset(forVA: entry.addr, windowLength: windowLength, in: slice, file: fh)
                guard let expected = entry.expected else {
                    rows.append(InspectRow(target: target, entry: entry, state: .blind, detail: ""))
                    continue
                }
                try fh.seek(toOffset: offset)
                let actual = try fh.read(upToCount: expected.count) ?? Data()
                rows.append(InspectRow(target: target, entry: entry, state: state(of: actual, entry: entry), detail: actual.hexString))
            }
        }
        if rows.isEmpty {
            throw Error.noArchMatched
        }
        return rows
    }

    // MARK: - Internals

    private static func filteredTargets(
        config: Config,
        binaryName: String,
        features: Set<String>?
    ) -> [Config.Target] {
        config.targets.filter { target in
            target.binaryName == binaryName && (features == nil || features!.contains(target.feature.lowercased()))
        }
    }

    private struct Slice {
        let cpu: UInt32
        let offset: UInt64
    }

    private static func readSlices(file fh: FileHandle) throws -> [Slice] {
        try fh.seek(toOffset: 0)
        guard let magicData = try fh.read(upToCount: 4), magicData.count == 4 else { throw Error.invalidFile }
        let magicBE = magicData.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
        if magicBE == FAT_MAGIC || magicBE == FAT_CIGAM {
            let isSwapped = magicBE == FAT_CIGAM
            guard let nfatData = try fh.read(upToCount: 4), nfatData.count == 4 else { throw Error.invalidFile }
            let rawNfat = nfatData.withUnsafeBytes { $0.load(as: UInt32.self) }
            let nfat = isSwapped ? UInt32(littleEndian: rawNfat) : UInt32(bigEndian: rawNfat)
            var slices: [Slice] = []
            for _ in 0..<nfat {
                guard let archData = try fh.read(upToCount: 20), archData.count == 20 else { throw Error.invalidFile }
                let rawCpu = archData.withUnsafeBytes { $0.load(fromByteOffset: 0, as: UInt32.self) }
                let rawOff = archData.withUnsafeBytes { $0.load(fromByteOffset: 8, as: UInt32.self) }
                slices.append(Slice(
                    cpu: isSwapped ? UInt32(littleEndian: rawCpu) : UInt32(bigEndian: rawCpu),
                    offset: UInt64(isSwapped ? UInt32(littleEndian: rawOff) : UInt32(bigEndian: rawOff))
                ))
            }
            return slices
        }
        try fh.seek(toOffset: 0)
        guard let hdr = try fh.read(upToCount: 8), hdr.count == 8 else { throw Error.invalidFile }
        let magic = hdr.withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        guard magic == MH_MAGIC_64 else { throw Error.not64BitMachO(magic: magic) }
        let cpu = hdr.withUnsafeBytes { $0.load(fromByteOffset: 4, as: UInt32.self).littleEndian }
        return [Slice(cpu: cpu, offset: 0)]
    }

    private static func fileOffset(forVA va: UInt64, windowLength: Int, in slice: Slice, file fh: FileHandle) throws -> UInt64 {
        try fh.seek(toOffset: slice.offset)
        guard let hdr = try fh.read(upToCount: 32), hdr.count == 32 else { throw Error.invalidFile }
        let magic = hdr.withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        guard magic == MH_MAGIC_64 else { throw Error.not64BitMachO(magic: magic) }
        let ncmds = hdr.withUnsafeBytes { $0.load(fromByteOffset: 16, as: UInt32.self).littleEndian }
        var lcOffset = slice.offset + 32
        let winLen = UInt64(max(windowLength, 0))

        for _ in 0..<ncmds {
            try fh.seek(toOffset: lcOffset)
            guard let lcHead = try fh.read(upToCount: 8), lcHead.count == 8 else { throw Error.invalidFile }
            let cmd = lcHead.withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
            let cmdsize = lcHead.withUnsafeBytes { $0.load(fromByteOffset: 4, as: UInt32.self).littleEndian }
            if cmd == LC_SEGMENT_64 {
                guard let segData = try fh.read(upToCount: 64), segData.count == 64 else { throw Error.invalidFile }
                let vmaddr = segData.withUnsafeBytes { $0.load(fromByteOffset: 16, as: UInt64.self).littleEndian }
                let fileoff = segData.withUnsafeBytes { $0.load(fromByteOffset: 32, as: UInt64.self).littleEndian }
                let filesize = segData.withUnsafeBytes { $0.load(fromByteOffset: 40, as: UInt64.self).littleEndian }
                if vmaddr <= va {
                    let delta = va - vmaddr
                    let (end, overflow) = delta.addingReportingOverflow(winLen)
                    if !overflow && end <= filesize {
                        return slice.offset + fileoff + delta
                    }
                }
            }
            lcOffset += UInt64(cmdsize)
        }
        throw Error.vaNotFound(arch: slice.cpu == UInt32(CPU_TYPE_ARM64) ? "arm64" : "x86_64", va: va)
    }

    private static func patchedWindow(of entry: Config.Entry) -> Data? {
        guard let expected = entry.expected,
              entry.patchOffset >= 0,
              entry.patchOffset + entry.replacement.count <= expected.count else { return nil }
        var patched = expected
        patched.replaceSubrange(entry.patchOffset..<(entry.patchOffset + entry.replacement.count), with: entry.replacement)
        return patched
    }

    private static func state(of actual: Data, entry: Config.Entry) -> State {
        guard let expected = entry.expected else { return .blind }
        if actual == expected { return .pristine }
        if actual == patchedWindow(of: entry) { return .patched }
        return .mismatch
    }

    private static func apply(
        entry: Config.Entry,
        target: Config.Target,
        file fh: FileHandle,
        fileOffset: UInt64,
        dryRun: Bool,
        into report: Report
    ) throws -> Report {
        var report = report
        let label = "\(target.name ?? target.id) [\(entry.arch.rawValue)] 0x\(String(entry.addr, radix: 16))"
        guard let expected = entry.expected else {
            if dryRun {
                print("  \(label): would blind-write \(entry.replacement.count) bytes")
                report.skipped += 1
                return report
            }
            try fh.seek(toOffset: fileOffset)
            try fh.write(contentsOf: entry.replacement)
            try fh.seek(toOffset: fileOffset)
            let verified = try fh.read(upToCount: entry.replacement.count) ?? Data()
            guard verified == entry.replacement else {
                throw Error.postWriteVerificationFailed(
                    arch: entry.arch.rawValue, va: entry.addr, expected: entry.replacement, actual: verified)
            }
            print("  \(label): blind write (verified)")
            report.patched += 1
            return report
        }

        guard let targetWindow = patchedWindow(of: entry) else {
            throw Error.patchOutOfWindow(arch: entry.arch.rawValue, va: entry.addr)
        }
        try fh.seek(toOffset: fileOffset)
        let actual = try fh.read(upToCount: expected.count) ?? Data()

        switch state(of: actual, entry: entry) {
        case .pristine:
            if dryRun {
                print("  \(label): would patch")
                report.skipped += 1
            } else {
                try fh.seek(toOffset: fileOffset + UInt64(entry.patchOffset))
                try fh.write(contentsOf: entry.replacement)
                try fh.seek(toOffset: fileOffset)
                let verified = try fh.read(upToCount: expected.count) ?? Data()
                guard verified == targetWindow else {
                    throw Error.postWriteVerificationFailed(
                        arch: entry.arch.rawValue, va: entry.addr, expected: targetWindow, actual: verified)
                }
                print("  \(label): patched (verified)")
                report.patched += 1
            }
        case .patched:
            print("  \(label): already patched (skip)")
            report.already += 1
        case .mismatch:
            throw Error.byteMismatch(arch: entry.arch.rawValue, va: entry.addr, expected: expected, actual: actual)
        case .blind:
            break
        }
        return report
    }
}
