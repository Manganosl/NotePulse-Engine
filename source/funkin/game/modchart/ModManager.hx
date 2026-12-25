// @author Nebula_Zorua

package funkin.game.modchart;

import funkin.scripting.LuaUtils;
import flixel.tweens.FlxEase;
import funkin.game.modchart.events.*;
import funkin.game.modchart.modifiers.*;

// Weird amalgamation of Schmovin' modifier system, Andromeda modifier system and my own new shit -neb
typedef Node = {
	var in_mods:Array<String>;
	var out_mods:Array<String>;
	var nodeFunc:(values:Array<Float>, player:Int) -> Array<Float>;
}

class ModManager implements flixel.util.FlxDestroyUtil.IFlxDestroyable {
	static final noExclusions:Array<String> = [];

	public var doTraces:Bool = true;
	public var swapPlayers:Bool = false;
	public var chartEventOffset:Bool = false;

	public function registerDefaultModifiers(){
		var quickRegs:Array<Any> = [
			XModifier,
			FlipModifier,
			ReverseModifier,
			InvertModifier,
			DrunkModifier,
			FreezeModifier,
			ExtrasModifier,
			BeatModifier,
			AlphaModifier,
			ReceptorScrollModifier, 
			RadionicModifier,
			ScaleModifier, 
			SkewModifier, 
			ConfusionModifier, 
			OpponentModifier, 
			TransformModifier, 
			InfinitePathModifier, 
			PerspectiveModifier, 
			SnapModifier,
			SpiralModifier,
			AccelModifier,
			SchmovinDrunkModifier,
			WiggleModifier,
			FieldModifier,
			ScrollVelocityModifier
		];
		for (mod in quickRegs)
			quickRegister(Type.createInstance(mod, [this]));

		quickRegister(new RotateModifier(this));
		quickRegister(new RotateModifier(this, 'center', new DrawInstruction((FlxG.width* 0.5) - (Note.swagWidth/2), (FlxG.height* 0.5) - Note.swagWidth/2)));
		quickRegister(new LocalRotateModifier(this, 'local'));
		quickRegister(new SubModifier("noteSpawnTime", this));
		setDefaultValues();
	}

	function setDefaultValues(player:Int = -1){
		setValue("noteSpawnTime", 2000, player);
		setValue("scale", 1, player);
		setValue("scaleX", 1, player);
		setValue("scaleY", 1, player);
		setValue("xmod", 1, player);
		setValue("wiggleSpeed", Math.PI * 3, player);
		setValue("scrollVelocity", 1, player);
		setValue("scrollVelocityND", 1, player);
		for(i in 0...PlayState.SONG.mania+1){
			setValue('xmod$i', 1, player);
			setValue('scale$i', 1, player);
			setValue('scale${i}X', 1, player);
			setValue('scale${i}Y', 1, player);
			setValue('scrollVelocity$i', 1, player);
			setValue('scrollVelocityND$i', 1, player);
		}
	}

	public function registerPlayer(player:Int){
		for (mod in modArray)
			setModValue(mod, 0, player);
		setDefaultValues(player);
	}

