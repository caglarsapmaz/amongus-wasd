// AmongUs WASD — keyboard (WASD) controls for the iPad version of Among Us on Apple Silicon Macs.
// Copyright (c) 2026 Çağlar Sapmaz. Released under the MIT License (see LICENSE).
// Among Us is a trademark of Innersloth LLC; this project is not affiliated with or endorsed by Innersloth.
//
// AmongUs WASD — Mac'teki iPad sürümü Among Us için klavye → dokunma dönüştürücü.
// Touch modunda: karakterin etrafında basılı tutar (oyun, basılan yöne yürütür).
// Joystick modunda: sol alttaki joystick'e basıp basılan yöne sürükler.
// Mod, oyunun settings.amogus dosyasındaki touchConfig değerinden otomatik algılanır
// ya da pencereden elle seçilir. Sadece Among Us öndeyken çalışır.

import AppKit
import ApplicationServices
import Combine
import SwiftUI

let kGameBundle = "com.innersloth.amongus"
let kMagic: Int64 = 0x5741_5344  // kendi ürettiğimiz olayları tanımak için işaret

let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/AmongUsWASD.log")
func dlog(_ msg: String) {
    let line = "\(Date()) \(msg)\n"
    if let h = try? FileHandle(forWritingTo: logURL) {
        h.seekToEndOfFile()
        h.write(line.data(using: .utf8)!)
        try? h.close()
    } else {
        try? line.write(to: logURL, atomically: true, encoding: .utf8)
    }
}

// Fiziksel tuş kodları (klavye düzeninden bağımsız; Türkçe Q'da da aynı yer)
enum Key {
    static let a: Int64 = 0, s: Int64 = 1, d: Int64 = 2, f: Int64 = 3
    static let q: Int64 = 12, w: Int64 = 13, e: Int64 = 14, r: Int64 = 15
    static let v: Int64 = 9, m: Int64 = 46, tab: Int64 = 48, space: Int64 = 49, esc: Int64 = 53
    static let left: Int64 = 123, right: Int64 = 124, down: Int64 = 125, up: Int64 = 126
}

let moveKeys: Set<Int64> = [Key.w, Key.a, Key.s, Key.d, Key.up, Key.down, Key.left, Key.right]
let actionKeys: [Int64: String] = [
    Key.e: "use", Key.space: "use", Key.r: "report", Key.q: "kill", Key.f: "sabotage", Key.v: "vent", Key.m: "map",
]

/// Penceredeki tuş kapaklarının yanması için: ok tuşları WASD kapaklarını yakar.
func litCode(_ code: Int64) -> Int64? {
    switch code {
    case Key.up: return Key.w
    case Key.left: return Key.a
    case Key.down: return Key.s
    case Key.right: return Key.d
    case Key.w, Key.a, Key.s, Key.d, Key.e, Key.r, Key.q, Key.f, Key.v, Key.m, Key.tab, Key.space: return code
    default: return nil
    }
}

/// Tuş kapağı yazısından tuş kodu ("W", "Tab", geçerli dildeki Boşluk…).
func keyCode(forLabel label: String) -> Int64? {
    switch label.uppercased() {
    case "W": return Key.w
    case "A": return Key.a
    case "S": return Key.s
    case "D": return Key.d
    case "E": return Key.e
    case "R": return Key.r
    case "Q": return Key.q
    case "F": return Key.f
    case "V": return Key.v
    case "M": return Key.m
    case "TAB": return Key.tab
    default: return label == T(.spaceKey) ? Key.space : nil
    }
}

enum Mode: String, CaseIterable, Identifiable {
    case auto, touch, joystick
    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: return T(.modeAuto)
        case .touch: return "Touch"
        case .joystick: return "Joystick"
        }
    }
}

struct Spot: Identifiable {
    let id: String
    let titleKey: S
    let keys: String  // "{space}" geçerli dildeki Boşluk tuşu adına çevrilir
    let def: CGPoint  // oyun alanına göre oran (0–1)
    var title: String { T(titleKey) }
    var keyLabel: String { keys.replacingOccurrences(of: "{space}", with: T(.spaceKey)) }
}

// Varsayılanlar oyunun kendi HUD'unda ölçüldü (4:3 alan); farklı kalırsa "Ayarla" ile düzeltilebilir.
let buttonSpots: [Spot] = [
    Spot(id: "use", titleKey: .spotUse, keys: "E / {space}", def: CGPoint(x: 0.90, y: 0.895)),
    Spot(id: "report", titleKey: .spotReport, keys: "R", def: CGPoint(x: 0.775, y: 0.895)),
    Spot(id: "kill", titleKey: .spotKill, keys: "Q", def: CGPoint(x: 0.90, y: 0.73)),
    Spot(id: "sabotage", titleKey: .spotSabotage, keys: "F", def: CGPoint(x: 0.65, y: 0.895)),
    Spot(id: "vent", titleKey: .spotVent, keys: "V", def: CGPoint(x: 0.775, y: 0.73)),
    Spot(id: "map", titleKey: .spotMap, keys: "M", def: CGPoint(x: 0.947, y: 0.085)),
]
let joystickDefault = CGPoint(x: 0.109, y: 0.855)

// MARK: - Model (arayüz ile motorun paylaştığı durum)

final class Model: ObservableObject {
    static let shared = Model()
    private let d = UserDefaults.standard

    @Published var mode: Mode { didSet { d.set(mode.rawValue, forKey: "v2.mode") } }
    @Published var touchDistance: Double { didSet { d.set(touchDistance, forKey: "v2.touchDistance") } }
    @Published var joyDistance: Double { didSet { d.set(joyDistance, forKey: "v2.joyDistance") } }
    @Published var noCursor: Bool { didSet { d.set(noCursor, forKey: "v2.noCursor") } }
    @Published var lang: Lang { didSet { currentLang = lang; d.set(lang.rawValue, forKey: "v2.lang") } }
    @Published var enabled = true
    /// Şu an basılı tutulan (penceredeki kapakları yanan) tuşlar.
    @Published var litKeys: Set<Int64> = []
    func setLit(_ code: Int64, _ down: Bool) {
        guard let c = litCode(code) else { return }
        if down { if !litKeys.contains(c) { litKeys.insert(c) } } else if litKeys.contains(c) { litKeys.remove(c) }
    }
    @Published var trusted = false
    @Published var gameRunning = false
    @Published var gameFront = false
    @Published var detected: Mode?
    @Published var detectNote = S.noteNotYet.rawValue  // S anahtarı; arayüzde çevrilir
    @Published var calibrating: String?
    @Published var spotsVersion = 0

    init() {
        mode = Mode(rawValue: d.string(forKey: "v2.mode") ?? "") ?? .auto
        let t = d.double(forKey: "v2.touchDistance")
        touchDistance = t > 0 ? t : 0.22
        let j = d.double(forKey: "v2.joyDistance")
        joyDistance = j > 0 ? j : 0.08
        noCursor = d.bool(forKey: "v2.noCursor")
        lang = Lang(rawValue: d.string(forKey: "v2.lang") ?? "") ?? Lang.systemDefault
        currentLang = lang
        showGuide = !d.bool(forKey: "v2.guideSeen")   // ilk açılışta rehberi kendiliğinden göster
    }

    /// Kullanım rehberi açık mı (sağ üstteki "?" düğmesi, Yardım menüsü ya da ilk açılış).
    @Published var showGuide = false
    func closeGuide() {
        showGuide = false
        d.set(true, forKey: "v2.guideSeen")
    }

    var effectiveMode: Mode { mode == .auto ? (detected ?? .touch) : mode }

    func point(_ id: String) -> CGPoint {
        if let a = d.array(forKey: "v2.spot.\(id)") as? [Double], a.count == 2 { return CGPoint(x: a[0], y: a[1]) }
        if id == "joystick" { return joystickDefault }
        return buttonSpots.first { $0.id == id }?.def ?? CGPoint(x: 0.5, y: 0.5)
    }
    func setPoint(_ id: String, _ p: CGPoint) {
        d.set([Double(p.x), Double(p.y)], forKey: "v2.spot.\(id)")
        spotsVersion += 1
    }
    func isCustom(_ id: String) -> Bool { d.array(forKey: "v2.spot.\(id)") != nil }
    func resetPoints() {
        for id in ["joystick"] + buttonSpots.map(\.id) { d.removeObject(forKey: "v2.spot.\(id)") }
        spotsVersion += 1
    }
}

