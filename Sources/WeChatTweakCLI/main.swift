//
//  WeChatTweak Next — clone-first patcher for WeChat 4.2.x & 3.x
//
//  Three focused jobs: anti-revoke, multi-instance, block auto-update.
//  Default `patch` / `multi` clones the source app into a staging directory,
//  rewrites identity + Sparkle Info.plist keys, patches bytes with pre/post
//  verification, explicitly re-signs wechat.dylib and preserves App Sandbox
//  entitlements, then atomically commits the clone.
//

import ArgumentParser
import Darwin
import Dispatch
import Foundation
import WeChatTweakCore

extension Tweak {
    struct Options: ParsableArguments {
        @Option(
            name: .shortAndLong,
            help: "Path of the source WeChat.app (read-only unless --in-place)",
            transform: { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
        )
        var app: URL = URL(fileURLWithPath: "/Applications/WeChat.app", isDirectory: true)

        @Option(
            name: .shortAndLong,
            help: "Local path or remote URL of config.json (default: embedded)",
            transform: { Config.parseConfigURL($0) }
        )
        var config: URL?

        @Flag(
            name: .long,
            help: "Fetch the latest config.json from GitHub instead of using the embedded copy"
        )
        var remote = false

        @Option(
            name: .shortAndLong,
            help: "Comma-separated features: revoke, autoupdate, multiInstance (default: all)"
        )
        var features: String?

        @Flag(name: .long, help: "Pre-flight check and report only; write nothing")
        var dryRun = false

        @Flag(name: .long, help: "Overwrite destination / ignore SHA-256 mismatch")
        var force = false
    }

    static func loadConfigs(_ options: Options) async throws -> [Config] {
        if let url = options.config {
            return try await Config.load(url: url)
        }
        if options.remote {
            return try await Config.load(url: Config.defaultRemoteURL)
        }
        return try Config.loadEmbedded()
    }

    static func matchedConfig(app: URL, options: Options) async throws -> Config {
        let build = try Command.bundleVersion(app: app)
        print("WeChat: \(try Command.shortVersion(app: app) ?? "?") (build \(build ?? "?"))")
        let configs = try await loadConfigs(options)
        guard let build, let cfg = configs.first(where: { $0.build == build }) else {
            throw Error.unsupportedVersion(build: build ?? "unknown")
        }
        print("Config: build \(cfg.build) \(cfg.displayVersion ?? "")")
        return cfg
    }

    static func defaultCloneURL(instance: Int) -> URL {
        let name = instance == 0 ? "WeChat (Tweaked).app" : "WeChat (Tweaked \(instance)).app"
        return URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Applications", isDirectory: true)
            .appendingPathComponent(name, isDirectory: true)
    }

    static func cloneIdentity(instance: Int) -> (bundleID: String, displayName: String) {
        if instance == 0 {
            return ("com.tencent.xinWeChat.tweaked", "WeChat (Tweaked)")
        }
        return ("com.tencent.xinWeChat.tweaked.\(instance)", "WeChat (Tweaked \(instance))")
    }

    static func executeCloneAndPatch(
        source: URL,
        destination: URL,
        bundleID: String,
        displayName: String,
        config: Config,
        features: Set<String>?,
        dryRun: Bool,
        force: Bool,
        open: Bool
    ) async throws {
        // 1. Pre-flight checks BEFORE touching disk or cloning.
        if !dryRun && !force && FileManager.default.fileExists(atPath: destination.path) {
            throw Command.Error.destinationExists(destination)
        }
        try Command.verifyHash(app: source, config: config, force: force)
        print("------ Pre-flight ------")
        let plannedAutoUpdate = (features == nil || features!.contains("autoupdate"))
        for binaryName in ["wechat.dylib", "main"] {
            let report = try Command.patchBinary(
                app: source, config: config, binaryName: binaryName, features: features, dryRun: true)
            if report.patched + report.already + report.skipped > 0 {
                print("\(binaryName): \(report.already) already, \(report.skipped) to patch")
            }
        }
        if plannedAutoUpdate {
            print("Info.plist: would disable Sparkle auto-update keys")
        }
        if dryRun {
            print("Clone: \(source.path) → \(destination.path) (\(bundleID), \"\(displayName)\")")
            print("Dry-run done. Nothing written.")
            return
        }

        // 2. Clone into sibling staging bundle and apply patches.
        print("Clone: \(source.path) → \(destination.path) (\(bundleID), \"\(displayName)\")")
        let parentDir = destination.deletingLastPathComponent()
        let staging = try Command.cloneToStaging(
            source: source, parentDir: parentDir, bundleID: bundleID, displayName: displayName)
        var committed = false
        defer {
            if !committed {
                try? FileManager.default.removeItem(at: staging)
            }
        }

        print("------ Patch ------")
        for binaryName in ["wechat.dylib", "main"] {
            let report = try Command.patchBinary(
                app: staging, config: config, binaryName: binaryName, features: features, dryRun: false)
            if report.patched + report.already + report.skipped > 0 {
                print("\(binaryName): \(report.patched) patched, \(report.already) already")
            }
        }
        if plannedAutoUpdate {
            try Command.blockAutoUpdate(app: staging)
        }

        print("------ Resign ------")
        try await Command.resign(app: staging, stripAppGroups: true)

        try Command.commitStaging(staging: staging, destination: destination, force: force)
        committed = true
        print("Done: \(destination.path)")
        if open {
            try Command.run("/usr/bin/open", ["-n", destination.path])
        }
    }
}

// MARK: - versions

extension Tweak {
    struct Versions: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "List supported WeChat builds")
        @OptionGroup var options: Tweak.Options

