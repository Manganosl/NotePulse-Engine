package funkin.states.editors.content;

import haxe.ds.ArraySort;
import flixel.group.FlxGroup;
import flixel.util.FlxStringUtil;
import funkin.game.modchart.ScrollVelocityEvent;
import funkin.game.modchart.ScrollVelocityTimeline;
import funkin.game.modchart.ScrollVelocityTimeline.ScrollVelocityChange;
import funkin.scripting.LuaUtils;
import funkin.states.editors.content.MetaNote.EventMetaNote;

typedef ScrollSpeedChange = {
	var time:Float;
	var duration:Float;
	var speed:Float;
	var ease:Float->Float;
}

class ScrollVelocityGhost extends FlxGroup {
	static inline var HEIGHT:Int = 4;
	static inline var SAME_RANGE:Float = 0.5;
	static inline var LAG_SLICE_MS:Float = 20;
	static inline var LAG_MAX_SLICES:Int = 512;

	var gridX:Float;
	var cellSize:Int;
	var eventWidth:Int;
	var laneWidth:Int;

	var eventPart:FlxSprite;
	var bars:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var timelines:Array<ScrollVelocityTimeline> = [];
	var speeds:Array<ScrollSpeedChange> = [];
	var visuals:Array<Float> = [];
	var baseSpeed:Float = 1;
	var signature:String = null;
	var lastTime:Float = Math.NaN; 

	public function new(gridX:Float, cellSize:Int, columns:Int, lanes:Int, hasEventColumn:Bool){
		super();
		this.gridX = gridX;
		this.cellSize = cellSize;
		eventWidth = hasEventColumn ? cellSize : 0;
		laneWidth = cellSize * columns;

		eventPart = makeBar(gridX, cellSize);

		for(i in 0...lanes){
			bars.push(makeBar(gridX + eventWidth + laneWidth * i, laneWidth));
			timelines.push(new ScrollVelocityTimeline());
			visuals.push(0);
		}

		for(i in 0...lanes){
			var label = new FlxText(0, 0, 0, '', 12);
			label.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.scrollFactor.set(1, 0);
			label.alpha = 0.8;
			label.visible = false;
			labels.push(label);
			add(label);
		}
	}

	function makeBar(x:Float, width:Int){
		var bar = new FlxSprite(x, 0).makeGraphic(1, 1, FlxColor.WHITE);
		bar.setGraphicSize(width, HEIGHT);
		bar.updateHitbox();
		bar.scrollFactor.set(1, 0);
		bar.alpha = 0.4;
		bar.visible = false;
		add(bar);
		return bar;
	}

	public function refresh(events:Array<EventMetaNote>, songSpeed:Float, songTime:Float, scrollY:Float, timeToY:Float->Float){
		var changed = rebuild(events, songSpeed);

		if(changed || songTime != lastTime){
			lastTime = songTime;
			for(i => timeline in timelines)
				visuals[i] = visualTime(timeline, songTime);
		}

		var songY = timeToY(songTime);
		var shown:Array<Bool> = [];
		var shared = true;

		for(i => bar in bars){
			var visual = visuals[i];
			var y = timeToY(visual);
			var visible = Math.abs(visual - songTime) > SAME_RANGE && Math.abs(y - songY) >= HEIGHT;
			shown.push(visible);
			bar.visible = visible;
			bar.y = y - scrollY - HEIGHT / 2;
			if(!visible || Math.abs(visual - visuals[0]) > SAME_RANGE)
				shared = false;
		}

		eventPart.visible = shared && eventWidth > 0 && bars.length > 0;
		if(eventPart.visible)
			eventPart.y = bars[0].y;

		for(i => label in labels){
			label.visible = shown[i] && (i == 0 || !shown[i - 1] || Math.abs(visuals[i] - visuals[i - 1]) > SAME_RANGE);
			if(!label.visible) continue;

			label.x = (shared && i == 0) ? gridX : bars[i].x;
			label.y = bars[i].y - 16;
			var text = FlxStringUtil.formatTime(Math.max(0, visuals[i]) / 1000, true);
			if(label.text != text)
				label.text = text;
		}
	}

