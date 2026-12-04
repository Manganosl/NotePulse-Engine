package funkin.backend;

import haxe.Json;

using StringTools;

enum ChartParamType
{
	TBool;
	TInt(min:Int, max:Int, step:Int);
	TFloat(min:Float, max:Float, step:Float, precision:Int);
	TString;
	TPlayer;
	TPlayerAll;
	TDropDown(choices:Array<String>);
	TColor;
}

typedef ChartEventParam = {
	name:String,
	type:ChartParamType,
	defaultValue:String
}

class ChartEventParams {
	static var cache:Map<String, Array<ChartEventParam>> = new Map();
	static var defaultEvents:Map<String, Array<ChartEventParam>> = null;
	static var defaultSplits:Map<String, Int> = new Map();
	static var splits:Map<String, Int> = new Map();

	static var easeChoices:String = "DropDown(['linear', 'sine', 'quad', 'cube', 'quart', 'quint', 'expo', 'circ', 'smoothStep', 'smootherStep', 'back', 'bounce', 'elastic'])";
	static var easeTypeChoices:String = "DropDown(['in', 'out', 'inout'])";

	public static function clearCache():Void {
		cache = new Map();
		splits = new Map();
	}

	public static function get(eventName:String):Array<ChartEventParam> {
		if(eventName == null || eventName == '')
			return null;

		addDefaultEvents();

		if(defaultEvents.exists(eventName))
			return defaultEvents.get(eventName);

		if(cache.exists(eventName))
			return cache.get(eventName);

		var result:Array<ChartEventParam> = null;
		var path:String = 'custom_events/' + eventName + '.json';

		if(Paths.fileExists(path, TEXT)){
			try {
				var data:Dynamic = Json.parse(Paths.getTextFromFile(path));
				if(data != null && data.params != null){
					result = [];
					var list:Array<Dynamic> = data.params;
					for(p in list){
						var name:String = 'Param';
						if(p.name != null)
							name = Std.string(p.name);

						var typeText:String = 'String';
						if(p.type != null)
							typeText = Std.string(p.type);

						var defaultValue:String = '';
						if(p.defaultValue != null)
							defaultValue = Std.string(p.defaultValue);

						result.push({
							name: name,
							type: parseType(typeText),
							defaultValue: defaultValue
						});
					}

					if(data.legacySplit != null)
						splits.set(eventName, Std.int(data.legacySplit));
				}
			} catch (e:Dynamic){
				Log.error('Error parsing ' + path + ': ' + e);
				result = null;
			}
		}

		cache.set(eventName, result);
		return result;
	}

	public static function parseType(raw:String):ChartParamType {
		raw = raw.trim();

		var open:Int = raw.indexOf('(');
		var typeName:String = raw;
		var inner:String = '';

		if(open >= 0){
			typeName = raw.substr(0, open).trim();
			if(raw.endsWith(')'))
				inner = raw.substring(open + 1, raw.length - 1);
		}

		var args:Array<String> = [];
		for(piece in inner.split(','))
			args.push(piece.trim());

		switch(typeName.toLowerCase()){
			case 'bool':
				return TBool;

			case 'int':
				var min:Int = -999;
				var max:Int = 999;
				var step:Int = 1;

				if(args.length > 0 && Std.parseInt(args[0]) != null)
					min = Std.parseInt(args[0]);
				if(args.length > 1 && Std.parseInt(args[1]) != null)
					max = Std.parseInt(args[1]);
				if(args.length > 2 && Std.parseInt(args[2]) != null)
					step = Std.parseInt(args[2]);

				return TInt(min, max, step);

			case 'float':
				var min:Float = -999;
				var max:Float = 999;
				var step:Float = 0.1;
				var precision:Int = 2;

				if(args.length > 0 && !Math.isNaN(Std.parseFloat(args[0])))
					min = Std.parseFloat(args[0]);
				if(args.length > 1 && !Math.isNaN(Std.parseFloat(args[1])))
					max = Std.parseFloat(args[1]);
				if(args.length > 2 && !Math.isNaN(Std.parseFloat(args[2])))
					step = Std.parseFloat(args[2]);
				if(args.length > 3 && Std.parseInt(args[3]) != null)
					precision = Std.parseInt(args[3]);

				return TFloat(min, max, step, precision);

			case 'player':
				return TPlayer;

			case 'playerall':
				return TPlayerAll;

			case 'dropdown':
				return TDropDown(parseQuoted(inner));

			case 'color':
				return TColor;

			default:
				return TString;
		}
	}

