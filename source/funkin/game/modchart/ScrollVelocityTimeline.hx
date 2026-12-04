package funkin.game.modchart;

typedef ScrollVelocityChange = {
	var time:Float;
	var duration:Float;
	var velocity:Float;
	var ease:Null<Float->Float>;
	@:optional var startVelocity:Null<Float>;
}

typedef ScrollVelocitySegment = {
	var time:Float;
	var from:Float;
	var to:Float;
	var duration:Float;
	var ease:Null<Float->Float>;
	var setStart:Bool;
}

typedef ScrollVelocityStretch = {
	var start:Float;
	var returnStart:Float;
	var end:Float;
	var returnEase:Null<Float->Float>;
	var add:Float;
}

class ScrollVelocityTimeline {
	static inline var INTEGRATE_SLICES:Int = 32;
	static inline var NORMAL_VELOCITY_RANGE:Float = 0.0001;
	static inline var REACH_CAP:Float = 8;

	public var segments(default, null):Array<ScrollVelocitySegment>;
	public var hasEvents(get, never):Bool;

	var rawStarts:Array<Float>;
	var easeAreas:Array<Float>;
	var stretches:Array<ScrollVelocityStretch>;

	public function new(?changes:Array<ScrollVelocityChange>)
		build(changes ?? []);

	inline function get_hasEvents():Bool
		return segments.length > 1;

	public function build(changes:Array<ScrollVelocityChange>):Void {
		segments = [{time: 0, from: 1, to: 1, duration: 0, ease: null, setStart: false}];

		for (change in changes) {
			var time = Math.max(0, change.time);

			while (segments.length > 1 && segments[segments.length - 1].time > time)
				segments.pop();

			var duration = (change.ease != null && change.duration > 0) ? change.duration : 0;
			segments.push({
				time: time,
				from: change.startVelocity != null ? change.startVelocity : velocityAt(time),
				to: change.velocity,
				duration: duration,
				ease: duration > 0 ? change.ease : null,
				setStart: change.startVelocity != null && duration > 0
			});
		}

		rawStarts = [0];
		for (i in 1...segments.length) {
			var previous = segments[i - 1];
			rawStarts.push(rawStarts[i - 1] + integrate(previous, previous.time, segments[i].time));
		}

		easeAreas = [for (segment in segments) integrate(segment, segment.time, segment.time + segment.duration)];

		buildStretches();
	}

	static inline function isNormal(velocity:Float):Bool
		return Math.abs(velocity - 1) <= NORMAL_VELOCITY_RANGE;

	static inline function isAway(segment:ScrollVelocitySegment):Bool
		return !isNormal(segment.to) || (segment.setStart && !isNormal(segment.from));

	function buildStretches():Void {
		stretches = [];
		var index = 1;
		while (index < segments.length) {
			if (!isAway(segments[index])) {
				index++;
				continue;
			}

			var start = segments[index].time;
			var back = index;
			while (back < segments.length && !isNormal(segments[back].to))
				back++;

			if (back >= segments.length) {
				stretches.push({start: start, returnStart: Math.POSITIVE_INFINITY, end: Math.POSITIVE_INFINITY, returnEase: null, add: 0});
				break;
			}

			var returning = segments[back];
			var end = returning.time + returning.duration;
			if (back + 1 < segments.length) end = Math.min(end, segments[back + 1].time);

			stretches.push({
				start: start,
				returnStart: returning.time,
				end: end,
				returnEase: returning.ease,
				add: (end - start) - (rawTime(end) - rawTime(start))
			});
			index = back + 1;
		}
	}

	static function velocityOf(segment:ScrollVelocitySegment, time:Float):Float {
		var ease = segment.ease;
		if (ease == null || segment.duration <= 0 || time >= segment.time + segment.duration) return segment.to;
		if (time <= segment.time) return segment.from;
		return segment.from + (segment.to - segment.from) * ease((time - segment.time) / segment.duration);
	}

	static function integrate(segment:ScrollVelocitySegment, from:Float, to:Float):Float {
		if (to <= from) return 0;
		if (segment.ease == null || segment.duration <= 0) return segment.to * (to - from);
		var easeEnd = Math.min(to, segment.time + segment.duration);
		var total:Float = 0;
		if (easeEnd > from) {
			var slice = (easeEnd - from) / INTEGRATE_SLICES;
			for (i in 0...INTEGRATE_SLICES)
				total += velocityOf(segment, from + slice * (i + 0.5)) * slice;
		}
		if (to > easeEnd) total += segment.to * (to - Math.max(easeEnd, from));
		return total;
	}

	function segmentIndexAt(time:Float):Int {
		var low = 0;
		var high = segments.length - 1;
		while (low < high) {
			var mid = (low + high + 1) >> 1;
			if (segments[mid].time <= time) low = mid;
			else high = mid - 1;
		}
		return low;
	}

	function rawTime(time:Float):Float {
		var index = segmentIndexAt(time);
		var segment = segments[index];
		var easeEnd = segment.time + segment.duration;
		if (time >= easeEnd) return rawStarts[index] + easeAreas[index] + segment.to * (time - easeEnd);
		return rawStarts[index] + integrate(segment, segment.time, time);
	}

	public function velocityAt(time:Float):Float
		return velocityOf(segments[segmentIndexAt(time)], time);

	public function position(time:Float):Float {
		if (!hasEvents || time <= 0) return time;
		return rawTime(time);
	}

	public function reach(time:Float, distance:Float):Float {
		if (!hasEvents) return time + distance;
		var limit = time + distance * REACH_CAP;
		var index = segmentIndexAt(time);
		var from = time;
		var left = distance;
		while (index < segments.length && from < limit) {
			var segment = segments[index];
			var end = (index + 1 < segments.length) ? Math.min(segments[index + 1].time, limit) : limit;
			var settled = Math.min(end, Math.max(from, segment.time + segment.duration));
			var eased = integrate(segment, from, settled);
			if (eased >= left) return settled;
			left -= eased;

			var flat = segment.to * (end - settled);
			if (segment.to > 0 && flat >= left) return settled + left / segment.to;
			left -= flat;
			from = end;
			index++;
		}
		return limit;
	}

	public function stretchStartAt(time:Float):Float {
		if (!hasEvents || time <= 0) return -1;
		for (stretch in stretches) {
			if (time < stretch.start) break;
			if (time < stretch.end) return stretch.start;
		}
		return -1;
	}

	public function visualTime(time:Float):Float {
		if (!hasEvents || time <= 0) return time;
		for (stretch in stretches) {
			if (time < stretch.start) break;
			if (time >= stretch.end) continue;

			var visual = stretch.start + rawTime(time) - rawTime(stretch.start);
			if (time < stretch.returnStart) return visual;

			var length = stretch.end - stretch.returnStart;
			var progress:Float = 1;
			var ease = stretch.returnEase;
			if (length > 0) progress = (ease != null) ? ease((time - stretch.returnStart) / length) : (time - stretch.returnStart) / length;
			return visual + stretch.add * progress;
		}
		return time;
	}
}