	function rebuild(events:Array<EventMetaNote>, songSpeed:Float){
		var parts:Array<String> = [Std.string(songSpeed), Std.string(Conductor.bpm)];
		for(change in Conductor.bpmChangeMap)
			parts.push(change.songTime + ':' + change.bpm);

		for(event in events) {
			if(event == null) continue;
			for(sub in event.events){
				if(sub[0] == ScrollVelocityEvent.NAME || sub[0] == 'Change Scroll Speed' || isVelocityModchart(sub))
					parts.push(event.strumTime + ':' + sub.join(','));
			}
		}

		var next = parts.join('|');
		if(next == signature) return false;
		signature = next;

		var sorted = [for (event in events) if (event != null) event];
		ArraySort.sort(sorted, (a, b) -> a.strumTime < b.strumTime ? -1 : (a.strumTime > b.strumTime ? 1 : 0));

		var changes:Array<Array<ScrollVelocityChange>> = [for (i in 0...timelines.length) []];
		var chartChanges:Array<Array<ScrollVelocityChange>> = [for (i in 0...timelines.length) []];
		baseSpeed = songSpeed;
		speeds = [];

		for(event in sorted){
			var time = event.strumTime;
			for(sub in event.events){
				if(sub[0] == 'Change Scroll Speed')
					addSpeed(time, sub, songSpeed);
				else if(isVelocityModchart(sub))
					addModchart(changes, time, sub);
				else if(sub[0] == ScrollVelocityEvent.NAME){
					var values:Array<Dynamic> = [for (n in 1...sub.length) sub[n]];
					var data = ScrollVelocityEvent.parse(time, values, Conductor.getCrotchetAtTime(time) / 4);
					if(data.nonDestructive || data.column >= 0) continue;

					addChange(chartChanges, data.player, data.change);
				}
			}
		}

		for(i => timeline in timelines){
			var list = changes[i].concat(chartChanges[i]);
			ArraySort.sort(list, (a, b) -> a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
			timeline.build(list);
		}

		return true;
	}

	function isVelocityModchart(sub:Array<String>)
		return sub[0] == 'Modchart Event' && sub[2] != null && sub[2].toLowerCase() == 'scrollvelocity';

	function addModchart(lists:Array<Array<ScrollVelocityChange>>, time:Float, sub:Array<String>){
		var velocity = Std.parseFloat(sub[4]);
		if(Math.isNaN(velocity)) return;

		var change:ScrollVelocityChange = {time: time, duration: 0, velocity: velocity, ease: null};

		if(sub[1] == 'Ease'){
			var beats = Std.parseFloat(sub[3]);
			if(!Math.isNaN(beats) && beats > 0){
				change.duration = Conductor.beatToSeconds(Conductor.getBeat(time) + beats) - time;
				change.ease = LuaUtils.getTweenEaseByString(sub[5]);
			}
		}

		var player = Std.parseInt(sub[6]);
		addChange(lists, player == null ? -1 : player, change);
	}

	function addChange(lists:Array<Array<ScrollVelocityChange>>, player:Int, change:ScrollVelocityChange){
		for(i => list in lists){
			if(player == -1 || player == i)
				list.push(change);
		}
	}

	function addSpeed(time:Float, sub:Array<String>, songSpeed:Float){
		var multiplier = Std.parseFloat(sub[1]);
		if(Math.isNaN(multiplier)) multiplier = 1;
		var duration = Std.parseFloat(sub[2]);
		if(Math.isNaN(duration) || duration <= 0.01) duration = 0;
		var ease = sub[3] == 'linear' ? 'linear' : sub[3] + sub[4];

		speeds.push({time: time, duration: duration * 1000, speed: songSpeed * multiplier, ease: LuaUtils.getTweenEaseByString(ease)});
	}

	function speedAt(time:Float){
		var speed = baseSpeed;
		for(i => change in speeds){
			if (change.time > time) break;

			var until = time;
			if(i + 1 < speeds.length)
				until = Math.min(until, speeds[i + 1].time);

			if(change.duration <= 0 || until >= change.time + change.duration)
				speed = change.speed;
			else
				speed += (change.speed - speed) * change.ease((until - change.time) / change.duration);
		}
		return speed;
	}

	function visualTime(timeline:ScrollVelocityTimeline, time:Float){
		var start = timeline.stretchStartAt(time);
		if(start < 0) return timeline.visualTime(time);

		var slices = Std.int(Math.min(LAG_MAX_SLICES, Math.max(1, Math.ceil((time - start) / LAG_SLICE_MS))));
		var previous = start - timeline.visualTime(start);
		var lagPixels = previous * speedAt(start);

		for(i in 1...slices + 1){
			var at = start + (time - start) * i / slices;
			var lag = at - timeline.visualTime(at);
			if(Math.abs(lag) < Math.abs(previous))
				lagPixels *= lag / previous;
			else
				lagPixels += (lag - previous) * speedAt(at);
			previous = lag;
		}

		var speed = speedAt(time);
		return Math.abs(speed) < 0.0001 ? time - previous : time - lagPixels / speed;
	}
}