	static function parseQuoted(text:String):Array<String> {
		var result:Array<String> = [];
		var quote:String = '';
		var current:String = '';

		for(i in 0...text.length){
			var c:String = text.charAt(i);

			if(quote == ''){
				if(c == "'" || c == '"'){
					quote = c;
					current = '';
				}
			} else if(c == quote){
				result.push(current);
				quote = '';
			} else {
				current += c;
			}
		}

		return result;
	}

	static function makeParam(name:String, type:String, defaultValue:String = ''):ChartEventParam {
		return {
			name: name,
			type: parseType(type),
			defaultValue: defaultValue
		};
	}

	static function addEvent(name:String, params:Array<ChartEventParam>, split:Int = -1):Void {
		defaultEvents.set(name, params);
		if(split >= 0)
			defaultSplits.set(name, split);
	}

	static function addDefaultEvents():Void {
		if(defaultEvents != null)
			return;

		defaultEvents = new Map();
		defaultSplits = new Map();

		addEvent('Dadbattle Spotlight', [makeParam('Mode', 'Int(0, 3, 1)', '0')]);
		addEvent('Hey!', [
			makeParam('Character', "DropDown(['Both', 'BF', 'GF'])", 'Both'),
			makeParam('Duration', 'Float(0, 10, 0.1, 2)', '0.6')
		]);
		addEvent('Set GF Speed', [makeParam('Speed', 'Int(1, 16, 1)', '1')]);
		addEvent('Philly Glow', [makeParam('Mode', 'Int(0, 2, 1)', '0')]);
		addEvent('Kill Henchmen', []);
		addEvent('Add Camera Zoom', [
			makeParam('Camera Zoom', 'Float(-5, 5, 0.005, 3)', '0.015'),
			makeParam('HUD Zoom', 'Float(-5, 5, 0.005, 3)', '0.03')
		]);
		addEvent('BG Freaks Expression', []);
		addEvent('Trigger BG Ghouls', []);
		addEvent('Play Animation', [
			makeParam('Animation', 'String'),
			makeParam('Character', 'Player', '0')
		]);
		addEvent('Camera Follow Pos', [
			makeParam('X', 'String'),
			makeParam('Y', 'String')
		]);
		addEvent('Alt Idle Animation', [
			makeParam('Character', 'Player', '0'),
			makeParam('Postfix', 'String')
		]);
		addEvent('Screen Shake', [
			makeParam('Camera Duration', 'Float(0, 30, 0.1, 2)', '0'),
			makeParam('Camera Intensity', 'Float(0, 1, 0.005, 3)', '0'),
			makeParam('HUD Duration', 'Float(0, 30, 0.1, 2)', '0'),
			makeParam('HUD Intensity', 'Float(0, 1, 0.005, 3)', '0')
		]);
		addEvent('Change Character', [
			makeParam('Character', 'Player', '1'),
			makeParam('New Character', 'String')
		]);
		addEvent('Change Scroll Speed', [
			makeParam('Multiplier', 'Float(0, 10, 0.05, 2)', '1'),
			makeParam('Duration (seconds)', 'Float(0, 60, 0.1, 2)', '0'),
			makeParam('Ease', easeChoices, 'linear'),
			makeParam('Ease Type', easeTypeChoices, 'in')
		], 1);
		addEvent('Set Property', [
			makeParam('Variable', 'String'),
			makeParam('Value', 'String')
		]);
		addEvent('Play Sound', [
			makeParam('Sound File', 'String'),
			makeParam('Volume', 'Float(0, 1, 0.1, 2)', '1')
		]);
		addEvent('Camera Zoom', [
			makeParam('Zoom', 'Float(0, 10, 0.05, 2)', '1'),
			makeParam('Duration (-1 = only default zoom)', 'Float(-1, 60, 0.1, 2)', '-1'),
			makeParam('Ease', 'String', 'linear')
		], 1);
		addEvent('Focus Camera', [
			makeParam('Pos X', 'String'),
			makeParam('Pos Y', 'String'),
			makeParam('Offset X', 'Float(-9999, 9999, 1, 0)', '0'),
			makeParam('Offset Y', 'Float(-9999, 9999, 1, 0)', '0')
		], 4);
		addEvent('Set Cam Ofs', [
			makeParam('Character', "DropDown(['All', 'BF', 'Dad', 'GF'])", 'All'),
			makeParam('Offset', 'Int(-9999, 9999, 1)', '0')
		]);
		addEvent('Modchart Event', [
			makeParam('Action', "DropDown(['Set', 'Ease'])", 'Set'),
			makeParam('Modifier', 'String'),
			makeParam('Time (beats)', 'Float(0, 9999, 0.01, 2)', '0'),
			makeParam('Value', 'Float(-999999, 999999, 0.01, 2)', '0'),
			makeParam('Ease', 'String', 'linear'),
			makeParam('Player (-1 = all)', 'Int(-1, 15, 1)', '-1')
		], 6);
		addEvent('HScript Call', [
			makeParam('Function', 'String'),
			makeParam('Args', 'String')
		]);
		addEvent('Lyrics', [
			makeParam('Text', 'String'),
			makeParam('Border Alpha', 'Float(0, 1, 0.1, 2)', '0.5'),
			makeParam('Text Size', 'Int(1, 999, 1)', '32'),
			makeParam('Text Color', 'Color', 'FFFFFF'),
			makeParam('Border Color', 'Color', '000000')
		]);
		addEvent('Camera Focus', [
			makeParam('Target', 'Player', '1'),
			makeParam('Tween Movement', 'Bool', 'false'),
			makeParam('Tween Time (steps)', 'Float(0, 999, 0.25, 3)', '4'),
			makeParam('Ease', easeChoices, 'linear'),
			makeParam('Ease Type', easeTypeChoices, 'in'),
			makeParam('Offset X', 'Float(-9999, 9999, 1, 2)', '0'),
			makeParam('Offset Y', 'Float(-9999, 9999, 1, 2)', '0')
		]);
		addEvent('Change BPM', [makeParam('BPM', 'Float(1, 999, 1, 3)', '120')]);
		addEvent('Scroll Velocity', [
			makeParam('Velocity', 'Float(-10, 999, 0.1, 2)', '1'),
			makeParam('Duration (steps)', 'Float(0, 999, 0.5, 2)', '4'),
			makeParam('Ease', "DropDown(['linear', 'INSTANT', 'sine', 'quad', 'cube', 'quart', 'quint', 'expo', 'smoothStep', 'smootherStep', 'elastic', 'back', 'bounce', 'circ'])", 'linear'),
			makeParam('Ease Direction', "DropDown(['In', 'Out', 'InOut'])", 'In'),
			makeParam('Use Start Velocity', 'Bool', 'false'),
			makeParam('Start Velocity', 'Float(-10, 999, 0.1, 2)', '1'),
			makeParam('Target Strumline', 'PlayerAll', '-1'),
			makeParam('Column (-1 = all)', 'Int(-1, 99, 1)', '-1'),
			makeParam('Non Destructive', 'Bool', 'false')
		]);
	}

