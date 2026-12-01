if (!instance_exists(target) || gmcu_o_input_hub.get_current_input_context() != GMCU_INPUT_CONTEXT_TEXT_INPUT) {
    nav_button = -1;
    exit;
}

// D-pad navigation buttons.
var buttons = [gp_padl, gp_padr, gp_padu, gp_padd];
// Matching cursor directions.
var directions = [GMCU_DIRECTION_ANGLE.LEFT, GMCU_DIRECTION_ANGLE.RIGHT, GMCU_DIRECTION_ANGLE.UP, GMCU_DIRECTION_ANGLE.DOWN];
// Held direction index.
var held = -1;
for (var direction_index = 0; direction_index < array_length(buttons); direction_index++) {
    if (gmcu_o_input_hub.is_input_down_for_context(gmcu_get_gamepad_input_state(buttons[direction_index]), GMCU_INPUT_CONTEXT_TEXT_INPUT)) {
        held = direction_index;
        break;
    }
}

if (held == -1) {
    nav_button = -1;
} else if (held != nav_button) {
    nav_button = held;
    nav_due = current_time + 400;
    navigate(directions[held]);
}
else if (current_time >= nav_due) {
    nav_due = current_time + 80;
    navigate(directions[held]);
}
