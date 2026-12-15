# Keyboard shortcuts

The home shell's shortcuts are in `lib/features/shell/shell_shortcuts.dart`
(#71). Apple platforms use Command (⌘) and others use Control (Ctrl).

| Keys | Action |
| --- | --- |
| ⌘N / Ctrl+N | Add an interaction. Holding the keys, or pressing them again while the editor is open, does not open a second editor. |
| ⌘F / Ctrl+F | Go to Search and focus the search box. |
| ⌘1–4 / Ctrl+1–4 | Interactions, Follow-ups, Parties, Search. |
| Esc | Closes the nearest thing first: party suggestions, then the editor (asking first if there are unsaved changes), then the search text, then the selection in the detail pane. In a pushed party history it goes back. |

Hints appear on macOS, Windows and Linux in the Add button's tooltip, in the
overflow menu, and under the menu's "Keyboard shortcuts" item. Phones and
tablets get the shortcuts with a hardware keyboard, but no hints.

## Web demo

In a browser, Command/Control with N, F, W or a digit opens a window, finds
in the page, closes the tab or switches tabs. The web demo registers **none**
of the Command/Control shortcuts, so the browser keeps them. Only Esc is
registered, because it acts only inside the app. Tests switch this with
`debugWebOverride`.

## Editor

- When the form has unsaved changes, every way of closing it asks "Discard changes?" first: Esc, system Back, a tap on the barrier, and dragging the sheet down. Save and Delete close it directly. An unchanged form closes without asking.
- When the editor closes, focus goes back to the control or row that opened it.