	public static function playerNames():Array<String> {
		var song = PlayState.SONG;
		var list:Array<String> = [];

		for(i in 0...song.lanes){
			var name:String = switch(i){
				case 0: song.player2;
				case 1: song.player1;
				case 2: song.gfVersion;
				default:
					var extra:String = null;
					if(song.extraPlayers != null)
						extra = song.extraPlayers[i - 3];

					if(extra != null && extra != '')
						extra;
					else
						'Player ' + (i + 1);
			}

			list.push(i + '. ' + name);
		}

		return list;
	}

	public static function normalizeColor(raw:String):String {
		if(raw == null)
			return null;

		var hex:String = raw.trim();
		if(hex.startsWith('#'))
			hex = hex.substr(1);
		else if(hex.startsWith('0x') || hex.startsWith('0X'))
			hex = hex.substr(2);

		if(hex.length == 8)
			hex = hex.substr(2);

		var valid = ~/^[0-9a-fA-F]+$/;
		if(hex.length != 6 || !valid.match(hex))
			return null;

		return hex.toUpperCase();
	}

	public static function defaultOf(param:ChartEventParam):String {
		var raw:String = '';
		if(param.defaultValue != null)
			raw = param.defaultValue;

		switch(param.type){
			case TBool:
				if(raw.toLowerCase() == 'true')
					return 'true';
				return 'false';

			case TInt(_, _, _), TPlayer:
				var value:Null<Int> = Std.parseInt(raw);
				if(value == null)
					return '0';
				return Std.string(value);

			case TPlayerAll:
				var value:Null<Int> = Std.parseInt(raw);
				if(value == null || value < 0)
					return '-1';
				return Std.string(value);

			case TFloat(_, _, _, _):
				var value:Float = Std.parseFloat(raw);
				if(Math.isNaN(value))
					return '0';
				return Std.string(value);

			case TDropDown(choices):
				if(choices.contains(raw))
					return raw;
				if(choices.length > 0)
					return choices[0];
				return '';

			case TColor:
				var color:String = normalizeColor(raw);
				if(color == null)
					return 'FFFFFF';
				return color;

			default:
				return raw;
		}
	}

