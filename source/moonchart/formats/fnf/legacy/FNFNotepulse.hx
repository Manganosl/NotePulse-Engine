package moonchart.formats.fnf.legacy;

import moonchart.backend.FormatData;
import moonchart.backend.Timing;
import moonchart.backend.Util;
import moonchart.formats.BasicFormat;
import moonchart.formats.fnf.FNFCodename;
import moonchart.formats.fnf.FNFGlobal;
import moonchart.formats.fnf.legacy.FNFLegacy;
import moonchart.formats.fnf.legacy.FNFPsych;

typedef NotepulseJsonFormat = PsychJsonFormat &
{
	?format:String,
	?mania:Int,
	?lanes:Int,

	?extraPlayers:Array<String>,

	?laneKeyCounts:Array<Int>,

	?cameraEvents:Bool,
	?bpmEvents:Bool
}

typedef NotepulseCamEvent =
{
	time:Float,
	target:Int,
	tween:Bool,
	steps:Float,
	ease:String,
	type:String,
	ofsX:Float,
	ofsY:Float
}

private final KEYS_PER_PLAYER:Int = 4;

@:private
@:noCompletion
class FNFNotepulseBasic<T:NotepulseJsonFormat> extends FNFPsychBasic<T> {
	public static function __getFormat():FormatData {
		return {
			ID: FNF_LEGACY_NOTEPULSE,
			name: "FNF (Notepulse)",
			description: "FNF Legacy branching format that stores per-note lane data.",
			extension: "json",
			formatFile: FNFLegacy.formatFile,
			hasMetaFile: POSSIBLE,
			metaFileExtension: "json",
			specialValues: ['"format":"notepulse"', '?"mania":', '?"lanes":'],
			handler: FNFNotepulseBasic
		}
	}

	public function new(?data:T)
		super(data);

	var eventSources:Array<Format> = [];
	var adaptBpmChanges:Array<BasicBPMChange> = [];
	var adaptScrollSpeed:Float = 1;

	function stepsToSeconds(time:Float, steps:Float):Float {
		var bpm:Float = adaptBpmChanges.length > 0 ? adaptBpmChanges[0].bpm : 120;
		for (change in adaptBpmChanges){
			if(change.time > time) break;
			bpm = change.bpm;
		}
		return steps * (60 / bpm / 4);
	}

	function parseNumber(value:Dynamic, fallback:Float):Float {
		if(value == null) return fallback;

		var parsed:Float = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? fallback : parsed;
	}

	function asBool(value:Dynamic):Bool {
		if(value == null) return false;
		if(Std.isOfType(value, Bool)) return value;

		var text:String = Std.string(value).toLowerCase();
		return text == "true" || text == "1";
	}

	function scrollMultiplier(speed:Float, absolute:Bool):Float {
		if(!absolute || adaptScrollSpeed <= 0) return speed;
		return speed / adaptScrollSpeed;
	}

	function splitEase(name:String):{base:String, type:String} {
		var lower:String = name.toLowerCase();
		var base:String = name;
		var type:String = "in";

		if(StringTools.endsWith(lower, "inout")){
			type = "inout";
			base = name.substr(0, name.length - 5);
		}
		else if(StringTools.endsWith(lower, "in")){
			type = "in";
			base = name.substr(0, name.length - 2);
		}
		else if(StringTools.endsWith(lower, "out")){
			type = "out";
			base = name.substr(0, name.length - 3);
		}

		return {base: base == "" ? "linear" : base, type: type};
	}

