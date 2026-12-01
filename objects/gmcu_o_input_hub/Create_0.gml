if (gmcu_singleton()) { return; }

focus_claim = { 		// Temporary input focus held by one live UI instance.
	holder: noone, 		// Instance responsible for releasing the focus.
	input_context: "" 	// UI subsystem allowed to consume input while focused.
};

gamepads = [];
virtual_gamepad_connected = false;
// Prompt device stays undecided until input is used or a virtual pad is available.
last_input_device = undefined;
prompt_axis_x = 0;
prompt_axis_y = 0;
gamepad_axis_x = 0;
gamepad_axis_y = 0;
h_axis = 0;
v_axis = 0;
gmcu_input_registration_ensure_init();

/**
 * @description Gives a live instance exclusive access to an input context.
 * @param {Id.Instance} _holder Instance responsible for releasing the focus.
 * @param {String} _input_context UI subsystem that receives input while the holder exists.
 * @returns {Bool} True when the focus claim was accepted.
 */
function gmcu_acquire_focus(_holder, _input_context) {
	if (!instance_exists(_holder)) {
		gmcu_log_error("Input Hub cannot assign focus to a missing instance.");
		return false;
	}

	if (!is_string(_input_context) || string_length(_input_context) == 0) {
		gmcu_log_error("Input Hub requires a non-empty input context.");
		return false;
	}

	focus_claim.holder = _holder;
	focus_claim.input_context = _input_context;
	return true;
}

/**
 * @description Releases focus when the requesting instance holds it.
 * @param {Id.Instance} _holder Instance that acquired the focus.
 * @returns {Bool} True when the matching focus claim was released.
 */
function gmcu_release_focus(_holder) {
	if (focus_claim.holder != _holder) {
		return false;
	}

	focus_claim.holder = noone;
	focus_claim.input_context = "";
	return true;
}

/**
 * @description Returns the context allowed to consume input this Step.
 * @returns {String} Dev Menu, active focus context, or gameplay.
 */
function get_current_input_context() {
	if (gmcu_dev_menu_is_open()) return GMCU_INPUT_CONTEXT_DEV_MENU;
	if (instance_exists(focus_claim.holder)) return focus_claim.input_context;
	return GMCU_INPUT_CONTEXT_GAMEPLAY;
}

/**
 * @description Returns whether the requested press belongs to an input context.
 * @param {Struct|Undefined} _input_state Registered input state.
 * @param {String} _input_context Context requesting the interaction.
 * @returns {Bool} True when the context receives the press this Step.
 */
function is_input_pressed_for_context(_input_state, _input_context) {
	if (is_undefined(_input_state)) return false;
	return _input_state.pressed
		&& _input_state.input_context == _input_context
		&& get_current_input_context() == _input_context;
}

/**
 * @description Returns whether the requested release belongs to an input context.
 * @param {Struct|Undefined} _input_state Registered input state.
 * @param {String} _input_context Context requesting the interaction.
 * @returns {Bool} True when the context receives the release this Step.
 */
function is_input_released_for_context(_input_state, _input_context) {
	if (is_undefined(_input_state)) return false;
	return _input_state.released
		&& _input_state.input_context == _input_context
		&& get_current_input_context() == _input_context;
}

/**
 * @description Returns whether an input context owns the held state.
 * @param {Struct|Undefined} _input_state Registered input state.
 * @param {String} _input_context Context requesting the interaction.
 * @returns {Bool} True while the context holds the interaction.
 */
function is_input_down_for_context(_input_state, _input_context) {
	if (is_undefined(_input_state)) return false;
	return _input_state.is_down
		&& _input_state.input_context == _input_context
		&& get_current_input_context() == _input_context;
}

/**
 * @description Returns the current combined keyboard or gamepad direction.
 * @returns {Real|Undefined} GameMaker direction angle, or undefined when idle.
 */
function gmcu_get_direction() {
	if(h_axis != 0 || v_axis != 0) {
		return point_direction(0, 0, h_axis, v_axis);
	} else {
		return undefined;
	}
}