	public static function sanitize(param:ChartEventParam, raw:String):String {
		if(raw == null)
			return defaultOf(param);

		raw = raw.trim();
		switch(param.type){
			case TBool:
				var low:String = raw.toLowerCase();
				if(low == 'true' || low == '1')
					return 'true';
				if(low == 'false' || low == '0')
					return 'false';
				return defaultOf(param);

			case TInt(_, _, _):
				var value:Null<Int> = Std.parseInt(raw);
				if(value == null)
					return defaultOf(param);
				return Std.string(value);

			case TPlayer:
				var low:String = raw.toLowerCase();
				if(low == 'dad' || low == 'opponent')
					return '0';
				if(low == 'bf' || low == 'boyfriend')
					return '1';
				if(low == 'gf' || low == 'girlfriend')
					return '2';

				if(low.startsWith('extra')){
					var extra:Null<Int> = Std.parseInt(low.substr(5));
					if(extra != null && extra >= 0)
						return Std.string(3 + extra);
				}

				var value:Null<Int> = Std.parseInt(raw);
				if(value == null)
					return defaultOf(param);
				return Std.string(value);

			case TPlayerAll:
				var low:String = raw.toLowerCase();
				if(low == 'all' || low == 'both')
					return '-1';
				if(low == 'player')
					return '1';

				var value:Null<Int> = Std.parseInt(raw);
				if(value != null)
					return Std.string(value < 0 ? -1 : value);

				var named:String = sanitize({name: param.name, type: TPlayer, defaultValue: '-1'}, raw);
				return named;

			case TDropDown(choices):
				for(choice in choices){
					if(choice.toLowerCase() == raw.toLowerCase())
						return choice;
				}
				return defaultOf(param);

			case TColor:
				var color:String = normalizeColor(raw);
				if(color == null)
					return defaultOf(param);
				return color;

			case TFloat(_, _, _, _):
				var value:Float = Std.parseFloat(raw);
				if(Math.isNaN(value))
					return defaultOf(param);
				return raw;

			default:
				return raw;
		}
	}

	public static function defaults(params:Array<ChartEventParam>):Array<String> {
		var result:Array<String> = [];
		for(param in params)
			result.push(defaultOf(param));
		return result;
	}

	public static function legacySplit(eventName:String, count:Int):Int {
		var split:Int = -1;

		if(defaultSplits.exists(eventName))
			split = defaultSplits.get(eventName);
		else if(splits.exists(eventName))
			split = splits.get(eventName);

		if(split < 0)
			return Math.ceil(count / 2);

		if(split > count)
			return count;
		return split;
	}

	public static function hasLegacySplit(eventName:String):Bool {
		if(defaultSplits.exists(eventName))
			return true;
		return splits.exists(eventName);
	}

	static function looksPositional(data:Array<Dynamic>):Bool {
		if(hasLegacySplit(Std.string(data[0])))
			return false;

		for(i in 1...data.length){
			if(data[i] != null && Std.string(data[i]).indexOf(',') >= 0)
				return false;
		}

		return true;
	}