	function adaptEvent(event:BasicEvent):{name:String, values:Array<Dynamic>} {
		var name:String = event.name;
		var values:Array<Dynamic> = Util.resolveEventValues(event);

		if(eventSources.contains(Format.FNF_VSLICE) && name == "PlayAnimation" && Type.typeof(event.data) == TObject){
			return {
				name: "Play Animation",
				values: [Reflect.field(event.data, "anim") ?? "", Reflect.field(event.data, "target") ?? 1]
			};
		}

		if(eventSources.contains(Format.FNF_VSLICE) && Type.typeof(event.data) == TObject){
			var data:Dynamic = event.data;

			if(name == "ZoomCamera"){
				var zoomSteps:Float = parseNumber(Reflect.field(data, "duration"), 0);
				return {
					name: "Camera Zoom",
					values: [
						parseNumber(Reflect.field(data, "zoom"), 1),
						zoomSteps > 0 ? stepsToSeconds(event.time, zoomSteps) : 0,
						Std.string(Reflect.field(data, "ease") ?? "linear")
					]
				};
			}

			if(name == "ScrollSpeed"){
				var speedSteps:Float = parseNumber(Reflect.field(data, "duration"), 0);
				var speedEase = splitEase(Std.string(Reflect.field(data, "ease") ?? "linear"));
				return {
					name: "Change Scroll Speed",
					values: [
						scrollMultiplier(parseNumber(Reflect.field(data, "scroll"), 1), asBool(Reflect.field(data, "absolute"))),
						speedSteps > 0 ? stepsToSeconds(event.time, speedSteps) : 0,
						speedEase.base,
						speedEase.type
					]
				};
			}
		}

		if(eventSources.contains(Format.FNF_CODENAME) && name == "Scroll Speed Change"){
			var tween:Bool = asBool(values[0]);
			var speed:Float = parseNumber(values[1], 1);
			var steps:Float = parseNumber(values[2], 4);
			return {
				name: "Change Scroll Speed",
				values: [
					scrollMultiplier(speed, true),
					tween ? stepsToSeconds(event.time, steps) : 0,
					Std.string(values[3] ?? "linear"),
					Std.string(values[4] ?? "in")
				]
			};
		}

		if(eventSources.contains(Format.FNF_CODENAME) && name == "Camera Zoom"){
			return {
				name: "Camera Zoom",
				values: [
					parseNumber(values[1], 1),
					parseNumber(values[3], -1),
					Std.string(values[4] ?? "linear"), // Discovering ?? is the best thing I've ever done
					Std.string(values[5] ?? "in"),
					asBool(values[7])
				]
			};
		}

		if(eventSources.contains(Format.FNF_CODENAME) && name == "Play Animation"){
			var adapted:Array<Dynamic> = [values[1] ?? "", values[0] ?? 0];
			for (i in 2...values.length)
				adapted.push(values[i]);
			return {name: name, values: adapted};
		}

		return {name: name, values: values};
	}

	override function resolvePsychEvent(event:BasicEvent):PsychEvent {
		var adapted = adaptEvent(event);

		var pack:Array<Dynamic> = [adapted.name];
		for (value in adapted.values)
			pack.push(value ?? "");

		while(pack.length < 3)
			pack.push("");

		var packed:Array<Dynamic> = [pack];
		return [event.time, packed];
	}

