package funkin.game.modchart;

import funkin.game.modchart.ScrollVelocityTimeline.ScrollVelocityChange;

class ScrollVelocityChannel {
	public var timeline(default, null):ScrollVelocityTimeline = new ScrollVelocityTimeline();

	var live:Array<ScrollVelocityChange> = [];
	var queued:Bool = false;
	var lastShared:Float = 1;
	var lastColumn:Float = 1;
	var current:Float = 1;

	public function new() {}

	public function setQueued(changes:Array<ScrollVelocityChange>):Void {
		var wasQueued = queued;
		queued = changes.length > 0;
		if (queued)
			timeline.build(changes);
		else if (wasQueued)
			rewind();
	}

	public function rewind():Void {
		if (queued) return;
		live = [];
		lastShared = lastColumn = current = 1;
		timeline.build(live);
	}

	public function sample(time:Float, shared:Float, column:Float):Bool {
		if (queued) return false;

		var value = current;
		if (column != lastColumn) value = column;
		else if (shared != lastShared) value = shared;
		lastShared = shared;
		lastColumn = column;

		if (value == current) return false;
		current = value;

		var start = Math.max(0, time);
		while (live.length > 0 && live[live.length - 1].time >= start)
			live.pop();
		live.push({time: start, duration: 0, velocity: value, ease: null});
		timeline.build(live);
		return true;
	}
}

class ScrollVelocityLane {
	public var warp(default, null):ScrollVelocityChannel = new ScrollVelocityChannel();
	public var track(default, null):ScrollVelocityChannel = new ScrollVelocityChannel();
	public var revision:Int = -1;
	public var visualTime(default, null):Float = 0;
	public var songTime(default, null):Float = Math.NEGATIVE_INFINITY;
	public var active(get, never):Bool;

	var trackNow:Float = 0;
	var lagStretchStart:Float = -1;
	var lagPixels:Float = 0;
	var lagPrevious:Float = 0;

	public function new() {}

	inline function get_active():Bool
		return warp.timeline.hasEvents || track.timeline.hasEvents;

	public function update(time:Float, scrollSpeed:Float):Void {
		var warpLine = warp.timeline;
		var stretchStart = warpLine.stretchStartAt(time);
		var lag = time - warpLine.visualTime(time);

		if (stretchStart != lagStretchStart || time < songTime)
			lagPixels = lag * scrollSpeed;
		else if (Math.abs(lag) < Math.abs(lagPrevious))
			lagPixels *= lag / lagPrevious;
		else
			lagPixels += (lag - lagPrevious) * scrollSpeed;

		lagStretchStart = stretchStart;
		lagPrevious = lag;
		songTime = time;

		if (stretchStart < 0 || Math.abs(scrollSpeed) < 0.0001)
			visualTime = time - lag;
		else
			visualTime = time - lagPixels / scrollSpeed;

		trackNow = track.timeline.position(time);
	}

	public function distance(strumTime:Float):Float
		return (track.timeline.position(strumTime) - trackNow) + (songTime - visualTime);

	public function spawnTime(renderDistance:Float):Float {
		var ahead = Math.max(songTime, visualTime) + renderDistance;
		if (!track.timeline.hasEvents) return ahead;
		return Math.max(ahead, track.timeline.reach(songTime, renderDistance + Math.max(0, visualTime - songTime)));
	}
}