	public static function normalize(definition:Array<ChartEventParam>, data:Array<Dynamic>, forceLegacy:Bool = false):Array<String> {
		var count:Int = definition.length;
		var stored:Int = data.length - 1;
		var result:Array<String> = [];

		var positional:Bool = false;
		if(stored == count || stored > 2)
			positional = true;
		else if(!forceLegacy && looksPositional(data))
			positional = true;

		if(positional){
			for(n in 0...count){
				var value:String = null;
				if(data[n + 1] != null)
					value = Std.string(data[n + 1]);
				result.push(sanitize(definition[n], value));
			}
			return result;
		}

		var value1:String = '';
		if(data[1] != null)
			value1 = Std.string(data[1]);

		var value2:String = '';
		if(data[2] != null)
			value2 = Std.string(data[2]);

		var firstCount:Int = legacySplit(Std.string(data[0]), count);

		for(v in fitGroup(value1, definition.slice(0, firstCount)))
			result.push(v);

		for(v in fitGroup(value2, definition.slice(firstCount)))
			result.push(v);

		return result;
	}

	static function fitGroup(value:String, defs:Array<ChartEventParam>):Array<String> {
		var result:Array<String> = [];

		if(defs.length == 0)
			return result;

		var pieces:Array<String> = [];
		if(value.trim() != '')
			pieces = value.split(',');

		for(i in 0...defs.length){
			var piece:String = null;

			if(i < pieces.length){
				var isLast:Bool = (i == defs.length - 1);
				var isString:Bool = switch(defs[i].type){
					case TString: true;
					default: false;
				}
				if(isLast && isString)
					piece = pieces.slice(i).join(',');
				else
					piece = pieces[i];

				if(piece.trim() == '')
					piece = null;
			}
			result.push(sanitize(defs[i], piece));
		}
		return result;
	}

	public static function convert(param:ChartEventParam, raw:String):Dynamic {
		var clean:String = sanitize(param, raw);
		switch(param.type){
			case TBool:
				return clean == 'true';
			case TInt(_, _, _), TPlayer, TPlayerAll:
				return Std.parseInt(clean);
			case TFloat(_, _, _, _):
				return Std.parseFloat(clean);
			default:
				return clean;
		}
	}

	public static function typedParam(param:ChartEventParam, raw:String):Dynamic {
		var clean:String = sanitize(param, raw);
		switch(param.type){
			case TBool:
				return clean == 'true';
			case TInt(_, _, _), TPlayer, TPlayerAll:
				return Std.parseInt(clean);
			case TFloat(_, _, _, precision):
				var factor:Float = Math.pow(10, precision);
				return Math.round(Std.parseFloat(clean) * factor) / factor;
			default:
				return clean;
		}
	}

	public static function serializeSub(sub:Array<Dynamic>):Array<Dynamic> {
		var name:String = Std.string(sub[0]);
		var definition:Array<ChartEventParam> = get(name);

		if(definition == null)
			return sub.copy();

		var values:Array<String> = normalize(definition, sub);
		var result:Array<Dynamic> = [name];

		for(n => param in definition)
			result.push(typedParam(param, values[n]));

		return result;
	}

	public static function serializeEvents(events:Array<Dynamic>):Array<Dynamic> {
		var result:Array<Dynamic> = [];
		for(event in events){
			if(event == null || event[1] == null)
				continue;

			var subs:Array<Dynamic> = event[1];
			var newSubs:Array<Dynamic> = [];

			for(sub in subs)
				newSubs.push(serializeSub(sub));

			result.push([event[0], newSubs]);
		}
		return result;
	}

	public static function legacyValuesOf(data:Array<Dynamic>, ?eventName:String):Array<String> {
		var params:Array<Dynamic> = data.slice(1);
		if(params.length > 2)
			return toLegacyValues(params, eventName);

		var value1:String = '';
		if(params[0] != null)
			value1 = Std.string(params[0]);

		var value2:String = '';
		if(params[1] != null)
			value2 = Std.string(params[1]);

		return [value1, value2];
	}

	public static function toLegacyValues(params:Array<Dynamic>, ?eventName:String):Array<String> {
		var texts:Array<String> = [];
		for(p in params){
			if(p != null)
				texts.push(Std.string(p));
			else
				texts.push('');
		}

		var split:Int = Math.ceil(texts.length / 2);
		if(eventName != null)
			split = legacySplit(eventName, texts.length);

		return [texts.slice(0, split).join(','), texts.slice(split).join(',')];
	}
}
