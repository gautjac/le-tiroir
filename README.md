# Le Tiroir

A character interrogation booth for writers. Build a fictional character — name, concept,
the *want*, the *wound*, voice notes, a few traits — then **interview** them. The AI answers
*in the character's voice*, improvising the things you'd never think to script: the 4am
thought, the lie they tell themselves, a tic, a buried memory. Any answer worth keeping gets
filed into **le tiroir** — a card-catalog of fragments, auto-tagged, that you pull from when
you write. You stop authoring and start *listening* to your characters.

A native iOS app, part of Jac's Atelier.

## The loop

1. **Personnages** — a gallery of index-card character sheets. Create, edit, delete.
2. **L'interrogatoire** — a chat where you ask and the character answers in voice
   (`claude-haiku-4-5`), maintaining context. Long-press / context-menu any reply to file it.
3. **Provoque-le** — `claude-opus-4-8` poses the one sharp question you'd never ask, then
   answers it in-character as a self-revelation. The 4am question.
4. **Garder dans le tiroir** — filing a fragment calls `claude-opus-4-8` (forced tool_use)
   to suggest a tag + a one-line *why*; you override the tag and add a note.
5. **Le Tiroir** — a browsable card-catalog of every fragment, filterable by character and by
   tag. Tap to copy / share each quotable fiche.

Tags: *mensonge qu'il se raconte · pensée de 4h · tic · souvenir · désir · blessure · voix.*

## Design

A writer's wooden card-catalog: warm walnut and brass, index-card cream, a serif
typewriter voice for the character's *speech* against a clean sans for the chrome. Each
fragment is a real catalog card with a brass tag stamp. Respects `prefers-reduced-motion`.

## Build

XcodeGen drives the project (`.xcodeproj` is gitignored and regenerated).

```sh
brew install xcodegen          # once
./gen.sh                        # regenerate LeTiroir.xcodeproj
swift scripts/make-icon.swift   # regenerate the app icon
xcodebuild -scheme LeTiroir -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme LeTiroir -destination 'platform=iOS Simulator,name=iPhone 17' test
```

- Bundle id `app.atelier.le-tiroir`, iOS 17+, portrait, FR-first (Québécois).
- Persistence: SwiftData, local-first.
- The user's Anthropic API key lives in the Keychain (service `app.atelier.le-tiroir`); paste
  it in Réglages or during onboarding. It never leaves the device except as the `x-api-key`
  header on the interview calls you make.

## Honest note

The characters are improvised fiction. Nothing they say is true or verified — it's raw
material, for you to shape.