// MARK: - Motor (tuşları dinler, dokunma üretir)

final class Engine {
    static let shared = Engine()
    let m = Model.shared

    var tap: CFMachPort?
    var walkTimer: Timer?
    var statusTimer: Timer?
    var held = Set<Int64>()
    var pressed = false  // oyuna "parmak" basılı mı
    var busy = false     // buton tıklaması sürüyor
    var stepping = true  // joystick modunda parmak hedefe kademeli kayar
    var cur = CGPoint.zero
    var center = CGPoint.zero
    var radius: CGFloat = 0
    var savedCursor = CGPoint.zero
    var swallowNextUp = false
    var gamePid: pid_t = 0
    var onCalibrated: (() -> Void)?

    var settingsURL: URL?
    var searchedContainer = false
    var tickCount = 0
    var lastRaw = ""

    // Oyun penceresi
    func isGame(_ app: NSRunningApplication?) -> Bool {
        guard let app else { return false }
        return app.bundleIdentifier == kGameBundle || (app.localizedName ?? "").contains("Among Us")
    }
    func gameIsFront() -> Bool { isGame(NSWorkspace.shared.frontmostApplication) }

    /// Oyunun çizim alanı (başlık çubuğu hariç), CGEvent koordinatlarında.
    func contentRect() -> CGRect? {
        guard let app = NSWorkspace.shared.frontmostApplication, isGame(app),
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return nil }
        gamePid = app.processIdentifier
        var best: CGRect?
        for w in list {
            guard (w[kCGWindowOwnerPID as String] as? pid_t) == gamePid,
                  (w[kCGWindowLayer as String] as? Int) == 0,
                  let bd = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: bd), r.width > 200, r.height > 200 else { continue }
            if best == nil || r.width * r.height > best!.width * best!.height { best = r }
        }
        guard let r = best else { return nil }
        let fullScreen = NSScreen.screens.contains {
            abs($0.frame.width - r.width) < 2 && r.height >= $0.frame.height - 40
        }
        if fullScreen { return r }
        let bar: CGFloat = 28
        return CGRect(x: r.minX, y: r.minY + bar, width: r.width, height: r.height - bar)
    }
    /// Oyunun arayüzü (joystick, butonlar) ekranın ortasındaki 4:3'lük bir alana yerleşir ve yükseklikle
    /// ölçeklenir; tam ekranda iki yandaki fazla genişlik yalnızca oyun dünyasını gösterir.
    /// (Ölçüldü: 1512×949 tam ekranda joystick ortası x≈262, "Kullan" x≈1262; pencere modunda oranlar aynı.)
    /// Bu yüzden noktalar o ortadaki 4:3 alana göre saklanır. Pencere modu zaten 4:3 olduğundan oran aynen kalır.
    static let refAspect: CGFloat = 4.0 / 3.0
    func absolute(_ id: String, in r: CGRect) -> CGPoint {
        let p = m.point(id)
        let y = r.minY + p.y * r.height
        let refW = r.height * Engine.refAspect
        guard refW < r.width - 1 else { return CGPoint(x: r.minX + p.x * r.width, y: y) }
        return CGPoint(x: r.midX + (p.x - 0.5) * refW, y: y)
    }
    /// `absolute`'un tersi: ekrandaki tıklamayı saklanacak orana çevirir (kalibrasyon).
    func normalized(_ loc: CGPoint, in r: CGRect) -> CGPoint {
        let y = (loc.y - r.minY) / r.height
        let refW = r.height * Engine.refAspect
        guard refW < r.width - 1 else { return CGPoint(x: (loc.x - r.minX) / r.width, y: y) }
        return CGPoint(x: 0.5 + (loc.x - r.midX) / refW, y: y)
    }

    // Olay üretme
    func post(_ type: CGEventType, _ p: CGPoint) {
        guard let ev = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: p, mouseButton: .left)
        else { return }
        ev.setIntegerValueField(.eventSourceUserData, value: kMagic)
        if type != .leftMouseDragged { ev.setIntegerValueField(.mouseEventClickState, value: 1) }
        if m.noCursor && gamePid != 0 {
            ev.postToPid(gamePid)
        } else {
            ev.post(tap: .cghidEventTap)
        }
    }
    func mouseLocation() -> CGPoint { CGEvent(source: nil)?.location ?? .zero }
    func restoreCursor() {
        guard !m.noCursor else { return }
        CGWarpMouseCursorPosition(savedCursor)
        CGAssociateMouseAndMouseCursorPosition(1)
    }

    // Yürüme
    func direction() -> CGVector {
        var dx: CGFloat = 0, dy: CGFloat = 0
        if held.contains(Key.w) || held.contains(Key.up) { dy -= 1 }
        if held.contains(Key.s) || held.contains(Key.down) { dy += 1 }
        if held.contains(Key.a) || held.contains(Key.left) { dx -= 1 }
        if held.contains(Key.d) || held.contains(Key.right) { dx += 1 }
        let len = (dx * dx + dy * dy).squareRoot()
        return len == 0 ? CGVector(dx: 0, dy: 0) : CGVector(dx: dx / len, dy: dy / len)
    }
    func isZero(_ v: CGVector) -> Bool { v.dx == 0 && v.dy == 0 }

    func updateMovement() {
        if busy { return }
        let v = direction()
        if isZero(v) {
            if pressed { release(restore: true) }
        } else if !pressed {
            startPress(saveCursor: true)
        }
    }

    func startPress(saveCursor: Bool) {
        guard let r = contentRect() else {
            dlog("oyun penceresi bulunamadı")
            return
        }
        let v = direction()
        let mode = m.effectiveMode
        if mode == .joystick {
            center = absolute("joystick", in: r)
            radius = r.height * CGFloat(m.joyDistance)
            stepping = true
            cur = center
        } else {
            // Touch: karakter ekranın ortasında; basılı tutulan yere doğru yürür.
            center = CGPoint(x: r.midX, y: r.midY)
            radius = r.height * CGFloat(m.touchDistance)
            stepping = false
            cur = CGPoint(x: center.x + v.dx * radius, y: center.y + v.dy * radius)
        }
        if saveCursor { savedCursor = mouseLocation() }
        post(.leftMouseDown, cur)
        pressed = true
        dlog("bas: mod=\(mode.rawValue) alan=\(r) merkez=\(center) yarıçap=\(Int(radius)) imleçsiz=\(m.noCursor)")
        if walkTimer == nil {
            let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
            RunLoop.main.add(t, forMode: .common)
            walkTimer = t
        }
    }

    func tick() {
        guard pressed, !busy else { return }
        let v = direction()
        if isZero(v) { release(restore: true); return }
        let target = CGPoint(x: center.x + v.dx * radius, y: center.y + v.dy * radius)
        if stepping {
            let dx = target.x - cur.x, dy = target.y - cur.y
            let dist = (dx * dx + dy * dy).squareRoot()
            let step = max(radius * 0.35, 1)
            cur = dist > step ? CGPoint(x: cur.x + dx / dist * step, y: cur.y + dy / dist * step) : target
        } else {
            cur = target
        }
        post(.leftMouseDragged, cur)
    }

    func release(restore: Bool) {
        if pressed { post(.leftMouseUp, cur) }
        pressed = false
        walkTimer?.invalidate()
        walkTimer = nil
        if restore { restoreCursor() }
    }

    func releaseAll() {
        held.removeAll()
        if !m.litKeys.isEmpty { m.litKeys.removeAll() }
        if pressed { release(restore: true) }
    }

    // Butonlar
    func tapButton(_ id: String) {
        guard !busy, let r = contentRect() else { return }
        let p = absolute(id, in: r)
        dlog("dokun: \(id) nokta=(\(Int(p.x)), \(Int(p.y))) alan=\(r)")
        if pressed {
            post(.leftMouseUp, cur)
            pressed = false
        } else {
            savedCursor = mouseLocation()
        }
        busy = true
        post(.leftMouseDown, p)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            self.post(.leftMouseUp, p)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                self.busy = false
                if !self.isZero(self.direction()) {
                    self.startPress(saveCursor: false)
                } else {
                    self.walkTimer?.invalidate()
                    self.walkTimer = nil
                    self.restoreCursor()
                }
            }
        }
    }

    // Kalibrasyon
    func beginCalibration(_ id: String) {
        releaseAll()
        m.calibrating = id
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: kGameBundle).first {
            app.activate()
        } else {
            openGame()
        }
    }
    func cancelCalibration() { m.calibrating = nil }

    // Olay dinleyici
    func hasModifier(_ f: CGEventFlags) -> Bool {
        f.contains(.maskCommand) || f.contains(.maskControl) || f.contains(.maskAlternate)
    }
    func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
            // Dinleyici kapalıyken tuş bırakılışı kaçmış olabilir.
            if !held.isEmpty || pressed { releaseAll() }
            return pass
        }
        if event.getIntegerValueField(.eventSourceUserData) == kMagic { return pass }

        switch type {
        case .keyDown, .keyUp:
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            let down = type == .keyDown
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            guard gameIsFront() else {
                if !held.isEmpty || pressed { releaseAll() }
                return pass
            }
            if !isRepeat { m.setLit(code, down) }
            if m.calibrating != nil, code == Key.esc {
                if down { cancelCalibration() }
                return nil
            }
            // Yürüme tuşunun bırakılışı ⌘/⌥/⌃ basılıyken de işlenir, yoksa tuş takılı kalır.
            if !down && held.contains(code) {
                held.remove(code)
                updateMovement()
                return nil
            }
            if hasModifier(event.flags) { return pass }
            if code == Key.tab {
                if down && !isRepeat { setEnabled(!m.enabled) }
                return nil
            }
            guard m.enabled else { return pass }
            if moveKeys.contains(code) {
                if down { if !isRepeat { held.insert(code) } } else { held.remove(code) }
                updateMovement()
                return nil
            }
            if let id = actionKeys[code] {
                if down && !isRepeat { tapButton(id) }
                return nil
            }
            return pass

        case .flagsChanged:
            // ⌘/⌥/⌃ basılınca (ör. ⌘+Tab) parmağı hemen kaldır, fare serbest kalsın.
            if hasModifier(event.flags), !held.isEmpty || pressed { releaseAll() }
            return pass

        case .leftMouseDown:
            if let id = m.calibrating, let r = contentRect(), r.contains(event.location) {
                let loc = event.location
                m.setPoint(id, normalized(loc, in: r))
                dlog("ayarlandı: \(id) -> \(m.point(id))")
                swallowNextUp = true
                m.calibrating = nil
                NSSound(named: "Glass")?.play()
                DispatchQueue.main.async { self.onCalibrated?() }
                return nil
            }
            return pressed ? nil : pass
        case .leftMouseUp:
            if swallowNextUp { swallowNextUp = false; return nil }
            return pressed ? nil : pass
        case .mouseMoved, .leftMouseDragged:
            return pressed ? nil : pass  // yürürken gerçek fare parmağı oynatmasın
        default:
            return pass
        }
    }

    func setEnabled(_ on: Bool) {
        m.enabled = on
        if !on { releaseAll() }
        NSSound(named: on ? "Tink" : "Pop")?.play()
    }

    @discardableResult
    func installTap() -> Bool {
        if tap != nil { return true }
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .leftMouseUp, .mouseMoved, .leftMouseDragged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << CGEventMask($1.rawValue)) }
        let callback: CGEventTapCallBack = { _, type, event, _ in
            Engine.shared.handle(type, event)
        }
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                        eventsOfInterest: mask, callback: callback, userInfo: nil) else { return false }
        tap = t
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        dlog("event tap kuruldu")
        return true
    }

    // Oyunun kendi ayarından modu okuma (settings.amogus → touchConfig)
    func detectGameSettings() {
        let base = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/\(kGameBundle)/Data")
        var data: Data?
        if let u = settingsURL { data = try? Data(contentsOf: u) }
        if data == nil {
            for rel in ["Documents/settings.amogus", "Library/Application Support/settings.amogus",
                        "Library/settings.amogus", "Library/Preferences/settings.amogus"] {
                let u = base.appendingPathComponent(rel)
                if let d = try? Data(contentsOf: u) { settingsURL = u; data = d; break }
            }
        }
        if data == nil && !searchedContainer {
            searchedContainer = true
            if let en = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) {
                for case let u as URL in en {
                    if en.level > 5 { en.skipDescendants(); continue }
                    if u.lastPathComponent == "settings.amogus", let d = try? Data(contentsOf: u) {
                        settingsURL = u; data = d; break
                    }
                }
            }
        }
        guard let data else {
            setDetected(nil, note: S.noteUnreadable.rawValue)
            return
        }
        let text = String(decoding: data, as: UTF8.self)
        guard let range = text.range(of: #""touchConfig"\s*:\s*-?\d+"#, options: .regularExpression),
              let num = Int(text[range].split(separator: ":").last!.trimmingCharacters(in: .whitespaces))
        else {
            setDetected(nil, note: S.noteNoMode.rawValue)
            return
        }
        let raw = "touchConfig=\(num)"
        if raw != lastRaw { lastRaw = raw; dlog("oyun ayarı: \(raw) (\(settingsURL?.path ?? "-"))") }
        // Oyundaki ControlTypes sırası: VirtualJoystick (0), ScreenJoystick = dokunmatik (1)
        setDetected(num == 0 ? .joystick : .touch, note: "")
    }
    func setDetected(_ mode: Mode?, note: String) {
        if m.detected != mode { m.detected = mode }
        if m.detectNote != note { m.detectNote = note }
    }

    // Durum takibi
    func start() {
        m.trusted = AXIsProcessTrusted()
        if let n = (try? logURL.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, n > 1_000_000 {
            try? FileManager.default.removeItem(at: logURL)
        }
        dlog("başladı, erişilebilirlik izni=\(m.trusted)")
        if !m.trusted { requestPermission(openSettings: false) }
        installTapIfPossible()
        detectGameSettings()
        statusTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.statusTick() }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self else { return }
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if self.isGame(app) { self.detectGameSettings() } else { self.releaseAll() }
        }
    }
    func installTapIfPossible() {
        if tap == nil && AXIsProcessTrusted() { installTap() }
    }
    func statusTick() {
        tickCount += 1
        let trusted = AXIsProcessTrusted()
        if m.trusted != trusted { m.trusted = trusted }
        if !trusted, let t = tap {
            // İzin kaldırılınca dinleyici ölür; silinmezse izin geri verildiğinde yenisi kurulmaz.
            CFMachPortInvalidate(t)
            tap = nil
            releaseAll()
            dlog("izin kaldırıldı, dinleyici kapatıldı")
        }
        installTapIfPossible()
        let running = !NSRunningApplication.runningApplications(withBundleIdentifier: kGameBundle).isEmpty
        if m.gameRunning != running { m.gameRunning = running }
        let front = gameIsFront()
        if m.gameFront != front { m.gameFront = front }
        if tickCount % 6 == 0 && running { detectGameSettings() }
    }
    func requestPermission(openSettings: Bool = true) {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        if openSettings,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
    func openGame() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: kGameBundle) {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        }
    }
}

