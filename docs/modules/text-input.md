# Text Input

Use `gmcu_o_textbox` for editable text and `gmcu_o_text_keyboard` for its on-screen
keyboard. The host places separate labels, handles submitted values, and decides
when clipboard actions are available.

## Add it to a room

1. Register the Text Input resources in the consumer `.yyp`:
   - Objects: `gmcu_o_textbox`, `gmcu_o_text_keyboard`, `gmcu_o_text_key`.
   - Scripts: `gmcu_text_state`, `gmcu_text_resolve_keyboard_area`, `gmcu_text_input_events`,
     `gmcu_text_clipboard_copy`, `gmcu_text_clipboard_prepare_copy`.
   - For HTML5, extension: `gmcu_text_input_html5`.
2. Register the module dependencies: [Input Hub](input-hub.md),
   [Universal Cursor](universal-cursor.md), [Layered GUI](layered-gui.md),
   [Event Bus](event-bus.md), and [Logging](logging.md).
3. Place the dependency managers required by those modules in the room. At
   minimum, Text Input needs `gmcu_o_input_hub`,
   `gmcu_o_universal_cursor`, and `gmcu_o_layered_gui_manager`.
4. Create concrete child objects of `gmcu_o_textbox` and `gmcu_o_text_keyboard`.
   Assign each child a centered sprite that shows its field or keyboard panel
   in the Room Editor. The sprite dimensions and instance scale determine the
   rendered bounds and hit target.
5. Place the keyboard children in GUI coordinates and give each a unique
   `area_id`. Place the textbox children, set a unique `textbox_id` and the
   matching `keyboard_area_id`. Do not place `gmcu_o_text_key`; the keyboard
   creates character and action keys while editing.
6. Place field titles and optional status messages as separate labels. The host
   may subscribe to `GMCU_EVENT_TEXT_STATUS_CHANGED` and route its message to
   any presentation component, including a `gmcu_o_label_gui` in the Room Editor.
7. Add a host controller that subscribes to submitted values (example below).
   Build for the intended target. HTML5 uses the registered capture extension;
   native runners use GameMaker keyboard and clipboard functions.

## Configuration checks

At creation, the textbox checks:

- a nonempty alphabet without duplicate characters (including case-equivalent
  characters when case-insensitive), a positive integer length, and an initial
  string that fits and uses only allowed characters;
- `textbox_id` and `keyboard_area_id`, one `X` per editable mask position, and
  `keyboard_layout` set to `alphabetic` or `qwerty`;
- a centered sprite assigned to the concrete textbox object;
- QWERTY characters limited to uppercase A–Z, 0–9, and space. Alphabetic keys
  are generated from the supplied alphabet, so they need no fixed character set.

When editing opens, it checks for exactly one keyboard area with the requested
`area_id`. A failed check logs the room, object,
`textbox_id`, runtime instance ID, and reason, then removes the textbox before
it takes input focus. `gmcu_log_error()` requests a visual notification in
DevBuild when the host has registered a notification handler. Direct callers of
`gmcu_TextState` inspect its `config_error` field.

## Room Editor variables

Set these on each `gmcu_o_textbox` instance:

| Variable | Purpose |
| --- | --- |
| `textbox_id` | Unique host-facing field ID; included in submit events. |
| `initial_value` | Starting text; omitted characters leave empty slots. |
| `alphabet` | Accepted characters. QWERTY accepts uppercase A–Z, digits, and optional space. |
| `text_length` | Exact number of editable positions. |
| `keyboard_area_id` | `area_id` of the keyboard area used by this field. |
| `keyboard_layout` | `alphabetic` or `qwerty`. Alphabetic arranges the supplied alphabet in three rows. |

Optional textbox variables:

| Variable | Default | Purpose |
| --- | --- | --- |
| `case_sensitive` | `true` | If false, normalize case using the alphabet. |
| `mask` | empty | Display pattern with one `X` per position; other characters are separators. |
| `wrap_caret` | `false` | Wrap caret movement at either end. |
| `allow_delete` | `true` | Show and enable `DEL`. Deletion leaves an empty slot. |
| `paste_mode` | `none` | `none`, `replace_all`, or `from_caret`. |
| `skin` | `clean` | `clean` or `retro`; independent of keyboard skin. |
| `font` | empty | Font asset used by the field and its generated keys. |
| `text_color`, `placeholder_color`, `accent_color` | built-in colors | Text and interaction colors over the host sprite. |

Set these on each `gmcu_o_text_keyboard` instance:

