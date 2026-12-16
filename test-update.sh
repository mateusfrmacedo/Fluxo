#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
sed '/^@MainActor/,$d' Settings.swift >build/TestRelease.swift
cat >>build/TestRelease.swift <<'SWIFT'
@main struct Test {
    static func main() async throws {
        precondition(Release(tag_name:"v1.10.0",assets:[]).newer(than:"1.9.0"))
        precondition(!Release(tag_name:"v1.5.0",assets:[]).newer(than:"1.5.0"))
        precondition(!Release(tag_name:"v1.5.0",assets:[]).newer(than:"1.6.0"))
        precondition(!Release(tag_name:"v1.6.0-beta",assets:[]).newer(than:"1.5.0"))
        let release = try await Release.latest()
        print("GitHub:", release.version)
        if CommandLine.arguments.contains("--download") {
            let file = try await release.verifiedInstaller()
            print("SHA-256 OK")
            try FileManager.default.removeItem(at:file)
        }
    }
}
SWIFT
swiftc -parse-as-library build/TestRelease.swift -o build/TestRelease
build/TestRelease "$@"