// MARK: - Arayüz

// Tasarım: koyu uzay zemini, kalın mürekkep çizgili "chunky" Among Us paneli.
// Ölçüler tasarım HTML'inden birebir (CSS px = SwiftUI pt).

let kRoundFont = "Arial Rounded MT Bold"
func roundFont(_ size: CGFloat) -> Font { .custom(kRoundFont, size: size) }

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: alpha)
    }
}

enum Pal {
    static let ink = Color(hex: 0x0b0d12)
    static let space = Color(hex: 0x10141f)
    static let titlebar = Color(hex: 0x1b1f29)
    static let panel = Color(hex: 0x252c3d)
    static let ring = Color(hex: 0x3c4560)
    static let text = Color(hex: 0xf4f6fa)
    static let muted = Color(hex: 0xa3adc4)
    static let dim = Color(hex: 0x9ca6bc)
    static let em = Color(hex: 0xdfe5f1)
    static let red = Color(hex: 0xc51111), redDk = Color(hex: 0x7a0838)
    static let visor = Color(hex: 0x8fdcf2), visorDk = Color(hex: 0x4c93b3)
    static let green = Color(hex: 0x38d35f), greenDk = Color(hex: 0x1d8a3a)
    static let orange = Color(hex: 0xff9f1c), orangeDk = Color(hex: 0xb8650b)
    static let yellow = Color(hex: 0xf5d93a)
    static let btn = Color(hex: 0x56607a), btnDk = Color(hex: 0x363d50)
    static let key = Color(hex: 0xeef1f6), keySide = Color(hex: 0xa7b0c3)
    static let knobDk = Color(hex: 0xc9cfdb)
    static let dash = Color(hex: 0x3b4459), rule = Color(hex: 0x1a1f2c)
    static let well = Color(hex: 0x141924)
    static let defBadge = Color(hex: 0x3a4258), defBadgeText = Color(hex: 0xc3cadb)
}