/**
 * @description Returns whether Input Hub has tracked at least one connected gamepad.
 * @returns {Bool} True when a gamepad is connected.
 */
function gmcu_has_connected_gamepad() {
	return array_length(gamepads) > 0 || virtual_gamepad_connected;
}

/**
 * @description Checks whether a registered keyboard key was released for an input context this Step.
 * @param {Real} _key GameMaker vk_* key constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True when the context received the release this Step.
 */
function gmcu_keyboard_key_released(_key, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_released_for_context(gmcu_get_keyboard_input_state(_key), _input_context);
}

/**
 * @description Checks whether a registered keyboard key was pressed for an input context this Step.
 * @param {Real} _key GameMaker vk_* key constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True when the context received the press this Step.
 */
function gmcu_keyboard_key_pressed(_key, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_pressed_for_context(gmcu_get_keyboard_input_state(_key), _input_context);
}

/**
 * @description Checks whether a registered keyboard key remains held for an input context.
 * @param {Real} _key GameMaker vk_* key constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True while the context holds the key.
 */
function gmcu_keyboard_key_down(_key, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_down_for_context(gmcu_get_keyboard_input_state(_key), _input_context);
}

/**
 * @description Reduces the current input direction to one of four cardinal angles.
 * @returns {Real|Undefined} A cardinal GMCU_DIRECTION_ANGLE value, or undefined when idle.
 */
function gmcu_get_four_way_direction() {
	var _dir = gmcu_get_direction();
	if(_dir == undefined) {
		return undefined;
	}
	
	var _x = round(lengthdir_x(1, _dir));
	var _y = round(lengthdir_y(1, _dir));
	
	if(abs(_y) > abs(_x)) { // vertical movement
		if(_y > 0) {
			return GMCU_DIRECTION_ANGLE.UP; // 90
		} else {
			return GMCU_DIRECTION_ANGLE.DOWN; // 270
		}
	} else { // horizontal movement
		if(_x > 0) {
			return GMCU_DIRECTION_ANGLE.RIGHT; // 0
		} else {
			return GMCU_DIRECTION_ANGLE.LEFT; // 180
		}
	}
}

/**
 * @description Checks whether a gamepad button was released across physical and virtual gamepads this Step.
 * @param {Real} _button GameMaker gp_* button constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True when a connected gamepad released the button.
 */
function gmcu_gamepad_button_released(_button, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_released_for_context(gmcu_get_gamepad_input_state(_button), _input_context);
}

/**
 * @description Checks whether a gamepad button was pressed across physical and virtual gamepads this Step.
 * @param {Real} _button GameMaker gp_* button constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True when a connected gamepad pressed the button.
 */
function gmcu_gamepad_button_pressed(_button, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_pressed_for_context(gmcu_get_gamepad_input_state(_button), _input_context);
}

/**
 * @description Checks whether a registered gamepad button remains held for an input context.
 * @param {Real} _button GameMaker gp_* button constant.
 * @param {String} _input_context Optional input context. Defaults to gameplay.
 * @returns {Bool} True while the context holds the button.
 */
function gmcu_gamepad_button_down(_button, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	return is_input_down_for_context(gmcu_get_gamepad_input_state(_button), _input_context);
}

/**
 * @description Reads the combined left stick for an input context.
 * @param {Real} _axis gp_axislh or gp_axislv.
 * @param {String} _input_context Gameplay by default; inactive contexts receive zero.
 * @returns {Real} Axis in [-1,1], with positive Y pointing down.
 */
function gmcu_get_gamepad_axis_value(_axis, _input_context = GMCU_INPUT_CONTEXT_GAMEPLAY) {
	if (get_current_input_context() != _input_context) return 0;
	switch (_axis) {
		case gp_axislh: return gamepad_axis_x;
		case gp_axislv: return gamepad_axis_y;
	}
	show_error("Input Hub supports left-stick axes only.", true);
	return 0;
}
