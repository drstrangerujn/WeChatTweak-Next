//
//  Command.swift — clone-first app surgery, Sparkle Info.plist block,
//  entitlement-preserving ad-hoc signing (including Contents/Resources/wechat.dylib).
//

import CryptoKit
import Foundation

public struct Command {
    public enum Error: LocalizedError {
        case executing(executable: String, args: [String], status: Int32, output: String)
        case destinationExists(URL)
        case plist(URL, String)
        case hashMismatch(expected: String, actual: String)
        case sandboxEntitlementLost(URL)

        public var errorDescription: String? {
            switch self {
            case let .executing(exe, args, status, output):
                return "(\(exe) \(args.joined(separator: " "))) exited \(status)\n\(output)"
            case let .destinationExists(url):
                return "Destination already exists: \(url.path) (use --force to overwrite)"
            case let .plist(url, msg):
                return "Info.plist \(url.path): \(msg)"
            case let .hashMismatch(e, a):
                return "wechat.dylib SHA-256 mismatch\n  expected \(e)\n  actual   \(a)\n(use --force to patch anyway)"
            case let .sandboxEntitlementLost(url):
                return "App Sandbox entitlement was lost after re-signing: \(url.path)"
            }
        }
    }

    private static let baseRestrictedEntitlements: Set<String> = [
        "com.apple.application-identifier",
        "com.apple.developer.team-identifier",
        "com.apple.security.keychain-access-groups",
        "keychain-access-groups"
    ]

    private static let nestedApps: [String] = [
        "Contents/MacOS/XPlayer.app",
        "Contents/MacOS/WeChatAppEx.app",
        "Contents/MacOS/WeChatHelper.app"
    ]

    // MARK: - Info.plist

    public static func infoPlist(app: URL) throws -> [String: Any] {
        let url = app.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { throw Error.plist(url, "unreadable") }
        return plist
    }