/// CSS'teki "border: Npx ink + inset 0 -Npx koyu + 0 Npx ink drop" kutusunun karşılığı.
/// Kenarlık çerçevenin içine çizilir (box-sizing: border-box gibi).
struct ChunkyBox: View {
    var fill: Color
    var radius: CGFloat
    var border: CGFloat = 3
    var inset: CGSize = .zero          // içteki koyu bant (dolguyu bu kadar kaydırır)
    var insetColor: Color = .clear
    var drops: [CGFloat] = []          // altta ink gölge(ler)
    var dropColors: [Color] = []
    var ring: Color?                   // inset 0 0 0 2px halkası
    var body: some View {
        let outer = RoundedRectangle(cornerRadius: radius, style: .circular)
        let inner = RoundedRectangle(cornerRadius: max(radius - border, 0), style: .circular)
        ZStack {
            ForEach(Array(drops.indices.reversed()), id: \.self) { i in
                outer.fill(i < dropColors.count ? dropColors[i] : Pal.ink).offset(y: drops[i])
            }
            outer.fill(Pal.ink)
            ZStack {
                insetColor
                inner.fill(fill).offset(inset)
            }
            .clipShape(inner)
            .padding(border)
            if let ring {
                inner.strokeBorder(ring, lineWidth: 2).padding(border)
            }
        }
    }
}

/// Kalın mürekkep konturlu yazı (-webkit-text-stroke: 4px ink; paint-order: stroke fill).
struct Chunk: View {
    let text: String
    var size: CGFloat
    var color: Color = .white
    var stroke: CGFloat = 2
    init(_ text: String, size: CGFloat, color: Color = .white, stroke: CGFloat = 2) {
        self.text = text
        self.size = size
        self.color = color
        self.stroke = stroke
    }
    var body: some View {
        let base = Text(text).font(roundFont(size)).tracking(0.3)
        ZStack {
            ForEach(0..<16, id: \.self) { i in
                let a = Double(i) * .pi / 8
                base.foregroundColor(Pal.ink).offset(x: stroke * cos(a), y: stroke * sin(a))
            }
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) * .pi / 4 + .pi / 8
                base.foregroundColor(Pal.ink).offset(x: stroke * 0.55 * cos(a), y: stroke * 0.55 * sin(a))
            }
            base.foregroundColor(color)
        }
        .fixedSize()
    }
}

struct PressDown: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.offset(y: configuration.isPressed ? 2 : 0)
    }
}

/// Fare üstündeyken: hafif yükselme + el imleci. `hover` değerini görünüm kendi rengi için kullanır.
struct HoverLift: ViewModifier {
    @Binding var hover: Bool
    func body(content: Content) -> some View {
        content
            .offset(y: hover ? -1.5 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: hover)
            .onHover { inside in
                hover = inside
                if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
    }
}
extension View {
    func hoverLift(_ hover: Binding<Bool>) -> some View { modifier(HoverLift(hover: hover)) }
}

/// Gri düğmeler üstüne gelince vizör mavisi olur; renkli olanlar biraz parlar.
func hoverFill(_ fill: Color, _ dark: Color, _ hover: Bool) -> (Color, Color, Double) {
    guard hover else { return (fill, dark, 0) }
    if fill == Pal.btn { return (Pal.visor, Pal.visorDk, 0) }
    return (fill, dark, 0.07)
}

struct ChunkyButton: View {
    let title: String
    var fill: Color = Pal.btn
    var dark: Color = Pal.btnDk
    var height: CGFloat = 34
    var radius: CGFloat = 11
    var size: CGFloat = 14
    var fullWidth = false
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        let (f, dk, glow) = hoverFill(fill, dark, hover)
        Button(action: action) {
            Chunk(title, size: size)
                .padding(.horizontal, fullWidth ? 0 : 18)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .frame(height: height)
                .background(ChunkyBox(fill: f, radius: radius, inset: CGSize(width: 0, height: -4),
                                      insetColor: dk, drops: [3]).brightness(glow))
                .contentShape(Rectangle())
                .animation(.easeOut(duration: 0.12), value: hover)
        }
        .buttonStyle(PressDown())
        .hoverLift($hover)
    }
}

struct Badge: View {
    let text: String
    var fill: Color
    var textColor: Color
    var body: some View {
        Text(text)
            .font(roundFont(11)).tracking(0.4)
            .foregroundColor(textColor)
            .lineLimit(1)
            .fixedSize()
            .padding(.vertical, 7).padding(.horizontal, 10)
            .background(ChunkyBox(fill: fill, radius: 7, border: 2))
    }
    static func position(custom: Bool) -> Badge {
        custom ? Badge(text: T(.badgeSet), fill: Pal.green, textColor: Pal.ink)
            : Badge(text: T(.badgeDefault), fill: Pal.defBadge, textColor: Pal.defBadgeText)
    }
    static var waiting: Badge { Badge(text: T(.badgeClick), fill: Pal.orange, textColor: Pal.ink) }
}

struct KeyCap: View {
    @ObservedObject var m = Model.shared
    let text: String
    var mini = false
    var body: some View {
        let lit = keyCode(forLabel: text).map { m.litKeys.contains($0) } ?? false
        let depth: CGFloat = mini ? 2 : 3
        Text(text)
            .font(roundFont(mini ? 11 : 14))
            .foregroundColor(Pal.ink)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, mini ? 0 : 12)
            .frame(minWidth: mini ? 22 : 32)
            .frame(width: mini ? 22 : nil, height: mini ? 22 : 32)
            .background(ChunkyBox(fill: lit ? Pal.visor : Pal.key, radius: mini ? 6 : 9, border: mini ? 2 : 3,
                                  drops: lit ? [1, 2] : (mini ? [2, 3] : [3, 5]),
                                  dropColors: [lit ? Pal.visorDk : Pal.keySide, Pal.ink]))
            .shadow(color: lit ? Pal.visor.opacity(0.55) : .clear, radius: lit ? 8 : 0)
            .offset(y: lit ? depth : 0)   // basılınca aşağı iner
            .animation(.easeOut(duration: 0.07), value: lit)
    }
}

/// "E / Space" → [E] / [Space]
struct KeyGroup: View {
    let keys: String
    var body: some View {
        let parts = keys.components(separatedBy: " / ")
        HStack(spacing: 5) {
            ForEach(parts.indices, id: \.self) { i in
                if i > 0 { Text("/").font(roundFont(12)).foregroundColor(Pal.dim) }
                KeyCap(text: parts[i])
            }
        }
    }
}

struct HLine: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        return p
    }
}

struct DashedRule: View {
    var body: some View {
        HLine().stroke(Pal.dash, style: StrokeStyle(lineWidth: 2, dash: [4, 2])).frame(height: 2)
    }
}

struct SolidRule: View {
    var body: some View { Rectangle().fill(Pal.rule).frame(height: 2) }
}

/// Üstü yuvarlak, altı düz dikdörtgen (macOS 13'te UnevenRoundedRectangle yok).
struct TopRounded: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        let rad = min(radius, r.width / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + rad))
        p.addArc(center: CGPoint(x: r.minX + rad, y: r.minY + rad), radius: rad,
                 startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: r.maxX - rad, y: r.minY))
        p.addArc(center: CGPoint(x: r.maxX - rad, y: r.minY + rad), radius: rad,
                 startAngle: .degrees(270), endAngle: .degrees(360), clockwise: false)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// -45° sarı/siyah ikaz şeridi (9pt sarı, 9pt siyah).
