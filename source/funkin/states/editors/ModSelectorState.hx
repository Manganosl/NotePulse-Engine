package funkin.states.editors;

import funkin.states.editors.content.Prompt;
import funkin.data.WeekData;
import funkin.objects.HealthIcon;
import funkin.objects.AttachedSprite;
import funkin.backend.ExtraKeysHandler;
import lime.app.Application;
import haxe.Json;
import funkin.states.scripted.ScriptedState;
import funkin.scripting.GlobalHandler;

typedef SelectorSong = {
	var name:String;
	var folder:String;
	var icon:String;
	var color:Array<Int>;
	var week:String;
	var difficulties:Array<String>;
}

class ModSelectorState extends MusicBeatState {
	var goto:Class<Dynamic>;
	var gotoArgs:Array<Dynamic>;

	var modArray:Array<String> = [];
	var songs:Array<SelectorSong> = [];
	var currentDifficulties:Array<String> = [];

	var currentMod:String = null;
	var currentSong:SelectorSong = null;

	var inSongSelect:Bool = false;
	var inDifSelect:Bool = false;
	var leaving:Bool = false;

	var curSelected:Int = 0;
	var lerpSelected:Float = 0;
	var holdTime:Float = 0;

	var grpAlph:FlxTypedGroup<Alphabet>;
	var iconGroup:FlxTypedGroup<Dynamic>;
	var iconArray:Array<Dynamic> = [];
	var itemColors:Array<Int> = [];

	var bg:FlxSprite;
	var titleText:FlxText;
	var descText:FlxText;
	var colorTween:FlxTween;
	var intendedColor:Int = 0;

	static inline final DRAW_DIST:Int = 4;
	static inline final DEFAULT_COLOR:Int = 0xFF9271FD;
	static inline final MOD_COLOR:Int = 0xFF665AFF;
	var _lastVisibles:Array<Int> = [];

	inline function isSongEditor():Bool
		return goto == ChartEditorState || goto == ModchartEditorState;

	public function new(state:Class<Dynamic>, args:Array<Dynamic>) {
		goto = state;
		gotoArgs = args ?? [];
		for (folder in Mods.getModDirectories())
			if (!Mods.ignoreModFolders.contains(folder)) modArray.push(folder);
		super();
	}

	override public function create() {
		super.create();

		Paths.sound('scrollMenu');
		Paths.sound('cancelMenu');

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		bg.color = MOD_COLOR;
		intendedColor = MOD_COLOR;
		add(bg);

		grpAlph = new FlxTypedGroup<Alphabet>();
		add(grpAlph);

		iconGroup = new FlxTypedGroup();
		add(iconGroup);

		var topBar = new FlxSprite().makeGraphic(FlxG.width, 300, FlxColor.BLACK);
		topBar.alpha = 0.5;
		topBar.y = -200;
		topBar.scrollFactor.set();
		add(topBar);

		titleText = new FlxText(10, 10, FlxG.width - 20, "", 32);
		titleText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, LEFT);
		titleText.scrollFactor.set();
		add(titleText);

