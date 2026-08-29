# VoxAI

VoxAI is a voice-first AI assistant for iPhone — talk to it hands-free with wake-word activation, get spoken replies with streaming TTS, and bring your own API key for the LLM provider of your choice.

## Features

- **Voice loop** — wake-word listening, speech recognition, silence detection, and spoken playback
- **Multi-provider LLM** — pluggable clients for OpenAI, Anthropic, DeepSeek, and GLM; add any provider + API key in settings
- **Secure key storage** — API keys kept in the iOS Keychain, never in plain files
- **Streaming TTS** — replies start speaking as they generate, with live waveform and audio visualization
- **Assistant characters** — switch personas and voices
- **Conversations** — full chat history, tool-call rendering, and confirm-before-send mode
- **Deep links** — `voxai://` URL scheme for quick navigation

## Tech Stack

SwiftUI · Swift · iOS 17+ · XcodeGen · AVFoundation · Speech · XCTest

## Getting Started

```bash
xcodegen generate
xcodebuild -project VoxAI.xcodeproj -scheme VoxAI \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Open the generated `VoxAI.xcodeproj` in Xcode and run the VoxAI scheme on an iOS 17+ simulator. A mock LLM provider is included, so no API key is needed for local testing.