struct HazardStripes: Shape {
    func path(in r: CGRect) -> Path {
        let period = 18 * 2.0.squareRoot()
        let w = period / 2
        let h = r.height
        var p = Path()
        var x = r.minX - h - period
        while x < r.maxX + period {
            p.move(to: CGPoint(x: x, y: r.maxY))
            p.addLine(to: CGPoint(x: x + w, y: r.maxY))
            p.addLine(to: CGPoint(x: x + w + h, y: r.minY))
            p.addLine(to: CGPoint(x: x + h, y: r.minY))
            p.closeSubpath()
            x += period
        }
        return p
    }
}

struct HazardBand: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            Pal.ink
            HazardStripes().fill(Pal.yellow)
            Pal.ink.frame(height: 3)
        }
        .frame(height: 12)
        .clipShape(TopRounded(radius: 15))
    }
}

struct Panel<Content: View>: View {
    let title: String
    var tag: String?
    var hazard = false
    let content: Content
    init(_ title: String, tag: String? = nil, hazard: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.tag = tag
        self.hazard = hazard
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Chunk(title, size: 19)
                Spacer(minLength: 0)
                if let tag {
                    Text(tag)
                        .font(roundFont(11)).tracking(0.6)
                        .foregroundColor(Pal.ink)
                        .padding(.vertical, 6).padding(.horizontal, 12)
                        .background(ChunkyBox(fill: Pal.yellow, radius: 8, border: 2))
                }
            }
            .padding(.bottom, 12)
            content
        }
        .padding(EdgeInsets(top: (hazard ? 26 : 16) + 3, leading: 21, bottom: 21, trailing: 21))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ChunkyBox(fill: Pal.panel, radius: 18, drops: [5], ring: Pal.ring))
        .overlay(alignment: .top) {
            if hazard { HazardBand().padding(.horizontal, 3).padding(.top, 3) }
        }
    }
}

/// Uygulama ikonuyla aynı çizim: kırmızı kare + açık mavi vizör.
struct CrewIcon: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            ChunkyBox(fill: Pal.red, radius: 18, inset: CGSize(width: 0, height: -6), insetColor: Pal.redDk, drops: [4])
            ChunkyBox(fill: Pal.visor, radius: 13, inset: CGSize(width: -4, height: -4), insetColor: Pal.visorDk)
                .frame(width: 40, height: 24)
                .offset(x: 18, y: 20)
            RoundedRectangle(cornerRadius: 3, style: .circular).fill(Color.white)
                .frame(width: 15, height: 6)
                .offset(x: 27, y: 26)
        }
        .frame(width: 64, height: 64, alignment: .topLeading)
    }
}

struct MasterSwitch: View {
    let on: Bool
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        VStack(spacing: 8) {
            Button(action: action) {
                ChunkyBox(fill: on ? Pal.green : Pal.red, radius: 22,
                          inset: CGSize(width: 0, height: -5), insetColor: on ? Pal.greenDk : Pal.redDk, drops: [4])
                    .frame(width: 104, height: 44)
                    .overlay(alignment: on ? .topTrailing : .topLeading) {
                        ChunkyBox(fill: .white, radius: 16, inset: CGSize(width: 0, height: -4), insetColor: Pal.knobDk)
                            .frame(width: 32, height: 32)
                            .padding(on ? .trailing : .leading, 7)
                            .padding(.top, 6)
                    }
                    .overlay(alignment: on ? .topLeading : .topTrailing) {
                        Chunk(on ? T(.on) : T(.off), size: on ? 15 : 12.5)
                            .padding(on ? .leading : .trailing, on ? 15 : 11)
                            .padding(.top, on ? 13 : 14)
                    }
                    .contentShape(Rectangle())
                    .brightness(hover ? 0.06 : 0)
                    .animation(.spring(response: 0.28, dampingFraction: 0.72), value: on)
            }
            .buttonStyle(PressDown())
            .hoverLift($hover)
            .help(T(.toggleHelp))
            Text(on ? T(.tabToOff) : T(.tabToOn))
                .font(roundFont(11)).tracking(0.8)
                .foregroundColor(Pal.muted)
        }
    }
}

struct LED: View {
    let ok: Bool
    var body: some View {
        let c = ok ? Pal.green : Pal.orange
        Circle().fill(Pal.ink)
            .frame(width: 20, height: 20)
            .background(Circle().fill(c.opacity(0.18)).frame(width: 28, height: 28))
            .overlay(Circle().fill(c).padding(3))
            .overlay(alignment: .topLeading) {
                Capsule().fill(Color.white.opacity(0.85)).frame(width: 5, height: 4).offset(x: 6, y: 5)
            }
    }
}

struct StatusRow: View {
    let ok: Bool
    let title: String
    let detail: String
    var buttonTitle: String?
    var action: (() -> Void)?
    var body: some View {
        HStack(spacing: 13) {
            LED(ok: ok)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(roundFont(15)).foregroundColor(.white)
                Text(detail).font(.system(size: 13)).foregroundColor(Pal.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if let buttonTitle, let action {
                ChunkyButton(title: buttonTitle, fill: Pal.visor, dark: Pal.visorDk, action: action)
            }
        }
        .padding(.vertical, 9)
    }
}

struct ModeSegments: View {
    @ObservedObject var m = Model.shared
    var body: some View {
        HStack(spacing: 8) {
            ForEach(Mode.allCases) { mode in
                let on = m.mode == mode
                ChunkyButton(title: mode.title, fill: on ? Pal.visor : Pal.btn, dark: on ? Pal.visorDk : Pal.btnDk,
                             height: 40, radius: 12, size: 15, fullWidth: true) { m.mode = mode }
            }
        }
    }
}

struct ChunkySlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var body: some View {
        GeometryReader { g in
            let inner = max(g.size.width - 6, 1)
            let f = CGFloat(min(max((value - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1))
            ZStack(alignment: .topLeading) {
                ChunkyBox(fill: Pal.well, radius: 13).frame(width: g.size.width, height: 24)
                ZStack(alignment: .topLeading) {
                    ZStack(alignment: .bottom) {
                        Pal.green
                        // 24pt'de bir 2pt koyu çizgi
                        Path { p in
                            var x: CGFloat = 22
                            while x < inner {
                                p.addRect(CGRect(x: x, y: 0, width: 2, height: 18))
                                x += 24
                            }
                        }
                        .fill(Color.black.opacity(0.18))
                        Pal.greenDk.frame(height: 4)
                    }
                    .frame(width: inner * f, height: 18)
                    .clipped()
                }
                .frame(width: inner, height: 18, alignment: .leading)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .circular))
                .offset(x: 3, y: 3)
            }
            .frame(width: g.size.width, height: 24, alignment: .topLeading)
            .overlay(alignment: .topLeading) {
                ChunkyBox(fill: .white, radius: 10, inset: CGSize(width: 0, height: -4), insetColor: Pal.knobDk)
                    .frame(width: 30, height: 34)
                    .offset(x: 3 + inner * f - 15, y: -5)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                let p = min(max((v.location.x - 3) / inner, 0), 1)
                value = range.lowerBound + Double(p) * (range.upperBound - range.lowerBound)
            })
        }
        .frame(height: 24)
    }
}

