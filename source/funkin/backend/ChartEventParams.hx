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
	static var splits:Map<String, Int> = new Map();

	public static var easeChoices:Array<String> = ['linear', 'sine', 'quad', 'cube', 'quart', 'quint', 'expo', 'circ', 'smoothStep', 'smootherStep', 'back', 'bounce', 'elastic'];
	public static var easeTypes:Array<String> = ['in', 'out', 'inout'];

	static var defaultEvents:Map<String, Array<ChartEventParam>> = [
		'Dadbattle Spotlight' => [
			{name: 'Mode', type: TInt(0, 3, 1), defaultValue: '0'}
		],
		'Hey!' => [
			{name: 'Character', type: TDropDown(['Both', 'BF', 'GF']), defaultValue: 'Both'},
			{name: 'Duration', type: TFloat(0, 10, 0.1, 2), defaultValue: '0.6'}
		],
		'Set GF Speed' => [
			{name: 'Speed', type: TInt(1, 16, 1), defaultValue: '1'}
		],
		'Philly Glow' => [
			{name: 'Mode', type: TInt(0, 2, 1), defaultValue: '0'}
		],
		'Kill Henchmen' => [],
		'Add Camera Zoom' => [
			{name: 'Camera Zoom', type: TFloat(-5, 5, 0.005, 3), defaultValue: '0.015'},
			{name: 'HUD Zoom', type: TFloat(-5, 5, 0.005, 3), defaultValue: '0.03'}
		],
		'BG Freaks Expression' => [],
		'Trigger BG Ghouls' => [],
		'Play Animation' => [
			{name: 'Animation', type: TString, defaultValue: ''},
			{name: 'Character', type: TPlayer, defaultValue: '0'}
		],
		'Camera Follow Pos' => [
			{name: 'X', type: TString, defaultValue: ''},
			{name: 'Y', type: TString, defaultValue: ''}
		],
		'Alt Idle Animation' => [
			{name: 'Character', type: TPlayer, defaultValue: '0'},
			{name: 'Postfix', type: TString, defaultValue: ''}
		],
		'Screen Shake' => [
			{name: 'Camera Duration', type: TFloat(0, 30, 0.1, 2), defaultValue: '0'},
			{name: 'Camera Intensity', type: TFloat(0, 1, 0.005, 3), defaultValue: '0'},
			{name: 'HUD Duration', type: TFloat(0, 30, 0.1, 2), defaultValue: '0'},
			{name: 'HUD Intensity', type: TFloat(0, 1, 0.005, 3), defaultValue: '0'}
		],
		'Change Character' => [
			{name: 'Character', type: TPlayer, defaultValue: '1'},
			{name: 'New Character', type: TString, defaultValue: ''}
		],
		'Change Scroll Speed' => [
			{name: 'Multiplier', type: TFloat(0, 10, 0.05, 2), defaultValue: '1'},
			{name: 'Duration (seconds)', type: TFloat(0, 60, 0.1, 2), defaultValue: '0'},
			{name: 'Ease', type: TDropDown(easeChoices), defaultValue: 'linear'},
			{name: 'Ease Type', type: TDropDown(easeTypes), defaultValue: 'in'}
		],
		'Set Property' => [
			{name: 'Variable', type: TString, defaultValue: ''},
			{name: 'Value', type: TString, defaultValue: ''}
		],
		'Play Sound' => [
			{name: 'Sound File', type: TString, defaultValue: ''},
			{name: 'Volume', type: TFloat(0, 1, 0.1, 2), defaultValue: '1'}
		],
		'Camera Zoom' => [
			{name: 'Zoom', type: TFloat(0, 10, 0.05, 2), defaultValue: '1'},
			{name: 'Duration (-1 = Set zoom)', type: TFloat(-1, 60, 0.1, 2), defaultValue: '-1'},
			{name: 'Ease', type: TDropDown(easeChoices), defaultValue: 'linear'},
			{name: 'Ease Type', type: TDropDown(easeTypes), defaultValue: 'in'},
			{name: 'Multiplicative?', type: TBool, defaultValue: 'false'}
		],
		'Focus Camera' => [
			{name: 'Pos X', type: TString, defaultValue: ''},
			{name: 'Pos Y', type: TString, defaultValue: ''},
			{name: 'Offset X', type: TFloat(-9999, 9999, 1, 0), defaultValue: '0'},
			{name: 'Offset Y', type: TFloat(-9999, 9999, 1, 0), defaultValue: '0'}
		],
		'Set Cam Ofs' => [
			{name: 'Character', type: TDropDown(['All', 'BF', 'Dad', 'GF']), defaultValue: 'All'},
			{name: 'Offset', type: TInt(-9999, 9999, 1), defaultValue: '0'}
		],
		'Modchart Event' => [
			{name: 'Action', type: TDropDown(['Set', 'Ease']), defaultValue: 'Set'},
			{name: 'Modifier', type: TString, defaultValue: ''},
			{name: 'Time (beats)', type: TFloat(0, 9999, 0.01, 2), defaultValue: '0'},
			{name: 'Value', type: TFloat(-999999, 999999, 0.01, 2), defaultValue: '0'},
			{name: 'Ease', type: TString, defaultValue: 'linear'},
			{name: 'Player (-1 = all)', type: TInt(-1, 15, 1), defaultValue: '-1'}
		],
		'HScript Call' => [
			{name: 'Function', type: TString, defaultValue: ''},
			{name: 'Args', type: TString, defaultValue: ''}
		],
		'Lyrics' => [
			{name: 'Text', type: TString, defaultValue: ''},
			{name: 'Border Alpha', type: TFloat(0, 1, 0.1, 2), defaultValue: '0.5'},
			{name: 'Text Size', type: TInt(1, 999, 1), defaultValue: '32'},
			{name: 'Text Color', type: TColor, defaultValue: 'FFFFFF'},
			{name: 'Border Color', type: TColor, defaultValue: '000000'}
		],
		'Camera Focus' => [
			{name: 'Target', type: TPlayer, defaultValue: '1'},
			{name: 'Tween Movement', type: TBool, defaultValue: 'false'},
			{name: 'Tween Time (steps)', type: TFloat(0, 999, 0.25, 3), defaultValue: '4'},
			{name: 'Ease', type: TDropDown(easeChoices), defaultValue: 'linear'},
			{name: 'Ease Type', type: TDropDown(easeTypes), defaultValue: 'in'},
			{name: 'Offset X', type: TFloat(-9999, 9999, 1, 2), defaultValue: '0'},
			{name: 'Offset Y', type: TFloat(-9999, 9999, 1, 2), defaultValue: '0'}
		],
		'Change BPM' => [
			{name: 'BPM', type: TFloat(1, 999, 1, 3), defaultValue: '120'}
		],
		'Scroll Velocity' => [
			{name: 'Velocity', type: TFloat(-10, 999, 0.1, 2), defaultValue: '1'},
			{name: 'Duration (steps)', type: TFloat(0, 999, 0.5, 2), defaultValue: '4'},
			{name: 'Ease', type: TDropDown(['linear', 'INSTANT', 'sine', 'quad', 'cube', 'quart', 'quint', 'expo', 'smoothStep', 'smootherStep', 'elastic', 'back', 'bounce', 'circ']), defaultValue: 'linear'},
			{name: 'Ease Direction', type: TDropDown(['In', 'Out', 'InOut']), defaultValue: 'In'},
			{name: 'Use Start Velocity', type: TBool, defaultValue: 'false'},
			{name: 'Start Velocity', type: TFloat(-10, 999, 0.1, 2), defaultValue: '1'},
			{name: 'Target Strumline', type: TPlayerAll, defaultValue: '-1'},
			{name: 'Column (-1 = all)', type: TInt(-1, 99, 1), defaultValue: '-1'},
			{name: 'Non Destructive', type: TBool, defaultValue: 'false'}
		],
		'Set Shader Value' => [  // I have something planned for this. TRUST THE PROCESS
			{name: 'Shader', type: TString, defaultValue: ''},
			{name: 'Uniform', type: TString, defaultValue: ''},
			{name: 'Value', type: TString, defaultValue: '0'},
			{name: 'Duration (steps)', type: TFloat(0, 999, 0.25, 2), defaultValue: '0'},
			{name: 'Ease', type: TDropDown(easeChoices), defaultValue: 'linear'},
			{name: 'Ease Type', type: TDropDown(easeTypes), defaultValue: 'in'}
		]
	];

	static var defaultSplits:Map<String, Int> = [
		'Change Scroll Speed' => 1,
		'Camera Zoom' => 1,
		'Focus Camera' => 4,
		'Modchart Event' => 6
	];

	public static function clearCache():Void {
		cache = new Map();
		splits = new Map();
	}

	public static function get(eventName:String):Array<ChartEventParam> {
		if(eventName == null || eventName == '')
			return null;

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
						result.push({
							name: p.name != null ? Std.string(p.name) : 'Param',
							type: parseType(p.type != null ? Std.string(p.type) : 'String'),
							defaultValue: p.defaultValue != null ? Std.string(p.defaultValue) : ''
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

	static function parseType(raw:String):ChartParamType {
		raw = raw.trim();

		var typeName:String = raw;
		var inner:String = '';
		var open:Int = raw.indexOf('(');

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
				var min:Int = args.length > 0 && Std.parseInt(args[0]) != null ? Std.parseInt(args[0]) : -999;
				var max:Int = args.length > 1 && Std.parseInt(args[1]) != null ? Std.parseInt(args[1]) : 999;
				var step:Int = args.length > 2 && Std.parseInt(args[2]) != null ? Std.parseInt(args[2]) : 1;
				return TInt(min, max, step);

			case 'float':
				var min:Float = args.length > 0 && !Math.isNaN(Std.parseFloat(args[0])) ? Std.parseFloat(args[0]) : -999;
				var max:Float = args.length > 1 && !Math.isNaN(Std.parseFloat(args[1])) ? Std.parseFloat(args[1]) : 999;
				var step:Float = args.length > 2 && !Math.isNaN(Std.parseFloat(args[2])) ? Std.parseFloat(args[2]) : 0.1;
				var precision:Int = args.length > 3 && Std.parseInt(args[3]) != null ? Std.parseInt(args[3]) : 2;
				return TFloat(min, max, step, precision);

			case 'player':
				return TPlayer;

			case 'playerall':
				return TPlayerAll;

			case 'dropdown':
				var choices:Array<String> = [];
				var quote:String = '';
				var current:String = '';
				for(i in 0...inner.length){
					var c:String = inner.charAt(i);
					if(quote == ''){
						if(c == "'" || c == '"'){
							quote = c;
							current = '';
						}
					} else if(c == quote){
						choices.push(current);
						quote = '';
					} else {
						current += c;
					}
				}
				return TDropDown(choices);

			case 'color':
				return TColor;

			default:
				return TString;
		}
	}

	public static function playerNames():Array<String> {
		var song = PlayState.SONG;
		var list:Array<String> = [];

		for(i in 0...song.lanes){
			var name:String = 'Player ' + (i + 1);

			if(i == 0)
				name = song.player2;
			else if(i == 1)
				name = song.player1;
			else if(i == 2)
				name = song.gfVersion;
			else if(song.extraPlayers != null && song.extraPlayers[i - 3] != null && song.extraPlayers[i - 3] != '')
				name = song.extraPlayers[i - 3];

			list.push(i + '. ' + name);
		}

		return list;
	}

	static function normalizeColor(raw:String):String {
		if(raw == null)
			return null;

		var hex:String = raw.trim();
		if(hex.startsWith('#'))
			hex = hex.substr(1);
		else if(hex.startsWith('0x') || hex.startsWith('0X'))
			hex = hex.substr(2);

		if(hex.length == 8)
			hex = hex.substr(2);

		if(hex.length != 6)
			return null;

		hex = hex.toUpperCase();
		for(i in 0...hex.length){
			if('0123456789ABCDEF'.indexOf(hex.charAt(i)) < 0)
				return null;
		}

		return hex;
	}

	public static function defaultOf(param:ChartEventParam):String {
		var raw:String = param.defaultValue != null ? param.defaultValue : '';

		switch(param.type){
			case TBool:
				return raw.toLowerCase() == 'true' ? 'true' : 'false';

			case TInt(_, _, _), TPlayer:
				var value:Null<Int> = Std.parseInt(raw);
				return value != null ? Std.string(value) : '0';

			case TPlayerAll:
				var value:Null<Int> = Std.parseInt(raw);
				return value != null && value >= 0 ? Std.string(value) : '-1';

			case TFloat(_, _, _, _):
				var value:Float = Std.parseFloat(raw);
				return !Math.isNaN(value) ? Std.string(value) : '0';

			case TDropDown(choices):
				if(choices.contains(raw))
					return raw;
				return choices.length > 0 ? choices[0] : '';

			case TColor:
				var color:String = normalizeColor(raw);
				return color != null ? color : 'FFFFFF';

			default:
				return raw;
		}
	}

	static function sanitize(param:ChartEventParam, raw:String):String {
		if(raw == null)
			return defaultOf(param);

		raw = raw.trim();
		var low:String = raw.toLowerCase();

		switch(param.type){
			case TBool:
				if(low == 'true' || low == '1')
					return 'true';
				if(low == 'false' || low == '0')
					return 'false';
				return defaultOf(param);

			case TInt(_, _, _):
				var value:Null<Int> = Std.parseInt(raw);
				return value != null ? Std.string(value) : defaultOf(param);

			case TPlayer:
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
				return value != null ? Std.string(value) : defaultOf(param);

			case TPlayerAll:
				if(low == 'all' || low == 'both')
					return '-1';
				if(low == 'player')
					return '1';

				var value:Null<Int> = Std.parseInt(raw);
				if(value != null)
					return Std.string(value < 0 ? -1 : value);

				return sanitize({name: param.name, type: TPlayer, defaultValue: '-1'}, raw);

			case TDropDown(choices):
				for(choice in choices){
					if(choice.toLowerCase() == low)
						return choice;
				}
				return defaultOf(param);

			case TColor:
				var color:String = normalizeColor(raw);
				return color != null ? color : defaultOf(param);

			case TFloat(_, _, _, _):
				return !Math.isNaN(Std.parseFloat(raw)) ? raw : defaultOf(param);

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

	static function legacySplit(eventName:String, count:Int):Int {
		var split:Int = -1;

		if(defaultSplits.exists(eventName))
			split = defaultSplits.get(eventName);
		else if(splits.exists(eventName))
			split = splits.get(eventName);

		if(split < 0)
			return Math.ceil(count / 2);

		return split > count ? count : split;
	}

	public static function normalize(definition:Array<ChartEventParam>, data:Array<Dynamic>, forceLegacy:Bool = false):Array<String> {
		var count:Int = definition.length;
		var stored:Int = data.length - 1;
		var result:Array<String> = [];

		var positional:Bool = stored == count || stored > 2;

		if(!positional && !forceLegacy){
			positional = !defaultSplits.exists(Std.string(data[0])) && !splits.exists(Std.string(data[0]));
			for(i in 1...data.length){
				if(data[i] != null && Std.string(data[i]).indexOf(',') >= 0)
					positional = false;
			}
		}

		if(positional){
			for(n in 0...count)
				result.push(sanitize(definition[n], data[n + 1] != null ? Std.string(data[n + 1]) : null));
			return result;
		}

		var firstCount:Int = legacySplit(Std.string(data[0]), count);
		var value1:String = data[1] != null ? Std.string(data[1]) : '';
		var value2:String = data[2] != null ? Std.string(data[2]) : '';

		for(v in fitGroup(value1, definition.slice(0, firstCount)))
			result.push(v);

		for(v in fitGroup(value2, definition.slice(firstCount)))
			result.push(v);

		return result;
	}

	static function fitGroup(value:String, defs:Array<ChartEventParam>):Array<String> {
		var result:Array<String> = [];
		var pieces:Array<String> = value.trim() != '' ? value.split(',') : [];

		for(i in 0...defs.length){
			var piece:String = null;

			if(i < pieces.length){
				var isLastString:Bool = i == defs.length - 1 && defs[i].type == TString;
				piece = isLastString ? pieces.slice(i).join(',') : pieces[i];

				if(piece.trim() == '')
					piece = null;
			}

			result.push(sanitize(defs[i], piece));
		}

		return result;
	}

	public static function convert(param:ChartEventParam, raw:String, round:Bool = false):Dynamic {
		var clean:String = sanitize(param, raw);

		switch(param.type){
			case TBool:
				return clean == 'true';

			case TInt(_, _, _), TPlayer, TPlayerAll:
				return Std.parseInt(clean);

			case TFloat(_, _, _, precision):
				var value:Float = Std.parseFloat(clean);
				if(!round)
					return value;
				var factor:Float = Math.pow(10, precision);
				return Math.round(value * factor) / factor;

			default:
				return clean;
		}
	}

	public static function serializeEvents(events:Array<Dynamic>):Array<Dynamic> {
		var result:Array<Dynamic> = [];

		for(event in events){
			if(event == null || event[1] == null)
				continue;

			var subs:Array<Dynamic> = event[1];
			var newSubs:Array<Dynamic> = [];

			for(sub in subs){
				var name:String = Std.string(sub[0]);
				var definition:Array<ChartEventParam> = get(name);

				if(definition == null){
					newSubs.push(sub.copy());
					continue;
				}

				var values:Array<String> = normalize(definition, sub);
				var saved:Array<Dynamic> = [name];

				for(n => param in definition)
					saved.push(convert(param, values[n], true));

				newSubs.push(saved);
			}

			result.push([event[0], newSubs]);
		}

		return result;
	}

	public static function legacyValuesOf(data:Array<Dynamic>, ?eventName:String):Array<String> {
		var params:Array<Dynamic> = data.slice(1);

		if(params.length > 2)
			return toLegacyValues(params, eventName);

		return [
			params[0] != null ? Std.string(params[0]) : '',
			params[1] != null ? Std.string(params[1]) : ''
		];
	}

	public static function toLegacyValues(params:Array<Dynamic>, ?eventName:String):Array<String> {
		var texts:Array<String> = [];
		for(p in params)
			texts.push(p != null ? Std.string(p) : '');

		var split:Int = eventName != null ? legacySplit(eventName, texts.length) : Math.ceil(texts.length / 2);

		return [texts.slice(0, split).join(','), texts.slice(split).join(',')];
	}
}