        mutating func run() async throws {
            print("------ Current ------")
            let current = (try? Command.bundleVersion(app: options.app)) ?? nil
            print(current.map { "build \($0)" } ?? "(not installed)")
            print("------ Supported ------")
            for cfg in try await Tweak.loadConfigs(options) {
                print("\(cfg.build)\t\(cfg.displayVersion ?? cfg.shortVersion ?? "")")
            }
        }
    }
}

// MARK: - inspect

extension Tweak {
    struct Inspect: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Report patch states without writing anything")
        @OptionGroup var options: Tweak.Options

        mutating func run() async throws {
            let cfg = try await Tweak.matchedConfig(app: options.app, options: options)
            try Command.verifyHash(app: options.app, config: cfg, force: true)
            let features = Config.parseFeatureSet(options.features)
            for binaryName in ["wechat.dylib", "main"] {
                let binaryURL = options.app.appendingPathComponent(
                    binaryName == "main" ? "Contents/MacOS/WeChat" : "Contents/Resources/wechat.dylib")
                let rows = try Patcher.inspect(
                    binary: binaryURL, config: cfg, binaryName: binaryName, features: features)
                guard !rows.isEmpty else { continue }
                print("── \(binaryName) ──")
                for row in rows {
                    let detail = row.detail.isEmpty ? "" : "  \(row.detail)"
                    print("  \(row.target.name ?? row.target.id) [\(row.entry.arch.rawValue)] 0x\(String(row.entry.addr, radix: 16))  \(row.state.rawValue)\(detail)")
                }
            }
        }
    }
}

// MARK: - patch

extension Tweak {
    struct Patch: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Clone the app, patch the clone, re-sign it")
        @OptionGroup var options: Tweak.Options

        @Option(
            name: .long,
            help: "Destination .app for clone mode (default: ~/Applications/WeChat (Tweaked).app)",
            transform: { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
        )
        var output: URL?

        @Flag(name: .long, help: "Patch the source app itself (backs up binaries, Info.plist, and _CodeSignature)")
        var inPlace = false

        @Option(name: .long, help: "Instance number for clone mode: 0 = .tweaked, N = .tweaked.N")
        var instance: Int = 0

        @Flag(name: .long, help: "Open the patched app when done")
        var open = false

        mutating func run() async throws {
            guard instance >= 0 else { throw Error.invalidInstance(instance) }
            let cfg = try await Tweak.matchedConfig(app: options.app, options: options)
            let features = Config.parseFeatureSet(options.features)

            if inPlace {
                try Command.verifyHash(app: options.app, config: cfg, force: options.force)
                print("------ Pre-flight ------")
                for binaryName in ["wechat.dylib", "main"] {
                    let report = try Command.patchBinary(
                        app: options.app, config: cfg, binaryName: binaryName, features: features, dryRun: true)
                    if report.patched + report.already + report.skipped > 0 {
                        print("\(binaryName): \(report.already) already, \(report.skipped) to patch")
                    }
                }
                if options.dryRun {
                    print("Dry-run done. Nothing written.")
                    return
                }
                guard FileManager.default.isWritableFile(atPath: options.app.path) else {
                    throw Error.appNotWritable(options.app)
                }
                let backup = try Command.backupBinaries(app: options.app)
                print("Backup: \(backup.path)")
                print("------ Patch ------")
                for binaryName in ["wechat.dylib", "main"] {
                    let report = try Command.patchBinary(
                        app: options.app, config: cfg, binaryName: binaryName, features: features, dryRun: false)
                    if report.patched + report.already + report.skipped > 0 {
                        print("\(binaryName): \(report.patched) patched, \(report.already) already")
                    }
                }
                if features == nil || features!.contains("autoupdate") {
                    try Command.blockAutoUpdate(app: options.app)
                }
                print("------ Resign ------")
                try await Command.resign(app: options.app, stripAppGroups: false)
                print("Done: \(options.app.path)")
                if open { try Command.run("/usr/bin/open", ["-n", options.app.path]) }
            } else {
                let destination = output ?? Tweak.defaultCloneURL(instance: instance)
                let identity = Tweak.cloneIdentity(instance: instance)
                try await Tweak.executeCloneAndPatch(
                    source: options.app,
                    destination: destination,
                    bundleID: identity.bundleID,
                    displayName: identity.displayName,
                    config: cfg,
                    features: features,
                    dryRun: options.dryRun,
                    force: options.force,
                    open: open
                )
            }
        }
    }
}