struct JoystickCenterRow: View {
    @ObservedObject var m = Model.shared
    var body: some View {
        let _ = m.spotsVersion
        let cal = m.calibrating == "joystick"
        HStack(spacing: 14) {
            VStack(spacing: 4) {
                KeyCap(text: "W", mini: true)
                HStack(spacing: 3) {
                    KeyCap(text: "A", mini: true)
                    KeyCap(text: "S", mini: true)
                    KeyCap(text: "D", mini: true)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(T(.joystickCenter)).font(roundFont(14)).foregroundColor(.white)
                    .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                if cal { Badge.waiting } else { Badge.position(custom: m.isCustom("joystick")) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if cal {
                ChunkyButton(title: T(.cancel), fill: Pal.red, dark: Pal.redDk) { Engine.shared.cancelCalibration() }
            } else {
                ChunkyButton(title: T(.set)) { Engine.shared.beginCalibration("joystick") }
            }
        }
    }
}

struct SpotRow: View {
    @ObservedObject var m = Model.shared
    let spot: Spot
    var body: some View {
        let _ = m.spotsVersion
        let cal = m.calibrating == spot.id
        HStack(spacing: 8) {
            KeyGroup(keys: spot.keyLabel).frame(width: 118, alignment: .leading)
            Text(spot.title).font(roundFont(15)).foregroundColor(.white)
                .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            if cal {
                Badge.waiting
                ChunkyButton(title: T(.cancel), fill: Pal.red, dark: Pal.redDk) { Engine.shared.cancelCalibration() }
            } else {
                Badge.position(custom: m.isCustom(spot.id))
                ChunkyButton(title: T(.set)) { Engine.shared.beginCalibration(spot.id) }
            }
        }
        .padding(.vertical, 10)
        .rowHighlight(hover: hover, lit: spot.keyLabel.components(separatedBy: " / ")
            .compactMap { keyCode(forLabel: $0) }.contains { m.litKeys.contains($0) })
        .onHover { hover = $0 }
    }
    @State private var hover = false
}

extension View {
    /// Satırın arkasında hafif bir zemin: fare üstündeyken beyaz, tuşu basılıyken mavi.
    func rowHighlight(hover: Bool, lit: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(lit ? Pal.visor.opacity(0.13) : Color.white.opacity(hover ? 0.045 : 0))
                .padding(.horizontal, -10)
                .animation(.easeOut(duration: 0.12), value: hover)
                .animation(.easeOut(duration: 0.08), value: lit)
        )
    }
}

struct FixedKeyRow: View {
    @ObservedObject var m = Model.shared
    @State private var hover = false
    let keys: [String]
    let title: String
    var detail: String?
    var body: some View {
        content
            .rowHighlight(hover: hover, lit: keys.compactMap { keyCode(forLabel: $0) }.contains { m.litKeys.contains($0) })
            .onHover { hover = $0 }
    }
    var content: some View {
        HStack(spacing: 16) {
            HStack(spacing: 5) { ForEach(keys, id: \.self) { KeyCap(text: $0) } }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(roundFont(15)).foregroundColor(.white)
                if let detail { Text(detail).font(.system(size: 12)).foregroundColor(Pal.muted) }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }
}

struct ResetIcon: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 16
        var p = Path()
        p.addArc(center: CGPoint(x: 8 * s, y: 8 * s), radius: 5.5 * s,
                 startAngle: .degrees(180), endAngle: .degrees(-132), clockwise: true)
        p.move(to: CGPoint(x: 2.5 * s, y: 2.5 * s))
        p.addLine(to: CGPoint(x: 2.5 * s, y: 5.5 * s))
        p.addLine(to: CGPoint(x: 5.5 * s, y: 5.5 * s))
        return p.offsetBy(dx: r.minX, dy: r.minY)
    }
}

struct StarField: View {
    // Tasarımdaki yıldızlar (pencere koordinatı; başlık çubuğu 32pt). x > 430 olanlar sağ kenara bağlı.
    static let stars: [(x: CGFloat, y: CGFloat, big: Bool)] = [
        (40, 60, false), (212, 44, true), (430, 72, false), (520, 48, false), (690, 120, true),
        (8, 310, false), (850, 330, false), (8, 560, true), (850, 600, false), (350, 124, false),
        (600, 96, false), (9, 760, false), (848, 780, true), (130, 118, false),
    ]
    var body: some View {
        GeometryReader { g in
            ForEach(Self.stars.indices, id: \.self) { i in
                let s = Self.stars[i]
                let d: CGFloat = s.big ? 3 : 2
                let x = s.x > 430 ? g.size.width - (860 - s.x) : s.x
                Circle().fill(Color.white.opacity(s.big ? 0.8 : 0.55))
                    .frame(width: d, height: d)
                    .position(x: x + d / 2, y: s.y - 32 + d / 2)
            }
        }
        .allowsHitTesting(false)
    }
}

struct MainContent: View {
    @ObservedObject var m = Model.shared
    /// Kaydırılan pencerede imza alttaki sabit şeride taşınır; snapshot'ta sayfanın sonunda kalır.
    var inlineFooter = true

    var modeHint: Text {
        let path = T(.controlsPath)
        switch m.mode {
        case .auto:
            if let d = m.detected {
                return rich(T(.modeDetected), ["mode": d.title], emphasize: ["mode"])
            }
            let note = T(S(rawValue: m.detectNote) ?? .noteUnreadable)
            return rich(T(.modeNotRead), ["note": note, "path": path], emphasize: ["path"])
        case .touch, .joystick:
            return rich(T(.modeManual), ["path": path, "mode": m.mode.title], emphasize: ["path"])
        }
    }

    var header: some View {
        HStack(spacing: 16) {
            CrewIcon()
            VStack(alignment: .leading, spacing: 8) {
                Chunk("AmongUs WASD", size: 30).frame(height: 30)
                Text(T(.subtitle)).font(.system(size: 14)).foregroundColor(Pal.muted)
            }
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                GuideButton()
                LangButton()
            }
            .padding(.trailing, 14).offset(y: -10)
            MasterSwitch(on: m.enabled) { Engine.shared.setEnabled(!m.enabled) }
        }
        .padding(.bottom, 20)
    }

    var statusPanel: some View {
        Panel(T(.status)) {
            VStack(spacing: 0) {
                StatusRow(ok: m.trusted, title: T(.permTitle),
                          detail: m.trusted ? T(.permOk) : T(.permNeeded),
                          buttonTitle: m.trusted ? nil : T(.permButton),
                          action: { Engine.shared.requestPermission() })
                DashedRule()
                StatusRow(ok: m.gameRunning, title: "Among Us",
                          detail: m.gameFront ? T(.gameFront)
                              : (m.gameRunning ? T(.gameRunning) : T(.gameClosed)),
                          buttonTitle: m.gameRunning ? nil : T(.openGame),
                          action: { Engine.shared.openGame() })
                DashedRule()
                StatusRow(ok: m.enabled, title: T(.kbTitle),
                          detail: m.enabled ? T(.kbOn) : T(.kbOff))
            }
        }
    }

