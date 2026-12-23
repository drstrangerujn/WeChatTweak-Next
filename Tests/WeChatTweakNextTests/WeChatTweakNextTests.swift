import Foundation
import MachO
import XCTest
@testable import WeChatTweakCore

final class WeChatTweakNextTests: XCTestCase {
    func testEmbeddedConfigIntegrity() throws {
        let configs = try Config.loadEmbedded()
        let modernBuilds = Set(["270692", "270691", "270690", "270627", "270604"])
        let legacyBuilds = Set(["31927", "32281", "32288", "31960", "34371"])

        let allBuilds = Set(configs.map(\.build))
        XCTAssertEqual(allBuilds, modernBuilds.union(legacyBuilds))

        for cfg in configs {
            if modernBuilds.contains(cfg.build) {
                let hash = try XCTUnwrap(cfg.dylibSHA256, "Missing dylibSHA256 for build \(cfg.build)")
                XCTAssertEqual(hash.count, 64, "Invalid SHA-256 length for build \(cfg.build)")
                XCTAssertTrue(hash.allSatisfy { $0.isHexDigit }, "Non-hex SHA-256 for build \(cfg.build)")
                let display = try XCTUnwrap(cfg.displayVersion)
                XCTAssertFalse(display.contains("\""), "Stray quote in displayVersion for \(cfg.build): \(display)")
                for target in cfg.targets {
                    for entry in target.entries {
                        let expected = try XCTUnwrap(entry.expected, "Modern entry must have expected window")
                        XCTAssertGreaterThanOrEqual(entry.patchOffset, 0)
                        XCTAssertLessThanOrEqual(entry.patchOffset + entry.replacement.count, expected.count)
                    }
                }
            }
        }
    }

    func testEmbeddedConfigMatchesRootConfigFile() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let rootConfigURL = repoRoot.appendingPathComponent("config.json")
        let rootText = try String(contentsOf: rootConfigURL, encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let embeddedText = Config.embeddedJSON.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertEqual(
            embeddedText,
            rootText,
            "Sources/WeChatTweakCore/EmbeddedConfig.swift is out of sync with config.json — run scripts/sync-config.sh"
        )
    }

    func testParseConfigURL() {
        let abs = Config.parseConfigURL("/tmp/custom-config.json")
        XCTAssertTrue(abs.isFileURL)
        XCTAssertEqual(abs.path, "/tmp/custom-config.json")

        let rel = Config.parseConfigURL("./config.json")
        XCTAssertTrue(rel.isFileURL)
        XCTAssertTrue(rel.path.hasSuffix("/config.json"))

        let tilde = Config.parseConfigURL("~/config.json")
        XCTAssertTrue(tilde.isFileURL)
        XCTAssertFalse(tilde.path.contains("~"))

        let fileURL = Config.parseConfigURL("file:///tmp/a.json")
        XCTAssertTrue(fileURL.isFileURL)
        XCTAssertEqual(fileURL.path, "/tmp/a.json")

        let https = Config.parseConfigURL("https://example.com/config.json")
        XCTAssertFalse(https.isFileURL)
        XCTAssertEqual(https.scheme, "https")
    }

    func testParseFeatureSetCaseInsensitivity() {
        XCTAssertNil(Config.parseFeatureSet(nil))
        XCTAssertNil(Config.parseFeatureSet(""))
        XCTAssertNil(Config.parseFeatureSet("all"))
        XCTAssertNil(Config.parseFeatureSet("revoke, ALL"))
        XCTAssertEqual(Config.parseFeatureSet("multiInstance"), Set(["multiinstance"]))
        XCTAssertEqual(Config.parseFeatureSet("REVOKE, AutoUpdate"), Set(["revoke", "autoupdate"]))
    }

    func testSyntheticMachOPatchLifecycle() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("wechattweak-test-\(UUID().uuidString).dylib")
        defer { try? FileManager.default.removeItem(at: tmp) }

