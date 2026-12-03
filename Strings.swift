// AmongUs WASD — arayüz metinleri (7 dil).
// Copyright (c) 2026 Çağlar Sapmaz. MIT License.
//
// Yeni bir dil eklemek için: Lang'e bir case ekleyin, flag/nativeName verin ve
// aşağıdaki tablodaki her anahtara o dilin metnini yazın (eksik olanlar İngilizceye düşer).

import Foundation

enum Lang: String, CaseIterable, Identifiable {
    case tr, en, es, pt, de, fr, ru
    var id: String { rawValue }
    var code: String { rawValue.uppercased() }
    var nativeName: String {
        switch self {
        case .tr: return "Türkçe"
        case .en: return "English"
        case .es: return "Español"
        case .pt: return "Português"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .ru: return "Русский"
        }
    }
    /// Kayıtlı seçim yoksa Mac'in dil tercihlerinden ilk desteklenen dil; o da yoksa İngilizce.
    static var systemDefault: Lang {
        for id in Locale.preferredLanguages {
            if let l = Lang(rawValue: String(id.prefix(2)).lowercased()) { return l }
        }
        return .en
    }
}

var currentLang: Lang = .en

/// Yüzde biçimi dile göre: Türkçe "%38", İngilizce "38%", Almanca/Fransızca/Rusça "38 %".
func percentText(_ n: Int) -> String {
    switch currentLang {
    case .tr: return "%\(n)"
    case .de, .fr, .ru: return "\(n) %"
    default: return "\(n)%"
    }
}

enum S: String {
    case subtitle, on, off, tabToOff, tabToOn, toggleHelp, language
    case status, controlMode, keys, advanced, experimental
    case permTitle, permOk, permNeeded, permButton
    case gameFront, gameRunning, gameClosed, openGame
    case kbTitle, kbOn, kbOff
    case modeAuto, controlsPath, modeDetected, modeNotRead, modeManual
    case noteNotYet, noteUnreadable, noteNoMode
    case walkDistance, joyDistance, short, long, joystickCenter
    case cancel, set, badgeSet, badgeDefault, badgeClick
    case spotUse, spotReport, spotKill, spotSabotage, spotMap, spaceKey
    case fixedKeys, walk, walkDetail, toggleProgram, resetAll, setHint
    case noCursorTitle, noCursorDetail, footerNote, madeBy
    case showSettings, quit, hideApp, quitApp, about, windowMenu, close, minimize, statusClick
    case disclaimer
}

