package funkin.data;

import flixel.input.gamepad.FlxGamepadButton;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.gamepad.mappings.FlxGamepadMapping;
import flixel.input.keyboard.FlxKey;

typedef CustomControl = {
	var name:String; // This is the identifier
	var display:String; // This is what is shown on the controls menu
	var group:String; // The section it should be in the controls menu
	var mod:String; // Dont worry about this
	var fromJson:Bool; // This either
}

class Controls
{
	//Keeping same use cases on stuff for it to be easier to understand/use
	//I'd have removed it but this makes it a lot less annoying to use in my opinion

	//You do NOT have to create these variables/getters for adding new keys,
	//but you will instead have to use:
	//   controls.justPressed("ui_up")   instead of   controls.UI_UP

	//Dumb but easily usable code, or Smart but complicated? Your choice.
	//Also idk how to use macros they're weird as fuck lol

	// Pressed buttons (directions)
	public var UI_UP_P(get, never):Bool;
	public var UI_DOWN_P(get, never):Bool;
	public var UI_LEFT_P(get, never):Bool;
	public var UI_RIGHT_P(get, never):Bool;
	public var NOTE_UP_P(get, never):Bool;
	public var NOTE_DOWN_P(get, never):Bool;
	public var NOTE_LEFT_P(get, never):Bool;
	public var NOTE_RIGHT_P(get, never):Bool;
	private function get_UI_UP_P() return justPressed('ui_up');
	private function get_UI_DOWN_P() return justPressed('ui_down');
	private function get_UI_LEFT_P() return justPressed('ui_left');
	private function get_UI_RIGHT_P() return justPressed('ui_right');
	private function get_NOTE_UP_P() return justPressed('note_up');
	private function get_NOTE_DOWN_P() return justPressed('note_down');
	private function get_NOTE_LEFT_P() return justPressed('note_left');
	private function get_NOTE_RIGHT_P() return justPressed('note_right');

	// Held buttons (directions)
	public var UI_UP(get, never):Bool;
	public var UI_DOWN(get, never):Bool;
	public var UI_LEFT(get, never):Bool;
	public var UI_RIGHT(get, never):Bool;
	public var NOTE_UP(get, never):Bool;
	public var NOTE_DOWN(get, never):Bool;
	public var NOTE_LEFT(get, never):Bool;
	public var NOTE_RIGHT(get, never):Bool;
	private function get_UI_UP() return pressed('ui_up');
	private function get_UI_DOWN() return pressed('ui_down');
	private function get_UI_LEFT() return pressed('ui_left');
	private function get_UI_RIGHT() return pressed('ui_right');
	private function get_NOTE_UP() return pressed('note_up');
	private function get_NOTE_DOWN() return pressed('note_down');
	private function get_NOTE_LEFT() return pressed('note_left');
	private function get_NOTE_RIGHT() return pressed('note_right');

	// Released buttons (directions)
	public var UI_UP_R(get, never):Bool;
	public var UI_DOWN_R(get, never):Bool;
	public var UI_LEFT_R(get, never):Bool;
	public var UI_RIGHT_R(get, never):Bool;
	public var NOTE_UP_R(get, never):Bool;
	public var NOTE_DOWN_R(get, never):Bool;
	public var NOTE_LEFT_R(get, never):Bool;
	public var NOTE_RIGHT_R(get, never):Bool;
	private function get_UI_UP_R() return justReleased('ui_up');
	private function get_UI_DOWN_R() return justReleased('ui_down');
	private function get_UI_LEFT_R() return justReleased('ui_left');
	private function get_UI_RIGHT_R() return justReleased('ui_right');
	private function get_NOTE_UP_R() return justReleased('note_up');
	private function get_NOTE_DOWN_R() return justReleased('note_down');
	private function get_NOTE_LEFT_R() return justReleased('note_left');
	private function get_NOTE_RIGHT_R() return justReleased('note_right');


