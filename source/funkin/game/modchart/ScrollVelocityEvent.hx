package funkin.game.modchart;

import flixel.tweens.FlxEase;
import funkin.backend.ChartEventParams;
import funkin.game.modchart.ScrollVelocityTimeline.ScrollVelocityChange;
import funkin.scripting.LuaUtils;

typedef ScrollVelocityEventData = {
	var change:ScrollVelocityChange;
	var player:Int;
	var column:Int;
	var nonDestructive:Bool;
}

class ScrollVelocityEvent {
	public static inline var NAME:String = 'Scroll Velocity';

	public static function parse(time:Float, values:Array<Dynamic>, stepLength:Float):ScrollVelocityEventData {
		var easeFunc = getEase(Std.string(values[2]), Std.string(values[3]));
		var duration:Float = number(values[1], 4) * stepLength;
		if (easeFunc == null || duration <= 0) {
			easeFunc = null;
			duration = 0;
		}

		var change:ScrollVelocityChange = {time: time, duration: duration, velocity: number(values[0], 1), ease: easeFunc};
		if (flag(values[4]))
			change.startVelocity = number(values[5], 1);

		return {
			change: change,
			player: index(values[6]),
			column: index(values[7]),
			nonDestructive: flag(values[8])
		};
	}

	public static function apply(modManager:ModManager, songEvents:Array<Dynamic>):Void {
		if (songEvents == null) return;

		for (songEvent in songEvents) {
			var time:Float = songEvent[0];
			var list:Array<Array<Dynamic>> = songEvent[1];
			for (data in list) {
				if (data[0] != NAME) continue;
				var values:Array<Dynamic> = cast ChartEventParams.normalize(ChartEventParams.get(NAME), data);
				modManager.addScrollVelocity(parse(time + ClientPrefs.data.noteOffset, values, Conductor.getCrotchetAtTime(time) / 4));
			}
		}
	}

	static function getEase(ease:String, direction:String):Null<Float->Float> {
		if (ease == 'INSTANT') return null;
		if (ease == 'linear') return FlxEase.linear;

		var name = (ease + direction).toLowerCase();
		if (name == 'smoothstepout') return FlxEase.smoothStepOut;
		return LuaUtils.getTweenEaseByString(name);
	}

	static function index(value:Dynamic):Int {
		var result = Std.parseInt(Std.string(value));
		return (result == null || result < 0) ? -1 : result;
	}

	static function number(value:Dynamic, fallback:Float):Float {
		var result = Std.parseFloat(Std.string(value));
		return Math.isNaN(result) ? fallback : result;
	}

	static inline function flag(value:Dynamic):Bool
		return Std.string(value) == 'true';
}