	public function registerScriptedModifiers(){
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'scripts/modifiers/')){
			for (file in FileSystem.readDirectory(folder)){
				if(file.toLowerCase().endsWith('.hx')){
					quickRegister(new ScriptedModifier(this, folder + file, file));
					if (doTraces)
						Log.info('Registered scripted modifier: $file');
				}
			}
		}
	}

	public var state:Dynamic;
	public static var instance:ModManager;
	public var timeline:EventTimeline = new EventTimeline();

	public var notemodRegister:Map<String, Modifier> = [];
	public var miscmodRegister:Map<String, Modifier> = [];

	@:deprecated("Unused in place of notemodRegister and miscModRegister")
	public var registerByType:Map<ModifierType, Map<String, Modifier>> = [
        NOTE_MOD => [],
        MISC_MOD => []
    ];

    public var register:Map<String, Modifier> = [];

    public var modArray:Array<Modifier> = [];

    public var activeMods:Array<Array<String>> = [[], []]; // by player

	private var activeModsDirty:Array<Bool> = [false, false];
	private var activeNoteModObjs:Array<Array<Modifier>> = [[], []];

	var aliases:Map<String, String> = [];

	public var hasNodes:Bool = false;
	public var reverseMod:ReverseModifier = null;
	public var scrollVelocityMod:ScrollVelocityModifier = null;

	public function addScrollVelocity(event:funkin.game.modchart.ScrollVelocityEvent.ScrollVelocityEventData):Void {
		if (scrollVelocityMod != null)
			scrollVelocityMod.addChartEvent(event);
	}
	public var scrollSpeed:Float = 1;

	var nameCache:Map<String, String> = [];
	var nameCacheSize:Int = 0;
	var updateMods:Array<Modifier> = [];
	var scratchNodes:Array<Node> = [];

	var nodes:Map<String, Array<Node>> = [];
	var nodeArray:Array<Node> = [];
	var touchedMods:Array<Array<String>> = [[], []];

    inline public function quickRegister(mod:Modifier)
        registerMod(mod.getName(), mod);

    public function registerMod(modName:String, mod:Modifier, ?registerSubmods = true){
        modName = modName.toLowerCase();
        mod.lowerCaseName = modName;
        register.set(modName, mod);
		switch (mod.getModType()){
			case NOTE_MOD:
				notemodRegister.set(modName, mod);
			case MISC_MOD:
				miscmodRegister.set(modName, mod);
		}
		timeline.addMod(modName);

		if (modName == "reverse") reverseMod = Std.downcast(mod, ReverseModifier);
		if (modName == "scrollvelocity") scrollVelocityMod = Std.downcast(mod, ScrollVelocityModifier);
		mod.bind();

		var order = mod.getOrder();
		var i = modArray.length;
		while (i > 0 && modArray[i - 1].getOrder() > order) i--;
		modArray.insert(i, mod);
		if (mod.doesUpdate()){
			var j = updateMods.length;
			while (j > 0 && updateMods[j - 1].getOrder() > order) j--;
			updateMods.insert(j, mod);
		}

		for (a => m in mod.getAliases())
			registerAlias(a, m);

		if (registerSubmods){
			for (name in mod.submods.keys())
			{
				var submod = mod.submods.get(name);
				quickRegister(submod);
			}
        }

		setValue(modName, 0); // so if it should execute it gets added Automagically
    }

	inline public function registerAux(name:String)
		quickRegister(new SubModifier(name, this));

	public function registerAlias(alias:String, mod:String){
		aliases.set(alias.toLowerCase(), mod.toLowerCase());
		nameCache.clear();
		nameCacheSize = 0;
	}

	function getActualModName(m:String):String {
		var cached = nameCache.get(m);
		if (cached != null) return cached;
		var norm = m.toLowerCase();
		if (aliases.exists(norm)) norm = aliases.get(norm);
		if (nameCacheSize >= 4096){ nameCache.clear(); nameCacheSize = 0; }
		nameCache.set(m, norm);
		nameCacheSize++;
		return norm;
	}

	public function registerNode(node:Node){
		for (inp in node.in_mods){
			var key = getActualModName(inp);
			if (!nodes.exists(key))
				nodes.set(key, []);
			nodes.get(key).push(node);
		}
		nodeArray.push(node);
		hasNodes = true;
	}

	public function quickNode(inputMods:Array<String>, nodeFunc:(values:Array<Float>, player:Int) -> Array<Float>, ?outputMods:Array<String>){
		registerNode({
			in_mods: inputMods,
			out_mods: outputMods ?? [],
			nodeFunc: nodeFunc
		});
	}

	inline public function registerAltNode(mod:String) {
		registerAux(mod + "-a");
		quickNode([mod + "-a"], function(values:Array<Float>, pN:Int) {
			return values;
		}, [mod]);
	}

	public function touchMod(name:String, player:Int)
	{
		if (player < 0 || !hasNodes) return;

		name = getActualModName(name);
		if (touchedMods[player] == null)
			touchedMods[player] = [];

		if (!touchedMods[player].contains(name))
			touchedMods[player].push(name);
	}

	function runNodes()
	{
		if (nodeArray.length == 0) return;

		for (player in 0...touchedMods.length){
			var mods = touchedMods[player];
			if (mods == null) continue;

			var runningNodes = scratchNodes;
			runningNodes.resize(0);

			for (mod in mods){
				var nodeList = nodes.get(mod);
				if (nodeList == null) continue;
				for (node in nodeList)
					if (!runningNodes.contains(node))
						runningNodes.push(node);
			}

			for (node in runningNodes){
				var input:Array<Float> = [];
				for (mod in node.in_mods)
					input.push(getValue(mod, player));

				var output:Array<Float> = node.nodeFunc(input, player);

				if (node.out_mods.length > 0 && output.length < node.out_mods.length){
					for (i in output.length...node.out_mods.length)
						output.push(node.in_mods.contains(node.out_mods[i]) ? getValue(node.out_mods[i], player) : 0); // If input mods contains the output mod, use the current value, else use 0.
				}

				for (idx in 0...node.out_mods.length){
					var outputValue:Float = output[idx];
					var outputName:String = node.out_mods[idx];
					var outputMod:Modifier = get(outputName);

					if (outputMod == null){
						if (doTraces)
							Log.warn('$outputName is not a valid node output!');
						continue;
					}

					var currentValue = outputMod.getValue(player);

					if (node.in_mods.contains(outputName))
						outputMod.setCurrentValue(outputValue, player);
					else
						outputMod.setCurrentValue(currentValue + outputValue, player);
				}
			}
		}
	}

	private inline function getP(player:Int):Int {
        if (!swapPlayers || (player != 0 && player != 1)) return player;
        return 1 - player;
    }

	inline public function get(modName:String)
		return register.get(getActualModName(modName));
	
	inline public function getPercent(modName:String, player:Int){
		var m = get(modName);
		return m == null ? 0 : m.getPercent(player);
	}

	inline public function getValue(modName:String, player:Int):Float {
		var m = get(modName);
		return m == null ? 0 : m.getValue(player);
	}

    inline public function setPercent(modName:String, val:Float, player:Int=-1)
		setValue(modName, val / 100, player);

	inline public function setCurrentPercent(modName:String, val:Float, player:Int = -1)
		setCurrentValue(modName, val / 100, player);

	inline public function getTargetPercent(modName:String, player:Int){
		var m = get(modName);
		return m == null ? 0 : m.getTargetPercent(player);
	}

	inline public function getTargetValue(modName:String, player:Int){
		var m = get(modName);
		return m == null ? 0 : m.getTargetValue(player);
	}

	public function setCurrentValue(modName:String, val:Float, player:Int = -1)
	{
		if (player == -1)
		{
			for (pN => mods in activeMods)
				setCurrentValue(modName, val, pN);
		}
		else
		{
			var daMod = get(modName);
			if (daMod == null)
				return;
			daMod.setCurrentValue(val, player);
		}
	}

	private function flushActiveMods(player:Int){
		if (activeModsDirty[player]){
			var list = activeMods[player];
			for (i in 1...list.length){
				var x = list[i];
				var ox = register.get(x).getOrder();
				var j = i - 1;
				while (j >= 0 && register.get(list[j]).getOrder() > ox){
					list[j + 1] = list[j];
					j--;
				}
				list[j + 1] = x;
			}

			var objs = activeNoteModObjs[player];
			if (objs == null) { objs = []; activeNoteModObjs[player] = objs; }
			while (objs.length > 0) objs.pop();
			for (name in activeMods[player]){
				var mod = notemodRegister.get(name);
				if (mod != null) objs.push(mod);
			}

			activeModsDirty[player] = false;
		}
	}

	private function shouldKeepParentActive(parent:Modifier, player:Int):Bool {
		if (parent.shouldExecute(player, parent.getValue(player))) return true;
		for (subname => submod in parent.submods){
			if (submod.shouldExecute(player, submod.getValue(player))) return true;
		}
		return false;
	}

	public function setValue(modName:String, val:Float, player:Int=-1){
		player = getP(player);
		if (player == -1)
		{
			for (field in PlayField.fields)
				setValue(modName, val, field.player);
		}
		else
		{
			var daMod = register.get(getActualModName(modName));
			if (daMod == null)
			{
				if (doTraces)
					Log.warn('Tried to set null modifier "$modName"');
				return;
			}
			applyValue(daMod, val, player);
		}
	}

	public function setModValue(daMod:Modifier, val:Float, player:Int=-1){
		player = getP(player);
		if (player == -1)
		{
			for (field in PlayField.fields)
				setModValue(daMod, val, field.player);
		}
		else
			applyValue(daMod, val, player);
	}

	function applyValue(daMod:Modifier, val:Float, player:Int){
		var mod = daMod.parent == null ? daMod : daMod.parent;
		var name = mod.lowerCaseName;

		var list = activeMods[player];
		if (list == null){
			list = [];
			activeMods[player] = list;
		}

		daMod.setValue(val, player);

		var changed = false;
		if (mod.shouldExecute(player, val)){
			if (!list.contains(name)){
				if (daMod.lowerCaseName != name)
					list.push(daMod.lowerCaseName);
				list.push(name);
				changed = true;
			}
		} else {
			var modParent = daMod.parent;
			if (modParent == null){
				for (_ in daMod.submods){
					modParent = daMod;
					break;
				}
			}
			if (daMod != modParent)
				if (list.remove(daMod.lowerCaseName)) changed = true;
			if (modParent != null){
				if (!shouldKeepParentActive(modParent, player))
					if (list.remove(modParent.lowerCaseName)) changed = true;
			} else
				if (list.remove(daMod.lowerCaseName)) changed = true;
		}

		if (changed)
			activeModsDirty[player] = true;
	}

    public function new(daState:Dynamic){
		this.state = daState;
		instance = this;
	}

	public function update(elapsed:Float){
		if (hasNodes){
			for (pN in 0...activeMods.length){
				var t = touchedMods[pN];
				if (t == null){ t = []; touchedMods[pN] = t; }
				t.resize(0);
				var mods = activeMods[pN];
				if (mods != null) for (m in mods) t.push(m);
			}
		}

		for (mod in updateMods)
			if (mod.active)
				mod.update(elapsed);

		if (hasNodes){
			runNodes();
			for (pN in 0...touchedMods.length){
				var t = touchedMods[pN];
				if (t != null) t.resize(0);
			}
		}
	}

    public function updateTimeline(curStep:Float)
		timeline.update(curStep);

	public function getBaseX(direction:Int, player:Int):Float {
		var obj:StrumNote = PlayField.fields[player].members[direction];
		return obj != null ? obj.x : 0;
	}

	public function updateObject(beat:Float, obj:FlxSprite, pos:DrawInstruction, player:Int){
		final note:Note = (obj is Note ? cast obj : null);
		final strum:StrumNote = (note == null && (obj is StrumNote) ? cast obj : null);
		final isNote = note != null;
		final isSustain = isNote && note.isSustainNote;
		
		if(strum != null) strum.modPos.x = (pos.x - obj.width * .5);
		else obj.x = (pos.x - obj.width * .5);
		if(isSustain)
			obj.x += note.parent.width/2 - note.width + note.offsetX;
		
		if(isSustain){
			note.y = pos.y + note.offsetY + (note.strum.y - 50);
		} else {
			if(strum != null) strum.modPos.y = (pos.y - obj.height * .5 + strum.y - 50);
			else if (isNote) note.y = (note.offsetY + pos.y - obj.height * .5);
			else obj.y = (pos.y - obj.height * .5);
		}
		
		var mods = activeMods[player];
		if(mods != null){
			flushActiveMods(player);
			if(obj.active){
				var objs = activeNoteModObjs[player];
				if(isNote){
					for (mod in objs) mod.updateNote(beat, note, pos, player);
				} else if (strum != null){
					for (mod in objs) mod.updateReceptor(beat, strum, pos, player);
				}
			}
		}
		
		obj.centerOrigin();
		obj.centerOffsets();

		if(isNote){
			if (isSustain) note.origin.y = note.offset.y = 0;
			note.offset.x += note.typeOffsetX;
			note.offset.y += note.typeOffsetY;
		}
    }

	public function followStrum(note:Note, beat:Float, songSpeed:Float, initialCrochet:Float):Void {
		final playField:PlayField = note.playField;
		final player:Int = playField.player;
		note.distance = getVisPos(Conductor.songPosition, note.strumTime, songSpeed);

		final pos:DrawInstruction = getPos(note.strumTime, note.distance, note.strumTime - Conductor.songPosition, beat, note.noteData, player, note, noExclusions, note.vec3Cache);
		updateObject(beat, note, pos, player);

		pos.x += note.offsetX;
		if (note.isSustainNote) {
			pos.x += note.parent.width / 2 - note.width / 2;
			pos.y += note.parent.height / 2;
		}
		pos.y += note.offsetY;
		note.x = pos.x;
		note.y = pos.y + note.strum.y - 50;
		note.z = pos.z;
		note.scale.x = pos.scaleX * note.defScale.x;

		if (!note.isSustainNote) {
			note.scale.y = pos.scaleY * note.defScale.y;
			note.skewOffset.x = pos.skewX;
			note.skewOffset.y = pos.skewY;
			note.angle3D.x = pos.angleX;
			note.angle3D.y = pos.angleY;
			note.angle3D.z = pos.angleZ;
		}

		if (playField.sustainSegments == 1 || !note.isSustainNote)
			note.setColorTransform(1 - pos.glowR, 1 - pos.glowG, 1 - pos.glowB, pos.alpha * (note.copyAlpha ? note.strum.alpha : 1), 255 * pos.glowR, 255 * pos.glowG, 255 * pos.glowB, 0);

		if (!note.isSustainNote) return;

		final overlap:Float = playField.sustainSegments == 1 ? 2 : 0;
		final futureSongPosition:Float = Conductor.songPosition + funkin.game.modchart.objects.ModchartNote.getHoldLength(initialCrochet, overlap);
		final futureTimeDiff:Float = note.strumTime - futureSongPosition;
		final futureVisualDiff:Float = getVisPos(futureSongPosition, note.strumTime, songSpeed);

		final nextPos:DrawInstruction = getPos(note.strumTime, futureVisualDiff, futureTimeDiff, Conductor.getStep(futureSongPosition) / 4, note.noteData, player, note, noExclusions, note.vec3Cache);
		nextPos.x += note.offsetX;
		nextPos.x += note.parent.width / 2 - note.width / 2;
		nextPos.y += note.offsetY;
		nextPos.y += note.parent.height / 2;

		final diffX:Float = nextPos.x - pos.x;
		final diffY:Float = nextPos.y - pos.y;
		final diffZ:Float = nextPos.z - pos.z;

		if (playField.sustainSegments == 1) {
			final degrees:Float = Math.atan2(diffY, diffX) * (180 / Math.PI);
			note.angle3D.z = (degrees != 0) ? (degrees + 90) : 0;
		}

		if (note.frameHeight != 0) {
			if (!note.isSustainEnd) {
				final visualDistance:Float = Math.sqrt(diffX * diffX + diffY * diffY + diffZ * diffZ);
				note.scale.y = visualDistance / note.frameHeight;
			} else {
				note.scale.y = funkin.states.PlayState.isPixelStage ? 8 : 1;
			}
		}

		note.clip(playField.members[note.noteData]);
	}

	public inline function getVisPos(songPos:Float=0, strumTime:Float=0, songSpeed:Float=1){
		scrollSpeed = songSpeed;
		return -(0.45 * (songPos - strumTime) * songSpeed);
	}

	public function getScrollTimeDiff(data:Int, player:Int, tDiff:Float):Float
		return scrollVelocityMod == null ? tDiff : scrollVelocityMod.getDistance(data, player, tDiff);

	public function getSpawnTime(renderDistance:Float, ?time:Float):Float
		return scrollVelocityMod == null ? renderDistance : scrollVelocityMod.getSpawnTime(renderDistance, time ?? Conductor.songPosition);
	
	public function getPos(time:Float, diff:Float, tDiff:Float, beat:Float, data:Int, player:Int, obj:FlxSprite, ?exclusions:Array<String>, ?pos:DrawInstruction):DrawInstruction
	{
		if (pos == null)
			pos = new DrawInstruction();

		if (!obj.active) return pos;

		if (tDiff != 0 || diff != 0 || !(obj is StrumNote)) {
			var scrolled = getScrollTimeDiff(data, player, tDiff);
			if (scrolled != tDiff) {
				diff += (scrolled - tDiff) * 0.45 * scrollSpeed;
				tDiff = scrolled;
			}
		}

		var base = PlayField.fields[player].members[data];
		pos.x = base.x;
		pos.y = base.y + diff;
		pos.z = 0;
		pos.resetDraw();

		if (activeMods[player] != null && obj.active){
			flushActiveMods(player);
			var hasExclusions = exclusions != null && exclusions.length > 0;
			for (mod in activeNoteModObjs[player]){
				if (hasExclusions && exclusions.contains(mod.lowerCaseName)) continue;
				pos = mod.getPos(time, diff, tDiff, beat, pos, data, player, obj);
			}
		}
		return pos;
    }

	public function queueEase(step:Float, endStep:Float, modName:String, target:Float, style:String = 'linear', player:Int = -1, ?startVal:Float){
		if(player == -1){
			for (field in PlayField.fields)
				queueEase(step, endStep, modName, target, style, field.player);
		} else {
			var easeFunc = FlxEase.linear;
			try {
				var newEase = LuaUtils.getTweenEaseByString(style);
				if (newEase != null)
					easeFunc = newEase;
				else
					if (doTraces)
						Log.warn('Unknown ease style: $style');
			} catch(e) {
				if (doTraces)
					Log.warn('Unknown ease style: $style');
			}
			timeline.addEvent(new ModEaseEvent(step, endStep, modName.toLowerCase(), target, easeFunc, player, this));
		}
	}

	public function queueSet(step:Float, modName:String, target:Float, player:Int = -1){
		if (player == -1){
			for (field in PlayField.fields)
				queueSet(step, modName, target, field.player);
		}
		else
			timeline.addEvent(new SetEvent(step, modName.toLowerCase(), target, player, this));
	}

	public function queueEaseL(step:Float, length:Float, modName:String, value:Float, style:Dynamic = 'linear', player = -1, ?startVal:Float)
		queueEase(step, step + length, modName, value, style, player, startVal);
	
	public function queueEaseLB(beat:Float, length:Float, modName:String, value:Float, style:Dynamic = 'linear', player = -1, ?startVal:Float)
		queueEase(beat * 4, (beat + length) * 4, modName, value, style, player, startVal);

	public function queueEaseB(beat:Float, endBeat:Float, modName:String, value:Float, style:Dynamic = 'linear', player = -1, ?startVal:Float)
		queueEase(beat * 4, endBeat * 4, modName, value, style, player, startVal);

	public function queueSetB(beat:Float, modName:String, value:Float, player = -1)
		queueSet(beat * 4, modName, value, player);

	public function queueEaseP(step:Float, endStep:Float, modName:String, percent:Float, style:Dynamic = 'linear', player:Int = -1, ?startVal:Float)
		queueEase(step, endStep, modName, percent * 0.01, style, player, startVal * 0.01);
	
	public function queueSetP(step:Float, modName:String, percent:Float, player:Int = -1)
		queueSet(step, modName, percent * 0.01, player);

	public function queueFunc(step:Float, endStep:Float, callback:(CallbackEvent, Float) -> Void)
		timeline.addEvent(new StepCallbackEvent(step, endStep, callback, this));
	
	public function queueFuncL(step:Float, length:Float, callback:(CallbackEvent, Float) -> Void)
		timeline.addEvent(new StepCallbackEvent(step, step + length, callback, this));

	public function queueFuncB(beat:Float, endBeat:Float, callback:(CallbackEvent, Float) -> Void)
		timeline.addEvent(new StepCallbackEvent(beat * 4, endBeat * 4, callback, this));

	public function queueFuncLB(beat:Float, length:Float, callback:(CallbackEvent, Float) -> Void)
		timeline.addEvent(new StepCallbackEvent(beat * 4, (beat + length) * 4, callback, this));

	public function queueFuncOnce(step:Float, callback:(CallbackEvent, Float) -> Void)
		timeline.addEvent(new CallbackEvent(step, callback, this));
	
	public function queueEaseFunc(step:Float, endStep:Float, func:EaseFunction, callback:(EaseEvent, Float, Float) -> Void)
		timeline.addEvent(new EaseEvent(step, endStep, func, callback, this));

	public function queueEaseFuncL(step:Float, length:Float, func:EaseFunction, callback:(EaseEvent, Float, Float) -> Void)
		timeline.addEvent(new EaseEvent(step, step + length, func, callback, this));

	public function queueEaseFuncB(beat:Float, endBeat:Float, func:EaseFunction, callback:(EaseEvent, Float, Float) -> Void)
		timeline.addEvent(new EaseEvent(beat * 4, endBeat * 4, func, callback, this));

	public function queueEaseFuncLB(beat:Float, length:Float, func:EaseFunction, callback:(EaseEvent, Float, Float) -> Void)
		timeline.addEvent(new EaseEvent(beat * 4, (beat + length) * 4, func, callback, this));

	public function queueEaseProps(step:Float, endStep:Float, object:Dynamic, values:Dynamic, ?options:EasePropertiesEvent.TweenOptions)
		timeline.addEvent(new EasePropertiesEvent(step, endStep - step, object, values, options, this));

	public function queueEasePropsL(step:Float, length:Float, object:Dynamic, values:Dynamic, ?options:EasePropertiesEvent.TweenOptions)
		timeline.addEvent(new EasePropertiesEvent(step, length, object, values, options, this));

	public function queueEasePropsB(beat:Float, endBeat:Float, object:Dynamic, values:Dynamic, ?options:EasePropertiesEvent.TweenOptions)
		timeline.addEvent(new EasePropertiesEvent(beat * 4, (endBeat - beat) * 4, object, values, options, this));

	public function queueEasePropsLB(beat:Float, length:Float, object:Dynamic, values:Dynamic, ?options:EasePropertiesEvent.TweenOptions)
		timeline.addEvent(new EasePropertiesEvent(beat * 4, length * 4, object, values, options, this));

	// FunkinModchart compatibility functions

	public function ease(modName:String, beat:Float, len:Float, val:Float, easeFunc:EaseFunction, player:Int, ?_:Int){
		if(player == -1){
			for (field in PlayField.fields)
				ease(modName, beat, len, val, easeFunc, field.player);
		} else {
			timeline.addEvent(new ModEaseEvent(beat * 4, (beat + len) * 4, modName.toLowerCase(), val, easeFunc, player, this));
		}
	}

	public function set(modName:String, beat:Float, val:Float, player:Int, ?_:Int){
		if(player == -1){
			for (field in PlayField.fields)
				set(modName, beat, val, field.player);
		} else {
			timeline.addEvent(new SetEvent(beat * 4, modName.toLowerCase(), val, player, this));
		}
	}

	public function destroy():Void {
		modArray = flixel.util.FlxDestroyUtil.destroyArray(modArray);
		instance = null;
	}
}