	override function fromBasicFormat(chart:BasicChart, ?diff:FormatDifficulty):FNFNotepulseBasic<T> {
		offsetMustHits = false;
		eventSources = chart.meta.inputFormats ?? [];
		adaptBpmChanges = chart.meta.bpmChanges;
		adaptScrollSpeed = 1;
		for (speed in chart.meta.scrollSpeeds){
			adaptScrollSpeed = speed;
			break;
		}
		var sourceEvents:Array<BasicEvent> = chart.data.events.copy();
		chart.meta.extraData.set(LANES_LENGTH, 4);

		var sourceKeyCounts:Array<Int> = chart.meta.extraData.get(LANE_KEY_COUNTS) ?? ([] : Array<Int>);
		var usesSourceKeyCounts:Bool = sourceKeyCounts.length > 0;

		var offsets:Array<Int> = [];
		if(usesSourceKeyCounts){
			var acc:Int = 0;
			for (keyCount in sourceKeyCounts){
				offsets.push(acc);
				acc += keyCount;
			}
		}

		var maxLane:Int = -1;
		var playerQueue:Map<String, Array<Int>> = [];

		for (notes in chart.data.diffs){
			for (note in notes){
				if(note.lane > maxLane)
					maxLane = note.lane;

				var player:Int;
				var localLane:Int;

				if(usesSourceKeyCounts){
					player = 0;
					localLane = note.lane;

					for (i in 0...offsets.length){
						var start:Int = offsets[i];
						var end:Int = start + sourceKeyCounts[i];
						if(note.lane >= start && note.lane < end){
							player = i;
							localLane = note.lane - start;
							break;
						}
					}
				} else {
					player = Std.int(note.lane / KEYS_PER_PLAYER);
					localLane = note.lane % KEYS_PER_PLAYER;
				}

				var key:String = Std.string(note.time);
				if (!playerQueue.exists(key))
					playerQueue.set(key, []);
				playerQueue.get(key).push(player);

				note.lane = localLane;
			}
		}

		var laneKeyCounts:Array<Int> = usesSourceKeyCounts ? sourceKeyCounts : [KEYS_PER_PLAYER];
		var highestKeyCount:Int = KEYS_PER_PLAYER;
		for (keyCount in laneKeyCounts){
			if(keyCount > highestKeyCount)
				highestKeyCount = keyCount;
		}

		var totalLanes:Int = maxLane + 1;
		if(totalLanes <= 0)
			totalLanes = KEYS_PER_PLAYER;

		var lanes:Int = usesSourceKeyCounts ? laneKeyCounts.length : Std.int(Math.max(1, Math.ceil(totalLanes / KEYS_PER_PLAYER)));
		var mania:Int = highestKeyCount - 1;

		var basic = super.fromBasicFormat(chart, diff);
		var song = basic.data.song;

		song.format = "notepulse";
		song.mania = mania;
		song.lanes = lanes;
		song.extraPlayers = chart.meta.extraData.get(EXTRA_PLAYERS) ?? ([] : Array<String>);
		song.laneKeyCounts = laneKeyCounts;

		var offset:Float = chart.meta.offset;

		for (section in song.notes){
			var sectionNotes:Array<FNFLegacyNote> = section.sectionNotes;

			for (note in sectionNotes){
				if(note == null || note.lane <= -1)
					continue;

				var originalTime:Float = note.time + (bakedOffset ? offset : 0);
				var key:String = Std.string(originalTime);
				var queue = playerQueue.get(key);
				var player:Int = (queue != null && queue.length > 0) ? queue.shift() : 0;

				var rawNote:Array<Dynamic> = cast note;
				rawNote[4] = player;
			}
		}

		applyTimelineEvents(song, chart, sourceEvents);

		return cast basic;
	}

	function addTimelineEvent(events:Array<PsychEvent>, time:Float, sub:Array<Dynamic>):Void {
		for (event in events){
			if(Math.abs(event.time - time) < 0.5){
				event.pack.push(cast sub);
				return;
			}
		}
		events.push([time, [sub]]);
	}

	function makeCamEvent(time:Float, target:Int):NotepulseCamEvent {
		return {
			time: time,
			target: target,
			tween: false,
			steps: 4,
			ease: "linear",
			type: "in",
			ofsX: 0,
			ofsY: 0
		};
	}

	function sameCamEvent(a:NotepulseCamEvent, b:NotepulseCamEvent):Bool {
		if(a.tween || b.tween) return false;
		return a.target == b.target && a.ofsX == b.ofsX && a.ofsY == b.ofsY;
	}

	function resolveCodenameCamData(event:BasicEvent, time:Float, target:Int):NotepulseCamEvent {
		var cam:NotepulseCamEvent = makeCamEvent(time, target);
		var values:Array<Dynamic> = Util.resolveEventValues(event);

		cam.tween = values[1] != null ? asBool(values[1]) : cam.tween;
		cam.steps = parseNumber(values[2], cam.steps);

		var ease:String = values[3] != null ? Std.string(values[3]) : "";
		if(ease != "")
			cam.ease = ease;

		var type:String = values[4] != null ? Std.string(values[4]).toLowerCase() : "";
		if(type == "in" || type == "out" || type == "inout")
			cam.type = type;

		cam.ofsX = parseNumber(values[5], cam.ofsX);
		cam.ofsY = parseNumber(values[6], cam.ofsY);

		return cam;
	}

