# InputHub

`InputHub` owns registered keyboard and gamepad hardware input for gameplay and
the Dev Menu and focused UI. It centralizes direction state, gamepad connect/disconnect
tracking, and assigns each press and release to one input context.

## Quickstart

Place one `gmcu_o_input_hub` instance in the first room that should initialize
input. The object is persistent and deletes duplicate instances.

Register the discrete keys and buttons the game should monitor. Registration is
explicit, idempotent, and separate from Event Bus subscription:

```gml
// Bootstrap or module init.
gmcu_register_keyboard_key(vk_escape);
gmcu_register_keyboard_key(vk_enter);
gmcu_register_gamepad_button(gp_start);
gmcu_register_gamepad_button(gp_face1);
```

Read direction state through the instance methods after registering the
directional keys and buttons the game uses:

```gml
// Poll the current combined direction.
var _direction = gmcu_o_input_hub.gmcu_get_direction();
var _four_way_direction = gmcu_o_input_hub.gmcu_get_four_way_direction();
```

Subscribe through [`EventBus`](event-bus.md) when gameplay code should react to
registered keyboard or gamepad press/release events. The dispatched event
argument is the GameMaker `vk_*` or `gp_*` constant:

```gml
// Bootstrap or module init.
gmcu_register_keyboard_key(vk_escape);
gmcu_register_gamepad_button(gp_start);

// Receiver Create
gmcu_eventbus_subscribe(GMCU_EVENT_KEYBOARD_KEY_RELEASED);
gmcu_eventbus_subscribe(GMCU_EVENT_GAMEPAD_BUTTON_PRESSED);

on_event = function(_event_name, _event_args) {
    if (_event_name == GMCU_EVENT_KEYBOARD_KEY_RELEASED
    && _event_args == vk_escape) {
        toggle_pause();
    }
    if (_event_name == GMCU_EVENT_GAMEPAD_BUTTON_PRESSED
    && _event_args == gp_face1) {
        // Handle the primary face button.
    }
};
```

Use `gmcu_keyboard_key_pressed()`, `gmcu_keyboard_key_released()`,
`gmcu_gamepad_button_pressed()`, and `gmcu_gamepad_button_released()` for
direct polling when an event subscription is unnecessary.

Polling does not auto-register keys or buttons. If an input was never
registered, polling returns `false` and no events are dispatched for it.

## Resources

- `scripts/gmcu_input_hub_events`: Declares the
  [`EventBus`](event-bus.md) event names and input-context constants.
- `scripts/gmcu_core`: Declares shared runtime macros and the
  `GMCU_DIRECTION_ANGLE` direction enum.
- `scripts/gmcu_input_registration`: Owns the dynamic keyboard/gamepad
  registration registry used by bootstrap code, shared modules, and the runtime
  Input Hub object.
- `scripts/gmcu_gamepad_buttons_mapping`: Initializes
  `global.gmcu_gamepad_buttons_mapping`, which maps GameMaker `gp_*` constants
  to readable names used by debug logs.
- `objects/gmcu_o_input_hub`: Persistent runtime controller that tracks
  connected gamepads, assigns registered keyboard/gamepad interactions to an
  input context, combines gameplay direction input, and
  dispatches gameplay-facing keyboard/gamepad events.

## Dependencies

| Module | Responsibility |
| --- | --- |
| [`EventBus`](event-bus.md) | Dispatches gameplay-facing keyboard and gamepad press/release events. |
| [`Logging`](logging.md) | Writes gamepad connection and button debug output. |
| [`InGameNotifications`](in-game-notifications.md) | Shows DevBuild gamepad connect and disconnect notifications. |
| [`Core`](core.md) | Indirect base dependency used by the modules above. |
| [`Dev Menu`](dev-menu.md) | Provides the overlay state used to select the Dev Menu input context. |

## Dependency Diagram