/// Metni geçerli dilde verir. Şablonlardaki {ad} yer tutucuları `T(.x, ["ad": "..."])` ile doldurulur.
func T(_ key: S, _ subs: [String: String] = [:]) -> String {
    let row = strings[key] ?? [:]
    var s = row[currentLang] ?? row[.en] ?? key.rawValue
    for (k, v) in subs { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
    return s
}

private let strings: [S: [Lang: String]] = [
    .subtitle: [.tr: "Mac'te Among Us'ı klavyeyle oyna", .en: "Play Among Us on Mac with your keyboard",
                .es: "Juega Among Us en Mac con el teclado", .pt: "Jogue Among Us no Mac com o teclado",
                .de: "Among Us auf dem Mac mit der Tastatur spielen", .fr: "Jouez à Among Us sur Mac au clavier",
                .ru: "Играйте в Among Us на Mac с клавиатуры"],
    .on: [.tr: "AÇIK", .en: "ON", .es: "ON", .pt: "ON", .de: "AN", .fr: "ON", .ru: "ВКЛ"],
    .off: [.tr: "KAPALI", .en: "OFF", .es: "OFF", .pt: "OFF", .de: "AUS", .fr: "OFF", .ru: "ВЫКЛ"],
    .tabToOff: [.tr: "TAB İLE KAPAT", .en: "TAB TO TURN OFF", .es: "TAB PARA APAGAR", .pt: "TAB PARA DESLIGAR",
                .de: "TAB ZUM AUSSCHALTEN", .fr: "TAB POUR DÉSACTIVER", .ru: "TAB — ВЫКЛЮЧИТЬ"],
    .tabToOn: [.tr: "TAB İLE AÇ", .en: "TAB TO TURN ON", .es: "TAB PARA ENCENDER", .pt: "TAB PARA LIGAR",
               .de: "TAB ZUM EINSCHALTEN", .fr: "TAB POUR ACTIVER", .ru: "TAB — ВКЛЮЧИТЬ"],
    .toggleHelp: [.tr: "Tab ile de açılıp kapanır", .en: "Tab also turns it on and off",
                  .es: "Tab también lo activa y desactiva", .pt: "Tab também liga e desliga",
                  .de: "Lässt sich auch mit Tab ein- und ausschalten", .fr: "Tab l'active et le désactive aussi",
                  .ru: "Tab тоже включает и выключает"],
    .language: [.tr: "Dil", .en: "Language", .es: "Idioma", .pt: "Idioma", .de: "Sprache", .fr: "Langue", .ru: "Язык"],

    .status: [.tr: "Durum", .en: "Status", .es: "Estado", .pt: "Status", .de: "Status", .fr: "État", .ru: "Статус"],
    .controlMode: [.tr: "Kontrol modu", .en: "Control mode", .es: "Modo de control", .pt: "Modo de controle",
                   .de: "Steuerungsmodus", .fr: "Mode de contrôle", .ru: "Режим управления"],
    .keys: [.tr: "Tuşlar", .en: "Keys", .es: "Teclas", .pt: "Teclas", .de: "Tasten", .fr: "Touches", .ru: "Клавиши"],
    .advanced: [.tr: "Gelişmiş", .en: "Advanced", .es: "Avanzado", .pt: "Avançado", .de: "Erweitert",
                .fr: "Avancé", .ru: "Дополнительно"],
    .experimental: [.tr: "DENEYSEL", .en: "EXPERIMENTAL", .es: "EXPERIMENTAL", .pt: "EXPERIMENTAL",
                    .de: "EXPERIMENTELL", .fr: "EXPÉRIMENTAL", .ru: "ЭКСПЕРИМЕНТ"],

    .permTitle: [.tr: "Erişilebilirlik izni", .en: "Accessibility permission", .es: "Permiso de accesibilidad",
                 .pt: "Permissão de acessibilidade", .de: "Bedienungshilfen-Zugriff",
                 .fr: "Autorisation d'accessibilité", .ru: "Универсальный доступ"],
    .permOk: [.tr: "Verildi", .en: "Granted", .es: "Concedido", .pt: "Concedida", .de: "Erteilt", .fr: "Accordée",
              .ru: "Предоставлено"],
    .permNeeded: [.tr: "Tuşları okuyabilmek için gerekli", .en: "Needed to read your keys",
                  .es: "Necesario para leer las teclas", .pt: "Necessária para ler as teclas",
                  .de: "Nötig, um die Tasten zu lesen", .fr: "Nécessaire pour lire les touches",
                  .ru: "Нужно, чтобы читать нажатия клавиш"],
    .permButton: [.tr: "İzin ver", .en: "Grant", .es: "Permitir", .pt: "Permitir", .de: "Erlauben", .fr: "Autoriser",
                  .ru: "Разрешить"],

    .gameFront: [.tr: "Açık ve önde, tuşlar çalışıyor", .en: "Open and in front, keys are active",
                 .es: "Abierto y al frente, las teclas funcionan", .pt: "Aberto e em primeiro plano, teclas ativas",
                 .de: "Geöffnet und im Vordergrund, Tasten aktiv", .fr: "Ouvert au premier plan, touches actives",
                 .ru: "Открыта и на переднем плане, клавиши работают"],
    .gameRunning: [.tr: "Açık, tuşlar oyun öndeyken çalışır", .en: "Open; keys work while the game is in front",
                   .es: "Abierto; las teclas funcionan con el juego al frente",
                   .pt: "Aberto; as teclas funcionam com o jogo à frente",
                   .de: "Geöffnet; Tasten wirken, wenn das Spiel vorne ist",
                   .fr: "Ouvert ; les touches marchent quand le jeu est devant",
                   .ru: "Открыта; клавиши работают, когда игра впереди"],
    .gameClosed: [.tr: "Kapalı", .en: "Not running", .es: "Cerrado", .pt: "Fechado", .de: "Nicht geöffnet",
                  .fr: "Fermé", .ru: "Не запущена"],
    .openGame: [.tr: "Oyunu aç", .en: "Open game", .es: "Abrir juego", .pt: "Abrir jogo", .de: "Spiel öffnen",
                .fr: "Ouvrir le jeu", .ru: "Открыть игру"],

    .kbTitle: [.tr: "Klavye kontrolü", .en: "Keyboard control", .es: "Control por teclado",
               .pt: "Controle pelo teclado", .de: "Tastatursteuerung", .fr: "Contrôle au clavier",
               .ru: "Управление с клавиатуры"],
    .kbOn: [.tr: "Açık. Sohbete yazarken Tab ile kapat", .en: "On. Press Tab to pause while you chat",
            .es: "Activado. Pulsa Tab para pausar mientras chateas", .pt: "Ligado. Aperte Tab para pausar no chat",
            .de: "An. Zum Chatten mit Tab pausieren", .fr: "Activé. Tab pour mettre en pause pendant le chat",
            .ru: "Включено. Tab — пауза на время чата"],
    .kbOff: [.tr: "Kapalı. Tab ile aç", .en: "Off. Press Tab to turn on", .es: "Desactivado. Pulsa Tab para activar",
             .pt: "Desligado. Aperte Tab para ligar", .de: "Aus. Mit Tab einschalten",
             .fr: "Désactivé. Tab pour activer", .ru: "Выключено. Tab — включить"],

    .modeAuto: [.tr: "Otomatik", .en: "Auto", .es: "Auto", .pt: "Auto", .de: "Auto", .fr: "Auto", .ru: "Авто"],
    .controlsPath: [.tr: "Ayarlar → General → Controls", .en: "Settings → General → Controls",
                    .es: "Ajustes → General → Controles", .pt: "Configurações → Geral → Controles",
                    .de: "Einstellungen → Allgemein → Steuerung", .fr: "Paramètres → Général → Commandes",
                    .ru: "Настройки → Общие → Управление"],
    .modeDetected: [.tr: "Oyunun ayarından algılandı: {mode}. Oyunda değiştirirsen burası da kendiliğinden değişir.",
                    .en: "Detected from the game's settings: {mode}. If you change it in the game, this follows automatically.",
                    .es: "Detectado en los ajustes del juego: {mode}. Si lo cambias en el juego, aquí se actualiza solo.",
                    .pt: "Detectado nas configurações do jogo: {mode}. Se você mudar no jogo, aqui muda sozinho.",
                    .de: "Aus den Spieleinstellungen erkannt: {mode}. Änderst du es im Spiel, passt es sich hier an.",
                    .fr: "Détecté dans les réglages du jeu : {mode}. Si vous le changez en jeu, il suit automatiquement.",
                    .ru: "Определено по настройкам игры: {mode}. Если поменять в игре, здесь обновится само."],
    .modeNotRead: [.tr: "Oyunun ayarı okunamadı ({note}). Şimdilik Touch kullanılıyor. Oyunda {path} bölümünde hangisi seçiliyse onu buradan seç.",
                   .en: "Couldn't read the game's setting ({note}). Using Touch for now. Pick here whatever is selected in the game under {path}.",
                   .es: "No se pudo leer el ajuste del juego ({note}). Por ahora se usa Touch. Elige aquí lo mismo que en {path} del juego.",
                   .pt: "Não foi possível ler a configuração do jogo ({note}). Usando Touch por enquanto. Escolha aqui o mesmo que está em {path} no jogo.",
                   .de: "Die Spieleinstellung war nicht lesbar ({note}). Vorerst wird Touch verwendet. Wähle hier dasselbe wie im Spiel unter {path}.",
                   .fr: "Impossible de lire le réglage du jeu ({note}). Touch est utilisé pour l'instant. Choisissez ici la même option que dans {path} du jeu.",
                   .ru: "Не удалось прочитать настройку игры ({note}). Пока используется Touch. Выберите здесь то же, что в игре в разделе {path}."],
    .modeManual: [.tr: "Oyunda da {path} bölümünde {mode} seçili olmalı.",
                  .en: "In the game, {mode} must also be selected under {path}.",
                  .es: "En el juego también debe estar seleccionado {mode} en {path}.",
                  .pt: "No jogo, {mode} também precisa estar selecionado em {path}.",
                  .de: "Im Spiel muss unter {path} ebenfalls {mode} ausgewählt sein.",
                  .fr: "Dans le jeu, {mode} doit aussi être sélectionné dans {path}.",
                  .ru: "В игре в разделе {path} тоже должен быть выбран {mode}."],
    .noteNotYet: [.tr: "henüz okunmadı", .en: "not read yet", .es: "aún no leído", .pt: "ainda não lido",
                  .de: "noch nicht gelesen", .fr: "pas encore lu", .ru: "ещё не прочитано"],
    .noteUnreadable: [.tr: "ayar dosyası okunamadı", .en: "settings file not readable",
                      .es: "archivo de ajustes ilegible", .pt: "arquivo de configurações ilegível",
                      .de: "Einstellungsdatei nicht lesbar", .fr: "fichier de réglages illisible",
                      .ru: "файл настроек недоступен"],
    .noteNoMode: [.tr: "ayar dosyasında kontrol modu yok", .en: "no control mode in the settings file",
                  .es: "no hay modo de control en el archivo", .pt: "sem modo de controle no arquivo",
                  .de: "kein Steuerungsmodus in der Datei", .fr: "aucun mode de contrôle dans le fichier",
                  .ru: "в файле нет режима управления"],

    .walkDistance: [.tr: "Yürüme mesafesi", .en: "Walk distance", .es: "Distancia de paso", .pt: "Distância do passo",
                    .de: "Laufweite", .fr: "Distance de marche", .ru: "Дальность шага"],
    .joyDistance: [.tr: "Joystick çekme mesafesi", .en: "Joystick pull distance", .es: "Recorrido del joystick",
                   .pt: "Curso do joystick", .de: "Joystick-Auslenkung", .fr: "Amplitude du joystick",
                   .ru: "Ход джойстика"],
    .short: [.tr: "Kısa", .en: "Short", .es: "Corto", .pt: "Curto", .de: "Kurz", .fr: "Court", .ru: "Мин."],
    .long: [.tr: "Uzun", .en: "Long", .es: "Largo", .pt: "Longo", .de: "Lang", .fr: "Long", .ru: "Макс."],
    .joystickCenter: [.tr: "Joystick ortası", .en: "Joystick center", .es: "Centro del joystick",
                      .pt: "Centro do joystick", .de: "Joystick-Mitte", .fr: "Centre du joystick",
                      .ru: "Центр джойстика"],

    .cancel: [.tr: "İptal", .en: "Cancel", .es: "Cancelar", .pt: "Cancelar", .de: "Abbruch", .fr: "Annuler",
              .ru: "Отмена"],
    .set: [.tr: "Ayarla", .en: "Set", .es: "Fijar", .pt: "Definir", .de: "Setzen", .fr: "Régler", .ru: "Задать"],
    .badgeSet: [.tr: "AYARLI", .en: "SET", .es: "FIJADO", .pt: "DEFINIDO", .de: "GESETZT", .fr: "RÉGLÉ",
                .ru: "ЗАДАНО"],
    .badgeDefault: [.tr: "VARSAYILAN", .en: "DEFAULT", .es: "ESTÁNDAR", .pt: "PADRÃO", .de: "STANDARD",
                    .fr: "DÉFAUT", .ru: "СТАНДАРТ"],
    .badgeClick: [.tr: "OYUNDA TIKLA", .en: "CLICK IN GAME", .es: "CLIC EN JUEGO", .pt: "CLIQUE NO JOGO",
                  .de: "IM SPIEL KLICKEN", .fr: "CLIQUEZ EN JEU", .ru: "КЛИК В ИГРЕ"],

    .spotUse: [.tr: "Kullan", .en: "Use", .es: "Usar", .pt: "Usar", .de: "Benutzen", .fr: "Utiliser",
               .ru: "Использовать"],
    .spotReport: [.tr: "Rapor", .en: "Report", .es: "Reportar", .pt: "Reportar", .de: "Melden", .fr: "Signaler",
                  .ru: "Репорт"],
    .spotKill: [.tr: "Öldür", .en: "Kill", .es: "Matar", .pt: "Matar", .de: "Töten", .fr: "Tuer", .ru: "Убить"],
    .spotSabotage: [.tr: "Sabotaj / Vent", .en: "Sabotage / Vent", .es: "Sabotaje / Vent", .pt: "Sabotar / Vent",
                    .de: "Sabotage / Vent", .fr: "Sabotage / Vent", .ru: "Саботаж / Вент"],
    .spotMap: [.tr: "Harita", .en: "Map", .es: "Mapa", .pt: "Mapa", .de: "Karte", .fr: "Carte", .ru: "Карта"],
    .spaceKey: [.tr: "Boşluk", .en: "Space", .es: "Espacio", .pt: "Espaço", .de: "Leertaste", .fr: "Espace",
                .ru: "Пробел"],

    .fixedKeys: [.tr: "SABİT TUŞLAR", .en: "FIXED KEYS", .es: "TECLAS FIJAS", .pt: "TECLAS FIXAS",
                 .de: "FESTE TASTEN", .fr: "TOUCHES FIXES", .ru: "ПОСТОЯННЫЕ КЛАВИШИ"],
    .walk: [.tr: "Yürü", .en: "Walk", .es: "Caminar", .pt: "Andar", .de: "Laufen", .fr: "Marcher", .ru: "Идти"],
    .walkDetail: [.tr: "Ok tuşları da olur, çapraz da yürür", .en: "Arrow keys work too, diagonals included",
                  .es: "También con las flechas, incluso en diagonal", .pt: "Setas também, inclusive na diagonal",
                  .de: "Pfeiltasten gehen auch, auch diagonal", .fr: "Les flèches marchent aussi, en diagonale aussi",
                  .ru: "Стрелки тоже работают, и по диагонали"],
    .toggleProgram: [.tr: "Programı aç / kapat", .en: "Turn the app on / off", .es: "Activar / desactivar la app",
                     .pt: "Ligar / desligar o app", .de: "App an / aus", .fr: "Activer / désactiver l'app",
                     .ru: "Вкл. / выкл. программу"],
    .resetAll: [.tr: "Hepsini varsayılana döndür", .en: "Reset all to defaults", .es: "Restablecer todo",
                .pt: "Restaurar tudo", .de: "Alles zurücksetzen", .fr: "Tout réinitialiser", .ru: "Сбросить всё"],
    .setHint: [.tr: "Ayarla'ya bas, sonra oyunda\no butona bir kez tıkla",
               .en: "Press Set, then click that\nbutton once in the game",
               .es: "Pulsa Fijar y haz clic una vez\nen ese botón del juego",
               .pt: "Toque em Definir e clique uma vez\nnesse botão no jogo",
               .de: "Drücke Setzen und klicke dann\neinmal auf den Knopf im Spiel",
               .fr: "Appuyez sur Régler, puis cliquez\nune fois sur ce bouton en jeu",
               .ru: "Нажмите «Задать», затем один раз\nкликните по кнопке в игре"],
    .noCursorTitle: [.tr: "Fare imlecini oynatmadan gönder", .en: "Send without moving the mouse cursor",
                     .es: "Enviar sin mover el cursor", .pt: "Enviar sem mover o cursor",
                     .de: "Senden, ohne den Mauszeiger zu bewegen", .fr: "Envoyer sans déplacer le curseur",
                     .ru: "Отправлять без движения курсора"],
    .noCursorDetail: [.tr: "Açıkken yürürken imleç yerinde kalır. Oyun tepki vermezse kapat.",
                      .en: "When on, the cursor stays put while you walk. Turn it off if the game doesn't react.",
                      .es: "Si está activado, el cursor no se mueve al caminar. Desactívalo si el juego no responde.",
                      .pt: "Ligado, o cursor fica parado enquanto você anda. Desligue se o jogo não reagir.",
                      .de: "Wenn an, bleibt der Zeiger beim Laufen stehen. Ausschalten, falls das Spiel nicht reagiert.",
                      .fr: "Activé, le curseur reste immobile pendant la marche. Désactivez-le si le jeu ne réagit pas.",
                      .ru: "Если включено, курсор не двигается при ходьбе. Выключите, если игра не реагирует."],
    .footerNote: [.tr: "Pencereyi kapatsan da program menü çubuğunda çalışmaya devam eder.",
                  .en: "Closing the window keeps the app running in the menu bar.",
                  .es: "Si cierras la ventana, la app sigue funcionando en la barra de menús.",
                  .pt: "Fechar a janela mantém o app rodando na barra de menus.",
                  .de: "Schließt du das Fenster, läuft die App in der Menüleiste weiter.",
                  .fr: "Fermer la fenêtre laisse l'app tourner dans la barre des menus.",
                  .ru: "Если закрыть окно, программа продолжит работать в строке меню."],
    .madeBy: [.tr: "{name} tarafından geliştirildi", .en: "Made by {name}", .es: "Hecho por {name}",
              .pt: "Feito por {name}", .de: "Entwickelt von {name}", .fr: "Créé par {name}", .ru: "Автор: {name}"],

    .showSettings: [.tr: "Ayarları göster", .en: "Show settings", .es: "Mostrar ajustes",
                    .pt: "Mostrar configurações", .de: "Einstellungen zeigen", .fr: "Afficher les réglages",
                    .ru: "Показать настройки"],
    .quit: [.tr: "Çıkış", .en: "Quit", .es: "Salir", .pt: "Sair", .de: "Beenden", .fr: "Quitter", .ru: "Выход"],
    .hideApp: [.tr: "AmongUs WASD'yi Gizle", .en: "Hide AmongUs WASD", .es: "Ocultar AmongUs WASD",
               .pt: "Ocultar AmongUs WASD", .de: "AmongUs WASD ausblenden", .fr: "Masquer AmongUs WASD",
               .ru: "Скрыть AmongUs WASD"],
    .quitApp: [.tr: "AmongUs WASD'den Çık", .en: "Quit AmongUs WASD", .es: "Salir de AmongUs WASD",
               .pt: "Sair do AmongUs WASD", .de: "AmongUs WASD beenden", .fr: "Quitter AmongUs WASD",
               .ru: "Завершить AmongUs WASD"],
    .about: [.tr: "AmongUs WASD Hakkında", .en: "About AmongUs WASD", .es: "Acerca de AmongUs WASD",
             .pt: "Sobre o AmongUs WASD", .de: "Über AmongUs WASD", .fr: "À propos d'AmongUs WASD",
             .ru: "О программе AmongUs WASD"],
    .windowMenu: [.tr: "Pencere", .en: "Window", .es: "Ventana", .pt: "Janela", .de: "Fenster", .fr: "Fenêtre",
                  .ru: "Окно"],
    .close: [.tr: "Kapat", .en: "Close", .es: "Cerrar", .pt: "Fechar", .de: "Schließen", .fr: "Fermer",
             .ru: "Закрыть"],
    .minimize: [.tr: "Küçült", .en: "Minimize", .es: "Minimizar", .pt: "Minimizar", .de: "Im Dock ablegen",
                .fr: "Réduire", .ru: "Свернуть"],
    .statusClick: [.tr: " Oyunda tıkla", .en: " Click in game", .es: " Clic en el juego", .pt: " Clique no jogo",
                   .de: " Im Spiel klicken", .fr: " Cliquez en jeu", .ru: " Кликните в игре"],
    .disclaimer: [.tr: "Among Us, Innersloth LLC'nin ticari markasıdır. Bu proje Innersloth ile bağlantılı değildir ve Innersloth tarafından desteklenmez.",
                  .en: "Among Us is a trademark of Innersloth LLC. This project is not affiliated with or endorsed by Innersloth.",
                  .es: "Among Us es una marca de Innersloth LLC. Este proyecto no está afiliado ni respaldado por Innersloth.",
                  .pt: "Among Us é uma marca da Innersloth LLC. Este projeto não é afiliado nem endossado pela Innersloth.",
                  .de: "Among Us ist eine Marke der Innersloth LLC. Dieses Projekt steht in keiner Verbindung zu Innersloth und wird nicht von Innersloth unterstützt.",
                  .fr: "Among Us est une marque d'Innersloth LLC. Ce projet n'est ni affilié à Innersloth ni approuvé par Innersloth.",
                  .ru: "Among Us — товарный знак Innersloth LLC. Этот проект не связан с Innersloth и не одобрен ею."],
]