        var buf = Data(count: 0x1000)
        func writeU32(_ off: Int, _ val: UInt32) {
            var v = val.littleEndian
            buf.replaceSubrange(off..<(off + 4), with: withUnsafeBytes(of: &v) { Data($0) })
        }
        func writeU64(_ off: Int, _ val: UInt64) {
            var v = val.littleEndian
            buf.replaceSubrange(off..<(off + 8), with: withUnsafeBytes(of: &v) { Data($0) })
        }
        writeU32(0, MH_MAGIC_64)
        writeU32(4, UInt32(CPU_TYPE_ARM64))
        writeU32(16, 1) // ncmds = 1
        writeU32(20, 72) // sizeofcmds
        writeU32(32, UInt32(LC_SEGMENT_64))
        writeU32(36, 72) // cmdsize
        writeU64(32 + 24, 0)      // vmaddr
        writeU64(32 + 32, 0x1000) // vmsize
        writeU64(32 + 40, 0)      // fileoff
        writeU64(32 + 48, 0x1000) // filesize

        let window = Data(hex: "60A20691D7F7F2976006003460420091")!
        let repl = Data(hex: "33000014")!
        buf.replaceSubrange(0x400..<(0x400 + window.count), with: window)
        try buf.write(to: tmp)

        let cfg = Config(
            build: "999999",
            shortVersion: "4.2.1",
            displayVersion: "4.2.1.test",
            dylibSHA256: nil,
            targets: [
                Config.Target(
                    id: "revoke",
                    feature: "multiInstance",
                    name: "test-revoke",
                    binary: "wechat.dylib",
                    entries: [
                        Config.Entry(arch: .arm64, addr: 0x400, expected: window, patchOffset: 8, replacement: repl)
                    ]
                )
            ]
        )

        let rows1 = try Patcher.inspect(binary: tmp, config: cfg, binaryName: "wechat.dylib", features: Set(["multiinstance"]))
        XCTAssertEqual(rows1.count, 1)
        XCTAssertEqual(rows1[0].state, .pristine)

        let dry = try Patcher.patch(binary: tmp, config: cfg, binaryName: "wechat.dylib", features: nil, dryRun: true)
        XCTAssertEqual(dry.skipped, 1)
        XCTAssertEqual(dry.patched, 0)
        XCTAssertEqual(try Data(contentsOf: tmp).subdata(in: 0x400..<(0x400 + window.count)), window)

        let p1 = try Patcher.patch(binary: tmp, config: cfg, binaryName: "wechat.dylib", features: nil, dryRun: false)
        XCTAssertEqual(p1.patched, 1)
        let rows2 = try Patcher.inspect(binary: tmp, config: cfg, binaryName: "wechat.dylib", features: nil)
        XCTAssertEqual(rows2[0].state, .patched)

        let p2 = try Patcher.patch(binary: tmp, config: cfg, binaryName: "wechat.dylib", features: nil, dryRun: false)
        XCTAssertEqual(p2.patched, 0)
        XCTAssertEqual(p2.already, 1)

        let x86Only = Config(
            build: "999999",
            shortVersion: "4.2.1",
            displayVersion: "4.2.1.test",
            dylibSHA256: nil,
            targets: [
                Config.Target(
                    id: "x86",
                    feature: "revoke",
                    binary: "wechat.dylib",
                    entries: [
                        Config.Entry(arch: .x86_64, addr: 0x400, expected: Data(hex: "7475")!, patchOffset: 0, replacement: Data(hex: "EB75")!)
                    ]
                )
            ]
        )
        XCTAssertThrowsError(try Patcher.patch(binary: tmp, config: x86Only, binaryName: "wechat.dylib", features: nil, dryRun: true)) { err in
            XCTAssertEqual(err as? Patcher.Error, .noArchMatched)
        }

        let badCfg = Config(
            build: "999999",
            shortVersion: "4.2.1",
            displayVersion: "4.2.1.test",
            dylibSHA256: nil,
            targets: [
                Config.Target(
                    id: "bad",
                    feature: "revoke",
                    binary: "wechat.dylib",
                    entries: [
                        Config.Entry(arch: .arm64, addr: 0x400, expected: Data(hex: "00000000")!, patchOffset: 0, replacement: Data(hex: "11111111")!)
                    ]
                )
            ]
        )
        XCTAssertThrowsError(try Patcher.patch(binary: tmp, config: badCfg, binaryName: "wechat.dylib", features: nil, dryRun: true)) { err in
            if case .byteMismatch = err as? Patcher.Error { return }
            XCTFail("Expected byteMismatch, got \(err)")
        }
    }
}
