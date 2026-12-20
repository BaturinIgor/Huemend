//
//  Sound.swift
//  Licensed sounds (Kenney CC0, OpenGameArt CC BY, see Audio/CREDITS.txt). Played off the main thread,
//  merge pops rise in pitch with the combo (Balatro-style "rising pitch" lesson from Reelborn).
//

import AVFoundation

enum Sfx: String, CaseIterable {
    case click = "sfx_click", coin = "sfx_coin", fanfare = "sfx_fanfare", pop = "sfx_merge_pop", pack = "sfx_pack_open"
    case sparkle = "sfx_sparkle", stamp = "sfx_stamp", thud = "sfx_thud", tick = "sfx_tick", win = "sfx_win"
    case fail = "sfx_fail", reveal = "sfx_dig_reveal", crumble = "sfx_dig_crumble", flip = "sfx_card_flip", hop = "sfx_board_hop"
}

enum Sound {
    private static let queue = DispatchQueue(label: "sound", qos: .userInitiated)
    private static var engine: AVAudioEngine?
    private static var buffers: [Sfx: AVAudioPCMBuffer] = [:]
    private static var players: [AVAudioPlayerNode] = []
    private static var pitches: [AVAudioUnitTimePitch] = []
    private static var next = 0
    private static var stingNext = 0
    private static var music: AVAudioPlayer?
    static var sfxOn: Bool { !UserDefaults.standard.bool(forKey: "opt.sfxOff") }
    static var musicOn: Bool { !UserDefaults.standard.bool(forKey: "opt.musicOff") }

    static func start() {
        queue.async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
            let e = AVAudioEngine()
            var format: AVAudioFormat?
            for s in Sfx.allCases {
                guard let url = Bundle.main.url(forResource: s.rawValue, withExtension: "caf", subdirectory: "Audio"),
                      let file = try? AVAudioFile(forReading: url),
                      let buf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))
                else { continue }
                try? file.read(into: buf)
                if format == nil { format = file.processingFormat }
                if buf.format == format { buffers[s] = buf }
            }
            guard let format else { return }
            for _ in 0..<10 {
                let p = AVAudioPlayerNode(), t = AVAudioUnitTimePitch()
                e.attach(p); e.attach(t)
                e.connect(p, to: t, format: format)
                e.connect(t, to: e.mainMixerNode, format: format)
                players.append(p); pitches.append(t)
            }
            do { try e.start(); engine = e } catch { print("[Sound] engine: \(error)") }
            NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { n in
                guard let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                      AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
                queue.async { try? AVAudioSession.sharedInstance().setActive(true); try? engine?.start() }
                DispatchQueue.main.async { music?.play() }
            }
            DispatchQueue.main.async { playMusic() }
        }
    }

    /// pitch in semitones (combo steps raise it).
    static func play(_ s: Sfx, pitch: Float = 0, volume: Float = 1) {
        guard sfxOn else { return }
        queue.async {
            guard let engine, let buf = buffers[s], !players.isEmpty else { return }
            // after a call / Siri / route change the engine stops: start it again on demand
            if !engine.isRunning {
                try? AVAudioSession.sharedInstance().setActive(true)
                do { try engine.start() } catch { return }
            }
            // r5: voices 0-1 are kept for stings, so a burst of ticks can't cut a fanfare short
            let sting = s == .fanfare || s == .win
            let i: Int
            if sting { i = stingNext % 2; stingNext += 1 } else { i = 2 + next % (players.count - 2); next += 1 }
            let p = players[i]
            // a little detune on the pops so a merge streak never sounds like a machine gun
            let detune: Float = s == .pop ? Float.random(in: -0.4...0.4) : 0
            pitches[i].pitch = (pitch + detune) * 100
            p.stop()
            p.volume = volume
            p.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
            p.play()
            if sting { DispatchQueue.main.async { duck(seconds: s == .fanfare ? 2.6 : 1.4) } }
        }
    }

    /// Music dips under a sting, then comes back (r5 sound review: "no ducking").
    private static var duckUntil = Date.distantPast
    static func duck(seconds: TimeInterval) {
        guard let m = music, event == nil else { return }
        let until = Date().addingTimeInterval(seconds)
        if until > duckUntil { duckUntil = until }
        m.setVolume(0.15, fadeDuration: 0.15)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            guard Date() >= duckUntil, event == nil else { return }
            music?.setVolume(0.35, fadeDuration: 0.5)
        }
    }

    /// Three loops rotate by location so the valley doesn't play one 90 s tune for weeks.
    private static let tracks = ["music_main", "music_golden", "music_event_board"]
    static func setLocation(_ index: Int) {
        let t = tracks[((index % tracks.count) + tracks.count) % tracks.count]
        guard t != mainTrack else { return }
        mainTrack = t
        if music?.isPlaying == true { stopMusic(); playMusic() }
    }
    private static var mainTrack = "music_main"

    static func playMusic() {
        guard musicOn else { music?.stop(); return }
        if music?.isPlaying == true { return }
        let track = mainTrack
        queue.async {
            guard let url = Bundle.main.url(forResource: track, withExtension: "m4a", subdirectory: "Audio"),
                  let m = try? AVAudioPlayer(contentsOf: url) else { return }
            m.numberOfLoops = -1
            m.volume = 0.35
            m.play()
            DispatchQueue.main.async { music = m }
        }
    }

    static func stopMusic() { music?.stop(); music = nil }

    private static var event: AVAudioPlayer?
    /// Rainbow Frenzy: the event track over a quieter main theme for `seconds`, then back.
    static func playEventMusic(seconds: TimeInterval) {
        guard musicOn, event == nil else { return }
        queue.async {
            guard let url = Bundle.main.url(forResource: "music_event_merge", withExtension: "m4a", subdirectory: "Audio"),
                  let e = try? AVAudioPlayer(contentsOf: url) else { return }
            e.numberOfLoops = -1
            e.volume = 0
            e.play()
            e.setVolume(0.45, fadeDuration: 0.6)
            DispatchQueue.main.async {
                event = e
                music?.setVolume(0.08, fadeDuration: 0.6)
                DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
                    event?.setVolume(0, fadeDuration: 0.8)
                    music?.setVolume(0.35, fadeDuration: 0.8)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { event?.stop(); event = nil }
                }
            }
        }
    }
}