		descText = new FlxText(10, 52, FlxG.width - 20, "", 20);
		descText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT);
		descText.scrollFactor.set();
		add(descText);

		enterModSelect();

		FlxTween.cancelTweensOf(Main.fpsVar);
		FlxTween.tween(Main.fpsVar, {y: 110}, 1, {ease: FlxEase.circOut});

		FlxG.mouse.visible = true;
	}

	override public function update(elapsed:Float) {
		if(!leaving && subState == null){
			if(controls.BACK){
				FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
				if(inDifSelect){
					var last = songIndex(currentSong.folder);
					enterSongSelect();
					jumpTo(last + 1, false);
				} else if(inSongSelect){
					var last = modArray.indexOf(currentMod);
					Mods.currentModDirectory = Mods.currentLoadedMod;
					enterModSelect();
					jumpTo(last, false);
				} else {
					Mods.currentModDirectory = Mods.currentLoadedMod;
					leaveTo(function() MusicBeatState.switchState(new funkin.states.MainMenuState()));
				}
				return;
			}

			if (grpAlph.length < 1) return;
			var shiftMult:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;

			if(controls.UI_UP_P){
				changeSelection(-shiftMult);
				holdTime = 0;
			}

			if(controls.UI_DOWN_P){
				changeSelection(shiftMult);
				holdTime = 0;
			}

			if(controls.UI_UP || controls.UI_DOWN){
				var prevHold = Math.floor((holdTime - 0.5) * 10);
				holdTime += elapsed;
				var newHold = Math.floor((holdTime - 0.5) * 10);
				if (holdTime > 0.5 && newHold - prevHold > 0)
					changeSelection((newHold - prevHold) * (controls.UI_UP ? -shiftMult : shiftMult));
			}

			if(FlxG.mouse.wheel != 0){
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.2);
				changeSelection(-shiftMult * FlxG.mouse.wheel, false);
			}

			if(controls.ACCEPT){
				if(goto == ScriptedState){
					if(curSelected == 0){
						Mods.currentModDirectory = null;
						Mods.currentLoadedMod = null;
						Mods.modPack = null;
						GlobalHandler.stopGlobalHX();
						if(FlxG.sound.music != null)
							FlxG.sound.music.stop();
						FlxTween.cancelTweensOf(Main.fpsVar);
						Main.fpsVar.y = 10;
						leaving = true;
						MusicBeatState.switchState(new funkin.states.menus.TitleState());
						return;
					}
					setMod(modArray[curSelected - 1], true);
					GlobalHandler.loadGlobalHX();
					if(FlxG.sound.music != null)
						FlxG.sound.music.stop();
					FlxTween.cancelTweensOf(Main.fpsVar);
					Main.fpsVar.y = 10;
					Application.current.window.title = (((Mods.currentLoadedMod != null && Mods.currentLoadedMod != "" && Mods.modPack.name != null && Mods.modPack.name != "") ? Mods.modPack.name : "NotePulse Engine"));
					leaving = true;
					MusicBeatState.switchState(new funkin.states.menus.TitleState());
					return;
				}
				if (goto == BasePrompt) {
					var oldMod = Mods.currentLoadedMod;
					setMod(modArray[curSelected], false);
					openConfigPrompt(oldMod);
					return;
				}
				if(isSongEditor()){
					if(inDifSelect){
						if(curSelected == 0){
							openChartPrompt(currentSong);
							return;
						}
						var index = curSelected - 1;
						if(!chartExists(currentSong.folder, currentDifficulties[index])){
							openChartPrompt(currentSong, currentDifficulties[index]);
							return;
						}
						openEditor(index);
					} else if(inSongSelect){
						if(curSelected == 0){
							openChartPrompt(null);
							return;
						}
						currentSong = songs[curSelected - 1];
						enterDifSelect();
					} else {
						setMod(modArray[curSelected]);
						reloadSongs();
						enterSongSelect();
					}
					return;
				}

				setMod(modArray[curSelected]);
				leaveTo(function() {
					try {
						MusicBeatState.switchState(Type.createInstance(goto, gotoArgs));
					} catch (e:haxe.Exception) {
						leaving = false;
						descText.text = 'Could not open the editor: ${e.message}';
					}
				});
			}
		}
		updateTexts(elapsed);
		super.update(elapsed);
	}

	function leaveTo(next:Void->Void, fpsY:Float = 10) {
		leaving = true;
		FlxTween.cancelTweensOf(Main.fpsVar);
		FlxTween.tween(Main.fpsVar, {y: fpsY}, 1, {ease: FlxEase.circOut});
		next();
	}

	function openEditor(index:Int) {
		Mods.currentModDirectory = currentMod;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);
		Mods.currentModDirectory = currentMod;

		var weekId = currentSong.week != null ? WeekData.weeksList.indexOf(currentSong.week) : -1;
		PlayState.storyWeek = weekId >= 0 ? weekId : 0;
		Difficulty.copyFrom(currentDifficulties);
		PlayState.storyDifficulty = index;

		try {
			var songName = currentSong.name.toLowerCase();
			var fmt = funkin.data.Highscore.formatSong(songName, index);
			PlayState.SONG = funkin.data.Song.loadFromJson(fmt, songName);
		} catch (e:haxe.Exception) {
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
			descText.text = 'Could not load the chart: ${e.message}';
			return;
		}

		var nextState:MusicBeatState = (goto == ModchartEditorState) ? new ModchartEditorState() : new ChartEditorState();
		leaveTo(function() LoadingState.loadAndSwitchState(nextState, false));
	}

	function clearList() {
		for (icon in iconArray) {
			iconGroup.remove(icon, true);
			icon.destroy();
		}
		iconArray = [];
		itemColors = [];
		_lastVisibles = [];
		for (item in grpAlph.members)
			if (item != null) item.destroy();
		grpAlph.clear();
	}

	function enterModSelect() {
		clearList();
		inSongSelect = false;
		inDifSelect = false;
		currentMod = null;
		titleText.text = "Mod Selector";
		descText.text = "Press ACCEPT to select a mod.";

		if (goto == ScriptedState)
			addExtraOption("No mod", null, 255, 0, 0);

		for (mod in modArray)
			addItem(mod, modColor(mod));

		resetSelection();
	}

	function enterSongSelect() {
		clearList();
		inSongSelect = true;
		inDifSelect = false;
		titleText.text = "Mod Selector > " + currentMod;
		descText.text = "Press ACCEPT to select a song.";

		addExtraOption("New Song", "editors/new", 0, 255);
		for (song in songs) {
			var color = FlxColor.fromRGB(song.color[0], song.color[1], song.color[2]);
			var txt = addItem(song.name, color);
			var icon = new HealthIcon(song.icon);
			icon.sprTracker = txt;
			addIcon(icon);
		}
		resetSelection();
	}

	function enterDifSelect() {
		clearList();
		inDifSelect = true;
		inSongSelect = false;
		currentDifficulties = currentSong.difficulties;
		titleText.text = "Mod Selector > " + currentMod + " > " + currentSong.name;
		descText.text = "Press ACCEPT to select a difficulty.";

		var color = FlxColor.fromRGB(currentSong.color[0], currentSong.color[1], currentSong.color[2]);
		addExtraOption("New Difficulty", "editors/new", 0, 255);
		itemColors[0] = color;
		for (dif in currentDifficulties) {
			var txt = addItem(dif, color);
			if (!chartExists(currentSong.folder, dif)) txt.color = FlxColor.GRAY;
		}
		resetSelection();
	}

	function addItem(label:String, color:Int):Alphabet {
		var txt = new Alphabet(90, 320, label, true);
		txt.targetY = grpAlph.length;
		setupAlphaItem(txt);
		grpAlph.add(txt);
		itemColors.push(color);
		return txt;
	}

	function addIcon(spr:Dynamic) {
		while (iconArray.length < grpAlph.length - 1) iconArray.push(null);
		spr.visible = spr.active = false;
		iconArray.push(spr);
		iconGroup.add(spr);
	}

	function setupAlphaItem(txt:Alphabet) {
		txt.scaleX = Math.min(1, 980 / txt.width);
		txt.snapToPosition();
		txt.visible = txt.active = txt.isMenuItem = false;
		txt.x += 40;
		txt.screenCenter(X);
	}

	function addExtraOption(label:String, icon:String, r:Int = 0, g:Int = 0, b:Int = 0) {
		var txt = addItem(label, DEFAULT_COLOR);
		txt.color = FlxColor.fromRGB(r, g, b, 255);

		if (icon != null) {
			var spr = new AttachedSprite(icon);
			spr.sprTracker = txt;
			spr.scale.set(1.6, 1.6);
			spr.offset.set(-txt.width - (spr.width / 2), 0);
			addIcon(spr);
		}
	}

	function modColor(mod:String):Int {
		var pack:Dynamic = Mods.getPack(mod);
		if (pack != null && pack.color != null) {
			var rgb:Array<Int> = cast pack.color;
			if (rgb.length >= 3) return FlxColor.fromRGB(rgb[0], rgb[1], rgb[2]);
		}
		return MOD_COLOR;
	}

	function changeSelection(change:Int = 0, playSound:Bool = true) {
		var len = grpAlph.length;
		if (len == 0) return;

		if (playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		curSelected = FlxMath.wrap(curSelected + change, 0, len - 1);
		refreshSelection();
	}

	function jumpTo(index:Int, playSound:Bool = true) {
		var len = grpAlph.length;
		if (len == 0) return;

		if (playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		curSelected = Std.int(FlxMath.bound(index, 0, len - 1));
		refreshSelection();
	}

	function refreshSelection() {
		for (i in 0...grpAlph.length)
			grpAlph.members[i].alpha = (i == curSelected) ? 1 : 0.6;

		for (i in 0...iconArray.length)
			if (iconArray[i] != null) iconArray[i].alpha = (i == curSelected) ? 1 : 0.6;

		var color = itemColors[curSelected];
		if (color != intendedColor) {
			intendedColor = color;
			if (colorTween != null) colorTween.cancel();
			colorTween = FlxTween.color(bg, 1, bg.color, intendedColor, {
				onComplete: function(_) colorTween = null
			});
		}
	}

	function updateTexts(elapsed:Float = 0) {
		lerpSelected = FlxMath.lerp(curSelected, lerpSelected, Math.exp(-elapsed * 9.6));

		for (i in _lastVisibles) {
			if (i < grpAlph.length) grpAlph.members[i].visible = grpAlph.members[i].active = false;
			if (i < iconArray.length && iconArray[i] != null)
				iconArray[i].visible = iconArray[i].active = false;
		}
		_lastVisibles = [];

		var len = grpAlph.length;
		var min = Std.int(Math.max(0, Math.min(len, lerpSelected - DRAW_DIST)));
		var max = Std.int(Math.max(0, Math.min(len, lerpSelected + DRAW_DIST)));

		for (i in min...max) {
			var item = grpAlph.members[i];
			item.visible = item.active = true;

			var y = ((FlxG.height - 120) / 2) + ((i - lerpSelected) * 135);
			item.x = -50 + Math.abs(Math.cos((y + 67.5 - (FlxG.camera.scroll.y + FlxG.height / 2)) / (FlxG.height * 1.25) * Math.PI)) * 150;
			item.y = y;

			if (i < iconArray.length && iconArray[i] != null) {
				var icon = iconArray[i];
				icon.visible = icon.active = true;
				icon.x = item.x - 60;
				icon.y = y + 20;
			}
			_lastVisibles.push(i);
		}
	}

	inline function setMod(mod:String, ?updateLoaded:Bool = false) {
		currentMod = mod;
		Mods.currentModDirectory = mod;
		if(updateLoaded) Mods.currentLoadedMod = mod;
	}

	function resetSelection() {
		curSelected = 0;
		lerpSelected = 0;
		_lastVisibles = [];
		if (grpAlph.length > 0) refreshSelection();
		updateTexts();
	}

	function difficultySuffix(dif:String):String
		return (dif == Difficulty.getDefault()) ? '' : Paths.formatToSongPath('-$dif');

	function chartKey(folder:String, dif:String):String
		return '$folder/$folder${difficultySuffix(dif)}';

	function chartExists(folder:String, dif:String):Bool {
		var key = chartKey(folder, dif);
		return FileSystem.exists(Paths.mods('$currentMod/data/$key.json')) || FileSystem.exists(Paths.json(key));
	}

	function indexOfName(list:Array<String>, name:String):Int {
		for (i in 0...list.length)
			if (list[i].toLowerCase() == name.toLowerCase()) return i;
		return -1;
	}

	function splitDifficulties(text:String):Array<String> {
		if (text == null) return [];
		return [for (dif in text.split(',')) if (dif.trim().length > 0) dif.trim()];
	}

	function chartDifficulties(folder:String):Array<String> {
		var found:Array<String> = [];
		var dir = Paths.mods('$currentMod/data/$folder');
		if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return found;

		for (file in FileSystem.readDirectory(dir)) {
			var lower = file.toLowerCase();
			if (!lower.endsWith('.json')) continue;
			var base = lower.substr(0, lower.length - 5);
			if (base == folder)
				found.push(Difficulty.getDefault());
			else if (base.startsWith('$folder-')) {
				var dif = base.substr(folder.length + 1);
				if (dif.length > 0 && dif != 'events')
					found.push(dif.charAt(0).toUpperCase() + dif.substr(1));
			}
		}

		var order = Difficulty.defaultList;
		found.sort(function(a, b) {
			var ia = order.indexOf(a);
			var ib = order.indexOf(b);
			if (ia < 0) ia = order.length;
			if (ib < 0) ib = order.length;
			return (ia != ib) ? ia - ib : Reflect.compare(a, b);
		});
		return found;
	}

	function modWeekNames():Array<String> {
		var names:Array<String> = [];
		var dir = Paths.mods('$currentMod/weeks');
		if (!FileSystem.exists(dir)) return names;

		for (name in CoolUtil.coolTextFile('$dir/weekList.txt'))
			if (!names.contains(name) && FileSystem.exists('$dir/$name.json')) names.push(name);

		for (file in FileSystem.readDirectory(dir)) {
			if (!file.endsWith('.json') || FileSystem.isDirectory('$dir/$file')) continue;
			var name = file.substr(0, file.length - 5);
			if (!names.contains(name)) names.push(name);
		}
		return names;
	}

	function readWeek(name:String):Dynamic {
		try {
			return tjson.TJSON.parse(File.getContent(Paths.mods('$currentMod/weeks/$name.json')));
		} catch (e:Dynamic) {
			trace('Could not read week $name: $e');
			return null;
		}
	}

	function readChartInfo(folder:String):Dynamic {
		var list = chartDifficulties(folder);
		if (list.length == 0) return null;
		var dif = list.contains(Difficulty.getDefault()) ? Difficulty.getDefault() : list[0];
		try {
			var raw:Dynamic = Json.parse(File.getContent(Paths.mods('$currentMod/data/${chartKey(folder, dif)}.json')));
			if (raw.song != null && !Std.isOfType(raw.song, String)) return raw.song;
			return raw;
		} catch (e:Dynamic) {
			return null;
		}
	}

	function reloadSongs() {
		songs = [];

		for (weekName in modWeekNames()) {
			var week:Dynamic = readWeek(weekName);
			if (week == null || week.songs == null) continue;

			var weekDifs = splitDifficulties(week.difficulties);
			if (weekDifs.length == 0) weekDifs = Difficulty.defaultList.copy();

			var list:Array<Dynamic> = cast week.songs;
			for (song in list) {
				var name:String = song[0];
				if (name == null) continue;
				var folder = Paths.formatToSongPath(name);
				if (songIndex(folder) >= 0) continue;

				var color:Array<Int> = song[2];
				if (color == null || color.length < 3) color = [146, 113, 253];

				var difs = weekDifs.copy();
				for (dif in chartDifficulties(folder))
					if (indexOfName(difs, dif) < 0) difs.push(dif);

				songs.push({name: name, folder: folder, icon: song[1], color: color, week: weekName, difficulties: difs});
			}
		}

		var dataDir = Paths.mods('$currentMod/data');
		if (!FileSystem.exists(dataDir)) return;

		for (folder in FileSystem.readDirectory(dataDir)) {
			if (!FileSystem.isDirectory('$dataDir/$folder') || songIndex(folder) >= 0) continue;
			var difs = chartDifficulties(folder);
			if (difs.length == 0) continue;

			songs.push({name: folder, folder: folder, icon: 'face', color: [146, 113, 253], week: null, difficulties: difs});
		}
	}

	function songIndex(folder:String):Int {
		for (i in 0...songs.length)
			if (songs[i].folder == folder) return i;
		return -1;
	}

	function loadList(mainFolder:String, listFile:String):Array<String> {
		var result:Array<String> = [];
		for (entry in Mods.mergeAllTextsNamed(listFile)) {
			var name = entry.trim();
			if (name.length > 0 && !result.contains(name)) result.push(name);
		}

		for (directory in Mods.directoriesWithFile(Paths.getSharedPath(), mainFolder)) {
			for (file in FileSystem.readDirectory(directory)) {
				if (FileSystem.isDirectory(haxe.io.Path.join([directory, file])) || file.startsWith('readme.')) continue;
				var ext = haxe.io.Path.extension(file);
				if (ext != 'json' && ext != 'xml') continue;
				var name = haxe.io.Path.withoutExtension(file);
				if (!result.contains(name)) result.push(name);
			}
		}
		return result;
	}

	function openChartPrompt(song:SelectorSong, ?difficulty:String) {
		Mods.currentModDirectory = currentMod;

		var info:Dynamic = (song != null) ? readChartInfo(song.folder) : null;
		inline function pick(field:String, fallback:Dynamic):Dynamic {
			var value:Dynamic = (info != null) ? Reflect.field(info, field) : null;
			return (value != null) ? value : fallback;
		}

		var characters = loadList('characters/', 'data/characterList.txt').filter(function(name) return !name.endsWith('-dead') && !name.endsWith('-death'));
		var stages = loadList('stages/', 'data/stageList.txt');
		var weeks = modWeekNames();
		var weekOptions:Array<String> = [(song == null) ? "No week" : "Don't change weeks", "New week"].concat(weeks);

		var header = (song == null) ? 'New Song - $currentMod' : 'New Difficulty - ${song.name}';
		var confirmedPath:String = null;
		var sizeX:Float = 640;
		var sizeY:Float = 460;

		openSubState(new BasePrompt(sizeX, sizeY, '', function(state:BasePrompt) {
			var left = state.panel.x + 24;
			var right = state.panel.x + 340;
			var top = state.panel.y + 54;
			var row:Float = 46;

			function put<T:flixel.FlxBasic>(object:T):T {
				object.cameras = state.cameras;
				state.add(object);
				return object;
			}
			function label(x:Float, y:Float, text:String) {
				var txt = new FlxText(x, y - 14, 0, text, 8);
				txt.color = UIDraw.text2;
				put(txt);
			}

			label(left, top, 'Song name');
			var nameInput:UIInputText = null;
			if (song == null)
				nameInput = put(new UIInputText(left, top, 270, '', 8));
			else
				put(new FlxText(left, top, 270, song.name, 12));

			label(left, top + row, 'Difficulty');
			var firstDif = (difficulty != null) ? difficulty : (song == null ? Difficulty.getDefault() : '');
			var difInput = put(new UIInputText(left, top + row, 270, firstDif, 8));

			label(left, top + row * 2, 'BPM');
			var bpmStepper = put(new UINumericStepper(left, top + row * 2, 1, pick('bpm', 150), 1, 400, 3));
			label(left + 100, top + row * 2, 'Scroll speed');
			var speedStepper = put(new UINumericStepper(left + 100, top + row * 2, 0.1, pick('speed', 1), 0.1, 10, 2));
			label(left + 200, top + row * 2, 'Keys');
			var keys = ExtraKeysHandler.instance.data;
			var keysStepper = put(new UINumericStepper(left + 200, top + row * 2, 1, pick('mania', 3) + 1, keys.minKeys + 1, keys.maxKeys + 1, 0));

			var voicesCheck = new UICheckBox(left, top + row * 7, 'Needs voices', 100);
			voicesCheck.checked = pick('needsVoices', true);
			put(voicesCheck);

			label(right, top, 'Week');
			label(right, top + row, 'New week name (only for "New week")');
			var weekNameInput = put(new UIInputText(right, top + row, 270, '', 8));

			label(right, top + row * 2, 'Freeplay icon (empty = opponent)');
			var iconInput = put(new UIInputText(right, top + row * 2, 270, (song != null && song.week != null) ? song.icon : '', 8));

			var color:Array<Int> = (song != null) ? song.color : [146, 113, 253];
			label(right, top + row * 3, 'Freeplay color (R, G, B)');
			var red = put(new UINumericStepper(right, top + row * 3, 1, color[0], 0, 255, 0));
			var green = put(new UINumericStepper(right + 100, top + row * 3, 1, color[1], 0, 255, 0));
			var blue = put(new UINumericStepper(right + 200, top + row * 3, 1, color[2], 0, 255, 0));

			var note = new FlxText(right, top + row * 4, 270, "A week's difficulties are shared by all of its songs. Icon and color are used when the song is added to a week.", 8);
			note.color = UIDraw.text2;
			put(note);

			var status = new FlxText(right, top + row * 5 + 10, 270, '', 10);
			status.color = 0xFFFF6B6B;
			put(status);

			var buttonY = state.panel.y + sizeY - 36;
			put(new UIButton(state.panel.x + sizeX - 200, buttonY, 'Cancel', function() state.close()));

			function characterDrop(index:Int, title:String, list:Array<String>, value:String):UIDropDownMenu {
				var options = list.copy();
				if (!options.contains(value)) options.unshift(value);
				var y = top + row * index;
				label(left, y, title);
				var drop = new UIDropDownMenu(left, y, options, null, 250);
				drop.selectedLabel = value;
				return drop;
			}

			var playerDrop = characterDrop(3, 'Player', characters, pick('player1', 'bf'));
			var opponentDrop = characterDrop(4, 'Opponent', characters, pick('player2', 'dad'));
			var gfDrop = characterDrop(5, 'Girlfriend', characters, pick('gfVersion', 'gf'));
			var stageDrop = characterDrop(6, 'Stage', stages, pick('stage', 'stage'));

			var weekDrop = new UIDropDownMenu(right, top, weekOptions.copy(), null, 250);
			weekDrop.selectedIndex = (song != null && song.week != null && weeks.contains(song.week)) ? weeks.indexOf(song.week) + 2 : 0;

			put(new UIButton(state.panel.x + sizeX - 104, buttonY, 'Create', function() {
				var songName = (song == null) ? nameInput.text.trim() : song.name;
				var folder = (song == null) ? Paths.formatToSongPath(songName) : song.folder;
				var dif = difInput.text.trim();

				if (folder.length == 0 || folder.indexOf('/') >= 0 || folder.indexOf('\\') >= 0) {
					status.text = 'Write a valid song name.';
					return;
				}
				if (dif.length == 0 || dif.indexOf(',') >= 0 || dif.indexOf('/') >= 0 || dif.indexOf('\\') >= 0) {
					status.text = 'Write a valid difficulty name.';
					return;
				}

				var known:Array<String> = (song != null) ? song.difficulties : Difficulty.defaultList;
				var knownIndex = indexOfName(known, dif);
				if (knownIndex >= 0) dif = known[knownIndex];

				var weekIndex = weekDrop.selectedIndex;
				var weekFileName:String = null;
				var weekData:Dynamic = null;
				var isNewWeek = (weekIndex == 1);
				var icon = iconInput.text.trim();
				if (icon.length == 0) icon = opponentDrop.selectedLabel;
				var entry:Array<Dynamic> = [songName, icon, [Std.int(red.value), Std.int(green.value), Std.int(blue.value)]];

				if (isNewWeek) {
					var weekTitle = weekNameInput.text.trim();
					weekFileName = Paths.formatToSongPath(weekTitle);
					if (weekFileName.length == 0 || weekFileName.indexOf('/') >= 0 || weekFileName.indexOf('\\') >= 0) {
						status.text = 'Write a valid week name.';
						return;
					}
					if (FileSystem.exists(Paths.mods('$currentMod/weeks/$weekFileName.json')) || FileSystem.exists(Paths.mods('weeks/$weekFileName.json'))
						|| FileSystem.exists(Paths.getSharedPath('weeks/$weekFileName.json'))) {
						status.text = 'A week with that name already exists.';
						return;
					}
					weekData = makeWeek(weekTitle, entry, opponentDrop.selectedLabel, chartDifficulties(folder), dif);
				} else if (weekIndex >= 2) {
					weekFileName = weeks[weekIndex - 2];
					weekData = readWeek(weekFileName);
					if (weekData == null || weekData.songs == null) {
						status.text = 'Could not read that week file.';
						return;
					}
					addToWeek(weekData, folder, entry, dif);
				}

				var path = Paths.mods('$currentMod/data/${chartKey(folder, dif)}.json');
				if (FileSystem.exists(path) && confirmedPath != path) {
					confirmedPath = path;
					status.text = 'That chart already exists. Press Create again to overwrite it.';
					return;
				}

				var chart:Dynamic = {
					song: songName,
					notes: [],
					events: [],
					bpm: bpmStepper.value,
					mania: Std.int(keysStepper.value) - 1,
					needsVoices: voicesCheck.checked,
					gfStrums: false,
					player1: playerDrop.selectedLabel,
					player2: opponentDrop.selectedLabel,
					gfVersion: gfDrop.selectedLabel,
					speed: speedStepper.value,
					stage: stageDrop.selectedLabel
				};

				try {
					saveFile(path, Json.stringify({song: chart}, "\t"));
					if (weekData != null) {
						saveFile(Paths.mods('$currentMod/weeks/$weekFileName.json'), Json.stringify(weekData, "\t"));
						if (isNewWeek) appendToWeekList(weekFileName);
					}
				} catch (e:haxe.Exception) {
					status.text = 'Could not save: ${e.message}';
					return;
				}

				state.close();
				showCreated(folder, dif);
			}));

			put(stageDrop);
			put(gfDrop);
			put(opponentDrop);
			put(playerDrop);
			put(weekDrop);
		}, function(_, _) {
			ClientPrefs.toggleVolumeKeys(UIInputText.focusOn == null);
		}, function(_) {
			UIInputText.focusOn = null;
			ClientPrefs.toggleVolumeKeys(true);
		}, header));
	}

	function makeWeek(title:String, entry:Array<Dynamic>, opponent:String, existing:Array<String>, dif:String):Dynamic {
		var week = WeekData.createWeekFile();
		week.songs = [entry];
		week.weekCharacters = [opponent, 'bf', 'gf'];
		week.weekBefore = '';
		week.storyName = title;
		week.weekName = title;
		week.freeplayColor = entry[2];

		if (indexOfName(existing, dif) < 0) existing.push(dif);
		var isDefault = existing.length == Difficulty.defaultList.length;
		for (name in Difficulty.defaultList)
			if (indexOfName(existing, name) < 0) isDefault = false;
		week.difficulties = isDefault ? '' : existing.join(', ');
		return week;
	}

	function addToWeek(week:Dynamic, folder:String, entry:Array<Dynamic>, dif:String) {
		var list:Array<Dynamic> = cast week.songs;
		var found = false;
		for (song in list) {
			var name:String = song[0];
			if (name != null && Paths.formatToSongPath(name) == folder) found = true;
		}
		if (!found) list.push(entry);

		var difs = splitDifficulties(week.difficulties);
		if (difs.length == 0) difs = Difficulty.defaultList.copy();
		if (indexOfName(difs, dif) < 0) {
			difs.push(dif);
			week.difficulties = difs.join(', ');
		}
	}

	function appendToWeekList(name:String) {
		var path = Paths.mods('$currentMod/weeks/weekList.txt');
		if (!FileSystem.exists(path)) return;
		var content = File.getContent(path);
		if (content.length > 0 && !content.endsWith('\n')) content += '\n';
		File.saveContent(path, content + name + '\n');
	}

	function saveFile(path:String, content:String) {
		ensureDirectory(haxe.io.Path.directory(path));
		File.saveContent(path, content);
	}

	function showCreated(folder:String, dif:String) {
		reloadSongs();
		var index = songIndex(folder);
		if (index < 0) {
			enterSongSelect();
			return;
		}
		currentSong = songs[index];
		enterDifSelect();
		jumpTo(indexOfName(currentDifficulties, dif) + 1, false);
		descText.text = 'Chart created. Press ACCEPT to open it.';
	}

	function ensureDirectory(path:String) {
		var parent = haxe.io.Path.directory(path);
		if (parent != "" && !FileSystem.exists(parent)) ensureDirectory(parent);
		if (!FileSystem.exists(path)) FileSystem.createDirectory(path);
	}

	function openConfigPrompt(oldMod:String) {
		openSubState(new BasePrompt(FlxG.width / 2, 600, '', function(state:BasePrompt) {
			var cfg = readModPackConfig();
			var sx = state.panel.x + 20;
			var sy = state.panel.y + 90;
			var sp = 40;
			var iw = 250;
			var ts = 10;

			inline function label(x:Float, y:Float, t:String) { state.add(new FlxText(x, y - 14, 0, t, ts)); }
			inline function input(x:Float, y:Float, v:String) { var i = new UIInputText(x, y, iw, v); state.add(i); return i; }

			label(sx, sy,      "Mod Name:");           var nameInput      = input(sx, sy,      cfg.name);
			label(sx, sy+sp,   "Description:");        var descInput      = input(sx, sy+sp,   cfg.description);
			label(sx, sy+sp*2, "Title State:");        var titleInput     = input(sx, sy+sp*2, cfg.titleState);
			label(sx, sy+sp*3, "Main Menu State:");    var mainMenuInput  = input(sx, sy+sp*3, cfg.mainMenuState);
			label(sx, sy+sp*4, "Story Menu State:");   var storyMenuInput = input(sx, sy+sp*4, cfg.storyMenuState);
			label(sx, sy+sp*5, "Freeplay State:");     var freeplayInput  = input(sx, sy+sp*5, cfg.freeplayState);
			label(sx, sy+sp*6, "Pause Substate:");     var pauseInput     = input(sx, sy+sp*6, cfg.pauseSubState);
			label(sx, sy+sp*7, "Discord RPC ID:");     var discordInput   = input(sx, sy+sp*7, cfg.discordRPC);
			label(sx, sy+sp*8, "Default Transition:"); var transInput     = input(sx, sy+sp*8, cfg.defaultTransition);

			var checkY = transInput.y + 35;
			var globallyCheck = new UICheckBox(sx, checkY, "Runs Globally?", 100);
			var forceCheck = new UICheckBox(sx + 180, checkY, "Forces its states?", 100);
			globallyCheck.checked = cfg.runsGlobally;
			forceCheck.checked = cfg.forceStates;
			state.add(globallyCheck);
			state.add(forceCheck);

			var saveBtn = new UIButton(sx, globallyCheck.y + 45, "Save", function() {
				var newData = {
					name: nameInput.text, description: descInput.text,
					titleState: titleInput.text, mainMenuState: mainMenuInput.text,
					storyMenuState: storyMenuInput.text, freeplayState: freeplayInput.text,
					pauseSubState: pauseInput.text, discordRPC: discordInput.text,
					defaultTransition: transInput.text,
					runsGlobally: globallyCheck.checked,
					forceStates: forceCheck.checked
				};
				sys.io.File.saveContent(Paths.mods('$currentMod/pack.json'), Json.stringify(newData, "\t"));
				Mods.currentLoadedMod = null;
				state.close();
			});
			state.add(saveBtn);
			state.add(new UIButton(saveBtn.x + 110, saveBtn.y, "Cancel", function() {
				state.close();
			}));
			state.onClose = (_) -> {
				Mods.currentLoadedMod = oldMod;
			}
		}, null, null, 'Edit $currentMod Config File'));
	}

	function readModPackConfig() {
		var d = { name:"", description:"", titleState:"", mainMenuState:"", storyMenuState:"",
			freeplayState:"", pauseSubState:"", discordRPC:"", defaultTransition:"",
			runsGlobally:false, forceStates:false };
		if (Mods.modPack == null) return d;
		try {
			if (Mods.modPack.name            != null) d.name            = Mods.modPack.name;
			if (Mods.modPack.description     != null) d.description     = Mods.modPack.description;
			if (Mods.modPack.titleState      != null) d.titleState      = Mods.modPack.titleState;
			if (Mods.modPack.mainMenuState   != null) d.mainMenuState   = Mods.modPack.mainMenuState;
			if (Mods.modPack.storyMenuState  != null) d.storyMenuState  = Mods.modPack.storyMenuState;
			if (Mods.modPack.freeplayState   != null) d.freeplayState   = Mods.modPack.freeplayState;
			if (Mods.modPack.pauseSubState   != null) d.pauseSubState   = Mods.modPack.pauseSubState;
			if (Mods.modPack.discordRPC      != null) d.discordRPC      = Mods.modPack.discordRPC;
			if (Mods.modPack.defaultTransition != null) d.defaultTransition = Mods.modPack.defaultTransition;
			if (Mods.modPack.runsGlobally    != null) d.runsGlobally    = Mods.modPack.runsGlobally;
			if (Mods.modPack.forceStates     != null) d.forceStates     = Mods.modPack.forceStates;
		} catch(_) {}
		return d;
	}
}
