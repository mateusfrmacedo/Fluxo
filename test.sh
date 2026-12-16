#!/bin/bash
set -eu
cd "$(dirname "$0")"
bin="$PWD/build/disk/Fluxo.app/Contents/Helpers"
mkdir -p build/test
ffmpeg -loglevel error -y -f lavfi -i testsrc2=s=320x180 -f lavfi -i sine -t 2 -c:v mpeg4 -c:a aac build/test/sample.mp4
python3 -m http.server 18758 --bind 127.0.0.1 --directory build/test &
server=$!
trap 'kill "$server"' EXIT
echo 'import Foundation' > build/Test.swift
sed -n '/^struct Options {/,/^}/p' Fluxo.swift >>build/Test.swift
cat >>build/Test.swift <<'SWIFT'
let bin = CommandLine.arguments[1]
for link in ["https://youtube.com/playlist?list=PL123", "https://youtu.be/abc?list=PL123", "https://music.youtube.com/watch?v=a&list=PL123"] {
    var options = Options(link: link)
    precondition(options.playlist && options.arguments(bin).contains("--yes-playlist"))
    options.singleOnly = true
    precondition(!options.playlist && options.arguments(bin).contains("--no-playlist"))
}
for link in ["https://youtube.com/watch?v=a", "https://notyoutube.com/?list=abc", "https://youtube.com/?list="] {
    precondition(!Options(link: link).playlist)
}
print("OK playlists")
for format in ["MOV","AVI","Opus","MP4","MP3","WebM","M4A","MKV","FLAC","WAV"] {
    var o = Options()
    o.link = "http://127.0.0.1:18758/sample.mp4"
    o.folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    o.audio = ["Opus","MP3","M4A","FLAC","WAV"].contains(format)
    o.audioFormat = format
    o.videoFormat = format
    o.height = 720
    let p = Process()
    p.executableURL = URL(fileURLWithPath:bin + "/yt-dlp")
    p.arguments = o.arguments(bin)
    try p.run()
    p.waitUntilExit()
    precondition(p.terminationStatus == 0)
    let files = try FileManager.default.contentsOfDirectory(at:o.folder,includingPropertiesForKeys:nil)
    guard let file = files.first(where: { $0.pathExtension == format.lowercased() }) else { exit(1) }
    let probe = Process(), pipe = Pipe()
    probe.executableURL = URL(fileURLWithPath:bin + "/ffprobe")
    probe.arguments = ["-v","error","-show_entries","stream=codec_type","-of","csv=p=0",file.path]
    probe.standardOutput = pipe
    try probe.run()
    probe.waitUntilExit()
    let tracks = String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
    precondition(tracks.contains("audio") && tracks.contains("video") != o.audio)
    try FileManager.default.removeItem(at:o.folder)
    print("OK",format)
}
SWIFT
swift build/Test.swift "$bin"