```mermaid
flowchart LR
    Core[Core] --> Logging[Logging]
    Core --> EventBus[EventBus]
    Core --> Drawing[Drawing]
    Core --> Notifications[InGameNotifications]
    Drawing --> Notifications
    Logging --> EventBus
    Logging --> InputHub[InputHub]
    EventBus --> InputHub
    Notifications --> InputHub
```

## API

| Item | Kind | Description |
| --- | --- | --- |
| `GMCU_EVENT_KEYBOARD_KEY_PRESSED` | Event | Dispatched once when gameplay receives a registered keyboard press. |
| `GMCU_EVENT_KEYBOARD_KEY_RELEASED` | Event | Dispatched once when gameplay receives a registered keyboard release. |
| `GMCU_EVENT_GAMEPAD_BUTTON_PRESSED` | Event | Dispatched once when a registered gamepad button becomes pressed. |
| `GMCU_EVENT_GAMEPAD_BUTTON_RELEASED` | Event | Dispatched once when a registered gamepad button becomes released. |
| `GMCU_INPUT_CONTEXT_GAMEPLAY` | Constant | Gameplay input context. |
| `GMCU_INPUT_CONTEXT_DEV_MENU` | Constant | Dev Menu input context. |
| `GMCU_INPUT_CONTEXT_TEXT_INPUT` | Constant | Text editing input context. |
| `GMCU_DIRECTION_ANGLE` | Enum | Named GameMaker direction angles for the eight cardinal and diagonal directions. |
| `gmcu_register_keyboard_key(_key)` | Function | Registers one `vk_*` key for Input Hub monitoring. Repeated registration is safe. |
| `gmcu_unregister_keyboard_key(_key)` | Function | Releases one keyboard registration and stops monitoring when the last owner unregisters the key. |
| `gmcu_register_gamepad_button(_button)` | Function | Registers one `gp_*` button for Input Hub monitoring. Repeated registration is safe. |
| `gmcu_unregister_gamepad_button(_button)` | Function | Releases one gamepad registration and stops monitoring when the last owner unregisters the button. |
| `gmcu_o_input_hub` | Object | Persistent singleton-style controller for direction state and registered discrete keyboard/gamepad input. |
| `gmcu_o_input_hub.gmcu_get_direction()` | Method | Returns the current combined direction angle, or `undefined` when idle. |
| `gmcu_o_input_hub.gmcu_get_four_way_direction()` | Method | Reduces current input to `UP`, `DOWN`, `LEFT`, or `RIGHT`, or `undefined` when idle. |
| `gmcu_o_input_hub.gmcu_has_connected_gamepad()` | Method | Returns whether Input Hub has tracked at least one connected gamepad. |
| `gmcu_o_input_hub.gmcu_acquire_focus(_holder, _input_context)` | Method | Gives one UI subsystem exclusive input while the holder exists. |
| `gmcu_o_input_hub.gmcu_release_focus(_holder)` | Method | Releases the matching focus claim. |
| `gmcu_o_input_hub.get_current_input_context()` | Method | Returns the subsystem allowed to consume input this Step. |
| `gmcu_o_input_hub.gmcu_keyboard_key_pressed(_key, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY)` | Method | Returns whether the context received the registered `vk_*` press this Step. |
| `gmcu_o_input_hub.gmcu_keyboard_key_released(_key, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY)` | Method | Returns whether the context received the registered `vk_*` release this Step. |
| `gmcu_o_input_hub.gmcu_gamepad_button_pressed(_button, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY)` | Method | Returns whether the context received the registered `gp_*` press this Step. |
| `gmcu_o_input_hub.gmcu_gamepad_button_released(_button, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY)` | Method | Returns whether the context received the registered `gp_*` release this Step. |
| `global.gmcu_gamepad_buttons_mapping` | Global | Readable names for `gp_*` constants used by debug output. |

## Registration Model

Input Hub monitors only the keys and buttons that were registered for the
current game session.

- registration happens once per owner that needs the input to exist at all
- Event Bus subscription still happens per object that wants to react
- repeated registration is safe
- unregistering decrements usage and removes the input only when the count
  reaches zero

Mixed ownership is expected:

