// Auto-generated from config.json by scripts/sync-config.sh — do not edit by hand.
enum EmbeddedConfig {
    static let json: String = #"""
[
  {
    "build": "270692",
    "shortVersion": "4.2.1",
    "displayVersion": "4.2.1.100",
    "dylibSHA256": "1e9224f77921873f96ccc8559972a76bd31974a7f94831b23c0cf473eecb4f36",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "4254110",
            "expected": "60060034",
            "patchOffset": 0,
            "replacement": "33000014"
          }
        ]
      },
      {
        "id": "x86-revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "x86_64",
            "addr": "49cba56",
            "expected": "7475",
            "patchOffset": 0,
            "replacement": "EB75"
          }
        ]
      }
    ]
  },
  {
    "build": "270691",
    "shortVersion": "4.2.1",
    "displayVersion": "4.2.1.99",
    "dylibSHA256": "b999a22672acb4dd8125a19c6e77671474d50acfb261a13a4fe27df38c551988",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "4253d90",
            "expected": "60060034",
            "patchOffset": 0,
            "replacement": "33000014"
          }
        ]
      }
    ]
  },
  {
    "build": "270690",
    "shortVersion": "4.2.1",
    "displayVersion": "4.2.1.98",
    "dylibSHA256": "fecebaaae486983710a2cad82be4c2dd8505f2f29c992c12b75805ef036b4f44",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "424e710",
            "expected": "60060034",
            "patchOffset": 0,
            "replacement": "33000014"
          }
        ]
      }
    ]
  },
  {
    "build": "270627",
    "shortVersion": "4.2.1",
    "displayVersion": "4.2.1.35",
    "dylibSHA256": "b570a5e8036ee03720cea62708edaec292ebf981b7a4ccd4aad840199c2d54d3",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "4132258",
            "expected": "60A20691D7F7F2976006003460420091",
            "patchOffset": 8,
            "replacement": "33000014"
          },
          {
            "arch": "x86_64",
            "addr": "4888fdc",
            "expected": "4C89E7E81C24C4FF84C07475488D7B10",
            "patchOffset": 10,
            "replacement": "EB75"
          }
        ]
      },
      {
        "id": "startUpdater",
        "feature": "autoupdate",
        "name": "禁自动更新·startUpdater",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1f74a8",
            "expected": "F85FBCA9F65701A9F44F02A9FD7B03A9",
            "patchOffset": 0,
            "replacement": "C0035FD6"
          },
          {
            "arch": "x86_64",
            "addr": "22cef0",
            "expected": "554889E54157415641554154534881EC",
            "patchOffset": 0,
            "replacement": "C3"
          }
        ]
      },
      {
        "id": "initSparkleConfigIfNeeded",
        "feature": "autoupdate",
        "name": "禁自动更新·initSparkleConfig",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1f8330",
            "expected": "FFC306D1FC6F15A9FA6716A9F85F17A9",
            "patchOffset": 0,
            "replacement": "C0035FD6"
          },
          {
            "arch": "x86_64",
            "addr": "22e200",
            "expected": "554889E54157415641554154534881EC",
            "patchOffset": 0,
            "replacement": "C3"
          }
        ]
      },
      {
        "id": "checkForUpdates",
        "feature": "autoupdate",
        "name": "禁自动更新·checkForUpdates",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1f86f8",
            "expected": "FFC305D1FC6F14A9F44F15A9FD7B16A9",
            "patchOffset": 0,
            "replacement": "C0035FD6"
          },
          {
            "arch": "x86_64",
            "addr": "22e640",
            "expected": "554889E54156534881EC500100004889",
            "patchOffset": 0,
            "replacement": "C3"
          }
        ]
      },
      {
        "id": "startBackgroundUpdatesCheck",
        "feature": "autoupdate",
        "name": "禁自动更新·backgroundCheck",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1f885c",
            "expected": "FF4301D1F44F03A9FD7B04A9FD030191",
            "patchOffset": 0,
            "replacement": "C0035FD6"
          },
          {
            "arch": "x86_64",
            "addr": "22e7f0",
            "expected": "554889E54156534883EC3089D34989FE",
            "patchOffset": 0,
            "replacement": "C3"
          }
        ]
      },
      {
        "id": "enableAutoUpdate",
        "feature": "autoupdate",
        "name": "禁自动更新·enableAutoUpdate",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1f8a64",
            "expected": "F657BDA9F44F01A9FD7B02A9FD830091",
            "patchOffset": 0,
            "replacement": "C0035FD6"
          },
          {
            "arch": "x86_64",
            "addr": "22ea50",
            "expected": "554889E5415741564155415453504189",
            "patchOffset": 0,
            "replacement": "C3"
          }
        ]
      }
    ]
  },
  {
    "build": "270604",
    "shortVersion": "4.2.1",
    "displayVersion": "4.2.1",
    "dylibSHA256": "99bc904a37bd49f01f09a3086d8eb62185ebaaa8147721239fb00f555c2d0e51",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "防撤回",
        "binary": "wechat.dylib",
        "entries": [
          {
            "arch": "arm64",
            "addr": "4139260",
            "expected": "60060034",
            "patchOffset": 0,
            "replacement": "33000014"
          }
        ]
      }
    ]
  },
  {
    "build": "31927",
    "shortVersion": "legacy",
    "displayVersion": "31927",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "revoke",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "103dba3d0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startUpdater",
        "feature": "autoupdate",
        "name": "startUpdater",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ea41c",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startBackgroundUpdatesCheck",
        "feature": "autoupdate",
        "name": "startBackgroundUpdatesCheck",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ed3b4",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "checkForUpdates",
        "feature": "autoupdate",
        "name": "checkForUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ecf9c",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "enableAutoUpdate",
        "feature": "autoupdate",
        "name": "enableAutoUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ed920",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "automaticallyDownloadsUpdates",
        "feature": "autoupdate",
        "name": "automaticallyDownloadsUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f6ee8",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "canCheckForUpdate",
        "feature": "autoupdate",
        "name": "canCheckForUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f6ef8",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "multiInstance",
        "feature": "multiInstance",
        "name": "multiInstance",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e1c10",
            "expected": null,
            "patchOffset": 0,
            "replacement": "20008052C0035FD6"
          }
        ]
      }
    ]
  },
  {
    "build": "32281",
    "shortVersion": "legacy",
    "displayVersion": "32281",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "revoke",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "103db33e0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startUpdater",
        "feature": "autoupdate",
        "name": "startUpdater",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e9ed0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startBackgroundUpdatesCheck",
        "feature": "autoupdate",
        "name": "startBackgroundUpdatesCheck",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ecb10",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "checkForUpdates",
        "feature": "autoupdate",
        "name": "checkForUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ec73c",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "enableAutoUpdate",
        "feature": "autoupdate",
        "name": "enableAutoUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ecfc0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "automaticallyDownloadsUpdates",
        "feature": "autoupdate",
        "name": "automaticallyDownloadsUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f59e0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "canCheckForUpdate",
        "feature": "autoupdate",
        "name": "canCheckForUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f59e0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "multiInstance",
        "feature": "multiInstance",
        "name": "multiInstance",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e1a74",
            "expected": null,
            "patchOffset": 0,
            "replacement": "20008052C0035FD6"
          }
        ]
      }
    ]
  },
  {
    "build": "32288",
    "shortVersion": "legacy",
    "displayVersion": "32288",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "revoke",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "103db34c0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startUpdater",
        "feature": "autoupdate",
        "name": "startUpdater",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e9ed0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "startBackgroundUpdatesCheck",
        "feature": "autoupdate",
        "name": "startBackgroundUpdatesCheck",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ecb10",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "checkForUpdates",
        "feature": "autoupdate",
        "name": "checkForUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ec73c",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "enableAutoUpdate",
        "feature": "autoupdate",
        "name": "enableAutoUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001ecfc0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "automaticallyDownloadsUpdates",
        "feature": "autoupdate",
        "name": "automaticallyDownloadsUpdates",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f59e0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "canCheckForUpdate",
        "feature": "autoupdate",
        "name": "canCheckForUpdate",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001f59e0",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "multiInstance",
        "feature": "multiInstance",
        "name": "multiInstance",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e1a74",
            "expected": null,
            "patchOffset": 0,
            "replacement": "20008052C0035FD6"
          }
        ]
      }
    ]
  },
  {
    "build": "31960",
    "shortVersion": "legacy",
    "displayVersion": "31960",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "revoke",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "10408a408",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "multiInstance",
        "feature": "multiInstance",
        "name": "multiInstance",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001e4a38",
            "expected": null,
            "patchOffset": 0,
            "replacement": "20008052C0035FD6"
          }
        ]
      }
    ]
  },
  {
    "build": "34371",
    "shortVersion": "legacy",
    "displayVersion": "34371",
    "targets": [
      {
        "id": "revoke",
        "feature": "revoke",
        "name": "revoke",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "103e7cd2c",
            "expected": null,
            "patchOffset": 0,
            "replacement": "00008052C0035FD6"
          }
        ]
      },
      {
        "id": "multiInstance",
        "feature": "multiInstance",
        "name": "multiInstance",
        "binary": "main",
        "entries": [
          {
            "arch": "arm64",
            "addr": "1001b82c4",
            "expected": null,
            "patchOffset": 0,
            "replacement": "20008052C0035FD6"
          }
        ]
      }
    ]
  }
]

"""#
}
