if (gmcu_o_input_hub.get_current_input_context() != GMCU_INPUT_CONTEXT_TEXT_INPUT) {
    pressed = false;
    exit;
}

if (pressed && current_time >= held_due && (action == "LEFT" || action == "RIGHT" || action == "DEL")) {
    if (mouse_check_button(mb_left) || gmcu_o_input_hub.is_input_down_for_context(gmcu_get_gamepad_input_state(gp_face1), GMCU_INPUT_CONTEXT_TEXT_INPUT)) {
        held_due = current_time + 80;
        if (instance_exists(keyboard_area.target)) {
            keyboard_area.target.handle_edit_action(action);
        }
    } else {
        pressed = false;
    }
}