- bootstrap can register known gameplay inputs
- shared modules such as Dev Menu or Universal Cursor can register their own
  inputs when they initialize

## Examples

Gameplay Event Consumer:

```gml
// Bootstrap or shared init.
gmcu_register_keyboard_key(vk_escape);
gmcu_register_gamepad_button(gp_start);

// objCtrl Create.
gmcu_eventbus_subscribe(GMCU_EVENT_KEYBOARD_KEY_RELEASED);
gmcu_eventbus_subscribe(GMCU_EVENT_GAMEPAD_BUTTON_PRESSED);

on_event = function(_event_name, _event_args) {
    switch (_event_name) {
        case GMCU_EVENT_KEYBOARD_KEY_RELEASED:
            if (_event_args == vk_escape) {
                set_pause(!is_paused);
            }
            break;
        case GMCU_EVENT_GAMEPAD_BUTTON_PRESSED:
            if (_event_args == gp_start) {
                set_pause(!is_paused);
            }
            break;
    }
};
```

Gameplay Polling Consumer:

```gml
// Bootstrap or shared init.
gmcu_register_keyboard_key(vk_enter);
gmcu_register_keyboard_key(vk_left);
gmcu_register_keyboard_key(vk_right);
gmcu_register_keyboard_key(vk_up);
gmcu_register_keyboard_key(vk_down);
gmcu_register_gamepad_button(gp_start);
gmcu_register_gamepad_button(gp_padl);
gmcu_register_gamepad_button(gp_padr);
gmcu_register_gamepad_button(gp_padu);
gmcu_register_gamepad_button(gp_padd);
gmcu_register_gamepad_button(gp_face1);

// Step.
if (gmcu_o_input_hub.gmcu_keyboard_key_released(vk_enter)
|| gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_start)) {
    commit();
}
```

Shared Module-Owned Registration:

```gml
// Shared module Create / initialization.
gmcu_register_keyboard_key(vk_escape);
gmcu_register_keyboard_key(vk_enter);
gmcu_register_keyboard_key(vk_left);
gmcu_register_keyboard_key(vk_right);
gmcu_register_keyboard_key(vk_up);
gmcu_register_keyboard_key(vk_down);
gmcu_register_gamepad_button(gp_face1);
gmcu_register_gamepad_button(gp_face2);
gmcu_register_gamepad_button(gp_padl);
gmcu_register_gamepad_button(gp_padr);
gmcu_register_gamepad_button(gp_padu);
gmcu_register_gamepad_button(gp_padd);

function check_input_pressed(_key, _button) {
    if (!instance_exists(gmcu_o_input_hub)) return false;
    return gmcu_o_input_hub.gmcu_keyboard_key_pressed(_key, GMCU_INPUT_CONTEXT_DEV_MENU)
        || gmcu_o_input_hub.gmcu_gamepad_button_pressed(_button, GMCU_INPUT_CONTEXT_DEV_MENU);
}
```

## Input contexts

Input Hub assigns each registered interaction to `gameplay`, `dev_menu`, or an
active focus context such as `text_input`.

The context is assigned on press and preserved until release. If a press belongs
to Dev Menu, gameplay will not receive its release after the menu closes.

## Common `gp_*` Names

`global.gmcu_gamepad_buttons_mapping` includes readable labels for the common
buttons used by debug logs. The most useful discrete constants are:

