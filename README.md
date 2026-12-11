# ClaudeUsageBar

Minimalna aplikacja macOS (SwiftUI, `MenuBarExtra`), która pokazuje w pasku menu zużycie limitów Claude (sesja 5 h i tydzień). Bez zależności zewnętrznych.

## Jak działa

Token OAuth Claude Code jest odczytywany z Keychain (wpis `Claude Code-credentials`) przy każdym odświeżeniu (co 2 min), więc po zmianie konta aplikacja pokazuje dane nowego konta. Dane pochodzą z nieudokumentowanego endpointu `api.anthropic.com/api/oauth/usage`, który może się zmienić bez zapowiedzi.

## Budowanie

```bash
./Scripts/build-app.sh
open build/ClaudeUsageBar.app
```

Wymagania: macOS 13+, Xcode / Swift 5.9+. Przy pierwszym uruchomieniu macOS zapyta o dostęp do Keychain (wybierz „Zawsze zezwalaj”).

## Znane ograniczenia

- Wygasły token (401): wystarczy uruchomić Claude Code, który go odświeży.
- Aplikacja jest podpisana ad hoc, więc Gatekeeper może wymagać zgody w Ustawieniach systemowych.