	// Pressed buttons (others)
	public var ACCEPT(get, never):Bool;
	public var BACK(get, never):Bool;
	public var PAUSE(get, never):Bool;
	public var RESET(get, never):Bool;
	private function get_ACCEPT() return justPressed('accept');
	private function get_BACK() return justPressed('back');
	private function get_PAUSE() return justPressed('pause');
	private function get_RESET() return justPressed('reset');

	//Gamepad & Keyboard stuff
	public var keyboardBinds:Map<String, Array<FlxKey>>;
	public var gamepadBinds:Map<String, Array<FlxGamepadInputID>>;
	public function justPressed(key:String)
		return anyJustPressed(keyboardBinds[key], gamepadBinds[key]);

	public function pressed(key:String)
		return anyPressed(keyboardBinds[key], gamepadBinds[key]);

	public function justReleased(key:String)
		return anyJustReleased(keyboardBinds[key], gamepadBinds[key]);

	public function anyJustPressed(keys:Array<FlxKey>, buttons:Array<FlxGamepadInputID>):Bool {
		var result:Bool = (FlxG.keys.anyJustPressed(keys) == true);
		if(result) controllerMode = false;

		return result || _myGamepadJustPressed(buttons) == true;
	}

	public function anyPressed(keys:Array<FlxKey>, buttons:Array<FlxGamepadInputID>):Bool {
		var result:Bool = (FlxG.keys.anyPressed(keys) == true);
		if(result) controllerMode = false;

		return result || _myGamepadPressed(buttons) == true;
	}

	public function anyJustReleased(keys:Array<FlxKey>, buttons:Array<FlxGamepadInputID>):Bool {
		var result:Bool = (FlxG.keys.anyJustReleased(keys) == true);
		if(result) controllerMode = false;

		return result || _myGamepadJustReleased(buttons) == true;
	}