    var modePanel: some View {
        let touch = m.effectiveMode == .touch
        let range = touch ? 0.08...0.40 : 0.03...0.16
        let value = touch ? m.touchDistance : m.joyDistance
        let pct = Int((min(max((value - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1) * 100).rounded())
        return Panel(T(.controlMode)) {
            ModeSegments()
            HStack(alignment: .top, spacing: 8) {
                Text("i").font(roundFont(11)).foregroundColor(Pal.muted)
                    .frame(width: 18, height: 18)
                    .overlay(Circle().strokeBorder(Pal.muted, lineWidth: 2))
                modeHint.font(.system(size: 12.5)).foregroundColor(Pal.muted)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 12).padding(.bottom, 16)
            HStack(alignment: .firstTextBaseline) {
                Text(touch ? T(.walkDistance) : T(.joyDistance)).font(roundFont(14)).foregroundColor(.white)
                Spacer()
                Text(percentText(pct)).font(roundFont(13)).foregroundColor(Pal.visor)
            }
            .padding(.bottom, 10)
            if touch {
                ChunkySlider(value: $m.touchDistance, range: 0.08...0.40)
            } else {
                ChunkySlider(value: $m.joyDistance, range: 0.03...0.16)
            }
            HStack {
                Text(T(.short))
                Spacer()
                Text(T(.long))
            }
            .font(.system(size: 11)).foregroundColor(Pal.dim)
            .padding(.top, 7)
            if !touch {
                JoystickCenterRow()
                    .padding(.top, 14)
                    .overlay(alignment: .top) { DashedRule() }
                    .padding(.top, 16)
            }
        }
    }

    var keysPanel: some View {
        Panel(T(.keys)) {
            VStack(spacing: 0) {
                ForEach(buttonSpots.indices, id: \.self) { i in
                    if i > 0 { DashedRule() }
                    SpotRow(spot: buttonSpots[i])
                }
                VStack(alignment: .leading, spacing: 0) {
                    SolidRule()
                    Text(T(.fixedKeys)).font(roundFont(11)).tracking(1).foregroundColor(Pal.dim)
                        .padding(.top, 12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
                FixedKeyRow(keys: ["W", "A", "S", "D"], title: T(.walk), detail: T(.walkDetail))
                DashedRule()
                FixedKeyRow(keys: ["Tab"], title: T(.toggleProgram))
                VStack(spacing: 0) {
                    SolidRule()
                    HStack(spacing: 12) {
                        Button { m.resetPoints() } label: {
                            HStack(spacing: 7) {
                                ResetIcon()
                                    .stroke(Pal.visor, style: StrokeStyle(lineWidth: 2.2 * 15 / 16, lineCap: .round, lineJoin: .round))
                                    .frame(width: 15, height: 15)
                                Text(T(.resetAll)).font(roundFont(13)).foregroundColor(Pal.visor)
                                    .fixedSize()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Spacer(minLength: 0)
                        Text(T(.setHint))
                            .font(.system(size: 11.5)).foregroundColor(Pal.dim)
                            .multilineTextAlignment(.trailing)
                            .lineSpacing(2)
                            .fixedSize()
                    }
                    .padding(.top, 14)
                }
                .padding(.top, 10)
            }
        }
    }

    var advancedPanel: some View {
        Panel(T(.advanced), tag: T(.experimental), hazard: true) {
            Button { m.noCursor.toggle() } label: {
                HStack(alignment: .top, spacing: 12) {
                    ChunkyBox(fill: m.noCursor ? Pal.green : Pal.well, radius: 8,
                              inset: m.noCursor ? CGSize(width: 0, height: -3) : .zero,
                              insetColor: Pal.greenDk, ring: m.noCursor ? nil : Pal.ring)
                        .frame(width: 26, height: 26)
                        .overlay {
                            if m.noCursor {
                                Image(systemName: "checkmark").font(.system(size: 12, weight: .black))
                                    .foregroundColor(Pal.ink).offset(y: -1)
                            }
                        }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(T(.noCursorTitle)).font(roundFont(14)).foregroundColor(.white)
                            .padding(.top, 3)
                        Text(T(.noCursorDetail))
                            .font(.system(size: 12.5)).foregroundColor(Pal.muted)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 5)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 18) {
                    statusPanel
                    modePanel
                }
                .frame(width: 330)
                VStack(spacing: 18) {
                    keysPanel
                    advancedPanel
                }
                .frame(maxWidth: .infinity)
            }
            if inlineFooter {
                VStack(spacing: 6) {
                    Text(T(.footerNote))
                        .font(.system(size: 12)).foregroundColor(Pal.dim)
                    Signature()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
            }
        }
        .id(m.lang)  // dil değişince bütün görünüm yeniden çizilsin
        .padding(EdgeInsets(top: 22, leading: 22, bottom: 16, trailing: 22))
        .foregroundColor(Pal.text)
    }
}

struct ContentView: View {
    @ObservedObject var m = Model.shared
    var scrolls = true
    var body: some View {
        Group {
            if scrolls {
                VStack(spacing: 0) {
                    ScrollView { MainContent(inlineFooter: false) }
                    FooterBar()
                }
            } else {
                MainContent()
            }
        }
        .overlay { if m.showGuide { GuideOverlay() } }
        .background(ZStack { Pal.space; StarField() })
        .environment(\.colorScheme, .dark)
        .frame(minWidth: 820, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity)
    }
}

/// Gizli hata ayıklama: `--snapshot <yol>` arayüzü PNG'ye çizer ve çıkar (olay dinleyicisine dokunmaz).
@MainActor func renderSnapshotIfRequested() {
    let args = CommandLine.arguments
    guard let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count else { return }
    let path = args[i + 1]
    let m = Model.shared
    // Yalnızca kalıcı olmayan durumlar; kalıcı ayarlar -v2.mode gibi argüman alanıyla verilebilir.
    if args.contains("--demo-bad") {
        m.trusted = false; m.gameRunning = false; m.gameFront = false; m.enabled = false
        m.detected = nil; m.detectNote = S.noteUnreadable.rawValue
        if let c = args.firstIndex(of: "--calibrating"), c + 1 < args.count { m.calibrating = args[c + 1] }
    } else {
        m.trusted = true; m.gameRunning = true; m.gameFront = false; m.enabled = true
        m.detected = .joystick
    }
    m.showGuide = args.contains("--guide")
    if args.contains("--lit") { m.litKeys = [Key.w, Key.d, Key.e] }   // README görseli: basılı tuşlar
    var width: CGFloat = 860
    if let w = args.firstIndex(of: "--width"), w + 1 < args.count, let v = Double(args[w + 1]) { width = v }
    let view = ContentView(scrolls: false).frame(width: width)
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let cg = r.cgImage else {
        FileHandle.standardError.write("snapshot: çizilemedi\n".data(using: .utf8)!)
        exit(1)
    }
    let rep = NSBitmapImageRep(cgImage: cg)
    do {
        try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
        print("snapshot: \(path) \(cg.width)x\(cg.height)")
        exit(0)
    } catch {
        FileHandle.standardError.write("snapshot: \(error)\n".data(using: .utf8)!)
        exit(1)
    }
}

// MARK: - Dil seçimi ve imza

let kAuthor = "Çağlar Sapmaz"
let kAuthorURL = "https://github.com/caglarsapmaz"

/// Şablondaki {ad} yer tutucularını doldurur; `emphasize` içindekiler vurgulu renkte çizilir.
func rich(_ template: String, _ subs: [String: String], emphasize: Set<String> = []) -> Text {
    var out = AttributedString()
    var rest = Substring(template)
    while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
        out.append(AttributedString(String(rest[..<open])))
        let name = String(rest[rest.index(after: open)..<close])
        var part = AttributedString(subs[name] ?? "")
        if emphasize.contains(name) { part.foregroundColor = Pal.em }
        out.append(part)
        rest = rest[rest.index(after: close)...]
    }
    out.append(AttributedString(String(rest)))
    return Text(out)
}

final class LangMenuTarget: NSObject {
    static let shared = LangMenuTarget()
    @objc func pick(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let l = Lang(rawValue: raw) { Model.shared.lang = l }
    }
}

struct LangButton: View {
    @ObservedObject var m = Model.shared
    @State private var hover = false
    var body: some View {
        let (f, dk, _) = hoverFill(Pal.btn, Pal.btnDk, hover)
        Button(action: showMenu) {
            HStack(spacing: 6) {
                Image(systemName: "globe").font(.system(size: 13, weight: .bold))
                Text(m.lang.code).font(roundFont(13)).fixedSize()
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .heavy))
            }
            .foregroundColor(hover ? Pal.ink : .white)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(ChunkyBox(fill: f, radius: 11, inset: CGSize(width: 0, height: -4),
                                  insetColor: dk, drops: [3]))
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.12), value: hover)
        }
        .buttonStyle(PressDown())
        .hoverLift($hover)
        .help(T(.language))
    }
    func showMenu() {
        let menu = NSMenu()
        for l in Lang.allCases {
            let it = NSMenuItem(title: l.nativeName, action: #selector(LangMenuTarget.pick(_:)), keyEquivalent: "")
            it.target = LangMenuTarget.shared
            it.representedObject = l.rawValue
            it.state = m.lang == l ? .on : .off
            menu.addItem(it)
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
}

/// Başlıktaki "Nasıl kullanılır?" düğmesi: kullanım rehberini açar (yazısı olsun ki fark edilsin).
struct GuideButton: View {
    @ObservedObject var m = Model.shared
    @State private var hover = false   // normalde dil düğmesiyle aynı gri, üstüne gelince vizör mavisi
    var body: some View {
        Button { m.showGuide = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.circle.fill").font(.system(size: 14, weight: .bold))
                Text(T(.guideHelp)).font(roundFont(13)).lineLimit(1).fixedSize()
            }
            .foregroundColor(hover ? Pal.ink : .white)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(ChunkyBox(fill: hover ? Pal.visor : Pal.btn, radius: 11,
                                  inset: CGSize(width: 0, height: -4),
                                  insetColor: hover ? Pal.visorDk : Pal.btnDk, drops: [3]))
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.12), value: hover)
        }
        .buttonStyle(PressDown())
        .hoverLift($hover)
        .help(T(.guideHelp))
    }
}

/// Pencerenin üstüne açılan 6 adımlık kullanım rehberi.
struct GuideOverlay: View {
    @ObservedObject var m = Model.shared
    @State private var closeHover = false
    let steps: [(icon: String, title: S, detail: S)] = [
        ("hand.raised.fill", .g1t, .g1d),
        ("gearshape.fill", .g2t, .g2d),
        ("gamecontroller.fill", .g3t, .g3d),
        ("keyboard.fill", .g4t, .g4d),
        ("scope", .g5t, .g5d),
        ("bubble.left.fill", .g6t, .g6d),
    ]
    var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, st in
                if i > 0 { DashedRule() }
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        ChunkyBox(fill: i % 2 == 0 ? Pal.red : Pal.visor, radius: 17,
                                  inset: CGSize(width: 0, height: -4),
                                  insetColor: i % 2 == 0 ? Pal.redDk : Pal.visorDk)
                        Chunk("\(i + 1)", size: 16)
                    }
                    .frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 7) {
                            Image(systemName: st.icon).font(.system(size: 12, weight: .bold))
                                .foregroundColor(Pal.visor)
                            Text(T(st.title)).font(roundFont(15)).foregroundColor(.white)
                        }
                        Text(T(st.detail))
                            .font(.system(size: 12.5)).foregroundColor(Pal.muted)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 11)
            }
        }
    }
    var body: some View {
        ZStack {
            Color.black.opacity(0.62)
                .contentShape(Rectangle())
                .onTapGesture { m.closeGuide() }
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    CrewIcon().scaleEffect(0.75).frame(width: 48, height: 52)
                    VStack(alignment: .leading, spacing: 6) {
                        Chunk(T(.guideTitle), size: 24).frame(height: 26)
                        Text(T(.guideSub)).font(.system(size: 13)).foregroundColor(Pal.muted)
                    }
                    Spacer(minLength: 0)
                    Button { m.closeGuide() } label: {
                        Image(systemName: "xmark").font(.system(size: 12, weight: .black))
                            .foregroundColor(closeHover ? Pal.ink : .white)
                            .frame(width: 30, height: 30)
                            .background(ChunkyBox(fill: closeHover ? Pal.visor : Pal.btn, radius: 10,
                                                  inset: CGSize(width: 0, height: -3),
                                                  insetColor: closeHover ? Pal.visorDk : Pal.btnDk, drops: [3]))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressDown())
                    .hoverLift($closeHover)
                    .keyboardShortcut(.cancelAction)
                }
                .padding(.bottom, 8)
                ViewThatFits(in: .vertical) {
                    list
                    ScrollView { list.padding(.trailing, 8) }
                }
                ChunkyButton(title: T(.guideDone), fill: Pal.green, dark: Pal.greenDk, height: 42,
                             size: 16, fullWidth: true) { m.closeGuide() }
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 14)
                Signature().frame(maxWidth: .infinity).padding(.top, 12)
            }
            .padding(EdgeInsets(top: 20, leading: 22, bottom: 16, trailing: 22))
            .frame(width: 600)
            .background(ChunkyBox(fill: Pal.panel, radius: 22, inset: .zero, drops: [6]))
            .padding(.vertical, 24)
        }
        .id(m.lang)
        .transition(.opacity)
    }
}