	function resolveCamData(event:BasicEvent, time:Float, target:Int):NotepulseCamEvent {
		if(event.name == FNFCodename.CODENAME_CAM_MOVEMENT)
			return resolveCodenameCamData(event, time, target);

		var cam:NotepulseCamEvent = makeCamEvent(time, target);

		var data:Dynamic = event.data;
		if(data == null || Type.typeof(data) != TObject)
			return cam;

		var offX:Float = Std.parseFloat(Std.string(Reflect.field(data, "x")));
		var offY:Float = Std.parseFloat(Std.string(Reflect.field(data, "y")));
		if(!Math.isNaN(offX)) cam.ofsX = offX;
		if(!Math.isNaN(offY)) cam.ofsY = offY;

		var duration:Float = Std.parseFloat(Std.string(Reflect.field(data, "duration")));
		if(!Math.isNaN(duration) && duration > 0) cam.steps = duration;

		var ease:String = Std.string(Reflect.field(data, "ease") ?? "");
		var lower:String = ease.toLowerCase();
		if(lower == "instant"){
			cam.tween = true;
			cam.steps = 0;
			return cam;
		}

		if(lower != "" && lower != "classic" && lower != "instant" && lower != "null" && cam.steps > 0 && !(!Math.isNaN(duration) && duration <= 0)){
			cam.tween = true;

			if(StringTools.endsWith(lower, "inout")){
				cam.type = "inout";
				ease = ease.substr(0, ease.length - 5);
			}
			else if(StringTools.endsWith(lower, "in")){
				cam.type = "in";
				ease = ease.substr(0, ease.length - 2);
			}
			else if(StringTools.endsWith(lower, "out")){
				cam.type = "out";
				ease = ease.substr(0, ease.length - 3);
			}

			cam.ease = (ease == "") ? "linear" : ease;
		}

		return cam;
	}

	function applyTimelineEvents(song:T, chart:BasicChart, sourceEvents:Array<BasicEvent>):Void {
		var events:Array<PsychEvent> = song.events ?? [];
		song.events = events;

		var camSources:Array<BasicEvent> = [for (event in sourceEvents) if(FNFGlobal.isCamFocus(event)) event];
		Timing.sortEvents(camSources);

		var camEvents:Array<NotepulseCamEvent> = [];
		for (event in camSources){
			var target:Int = switch (FNFGlobal.resolveCamFocus(event)){
				case DAD: 0;
				case BF: 1;
				case GF: 2;
			}

			if(event.name == FNFCodename.CODENAME_CAM_MOVEMENT){
				var rawTarget:Null<Int> = Std.parseInt(Std.string(Util.resolveEventValues(event)[0]));
				if(rawTarget != null && rawTarget >= 0)
					target = rawTarget;
			}
			var cam:NotepulseCamEvent = resolveCamData(event, Math.max(event.time, 0), target);

			if(camEvents.length > 0 && camEvents[camEvents.length - 1].time == cam.time)
				camEvents[camEvents.length - 1] = cam;
			else
				camEvents.push(cam);
		}

		if(camEvents.length == 0 || camEvents[0].time > 0.5)
			camEvents.unshift(makeCamEvent(0, 1));

		var lastCam:NotepulseCamEvent = null;
		for (cam in camEvents){
			if(lastCam != null && sameCamEvent(lastCam, cam)) continue;

			lastCam = cam;
			addTimelineEvent(events, cam.time, [
				FNFGlobal.NOTEPULSE_CAM_FOCUS_EVENT,
				cam.target,
				cam.tween,
				cam.steps,
				cam.ease,
				cam.type,
				cam.ofsX,
				cam.ofsY
			]);
		}

		var bpmChanges:Array<BasicBPMChange> = chart.meta.bpmChanges;
		var lastBpm:Float = bpmChanges[0].bpm;
		for (i in 1...bpmChanges.length){
			var change:BasicBPMChange = bpmChanges[i];
			if(Util.equalFloat(change.bpm, lastBpm)) continue;

			lastBpm = change.bpm;
			addTimelineEvent(events, Math.max(change.time, 0), [FNFGlobal.NOTEPULSE_BPM_EVENT, change.bpm]);
		}

		events.sort((a, b) -> Util.sortValues(a.time, b.time));

		for (section in song.notes){
			var psychSection:PsychSection = cast section;
			psychSection.sectionBeats ??= section.lengthInSteps / 4;
			psychSection.gfSection = false;
			section.changeBPM = false;
			section.bpm = 0.0;
		}

		song.cameraEvents = true;
		song.bpmEvents = true;
	}