	public var controllerMode:Bool = false;
	private function _myGamepadJustPressed(keys:Array<FlxGamepadInputID>):Bool
	{
		if(keys != null)
		{
			for (key in keys)
			{
				if (FlxG.gamepads.anyJustPressed(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}
	private function _myGamepadPressed(keys:Array<FlxGamepadInputID>):Bool
	{
		if(keys != null)
		{
			for (key in keys)
			{
				if (FlxG.gamepads.anyPressed(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}
	private function _myGamepadJustReleased(keys:Array<FlxGamepadInputID>):Bool
	{
		if(keys != null)
		{
			for (key in keys)
			{
				if (FlxG.gamepads.anyJustReleased(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}

	// Alright, here's the mindfuck
	public static var customControls:Map<String, CustomControl> = [];
	public static var customOrder:Array<String> = [];
	public static var version:Int = 0;

	public function setPrivate(name:String, keys:Array<FlxKey>, buttons:Array<FlxGamepadInputID>){
		keyboardBinds.set(name, keys.copy());
		gamepadBinds.set(name, buttons.copy());
	}

	public function removePrivate(name:String){
		keyboardBinds.remove(name);
		gamepadBinds.remove(name);
	}

	public function register(name:String, ?keys:Dynamic, ?buttons:Dynamic, ?display:String, ?group:String, fromJson:Bool = false){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		if(name.length == 0) return null;

		var parts = name.split('_key_');
		var isNoteBind = parts.length == 2 && Std.parseInt(parts[0]) != null && Std.parseInt(parts[1]) != null;
		var isBuiltIn = (keyboardBinds.exists(name) || gamepadBinds.exists(name)) && !customControls.exists(name);
		if(name.charAt(0) == '_' || isNoteBind || isBuiltIn){
			Log.warn('The control "$name" is already registered in the engine');
			return null;
		}

		var defKeys = parseKeys(keys);
		var defButtons = parseButtons(buttons);
		var mod = Mods.currentModDirectory ?? '';
		customControls.set(name, {
			name: name,
			display: (display != null && display.length > 0) ? display : name,
			group: (group != null && group.length > 0) ? group : (mod.length > 0 ? mod : 'MODS'),
			mod: mod,
			fromJson: fromJson
		});
		if(!customOrder.contains(name)) customOrder.push(name);

		ClientPrefs.defaultKeys?.set(name, defKeys.copy());
		ClientPrefs.defaultButtons?.set(name, defButtons.copy());

		if(!keyboardBinds.exists(name))
			keyboardBinds.set(name, ClientPrefs.getSavedKeys(name) ?? defKeys.copy());
		if(!gamepadBinds.exists(name))
			gamepadBinds.set(name, ClientPrefs.getSavedButtons(name) ?? defButtons.copy());

		return name;
	}

	public function unregister(name:String){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		if(!customControls.exists(name)) return false;

		customControls.remove(name);
		customOrder.remove(name);
		keyboardBinds.remove(name);
		gamepadBinds.remove(name);
		ClientPrefs.defaultKeys?.remove(name);
		ClientPrefs.defaultButtons?.remove(name);
		return true;
	}

	public function getCustomControls()
		return [for(name in customOrder) if(customControls.exists(name)) customControls.get(name)];

	public function setKeys(name:String, keys:Dynamic){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		if(!keyboardBinds.exists(name)) return false;
		keyboardBinds.set(name, parseKeys(keys));
		version++;
		return true;
	}

	public function setButtons(name:String, buttons:Dynamic){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		if(!gamepadBinds.exists(name)) return false;
		gamepadBinds.set(name, parseButtons(buttons));
		version++;
		return true;
	}

	public function getKeys(name:String){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		return keyboardBinds.get(name);
	}

	public function getButtons(name:String){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		return gamepadBinds.get(name);
	}

	public function resetControl(name:String){
		name = name == null ? '' : name.trim().toLowerCase().replace(' ', '_');
		var keys = ClientPrefs.defaultKeys?.get(name);
		var buttons = ClientPrefs.defaultButtons?.get(name);
		if(keys != null) keyboardBinds.set(name, keys.copy());
		if(buttons != null) gamepadBinds.set(name, buttons.copy());
		return keys != null || buttons != null;
	}

	public function reloadJsonControls(){
		var seen:Array<String> = [];
		#if sys
		for(file in Mods.directoriesWithFile(Paths.getSharedPath(), 'data/controls.json')){
			try {
				var list:Array<Dynamic> = haxe.Json.parse(sys.io.File.getContent(file)).controls;
				if(list == null) continue;
				for(entry in list){
					var n = register(entry.name, entry.keyboard, entry.gamepad, entry.display, entry.group, true);
					if (n != null) seen.push(n);
				}
			} catch (e:Dynamic){
				Log.warn('Could not reload the controls JSON $file: $e');
			}
		}
		#end

		for(name in customOrder.copy()){
			var c = customControls.get(name);
			if(c != null && c.fromJson && !seen.contains(name)) unregister(name);
		}
	}

	public static function parseKey(v:Dynamic){
		if(Std.isOfType(v, String)) return FlxKey.fromString(v);
		if(Std.isOfType(v, Float)) return Std.int(v);
		return FlxKey.NONE;
	}

	public static function parseButton(v:Dynamic){
		if(Std.isOfType(v, String)) return FlxGamepadInputID.fromString(v);
		if(Std.isOfType(v, Float)) return Std.int(v);
		return FlxGamepadInputID.NONE;
	}

	public static function parseKeys(v:Dynamic){
		var out:Array<FlxKey> = [];
		var items:Array<Dynamic> = Std.isOfType(v, Array) ? v : [v];
		for(item in items){
			var k = parseKey(item);
			if(k != FlxKey.NONE) out.push(k);
		}
		return out;
	}

	public static function parseButtons(v:Dynamic){
		var out:Array<FlxGamepadInputID> = [];
		var items:Array<Dynamic> = Std.isOfType(v, Array) ? v : [v];
		for(item in items){
			var b = parseButton(item);
			if(b != FlxGamepadInputID.NONE) out.push(b);
		}
		return out;
	}

	// IGNORE THESE
	public static var instance:Controls;
	public function new()
	{
		keyboardBinds = ClientPrefs.keyBinds;
		gamepadBinds = ClientPrefs.gamepadBinds;
	}
}