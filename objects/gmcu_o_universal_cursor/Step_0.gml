if(!visible) return; // Skip processing inputs if cursor is not visible.

// Get the current mouse position in GUI space
var _current_mouse_x = device_mouse_x_to_gui(0);
var _current_mouse_y = device_mouse_y_to_gui(0);
if (!is_undefined(global.gmcu_gui_pointer_provider)) {
	var _pointer = global.gmcu_gui_pointer_provider();
	if (array_length(_pointer) == 2) {
		_current_mouse_x = _pointer[0];
		_current_mouse_y = _pointer[1];
	}
}

// Update cursor position if mouse moves
if(_current_mouse_x != last_mouse_x || _current_mouse_y != last_mouse_y) {
	gui_x = _current_mouse_x;
	last_mouse_x = _current_mouse_x;
	gui_y = _current_mouse_y;
	last_mouse_y = _current_mouse_y;
}

var _text_editing = instance_exists(text_input_owner);
var _overlay_open = gmcu_ui_overlay_blocks_pointer_input();
var _input_context = _overlay_open
	? GMCU_INPUT_CONTEXT_DEV_MENU
	: (_text_editing ? GMCU_INPUT_CONTEXT_TEXT_INPUT : GMCU_INPUT_CONTEXT_GAMEPLAY);

// Handle directional navigation (arrow keys or D-Pad)
var _has_input_hub = instance_exists(gmcu_o_input_hub);
if (!_overlay_open && !_text_editing && ((_has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_pressed(vk_up))
	|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_padu)))) {
    navigate(GMCU_DIRECTION_ANGLE.UP);
} else if (!_overlay_open && !_text_editing && ((_has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_pressed(vk_down))
	|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_padd)))) {
    navigate(GMCU_DIRECTION_ANGLE.DOWN);
} else if (!_overlay_open && !_text_editing && ((_has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_pressed(vk_left))
	|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_padl)))) {
    navigate(GMCU_DIRECTION_ANGLE.LEFT);
} else if (!_overlay_open && !_text_editing && ((_has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_pressed(vk_right))
	|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_padr)))) {
    navigate(GMCU_DIRECTION_ANGLE.RIGHT);
}

// Handle analog stick movement for gamepad
if (_has_input_hub) {
	var _axis_x = gmcu_o_input_hub.gmcu_get_gamepad_axis_value(gp_axislh, _input_context);
	var _axis_y = gmcu_o_input_hub.gmcu_get_gamepad_axis_value(gp_axislv, _input_context);

	if (_axis_x != 0 || _axis_y != 0) { // Each source owns its dead zone.
	    gui_x += _axis_x * analog_speed;
		gui_x = clamp(gui_x, 0, display_get_gui_width() - sprite_width);
		
	    gui_y += _axis_y * analog_speed;
		gui_y = clamp(gui_y, 0, display_get_gui_height() - sprite_height);
	}
}

if (_overlay_open) {
	if (instance_exists(hovered_interactable)) {
		hovered_interactable.on_hover_leave();
	}

	hovered_interactable = noone;
	return;
}


// Detect hovering over interactables
var _invalid_indices = ds_list_create(); // List to keep track of invalid indices

var _is_hovering = false;
for (var _i = 0; _i < ds_list_size(interactables); _i++) {
    var _interactable = interactables[| _i].instance;
	
    if (_interactable == noone || !instance_exists(_interactable)) {
        gmcu_log_error("Invalid instance subscribed to gmcu_o_universal_cursor. Make sure to unsubscribe objects in the Clean Up event.");
        ds_list_add(_invalid_indices, _i); // Mark index for removal
        continue;
    }

	if (variable_instance_exists(_interactable, "is_interactable") && !_interactable.is_interactable) {
		continue;
	}
	
	// Explicit hit dimensions support procedural UI controls without a sprite.
    if (_text_editing && !text_input_owner.can_accept_cursor_target(_interactable)) continue;
    var _hit_width = variable_instance_exists(_interactable,"hit_width") ? _interactable.hit_width : _interactable.sprite_width;
    var _hit_height = variable_instance_exists(_interactable,"hit_height") ? _interactable.hit_height : _interactable.sprite_height;
    // Define interactable boundaries based on its GUI position and dimensions
	var _interactable_x = _interactable.x - (_hit_width / 2);
	var _interactable_y = _interactable.y - (_hit_height / 2);
	var _interactable_width = _hit_width;
	var _interactable_height = _hit_height;
	
    if (point_in_rectangle(gui_x, gui_y, _interactable_x, _interactable_y, _interactable_x + _interactable_width, _interactable_y + _interactable_height)) {
		if(hovered_interactable != _interactable) { // New interactable hover detected
			if(instance_exists(hovered_interactable)) {
				try {
					hovered_interactable.on_hover_leave(); // Trigger exit event on previously hovered interactable
				} catch(_exception) {
					gmcu_log_exception(_exception, "on_hover_leave");
					ds_list_add(_invalid_indices, _i); // Mark index for removal
					continue;
				}
			}
			
			hovered_interactable = _interactable;
			
			try {
				hovered_interactable.on_hover_enter(); // Trigger enter event on new interactable
			} catch(_exception) {
				gmcu_log_exception(_exception, "on_hover_enter");
				ds_list_add(_invalid_indices, _i); // Mark index for removal
				continue;
			}
		}
        _is_hovering = true;
        break;
    }
}

var _invalid_indices_count = ds_list_size(_invalid_indices);
if(_invalid_indices_count) {
	// Remove all invalid indices from the subscribers list after the loop
	for (var _j = 0; _j < _invalid_indices_count; _j++) {
	    var _index_to_remove = _invalid_indices[| _j];
	    ds_list_delete(interactables, _index_to_remove);
	}
	var _interactables_count = ds_list_size(interactables);
	gmcu_log_warn(string(_invalid_indices_count) + " invalid indices were detected to be subscribed in gmcu_o_universal_cursor and have been unsubscribed. " + string(_interactables_count) + " remain subscribed.");
}

// Clean up the temporary list
ds_list_destroy(_invalid_indices);

// Handle hover exit if not hovering over any interactable
if(!_is_hovering) {
	if(instance_exists(hovered_interactable)) {
		hovered_interactable.on_hover_leave(); // Trigger hover exit on previously hovered interactable
	}
	hovered_interactable = noone;
}

// Check for interaction events if hovering over an interactable
if(_is_hovering && hovered_interactable != noone) {
	// Trigger on_pressed for different input methods
	if (mouse_check_button_pressed(mb_left)
		|| (!_text_editing && _has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_pressed(vk_enter))
		|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_pressed(gp_face1, _input_context))) {
		hovered_interactable.on_pressed();
	}
	
	// Trigger on_released for different input methods
	if (instance_exists(hovered_interactable) && (mouse_check_button_released(mb_left)
		|| (!_text_editing && _has_input_hub && gmcu_o_input_hub.gmcu_keyboard_key_released(vk_enter))
		|| (_has_input_hub && gmcu_o_input_hub.gmcu_gamepad_button_released(gp_face1, _input_context)))) {
		hovered_interactable.on_released();
	}
}