| Variable | Default | Purpose |
| --- | --- | --- |
| `area_id` | empty | Unique ID referenced by textbox instances. |
| `skin` | `clean` | `clean` or `retro`. |

The keyboard area requires a centered sprite and draws it behind its generated
keys only while editing. The host can change the sprite and skin together; keep
replacement sprites at the same dimensions so their hit targets stay aligned.
Set instance positions and scales for the room's GUI dimensions. A space
in `alphabet` creates a wide `SPACE` key. The action row contains `LEFT`,
`RIGHT`, optional `DEL` and `PASTE`, then `CANCEL` and `DONE`.

## Handle submitted text

Subscribe before assigning the host's `on_event` handler:

```gml
gmcu_eventbus_subscribe(GMCU_EVENT_TEXT_SUBMITTED);
gmcu_eventbus_subscribe(GMCU_EVENT_TEXT_STATUS_CHANGED);
on_event = function(_event_name, _event_args) {
    switch (_event_name) {
        case GMCU_EVENT_TEXT_STATUS_CHANGED:
            // Route _event_args.message and severity to the host's UI.
            break;
        case GMCU_EVENT_TEXT_SUBMITTED:
            switch (_event_args.textbox_id) {
                case "password":
                    // _event_args.value is complete text without mask separators.
                    break;
            }
            break;
    }
};
```

Unsubscribe when the host is destroyed. Textboxes also expose `start_editing()`,
`finish_editing(_submit)`, and `get_formatted_value()`. `finish_editing(false)`
cancels and keeps the draft; `finish_editing(true)` submits only when every slot
is valid. `GMCU_EVENT_TEXT_STATUS_CHANGED` emits
`textbox_id`, `valid`, `invalid`, `editing`, `message`, and `severity` whenever
field status changes. The host decides how to show validation and clipboard
feedback; no label is required for editing or submitting.
The submit event is the host's committed-value boundary. `state.slots` preserves
empty positions; `state.text()` omits them and is not a lossless draft format.

While editing, the textbox acquires the Input Hub `text_input` context and releases
it when editing closes. The Dev Menu temporarily takes precedence without ending
the textbox editing session.

## Input and clipboard

- Keyboard characters enter accepted characters directly; physical arrows move
  the caret. Enter/START submit; Escape/B cancel. Virtual directions navigate
  keys, A activates, and the stick moves Universal Cursor.
- Clicking or tapping a field opens its keyboard. Tapping outside closes it and
  keeps the draft. HTML5 captures browser keyboard input without opening the
  mobile OS keyboard. Native runners use `keyboard_string` for typed characters.
- `gmcu_text_clipboard_copy(text)` copies host-provided text. Keep the host's
  copy button separate from the keyboard and enable it only when the host's
  validation passes.
- `gmcu_text_clipboard_prepare_copy(text, x, y, width, height, allow_virtual_controller_a, allow_keyboard_enter)`
  identifies the GUI control that may copy during the browser's trusted pointer
  gesture. Call it while drawing the active copy control, then call
  `gmcu_text_clipboard_copy(text)` from that control's release action.
- HTML5 clipboard writes require a trusted browser gesture. Canvas taps copy
  synchronously on pointer release. For virtual-controller A, the extension
  matches the pressed button's `pointerId` across pointer capture and copies
  synchronously on that trusted release. Gamepad polling cannot substitute for
  a browser pointer gesture.
- HTML5 PASTE prepares the visible key bounds before interaction. A trusted
  canvas tap, or virtual-controller A press while PASTE is selected, starts
  `navigator.clipboard.readText()` inside the browser pointer event; GameMaker's
  later key callback consumes that request instead of starting another read.
  The browser either returns the text or presents its native consent UI.
  Canceling consent ends the request without opening another surface. Physical
  gamepads do not create a trusted browser event. The keyboard omits PASTE at
  construction when the page lacks a secure context, `readText()`, or iframe
  permission. It logs the capability details instead of presenting a broken
  control. A later permission rejection preserves the existing keyboard layout,
  leaves PASTE available for retry, and writes the full browser diagnostic only
  to the logger. Native runners use GameMaker's clipboard functions.

The built-in `clean` and `retro` skins control textbox and keyboard presentation.

## Scope

The browser capture adapter targets HTML5. Selection copy, IME composition, keyboard
pages, and emoji/grapheme editing are not supported. Test the exported artifact
on intended browsers and devices; desktop or mocked tests do not establish
mobile clipboard support.