    public static func writeInfoPlist(_ plist: [String: Any], app: URL) throws {
        let url = app.appendingPathComponent("Contents/Info.plist")
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: url, options: .atomic)
    }

    public static func setBundleIdentity(_ app: URL, bundleID: String, displayName: String) throws {
        var plist = try infoPlist(app: app)
        plist["CFBundleIdentifier"] = bundleID
        plist["CFBundleDisplayName"] = displayName
        plist["CFBundleName"] = displayName
        try writeInfoPlist(plist, app: app)
    }

    public static func bundleVersion(app: URL) throws -> String? {
        try infoPlist(app: app)["CFBundleVersion"] as? String
    }

    public static func shortVersion(app: URL) throws -> String? {
        try infoPlist(app: app)["CFBundleShortVersionString"] as? String
    }

    public static func bundleIdentifier(app: URL) throws -> String? {
        try infoPlist(app: app)["CFBundleIdentifier"] as? String
    }

    // MARK: - Hash

    public static func sha256(of file: URL) throws -> String {
        var hasher = SHA256()
        let fh = try FileHandle(forReadingFrom: file)
        defer { try? fh.close() }
        while let chunk = try fh.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    public static func verifyHash(app: URL, config: Config, force: Bool) throws {
        guard let expected = config.dylibSHA256 else { return }
        let dylib = app.appendingPathComponent("Contents/Resources/wechat.dylib")
        guard FileManager.default.fileExists(atPath: dylib.path) else { return }
        let actual = try sha256(of: dylib)
        print("wechat.dylib SHA-256: \(actual)")
        if actual.lowercased() != expected.lowercased() && !force {
            throw Error.hashMismatch(expected: expected, actual: actual)
        }
    }

    // MARK: - Atomic Staging Clone

    public static func cloneToStaging(
        source: URL,
        parentDir: URL,
        bundleID: String,
        displayName: String
    ) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: parentDir, withIntermediateDirectories: true)
        let staging = parentDir.appendingPathComponent(
            ".WeChatTweakNext-staging-\(UUID().uuidString).app", isDirectory: true)
        // Preserve xattrs (e.g. XPlayer vk_swiftshader_icd.json signing metadata).
        try run("/usr/bin/ditto", [
            "--noclone",
            "--nopersistRootless",
            "--nohfsCompression",
            source.path,
            staging.path
        ])
        do {
            try setBundleIdentity(staging, bundleID: bundleID, displayName: displayName)
            return staging
        } catch {
            try? fm.removeItem(at: staging)
            throw error
        }
    }

    public static func commitStaging(staging: URL, destination: URL, force: Bool) throws {
        let fm = FileManager.default
        let parent = destination.deletingLastPathComponent()
        try fm.createDirectory(at: parent, withIntermediateDirectories: true)

        var oldBackup: URL?
        if fm.fileExists(atPath: destination.path) {
            guard force else { throw Error.destinationExists(destination) }
            let backup = parent.appendingPathComponent(
                ".WeChatTweakNext-old-\(UUID().uuidString).app", isDirectory: true)
            try fm.moveItem(at: destination, to: backup)
            oldBackup = backup
        }

        do {
            try fm.moveItem(at: staging, to: destination)
        } catch {
            if let oldBackup {
                try? fm.moveItem(at: oldBackup, to: destination)
            }
            throw error
        }

        if let oldBackup {
            try? fm.removeItem(at: oldBackup)
        }

        // Best-effort LaunchServices registration.
        let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
        if fm.isExecutableFile(atPath: lsregister) {
            try? run(lsregister, ["-f", destination.path])
        }
    }

    // MARK: - Patch

    public static func patchBinary(
        app: URL,
        config: Config,
        binaryName: String,
        features: Set<String>?,
        dryRun: Bool
    ) throws -> Patcher.Report {
        let path: URL
        switch binaryName {
        case "main":
            path = app.appendingPathComponent("Contents/MacOS/WeChat")
        default:
            path = app.appendingPathComponent("Contents/Resources/wechat.dylib")
        }
        return try Patcher.patch(
            binary: path,
            config: config,
            binaryName: binaryName,
            features: features,
            dryRun: dryRun
        )
    }

    // MARK: - Auto-update block (Info.plist Sparkle kill-switches)

    /// Disable Sparkle auto-updates inside the bundle Info.plist.
    /// Unlike `defaults write`, Info.plist switches apply inside the App Sandbox,
    /// do not pollute ~/Library/Preferences, and cannot be overridden on first launch
    /// by `initSparkleConfigIfNeeded`.
    public static func blockAutoUpdate(app: URL) throws {
        var plist = try infoPlist(app: app)
        plist["SUEnableAutomaticChecks"] = false
        plist["SUAutomaticallyUpdate"] = false
        plist["SUAllowsAutomaticUpdates"] = false
        plist["SUEnableInstallerLauncherService"] = false
        plist.removeValue(forKey: "SUFeedURL")
        plist.removeValue(forKey: "SUPublicEDKey")
        plist.removeValue(forKey: "SUPublicDSAKeyFile")
        try writeInfoPlist(plist, app: app)
        print("Auto-update disabled in Contents/Info.plist (Sparkle keys cleared)")
    }

    // MARK: - Entitlement-preserving ad-hoc signing

    public static func readEntitlements(of path: URL) throws -> [String: Any]? {
        let result = try runCapturingStdout("/usr/bin/codesign", [
            "-d", "--entitlements", "-", "--xml", path.path
        ])
        guard result.status == 0 else {
            return nil
        }
        guard !result.stdout.isEmpty else { return nil }
        guard let obj = try PropertyListSerialization.propertyList(
            from: result.stdout, format: nil
        ) as? [String: Any] else {
            return nil
        }
        return obj.isEmpty ? nil : obj
    }

    private static func stripRestrictedEntitlements(
        _ entitlements: [String: Any],
        stripAppGroups: Bool
    ) -> [String: Any] {
        var filtered = entitlements
        for key in baseRestrictedEntitlements {
            filtered.removeValue(forKey: key)
        }
        if stripAppGroups {
            filtered.removeValue(forKey: "com.apple.security.application-groups")
        }
        return filtered
    }

    private static func signWithEntitlements(path: URL, entitlements: [String: Any]?) throws {
        if let entitlements, !entitlements.isEmpty {
            let tmp = FileManager.default.temporaryDirectory
                .appendingPathComponent("wechattweak-ent-\(UUID().uuidString).plist")
            let data = try PropertyListSerialization.data(
                fromPropertyList: entitlements, format: .xml, options: 0)
            try data.write(to: tmp, options: .atomic)
            defer { try? FileManager.default.removeItem(at: tmp) }
            try run("/usr/bin/codesign", [
                "--force", "--sign", "-", "--entitlements", tmp.path, "--timestamp=none", path.path
            ])
        } else {
            try run("/usr/bin/codesign", [
                "--force", "--sign", "-", "--timestamp=none", path.path
            ])
        }
    }

    public static func resign(app: URL, stripAppGroups: Bool = true) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Swift.Error>) in
            DispatchQueue.global().async {
                do {
                    try resignSync(app: app, stripAppGroups: stripAppGroups)
                    cont.resume()
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    private static func resignSync(app: URL, stripAppGroups: Bool) throws {
        let fm = FileManager.default

        // 1. Capture original main app entitlements BEFORE re-signing anything.
        let mainOriginalEnt = try readEntitlements(of: app)

        // 2. Explicitly re-sign Contents/Resources/wechat.dylib FIRST.
        //    `codesign --deep` treats files under Contents/Resources as plain resources
        //    and leaves the dylib Mach-O code signature stale, causing AMFI SIGKILL on page-fault.
        let resourcesDylib = app.appendingPathComponent("Contents/Resources/wechat.dylib")
        if fm.fileExists(atPath: resourcesDylib.path) {
            try run("/usr/bin/codesign", [
                "--force", "--sign", "-", "--timestamp=none", resourcesDylib.path
            ])
            try run("/usr/bin/codesign", ["--verify", "--strict", resourcesDylib.path])
        }

        // 3. Re-sign nested helper apps individually, preserving sandbox/inherit entitlements.
        for rel in nestedApps {
            let nested = app.appendingPathComponent(rel, isDirectory: true)
            guard fm.fileExists(atPath: nested.path) else { continue }
            let ent = try readEntitlements(of: nested).map {
                stripRestrictedEntitlements($0, stripAppGroups: stripAppGroups)
            }
            try signWithEntitlements(path: nested, entitlements: ent)
            try run("/usr/bin/codesign", ["--verify", "--strict", nested.path])
        }

        // 4. Re-sign main app WITHOUT --deep, preserving sandbox & capabilities.
        var mainEnt = mainOriginalEnt.map {
            stripRestrictedEntitlements($0, stripAppGroups: stripAppGroups)
        }
        if mainEnt != nil {
            mainEnt?["com.apple.security.cs.disable-library-validation"] = true
        }
        try signWithEntitlements(path: app, entitlements: mainEnt)

        // 5. Final strict verification.
        try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        if fm.fileExists(atPath: resourcesDylib.path) {
            try run("/usr/bin/codesign", ["--verify", "--strict", resourcesDylib.path])
        }
        if mainOriginalEnt?["com.apple.security.app-sandbox"] as? Bool == true {
            let verified = try readEntitlements(of: app)
            guard verified?["com.apple.security.app-sandbox"] as? Bool == true else {
                throw Error.sandboxEntitlementLost(app)
            }
        }
    }

    // MARK: - Backup & Restore (--in-place)

    public static func backupBinaries(app: URL) throws -> URL {
        let fm = FileManager.default
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let dir = app.deletingLastPathComponent()
            .appendingPathComponent(".WeChatTweakNext-backup-\(stamp)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)

        let items: [(src: String, dst: String)] = [
            ("Contents/MacOS/WeChat", "WeChat"),
            ("Contents/Resources/wechat.dylib", "wechat.dylib"),
            ("Contents/Info.plist", "Info.plist"),
            ("Contents/_CodeSignature", "_CodeSignature")
        ]
        for item in items {
            let src = app.appendingPathComponent(item.src)
            guard fm.fileExists(atPath: src.path) else { continue }
            let dst = dir.appendingPathComponent(item.dst)
            try fm.copyItem(at: src, to: dst)
        }
        return dir
    }

    public static func restoreFromBackup(app: URL, backup: URL) async throws {
        let fm = FileManager.default
        let items: [(src: String, dst: String)] = [
            ("WeChat", "Contents/MacOS/WeChat"),
            ("wechat.dylib", "Contents/Resources/wechat.dylib"),
            ("Info.plist", "Contents/Info.plist"),
            ("_CodeSignature", "Contents/_CodeSignature")
        ]
        for item in items {
            let src = backup.appendingPathComponent(item.src)
            guard fm.fileExists(atPath: src.path) else { continue }
            let dst = app.appendingPathComponent(item.dst)
            if fm.fileExists(atPath: dst.path) {
                try fm.removeItem(at: dst)
            }
            try fm.copyItem(at: src, to: dst)
        }
        if (try? run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])) != nil {
            print("Original signature verified intact.")
        } else {
            print("Original signature could not be verified; re-signing ad-hoc...")
            try await resign(app: app, stripAppGroups: false)
        }
    }

    // MARK: - Process helpers

    private struct ProcessOutput {
        let status: Int32
        let stdout: Data
        let stderr: Data
    }

    private static func runCapturingStdout(_ executable: String, _ args: [String]) throws -> ProcessOutput {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: executable)
        p.arguments = args
        let outPipe = Pipe()
        let errPipe = Pipe()
        p.standardOutput = outPipe
        p.standardError = errPipe
        try p.run()

        let group = DispatchGroup()
        nonisolated(unsafe) var outData = Data()
        nonisolated(unsafe) var errData = Data()

        group.enter()
        DispatchQueue.global().async {
            outData = outPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }
        group.enter()
        DispatchQueue.global().async {
            errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }
        p.waitUntilExit()
        group.wait()

        return ProcessOutput(status: p.terminationStatus, stdout: outData, stderr: errData)
    }

    public static func run(_ executable: String, _ args: [String]) throws {
        let result = try runCapturingStdout(executable, args)
        guard result.status == 0 else {
            let combined = (String(data: result.stdout, encoding: .utf8) ?? "") +
                           (String(data: result.stderr, encoding: .utf8) ?? "")
            throw Error.executing(executable: executable, args: args, status: result.status, output: combined)
        }
    }
}
