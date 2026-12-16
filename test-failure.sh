#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
cat Language.swift > build/FailureTest.swift
sed -n '/^struct Options {/,/^}/p' Fluxo.swift >> build/FailureTest.swift
sed -n '/^struct DownloadFailure:/,/^}/p' Failure.swift >> build/FailureTest.swift
cat >> build/FailureTest.swift <<'SWIFT'
let cases = [
    "Unsupported URL":"Link não compatível",
    "HTTP Error 404":"Conteúdo indisponível",
    "HTTP Error 429":"Limite de solicitações",
    "Requested format is not available":"Formato indisponível",
    "This video is private":"Conteúdo privado",
    "Sign in to confirm":"O site exige login",
    "DRM protected":"Conteúdo protegido",
    "Unable to connect":"Falha de conexão",
    "Permission denied":"Sem acesso à pasta",
    "No space left on device":"Espaço insuficiente",
    "Postprocessing: conversion failed":"Falha na conversão",
    "Unknown":"Não foi possível baixar"
]
var options = Options(link:"https://example.org/private?token=secret")
options.audio = true
options.folder = URL(fileURLWithPath:"/private/secret")
for (message,title) in cases {
    let result = DownloadFailure(message+" /private/secret", options:options, completed:2, status:1)
    precondition(result.title == title)
    precondition(!result.diagnostic.contains("secret") && result.diagnostic.contains("MP3"))
    precondition(result.guidance.contains("2"))
}
print("OK: \(cases.count) diagnósticos")
SWIFT
swift build/FailureTest.swift