	function bpmEventList():Array<{time:Float, bpm:Float}> {
		var list:Array<{time:Float, bpm:Float}> = [];
		for (event in (data.song.events ?? [])){
			for (sub in event.pack){
				var raw:Array<Dynamic> = cast sub;
				if(Std.string(raw[0]) != FNFGlobal.NOTEPULSE_BPM_EVENT) continue;

				var value:Float = Std.parseFloat(Std.string(raw[1]));
				if(!Math.isNaN(value) && value > 0)
					list.push({time: event.time, bpm: value});
			}
		}
		list.sort((a, b) -> Util.sortValues(a.time, b.time));
		return list;
	}

	override function getEvents():Array<BasicEvent> {
		var events:Array<BasicEvent> = [];

		for (baseEvent in (data.song.events ?? [])){
			var time:Float = baseEvent.time;
			for (pack in baseEvent.pack){
				var raw:Array<Dynamic> = cast pack;
				var name:String = Std.string(raw[0]);

				if(name == FNFGlobal.NOTEPULSE_BPM_EVENT)
					continue;

				if(name == FNFGlobal.NOTEPULSE_CAM_FOCUS_EVENT)
					events.push(Util.makeArrayEvent(time, name, [Std.parseInt(Std.string(raw[1])) ?? 1]));
				else
					events.push(Util.makeArrayEvent(time, name, raw.slice(1)));
			}
		}

		Timing.sortEvents(events);
		return events;
	}

	override function getNotes(?diff:String):Array<BasicNote> {
		var changes:Array<{time:Float, bpm:Float}> = bpmEventList();
		if(!offsetHolds || changes.length == 0)
			return super.getNotes(diff);

		var sections:Array<FNFLegacySection> = data.song.notes;
		var savedChange:Array<Bool> = [];
		var savedBpm:Array<Float> = [];
		for (section in sections){
			savedChange.push(section.changeBPM);
			savedBpm.push(section.bpm);
		}

		var bpm:Float = data.song.bpm;
		var time:Float = 0;
		var index:Int = 0;
		for (section in sections){
			var beats:Float = sectionBeats(section);
			var sectionEnd:Float = time + Timing.measureCrochet(bpm, beats);
			var changed:Bool = false;

			while(index < changes.length && changes[index].time < sectionEnd - 0.5){
				bpm = changes[index].bpm;
				changed = true;
				index++;
			}

			section.changeBPM = changed;
			if(changed) section.bpm = bpm;
			time += Timing.measureCrochet(bpm, beats);
		}

		var notes:Array<BasicNote> = super.getNotes(diff);

		for (i in 0...sections.length){
			sections[i].changeBPM = savedChange[i];
			sections[i].bpm = savedBpm[i];
		}

		return notes;
	}

	override function getChartMeta():BasicMetaData {
		var meta = super.getChartMeta();

		var beats:Float = sectionBeats(data.song.notes[0]);
		for (change in bpmEventList()){
			meta.bpmChanges.push({
				time: change.time,
				bpm: change.bpm,
				beatsPerMeasure: beats,
				stepsPerBeat: 4
			});
		}
		Timing.sortBPMChanges(meta.bpmChanges);
		Timing.cleanBPMChanges(meta.bpmChanges);

		meta.extraData.set("mania", data.song.mania ?? (KEYS_PER_PLAYER - 1));
		meta.extraData.set("lanes", data.song.lanes ?? 1);
		meta.extraData.set(EXTRA_PLAYERS, data.song.extraPlayers ?? []);
		meta.extraData.set(LANE_KEY_COUNTS, data.song.laneKeyCounts ?? []);
		return meta;
	}
}

typedef FNFNotepulse = FNFNotepulseBasic<NotepulseJsonFormat>;