/// Alt bilgideki imza: "Made by Çağlar Sapmaz · github.com/caglarsapmaz"
/// Pencerenin altında her zaman görünen şerit: bilgi notu solda, imza sağda.
struct FooterBar: View {
    @ObservedObject var m = Model.shared
    var body: some View {
        HStack(spacing: 12) {
            Text(T(.footerNote))
                .font(.system(size: 11.5)).foregroundColor(Pal.dim)
                .lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 8)
            Signature().fixedSize()
        }
        .id(m.lang)
        .padding(.horizontal, 22).padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.28))
        .overlay(Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1), alignment: .top)
    }
}

struct Signature: View {
    var body: some View {
        HStack(spacing: 6) {
            rich(T(.madeBy), ["name": kAuthor], emphasize: ["name"])
                .font(.system(size: 12, weight: .medium)).foregroundColor(Pal.dim)
            Text("·").font(.system(size: 12)).foregroundColor(Pal.dim)
            Button { NSWorkspace.shared.open(URL(string: kAuthorURL)!) } label: {
                Text(kAuthorURL.replacingOccurrences(of: "https://", with: ""))
                    .font(roundFont(12)).foregroundColor(Pal.visor)
            }
            .buttonStyle(.plain)
            .onHover { inside in if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() } }
        }
    }
}

// MARK: - Uygulama

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var statusItem: NSStatusItem!
    var bag = Set<AnyCancellable>()
    var menuLang: Lang?
    let m = Model.shared

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 853),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "AmongUs WASD"
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(srgbRed: 0x1b / 255.0, green: 0x1f / 255.0, blue: 0x29 / 255.0, alpha: 1)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ContentView())
        window.contentMinSize = NSSize(width: 820, height: 480)
        // Pencere öndeyken tuşlara basınca kapaklar yansın (deneme için); tuşlar pencerede başka iş yapmasın.
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
            guard let self, e.window === self.window,
                  e.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                  litCode(Int64(e.keyCode)) != nil else { return e }
            if !(e.type == .keyDown && e.isARepeat) { self.m.setLit(Int64(e.keyCode), e.type == .keyDown) }
            return nil
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: window,
                                               queue: .main) { [weak self] _ in self?.m.litKeys.removeAll() }
        window.setFrameAutosaveName("MainWindowV3")
        if !window.setFrameUsingName("MainWindowV3") { window.center() }
        showWindow()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        refreshStatusItem()
        m.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.refreshStatusItem()
                if self.menuLang != currentLang { self.buildMainMenu() }
            }
        }.store(in: &bag)

        Engine.shared.onCalibrated = { [weak self] in self?.showWindow() }
        Engine.shared.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) { Engine.shared.releaseAll() }

    @objc func showWindow() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc func toggleEnabled() { Engine.shared.setEnabled(!m.enabled) }
    @objc func openGuide() { m.showGuide = true; showWindow() }

    func refreshStatusItem() {
        let name: String
        if !m.trusted { name = "exclamationmark.triangle" }
        else if m.calibrating != nil { name = "scope" }
        else if m.enabled { name = "gamecontroller.fill" }
        else { name = "pause.circle" }
        statusItem.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "AmongUs WASD")
        statusItem.button?.title = m.calibrating != nil ? T(.statusClick) : ""
        statusItem.button?.imagePosition = .imageLeading

        let menu = NSMenu()
        menu.addItem(withTitle: T(.showSettings), action: #selector(showWindow), keyEquivalent: "").target = self
        let t = menu.addItem(withTitle: T(.kbTitle) + " (Tab)", action: #selector(toggleEnabled), keyEquivalent: "")
        t.target = self
        t.state = m.enabled ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: T(.quit), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    func buildMainMenu() {
        menuLang = currentLang
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: T(.about), action: #selector(showAbout), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: T(.hideApp), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: T(.quitApp), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        let winItem = NSMenuItem()
        main.addItem(winItem)
        let winMenu = NSMenu(title: T(.windowMenu))
        winMenu.addItem(withTitle: T(.close), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winMenu.addItem(withTitle: T(.minimize), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winItem.submenu = winMenu
        let helpItem = NSMenuItem()
        main.addItem(helpItem)
        let helpMenu = NSMenu(title: T(.helpMenu))
        helpMenu.addItem(withTitle: T(.guideMenu), action: #selector(openGuide), keyEquivalent: "?").target = self
        helpItem.submenu = helpMenu
        NSApp.mainMenu = main
        NSApp.helpMenu = helpMenu
    }

    /// Hakkında penceresi: imza, GitHub bağlantısı ve Innersloth uyarısı.
    @objc func showAbout() {
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        let credits = NSMutableAttributedString()
        credits.append(NSAttributedString(string: T(.madeBy, ["name": kAuthor]) + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.labelColor,
            .paragraphStyle: center]))
        credits.append(NSAttributedString(string: kAuthorURL.replacingOccurrences(of: "https://", with: "") + "\n\n",
            attributes: [.link: URL(string: kAuthorURL)!, .font: NSFont.systemFont(ofSize: 11), .paragraphStyle: center]))
        credits.append(NSAttributedString(string: T(.disclaimer), attributes: [
            .font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: center]))
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate(ignoringOtherApps: true)
    }
}

let app = NSApplication.shared
MainActor.assumeIsolated { renderSnapshotIfRequested() }
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