// MARK: - multi

extension Tweak {
    struct Multi: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Create N patched clones (instances 1…N)")
        @OptionGroup var options: Tweak.Options

        @Option(name: .long, help: "How many clones to create")
        var count: Int = 2

        mutating func run() async throws {
            guard count > 0 else { throw Error.invalidInstance(count) }
            let cfg = try await Tweak.matchedConfig(app: options.app, options: options)
            let features = Config.parseFeatureSet(options.features)
            for n in 1...count {
                let destination = Tweak.defaultCloneURL(instance: n)
                let identity = Tweak.cloneIdentity(instance: n)
                print("── Instance \(n): \(destination.path) ──")
                try await Tweak.executeCloneAndPatch(
                    source: options.app,
                    destination: destination,
                    bundleID: identity.bundleID,
                    displayName: identity.displayName,
                    config: cfg,
                    features: features,
                    dryRun: options.dryRun,
                    force: options.force,
                    open: false
                )
            }
        }
    }
}

// MARK: - restore

extension Tweak {
    struct Restore: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Restore an --in-place patch, or delete a clone")
        @OptionGroup var options: Tweak.Options

        @Flag(name: .long, help: "Restore from the latest .WeChatTweakNext-backup-* next to --app")
        var inPlace = false

        @Option(name: .long, help: "Instance number to delete: 0 = WeChat (Tweaked).app, N = WeChat (Tweaked N).app")
        var instance: Int = 0

        @Option(
            name: .long,
            help: "Explicit clone path to delete",
            transform: { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
        )
        var output: URL?

        mutating func run() async throws {
            if inPlace {
                let parent = options.app.deletingLastPathComponent()
                let backups = try FileManager.default.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)
                    .filter { $0.lastPathComponent.hasPrefix(".WeChatTweakNext-backup-") }
                    .sorted { $0.lastPathComponent > $1.lastPathComponent }
                guard let latest = backups.first else { throw Error.backupNotFound(parent) }
                print("Restoring from \(latest.path)")
                try await Command.restoreFromBackup(app: options.app, backup: latest)
                print("Restored.")
            } else {
                guard instance >= 0 else { throw Error.invalidInstance(instance) }
                let dest = output ?? Tweak.defaultCloneURL(instance: instance)
                try FileManager.default.removeItem(at: dest)
                print("Deleted \(dest.path)")
            }
        }
    }
}

// MARK: - root

struct Tweak: AsyncParsableCommand {
    enum Error: LocalizedError {
        case invalidInstance(Int)
        case unsupportedVersion(build: String)
        case backupNotFound(URL)
        case appNotWritable(URL)

        var errorDescription: String? {
            switch self {
            case let .invalidInstance(n):
                return "Invalid instance/count value: \(n)"
            case let .unsupportedVersion(b):
                return "Unsupported WeChat build \(b) — run `wechattweak versions`"
            case let .backupNotFound(dir):
                return "No .WeChatTweakNext-backup-* found in \(dir.path)"
            case let .appNotWritable(url):
                return "\(url.path) is not writable; use clone mode (default) or re-run with sudo"
            }
        }
    }

    static let configuration = CommandConfiguration(
        commandName: "wechattweak",
        abstract: "Clone-first WeChat tweaker for 4.2.x & 3.x: anti-revoke, multi-instance, block auto-update.",
        version: "0.1.0",
        subcommands: [Versions.self, Inspect.self, Patch.self, Multi.self, Restore.self]
    )

    mutating func run() async throws { print(Tweak.helpMessage()) }
}

Task {
    await Tweak.main()
    Darwin.exit(EXIT_SUCCESS)
}
Dispatch.dispatchMain()
