package funkin.game.modchart.modifiers;

import funkin.game.modchart.ScrollVelocityEvent.ScrollVelocityEventData;
import funkin.game.modchart.ScrollVelocityLane;
import funkin.game.modchart.ScrollVelocityTimeline.ScrollVelocityChange;
import funkin.game.modchart.events.ModEvent;
import funkin.game.modchart.events.ModEaseEvent;

class ScrollVelocityModifier extends Modifier {
	override function getName() return 'scrollVelocity';
	override function doesUpdate() return false;

	var sTrack:Modifier;
	var cWarp:Array<Modifier>;
	var cTrack:Array<Modifier>;
	var lanes:Array<Array<ScrollVelocityLane>> = [];
	var chartEvents:Array<ScrollVelocityEventData> = [];
	var chartRevision:Int = 0;

	public function addChartEvent(event:ScrollVelocityEventData):Void {
		chartEvents.push(event);
		chartRevision++;
	}

	override function bind() {
		sTrack = submods.get('scrollVelocityND');
		cWarp = bindColumn('scrollVelocity');
		cTrack = bindColumn('scrollVelocityND');
		lanes = [];
	}

	public function getDistance(data:Int, player:Int, timeDiff:Float):Float {
		var lane = getLane(data, player, Conductor.songPosition);
		return lane.active ? lane.distance(Conductor.songPosition + timeDiff) : timeDiff;
	}

	public function getSpawnTime(renderDistance:Float, time:Float):Float {
		var result = renderDistance;
		for (field in PlayField.fields) {
			if (field == null) continue;
			for (data in 0...field.keyCount) {
				var lane = getLane(data, field.player, time);
				if (lane.active)
					result = Math.max(result, lane.spawnTime(renderDistance) - time);
			}
		}
		return result;
	}

	function getLane(data:Int, player:Int, time:Float):ScrollVelocityLane {
		var list = lanes[player];
		if (list == null)
			lanes[player] = list = [];

		var lane = list[data];
		if (lane == null)
			list[data] = lane = new ScrollVelocityLane();

		var changed = false;
		var revision = modMgr.timeline.velocityRevision + chartRevision;
		if (lane.revision != revision) {
			lane.revision = revision;
			lane.warp.setQueued(getChanges('scrollvelocity', false, data, player));
			lane.track.setQueued(getChanges('scrollvelocitynd', true, data, player));
			changed = true;
		}

		if (time < lane.songTime) {
			lane.warp.rewind();
			lane.track.rewind();
		}

		if (lane.warp.sample(time, getValue(player), columnValue(cWarp, data, player))) changed = true;
		if (lane.track.sample(time, subVal(sTrack, player), columnValue(cTrack, data, player))) changed = true;

		if (changed || time != lane.songTime)
			lane.update(time, modMgr.scrollSpeed);

		return lane;
	}

	inline function columnValue(arr:Array<Modifier>, data:Int, player:Int):Float
		return (data >= 0 && data < arr.length && arr[data] != null) ? arr[data].getValue(player) : 1;

	function getChanges(name:String, nonDestructive:Bool, data:Int, player:Int):Array<ScrollVelocityChange> {
		var columnName = name + data;
		var events:Array<ModEvent> = [];

		for (event in modMgr.timeline.velocityEvents) {
			if (event.ignoreExecution || (event.modName != name && event.modName != columnName)) continue;
			var target = event.player;
			if (modMgr.swapPlayers && (target == 0 || target == 1)) target = 1 - target;
			if (target == player)
				events.push(event);
		}

		haxe.ds.ArraySort.sort(events, (a, b) -> a.executionStep < b.executionStep ? -1 : (a.executionStep > b.executionStep ? 1 : 0));

		var changes = [for (event in events) toChange(event)];

		for (event in chartEvents) {
			if (event.nonDestructive == nonDestructive && (event.player < 0 || event.player == player) && (event.column < 0 || event.column == data))
				changes.push(event.change);
		}

		haxe.ds.ArraySort.sort(changes, (a, b) -> a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));

		return changes;
	}

	function toChange(event:ModEvent):ScrollVelocityChange {
		var offset:Float = event.includesOffset ? 0 : ClientPrefs.data.noteOffset;
		var start = Conductor.stepToSeconds(event.executionStep) + offset;
		var change:ScrollVelocityChange = {time: start, duration: 0, velocity: event.endVal, ease: null};

		if (event is ModEaseEvent) {
			var easeEvent:ModEaseEvent = cast event;
			change.duration = Conductor.stepToSeconds(easeEvent.endStep) + offset - start;
			change.ease = easeEvent.easeFunc;
		}

		return change;
	}

	override function getSubmods() {
		var subMods:Array<String> = ['scrollVelocityND'];
		for (i in 0...PlayState.SONG.mania + 1) {
			subMods.push('scrollVelocity$i');
			subMods.push('scrollVelocityND$i');
		}
		return subMods;
	}
}
