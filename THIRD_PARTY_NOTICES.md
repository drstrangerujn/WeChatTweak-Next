# Third-party notices

## WeChatTweak (sunnyyoung)

The SwiftPM CLI skeleton, Mach-O segment-walking approach, and legacy 3.x
build entries (`31927`, `32281`, `32288`, `31960`, `34371`) are derived from
<https://github.com/sunnyyoung/WeChatTweak> (AGPL-3.0). Legacy entries retain
their original blind-write behavior (`expected: null`).

## WCRefine-For-Mac (plumblossom26)

The 4.2.x anti-revoke patch offsets and SHA-256 build locks for builds
`270604`, `270627`, `270690`, `270691`, and `270692` reference
<https://github.com/plumblossom26/WCRefine-For-Mac> (MIT). The clone-first
installation strategy (`ditto` preserving extended attributes, rewritten
`CFBundleIdentifier`, and entitlement-preserving ad-hoc re-signing) also
follows WCRefine-For-Mac.