- `gp_face1`: primary face button (`A` on Xbox, cross on PlayStation)
- `gp_face2`: secondary face button (`B` on Xbox, circle on PlayStation)
- `gp_face3`: left face button (`X` on Xbox, square on PlayStation)
- `gp_face4`: top face button (`Y` on Xbox, triangle on PlayStation)
- `gp_shoulderl`: left shoulder button
- `gp_shoulderlb`: left shoulder trigger
- `gp_shoulderr`: right shoulder button
- `gp_shoulderrb`: right shoulder trigger
- `gp_select`: select button. On PlayStation this fires when pressing the touchpad down
- `gp_start`: start/options button
- `gp_stickl`: left stick pressed as a button
- `gp_stickr`: right stick pressed as a button
- `gp_padu`: D-pad up
- `gp_padd`: D-pad down
- `gp_padl`: D-pad left
- `gp_padr`: D-pad right
- `gp_home`: home / logo button on controllers that expose it
- `gp_touchpadbutton`: dedicated touchpad button on PlayStation controllers
- `gp_paddler`: upper or primary right paddle on controllers that expose paddles
- `gp_paddlel`: upper or primary left paddle on controllers that expose paddles
- `gp_paddlerb`: lower or secondary right paddle on controllers that expose paddles
- `gp_paddlelb`: lower or secondary left paddle on controllers that expose paddles
- `gp_extra1` to `gp_extra6`: extra vendor-specific buttons that may map to anything

Input Hub supports any `vk_*` key and any discrete `gp_*` button, but only the
inputs registered for the current game are scanned each Step.

## Optional Virtual Gamepad Provider

Set `global.gmcu_virtual_gamepad_provider` to a no-argument function returning
`{ connected, buttons, axis_x, axis_y }`, or leave it `undefined`. `buttons` is an
array of held `gp_*` codes; axes are left-stick values in [-1,1], positive Y down.
Return `{ connected: false, buttons: [], axis_x: 0, axis_y: 0 }` when unavailable.
Consumers own device adapters; Common Utils has no browser-controller dependency.

Begin Step samples the provider once and combines held buttons with the first
tracked physical gamepad. Press/release edges describe the combined state: a
button releases only when neither source holds it. Disconnection still releases
held state. Virtual input uses the same `GMCU_EVENT_GAMEPAD_BUTTON_*` events and
queries as physical input, and does not occupy a physical device index.

`gmcu_has_connected_gamepad()` includes either source; `gamepads` contains only
physical indices. `gmcu_get_gamepad_axis_value(axis, input_context)` accepts `gp_axislh` or
`gp_axislv`. For each axis, greater absolute magnitude wins; physical wins ties.
Inactive contexts receive zero. Each source owns its dead zone. Movement retains
keyboard priority, then D-pad priority, then analog axes. Universal Cursor reads
these combined axes rather than accessing hardware directly.

A press retains its input context until release. Releasing after a context change
clears the held state without dispatching to an inactive context; held gameplay
directions are suppressed while Dev Menu is active.

Run `node --test tests/input-hub-gamepad.test.cjs` in the toolbox repository.
The harness executes Begin Step source with engine APIs stubbed and translates
GML dynamic struct access. It does not replace validation in GameMaker.

## Prompt device

`gmcu_o_input_hub.last_input_device` is `"keyboard"`, `"gamepad"`, or `undefined`
before a device is selected. Consumers choose their own text or artwork; treat
`undefined` as keyboard for a desktop default. An available virtual gamepad selects
`"gamepad"` before the first interaction. An idle physical connection does not.

Begin Step updates the field on any physical key press, registered gamepad button
press, or a fresh nonzero left-stick direction after source dead zones. Physical
and virtual pads share the gamepad category. Holding an axis in the same direction,
returning to neutral, and button releases do not change it. Keyboard wins an exact
same-frame tie. Dev Menu interactions update the field without changing input routing.
Losing all gamepads returns a gamepad prompt to keyboard. The field describes prompt
preference; it does not restrict accepted input or change event arguments.

Read the field when rendering a prompt so switching devices updates an open screen.

## Instance-owned focus

`gmcu_acquire_focus(holder, input_context)` creates one focus claim. Its holder
controls the claim's lifetime; its input context identifies the UI subsystem
receiving input.
The Dev Menu keeps priority, followed by the active claim, then `gameplay`.

Release the claim with `gmcu_release_focus(holder)`. A missing holder also makes
the claim inactive. Only gameplay-context edges dispatch gameplay Event Bus events.
Held and released inputs retain the context assigned when pressed, so closing UI
cannot transfer a held interaction into gameplay. [Text Input](text-input.md)
acquires focus while a field is edited.
