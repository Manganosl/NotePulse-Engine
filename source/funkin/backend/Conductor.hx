package funkin.backend;

import funkin.data.Song;
import funkin.data.Section;
import funkin.game.Rating;
import funkin.objects.notes.Note;

typedef BPMChangeEvent =
{
	var stepTime:Float;
	var songTime:Float;
	var bpm:Float;
	@:optional var stepCrochet:Float;
}

class Conductor
{
	public static var curStep:Int = 0;
	public static var curBeat:Int = 0;
	public static var curDecStep:Float = 0;
	public static var curDecBeat:Float = 0;

	public static var bpm(default, set):Float = 100;
	public static var crochet:Float = ((60 / bpm) * 1000); // beats in milliseconds
	public static var stepCrochet:Float = crochet / 4; // steps in milliseconds
	public static var songPosition:Float = 0;
	public static var offset:Float = 0;

	//public static var safeFrames:Int = 10;
	public static var safeZoneOffset:Float = 0; // is calculated in create(), is safeFrames in milliseconds

	public static var bpmChangeMap:Array<BPMChangeEvent> = [];

	public static var ROWS_PER_BEAT = 48; // from Stepmania / From Nightmare Vision
	public static var BEATS_PER_MEASURE = 4;
	public static var ROWS_PER_MEASURE = ROWS_PER_BEAT * BEATS_PER_MEASURE; // from Stepmania / From Nightmare Vision
	public static var MAX_NOTE_ROW = 1 << 30; // from Stepmania / From Nightmare Vision
	
	public inline static function beatToRow(beat:Float):Int return Math.round(beat * ROWS_PER_BEAT);
	
	public inline static function rowToBeat(row:Int):Float return row / ROWS_PER_BEAT;
	
	public inline static function secsToRow(sex:Float):Int return Math.round(getBeat(sex) * ROWS_PER_BEAT);

	inline public static function beatToNoteRow(beat:Float):Int
	{
		return Math.round(beat * ROWS_PER_BEAT);
	}
	
	inline public static function noteRowToBeat(row:Float):Float
	{
		return row / ROWS_PER_BEAT;
	}

	public static function judgeNote(arr:Array<Rating>, diff:Float=0):Rating // die
	{
		var data:Array<Rating> = arr;
		for(i in 0...data.length-1)
			if (Math.abs(diff) <= data[i].hitWindow)
				return data[i];

		return data[data.length - 1];
	}

	public static function getCrotchetAtTime(time:Float){
		var lastChange = getBPMFromSeconds(time);
		return lastChange.stepCrochet*4;
	}

	public static function getBPMFromSeconds(time:Float){
		var lastChange:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: bpm,
			stepCrochet: stepCrochet
		}
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (time >= Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		return lastChange;
	}

	public static function getBPMFromStep(step:Float){
		var lastChange:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: bpm,
			stepCrochet: stepCrochet
		}
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (Conductor.bpmChangeMap[i].stepTime<=step)
				lastChange = Conductor.bpmChangeMap[i];
		}

		return lastChange;
	}

	public static function stepToSeconds(step:Float):Float {
		var lastChange = getBPMFromStep(step);
		return lastChange.songTime + ((step - lastChange.stepTime) / (lastChange.bpm / 60) / 4) * 1000; // TODO: make less shit and take BPM into account PROPERLY
	}

	public static function beatToSeconds(beat:Float): Float{
		var step = beat * 4;
		var lastChange = getBPMFromStep(step);
		return lastChange.songTime + ((step - lastChange.stepTime) / (lastChange.bpm / 60)/4) * 1000; // TODO: make less shit and take BPM into account PROPERLY
	}

	public static function getStep(time:Float){
		var lastChange = getBPMFromSeconds(time);
		return lastChange.stepTime + (time - lastChange.songTime) / lastChange.stepCrochet;
	}

	public static function getStepRounded(time:Float){
		var lastChange = getBPMFromSeconds(time);
		return lastChange.stepTime + Math.floor(time - lastChange.songTime) / lastChange.stepCrochet;
	}

	public static function getBeat(time:Float){
		return getStep(time)/4;
	}

	public static function getBeatRounded(time:Float):Int {
		return Math.floor(getStepRounded(time)/4);
	}

	public static function computeBPMMap(song:SwagSong):Array<BPMChangeEvent> {
		var map:Array<BPMChangeEvent> = [];
		var curBPM:Float = song.bpm;
		var lastStep:Float = 0;
		var lastTime:Float = 0;
		for(change in Song.collectBpmEvents(song.events)){
			if(change.bpm == curBPM) continue;

			var changeTime:Float = Math.max(change.time, lastTime);
			lastStep += (changeTime - lastTime) / (calculateCrochet(curBPM) / 4);
			lastTime = changeTime;
			curBPM = change.bpm;

			map.push({
				stepTime: lastStep,
				songTime: lastTime,
				bpm: curBPM,
				stepCrochet: calculateCrochet(curBPM) / 4
			});
		}
		return map;
	}

	public static function stepToSecondsIn(map:Array<BPMChangeEvent>, initialBpm:Float, step:Float):Float {
		var last:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: initialBpm,
			stepCrochet: calculateCrochet(initialBpm) / 4
		};
		for(change in map){
			if(change.stepTime <= step)
				last = change;
		}
		return last.songTime + (step - last.stepTime) * last.stepCrochet;
	}

	public static function mapBPMChanges(song:SwagSong){
		bpmChangeMap = computeBPMMap(song);
		Log.info("New BPM map BUDDY!");
	}

	public static function getBPMAtTime(time:Float, initialBpm:Float):Float {
		var result:Float = initialBpm;
		for(change in bpmChangeMap){
			if(time >= change.songTime)
				result = change.bpm;
		}
		return result;
	}

	static function getSectionBeats(song:SwagSong, section:Int){
		var val:Null<Float> = null;
		if(song.notes[section] != null) val = song.notes[section].sectionBeats;
		return val != null ? val : 4;
	}

	inline public static function calculateCrochet(bpm:Float){
		return (60/bpm)*1000;
	}

	public static function set_bpm(newBPM:Float):Float {
		bpm = newBPM;
		crochet = calculateCrochet(bpm);
		stepCrochet = crochet / 4;

		return bpm = newBPM;
	}
}