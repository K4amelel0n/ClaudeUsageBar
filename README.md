# ClaudeUsageBar

Minimalna aplikacja macOS (SwiftUI, `MenuBarExtra`), która pokazuje w pasku menu zużycie limitów Claude (sesja 5 h i tydzień). Bez zależności zewnętrznych.

## Wymagania

- macOS 13 lub nowszy (Intel i Apple Silicon),
- zainstalowany i zalogowany Claude Code (konto z subskrypcją Pro/Max/Team).

## Instalacja

### Gotowa aplikacja

1. Pobierz `ClaudeUsageBar.zip` z zakładki Releases i rozpakuj.
2. Przenieś `ClaudeUsageBar.app` do `/Applications`.
3. Aplikacja jest podpisana tylko ad hoc, więc Gatekeeper ją zablokuje. Zdejmij kwarantannę:
   ```bash
   xattr -dr com.apple.quarantine /Applications/ClaudeUsageBar.app
   ```
   albo kliknij aplikację prawym przyciskiem i wybierz „Otwórz”.
4. Przy pierwszym uruchomieniu macOS zapyta o dostęp do Keychaina (wpis `Claude Code-credentials`). Wybierz „Zawsze zezwalaj”.

### Ze źródeł

Wymaga Xcode lub Command Line Tools (Swift 5.9+).

```bash
./Scripts/build-app.sh      # build uniwersalny (arm64 + x86_64) -> build/ClaudeUsageBar.app
./Scripts/package.sh        # dodatkowo build/ClaudeUsageBar.zip
open build/ClaudeUsageBar.app
```

## Jak działa

Token OAuth Claude Code jest odczytywany z Keychaina (wpis `Claude Code-credentials`) przy każdym odświeżeniu (co 2 min), więc po zmianie konta aplikacja pokazuje dane nowego konta. Dane pochodzą z nieudokumentowanego endpointu `api.anthropic.com/api/oauth/usage`. Aplikacja czyta tylko ten jeden wpis i wysyła token wyłącznie do `api.anthropic.com`.

## Ograniczenia

- Endpoint jest nieudokumentowany i może się zmienić bez zapowiedzi.
- Wygasły token (błąd 401): uruchom Claude Code, który go odświeży. Aplikacja sama tokenu nie odświeża.
- Nie działa przy uwierzytelnianiu kluczem API, Bedrockiem ani Vertex AI (brak limitów subskrypcji).
- Pokazuje tylko aktualnie zalogowane konto.
