//
//  Config.swift — schema v2
//
//  Builds are matched by CFBundleVersion (and, when present, by the
//  SHA-256 of Contents/Resources/wechat.dylib). Entries carrying an
//  `expected` window are verified byte-for-byte before writing and
//  re-verified after writing. Entries with `expected == nil` are legacy
//  3.x blind writes from WeChatTweak.
//

import Foundation
import MachO

public struct Config: Decodable, Sendable {
    public enum Arch: String, Decodable, Sendable {
        case arm64
        case x86_64

        public var cpu: UInt32 {
            switch self {
            case .arm64: return UInt32(CPU_TYPE_ARM64)
            case .x86_64: return UInt32(CPU_TYPE_X86_64)
            }
        }
    }

    public struct Entry: Decodable, Sendable {
        public let arch: Arch
        public let addr: UInt64
        /// Pristine bytes at `addr`. nil = legacy blind write.
        public let expected: Data?
        public let patchOffset: Int
        public let replacement: Data

        private enum CodingKeys: CodingKey { case arch, addr, expected, patchOffset, replacement }

        public init(arch: Arch, addr: UInt64, expected: Data?, patchOffset: Int = 0, replacement: Data) {
            self.arch = arch
            self.addr = addr
            self.expected = expected
            self.patchOffset = patchOffset
            self.replacement = replacement
        }

        public init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.arch = try c.decode(Arch.self, forKey: .arch)
            self.addr = try {
                let hex = try c.decode(String.self, forKey: .addr)
                guard let v = UInt64(hex, radix: 16) else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .addr, in: c, debugDescription: "Invalid Entry.addr: \(hex)")
                }
                return v
            }()
            self.patchOffset = try c.decodeIfPresent(Int.self, forKey: .patchOffset) ?? 0
            if let expHex = try c.decodeIfPresent(String.self, forKey: .expected) {
                guard let data = Data(hex: expHex) else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .expected, in: c, debugDescription: "Invalid Entry.expected: \(expHex)")
                }
                self.expected = data
            } else {
                self.expected = nil
            }
            self.replacement = try {
                let hex = try c.decode(String.self, forKey: .replacement)
                guard let d = Data(hex: hex) else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .replacement, in: c, debugDescription: "Invalid Entry.replacement: \(hex)")
                }
                return d
            }()
        }
    }

    public struct Target: Decodable, Sendable {
        public let id: String
        public let feature: String
        public let name: String?
        /// "wechat.dylib" (Contents/Resources) or "main" (Contents/MacOS/WeChat).
        public let binary: String?
        public let entries: [Entry]

        public var binaryName: String { binary ?? "wechat.dylib" }

        public init(id: String, feature: String, name: String? = nil, binary: String? = "wechat.dylib", entries: [Entry]) {
            self.id = id
            self.feature = feature
            self.name = name
            self.binary = binary
            self.entries = entries
        }
    }

    public let build: String
    public let shortVersion: String?
    public let displayVersion: String?
    public let dylibSHA256: String?
    public let targets: [Target]

    public init(build: String, shortVersion: String?, displayVersion: String?, dylibSHA256: String?, targets: [Target]) {
        self.build = build
        self.shortVersion = shortVersion
        self.displayVersion = displayVersion
        self.dylibSHA256 = dylibSHA256
        self.targets = targets
    }

    public static var embeddedJSON: String {
        EmbeddedConfig.json
    }

    public static let defaultRemoteURL = URL(
        string: "https://raw.githubusercontent.com/drstrangerujn/WeChatTweak-Next/main/config.json"
    )!

    public static func loadEmbedded() throws -> [Config] {
        try JSONDecoder().decode([Config].self, from: Data(EmbeddedConfig.json.utf8))
    }

    public static func parseConfigURL(_ raw: String) -> URL {
        if let url = URL(string: raw),
           let scheme = url.scheme?.lowercased(),
           ["http", "https", "file"].contains(scheme) {
            return url
        }
        let expanded = (raw as NSString).expandingTildeInPath
        return URL(fileURLWithPath: expanded)
    }

    public static func parseFeatureSet(_ raw: String?) -> Set<String>? {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        var set = Set<String>()
        for part in raw.split(separator: ",").map({ $0.trimmingCharacters(in: .whitespaces).lowercased() }) {
            guard !part.isEmpty else { continue }
            if part == "all" { return nil }
            set.insert(part)
        }
        return set.isEmpty ? nil : set
    }

    public static func load(url: URL) async throws -> [Config] {
        let data: Data
        if url.isFileURL {
            data = try Data(contentsOf: url)
        } else {
            data = try await URLSession.shared.data(from: url).0
        }
        return try JSONDecoder().decode([Config].self, from: data)
    }
}

public extension Data {
    init?(hex: String) {
        let chars = Array(hex.utf8)
        guard chars.count % 2 == 0 else { return nil }
        self.init()
        reserveCapacity(chars.count / 2)
        func nibble(_ c: UInt8) -> UInt8? {
            switch c {
            case 48...57: return c - 48
            case 65...70: return c - 55
            case 97...102: return c - 87
            default: return nil
            }
        }
        var i = 0
        while i < chars.count {
            guard let hi = nibble(chars[i]), let lo = nibble(chars[i + 1]) else { return nil }
            append(hi << 4 | lo)
            i += 2
        }
    }

    var hexString: String {
        map { String(format: "%02X", $0) }.joined()
    }
}
