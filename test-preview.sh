#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
cat Language.swift >build/PreviewTest.swift
sed '/^@MainActor/,$d' Preview.swift >>build/PreviewTest.swift
cat >>build/PreviewTest.swift <<'SWIFT'
let sample = """
{"title":"Teste","duration":3661,"formats":[
{"height":1080,"vcodec":"avc1","acodec":"none","filesize":8000000},
{"height":1080,"vcodec":"none","acodec":"none"},
{"height":720,"acodec":"aac","filesize_approx":6000000},
{"height":2160,"has_drm":true},
{"vcodec":"none","acodec":"aac","filesize":2000000}
]}
"""
let parsed = try JSONDecoder().decode(MediaInfo.self,from:Data(sample.utf8))
precondition(parsed.heights == [1080,720])
precondition(parsed.time == "1:01:01")
precondition(parsed.estimate(height:0,format:"MP4") == MediaInfo.readable(10000000))
precondition(parsed.estimate(height:720,format:"MP4") == MediaInfo.readable(6000000))
precondition(parsed.audioSize("Opus") != nil)
let empty = try JSONDecoder().decode(MediaInfo.self,from:Data(#"{"title":"Sample"}"#.utf8))
precondition(empty.heights.isEmpty && empty.estimate(height:0,format:"MP4") == nil)
for file in CommandLine.arguments.dropFirst() {
    let media = try JSONDecoder().decode(MediaInfo.self,from:Data(contentsOf:URL(fileURLWithPath:file)))
    print(media.title,media.time,media.heights,media.estimate(height:0,format:"MP4") ?? "-")
}
print("OK preview")
SWIFT
swift build/PreviewTest.swift "$@"
