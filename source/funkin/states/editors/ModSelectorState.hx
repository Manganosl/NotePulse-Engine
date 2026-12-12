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
	var color:Int;
	var week:String;
	var difficulties:Array<String>;
}

class ModSelectorState extends MusicBeatState {
	static inline final DRAW_DIST:Int = 4;
	static inline final DEFAULT_COLOR:Int = 0xFF9271FD;
	static inline final MOD_COLOR:Int = 0xFF665AFF;

	var goto:Class<Dynamic>;
	var gotoArgs:Array<Dynamic>;

	var mods:Array<String> = [];
	var songs:Array<SelectorSong> = [];
	var currentMod:String;
	var currentSong:SelectorSong;

	var level:Int = 0;
	var skipMods:Bool = false;
	var leaving:Bool = false;
	var curSelected:Int = 0;
	var lerpSelected:Float = 0;
	var holdTime:Float = 0;

	var grpAlph:FlxTypedGroup<Alphabet>;
	var iconGroup:FlxTypedGroup<FlxSprite>;
	var icons:Array<FlxSprite> = [];
	var colors:Array<Int> = [];

	var bg:FlxSprite;
	var titleText:FlxText;
	var descText:FlxText;

	public function new(state:Class<Dynamic>, args:Array<Dynamic>) {
		goto = state;
		gotoArgs = args;
		if (gotoArgs == null) gotoArgs = [];
		for (folder in Mods.getModDirectories())
			if (!Mods.ignoreModFolders.contains(folder)) mods.push(folder);
		super();
	}

	override public function create() {
		super.create();

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		bg.color = MOD_COLOR;
		add(bg);

		grpAlph = new FlxTypedGroup<Alphabet>();
		add(grpAlph);

		iconGroup = new FlxTypedGroup<FlxSprite>();
		add(iconGroup);

		var topBar = new FlxSprite().makeGraphic(FlxG.width, 300, FlxColor.BLACK);
		topBar.alpha = 0.5;
		topBar.y = -200;
		add(topBar);

		titleText = new FlxText(10, 10, FlxG.width - 20, '', 32);
		titleText.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, LEFT);
		add(titleText);

		descText = new FlxText(10, 52, FlxG.width - 20, '', 20);
		descText.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT);
		add(descText);

		var loadedMod = Mods.currentLoadedMod;
		if (loadedMod != null && loadedMod != '' && goto != ScriptedState) {
			skipMods = true;
			currentMod = loadedMod;
			Mods.currentModDirectory = currentMod;
		}

		if (!skipMods)
			showList(0);
		else if (goto == ChartEditorState || goto == ModchartEditorState) {
			reloadSongs();
			showList(1);
		} else if (goto == BasePrompt)
			openConfigPrompt(loadedMod);
		else
			openEditor();

		FlxTween.cancelTweensOf(Main.fpsVar);
		FlxTween.tween(Main.fpsVar, {y: 110}, 1, {ease: FlxEase.circOut});

		FlxG.mouse.visible = true;
	}

	override public function update(elapsed:Float) {
		if (!leaving && subState == null) {
			var move:Int = 0;
			var shift:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;

			if (controls.BACK) {
				FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
				if (level == 2) {
					var last = songs.indexOf(currentSong);
					showList(1);
					curSelected = last + 1;
				} else if (level == 1 && !skipMods) {
					var last = mods.indexOf(currentMod);
					Mods.currentModDirectory = Mods.currentLoadedMod;
					showList(0);
					curSelected = last;
				} else {
					Mods.currentModDirectory = Mods.currentLoadedMod;
					leaving = true;
					MusicBeatState.switchState(new funkin.states.MainMenuState());
				}
			} else if (grpAlph.length > 0) {
				if (controls.UI_UP_P) {
					move = -shift;
					holdTime = 0;
				}
				if (controls.UI_DOWN_P) {
					move = shift;
					holdTime = 0;
				}
				if (controls.UI_UP || controls.UI_DOWN) {
					var prevHold = Math.floor((holdTime - 0.5) * 10);
					holdTime += elapsed;
					var newHold = Math.floor((holdTime - 0.5) * 10);
					if (holdTime > 0.5 && newHold > prevHold)
						move += (newHold - prevHold) * (controls.UI_UP ? -shift : shift);
				}
				if (FlxG.mouse.wheel != 0)
					move -= shift * FlxG.mouse.wheel;

				if (move != 0) {
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					curSelected = FlxMath.wrap(curSelected + move, 0, grpAlph.length - 1);
				}

				if (controls.ACCEPT) {
					if (goto == ScriptedState) {
						if (curSelected == 0) {
							Mods.currentModDirectory = null;
							Mods.currentLoadedMod = null;
							Mods.modPack = null;
							GlobalHandler.stopGlobalHX();
						} else {
							currentMod = mods[curSelected - 1];
							Mods.currentModDirectory = currentMod;
							Mods.currentLoadedMod = currentMod;
							GlobalHandler.loadGlobalHX();

							Application.current.window.title = 'NotePulse Engine';
							if (Mods.modPack != null && Mods.modPack.name != null && Mods.modPack.name != '')
								Application.current.window.title = Mods.modPack.name;
						}
						if (FlxG.sound.music != null)
							FlxG.sound.music.stop();
						leaving = true;
						MusicBeatState.switchState(new funkin.states.menus.TitleState());
					} else if (goto == BasePrompt) {
						var oldMod = Mods.currentLoadedMod;
						currentMod = mods[curSelected];
						Mods.currentModDirectory = currentMod;
						openConfigPrompt(oldMod);
					} else if (goto == ChartEditorState || goto == ModchartEditorState) {
						if (level == 0) {
							currentMod = mods[curSelected];
							Mods.currentModDirectory = currentMod;
							reloadSongs();
							showList(1);
						} else if (level == 1) {
							if (curSelected == 0) {
								openChartPrompt(null);
							} else {
								currentSong = songs[curSelected - 1];
								showList(2);
							}
						} else if (curSelected == 0 || !chartExists(currentSong.folder, currentSong.difficulties[curSelected - 1])) {
							openChartPrompt(currentSong, curSelected == 0 ? null : currentSong.difficulties[curSelected - 1]);
						} else {
							var index = curSelected - 1;
							Mods.currentModDirectory = currentMod;
							PlayState.isStoryMode = false;
							WeekData.reloadWeekFiles(false);
							Mods.currentModDirectory = currentMod;
							PlayState.storyWeek = WeekData.weeksList.indexOf(currentSong.week);
							if (PlayState.storyWeek < 0) PlayState.storyWeek = 0;
							Difficulty.copyFrom(currentSong.difficulties);
							PlayState.storyDifficulty = index;

							try {
								var songName = currentSong.name.toLowerCase();
								PlayState.SONG = funkin.data.Song.loadFromJson(funkin.data.Highscore.formatSong(songName, index), songName);
								var nextState:MusicBeatState = (goto == ModchartEditorState) ? new ModchartEditorState() : new ChartEditorState();
								leaving = true;
								LoadingState.loadAndSwitchState(nextState, false);
							} catch (e:haxe.Exception) {
								leaving = false;
								FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
								descText.text = 'Could not load the chart: ${e.message}';
							}
						}
					} else {
						currentMod = mods[curSelected];
						Mods.currentModDirectory = currentMod;
						openEditor();
					}
				}
			}
		}

		lerpSelected = FlxMath.lerp(curSelected, lerpSelected, Math.exp(-elapsed * 9.6));

		for (i in 0...grpAlph.length) {
			var item = grpAlph.members[i];
			var icon = icons[i];
			item.visible = Math.abs(i - lerpSelected) < DRAW_DIST;
			item.alpha = (i == curSelected) ? 1 : 0.6;
			if (icon != null) {
				icon.visible = item.visible;
				icon.active = item.visible;
			}
			if (!item.visible) continue;

			var y = ((FlxG.height - 120) / 2) + ((i - lerpSelected) * 135);
			item.x = -50 + Math.abs(Math.cos((y + 67.5 - (FlxG.camera.scroll.y + FlxG.height / 2)) / (FlxG.height * 1.25) * Math.PI)) * 150;
			item.y = y;
		}

		if (colors.length > 0)
			bg.color = FlxColor.interpolate(bg.color, colors[curSelected], Math.min(1, elapsed * 5));

		super.update(elapsed);
	}

	override public function destroy() {
		FlxTween.cancelTweensOf(Main.fpsVar);
		Main.fpsVar.y = 10;
		super.destroy();
	}

	function openEditor() {
		try {
			leaving = true;
			MusicBeatState.switchState(Type.createInstance(goto, gotoArgs));
		} catch (e:haxe.Exception) {
			leaving = false;
			descText.text = 'Could not open the editor: ${e.message}';
		}
	}

	function showList(newLevel:Int) {
		level = newLevel;
		curSelected = 0;
		lerpSelected = 0;
		colors = [];
		icons = [];

		for (item in grpAlph) item.destroy();
		grpAlph.clear();
		for (icon in iconGroup) icon.destroy();
		iconGroup.clear();

		var labels:Array<String> = [];

		if (level == 0) {
			titleText.text = 'Mod Selector';
			descText.text = 'Press ACCEPT to select a mod.';

			if (goto == ScriptedState) {
				labels.push('No mod');
				colors.push(DEFAULT_COLOR);
				icons.push(null);
			}
			for (mod in mods) {
				var pack = Mods.getPack(mod);
				var modColor = (pack != null && pack.color != null) ? FlxColor.fromRGB(pack.color[0], pack.color[1], pack.color[2]) : MOD_COLOR;

				labels.push(mod);
				colors.push(modColor);
				icons.push(null);
			}
		} else {
			if (level == 1) {
				labels.push('New Song');
				colors.push(DEFAULT_COLOR);
			} else {
				labels.push('New Difficulty');
				colors.push(currentSong.color);
			}
			icons.push(new AttachedSprite('editors/new'));

			if (level == 1) {
				titleText.text = 'Mod Selector > $currentMod';
				descText.text = 'Press ACCEPT to select a song.';

				for (song in songs) {
					labels.push(song.name);
					colors.push(song.color);
					icons.push(new HealthIcon(song.icon));
				}
			} else {
				titleText.text = 'Mod Selector > $currentMod > ${currentSong.name}';
				descText.text = 'Press ACCEPT to select a difficulty.';

				for (dif in currentSong.difficulties) {
					labels.push(dif);
					colors.push(currentSong.color);
					icons.push(null);
				}
			}
		}

		for (i in 0...labels.length) {
			var item = new Alphabet(90, 320, labels[i], true);
			item.scaleX = Math.min(1, 980 / item.width);
			item.isMenuItem = false;
			item.visible = false;
			grpAlph.add(item);

			var icon = icons[i];
			if (icon != null) {
				icon.visible = false;
				iconGroup.add(icon);

				if (Std.isOfType(icon, HealthIcon)) {
					cast(icon, HealthIcon).sprTracker = item;
				} else {
					var newIcon:AttachedSprite = cast icon;
					newIcon.scale.set(1.6, 1.6);
					newIcon.sprTracker = item;
					newIcon.xAdd = item.width + newIcon.width / 2;
				}
			}
		}

		if (level == 0 && goto == ScriptedState)
			grpAlph.members[0].color = FlxColor.RED;

		if (level > 0)
			grpAlph.members[0].color = FlxColor.LIME;

		if (level == 2)
			for (i in 1...grpAlph.length)
				if (!chartExists(currentSong.folder, currentSong.difficulties[i - 1]))
					grpAlph.members[i].color = FlxColor.GRAY;

		if (colors.length > 0)
			bg.color = colors[0];
	}

	function chartFile(folder:String, dif:String):String {
		if (dif == Difficulty.getDefault()) return '$folder/$folder';
		return '$folder/$folder' + Paths.formatToSongPath('-' + dif);
	}

	function chartExists(folder:String, dif:String):Bool {
		var file = chartFile(folder, dif);
		return FileSystem.exists(Paths.mods('$currentMod/data/$file.json')) || FileSystem.exists(Paths.json(file));
	}

	function indexOfName(list:Array<String>, name:String):Int {
		for (i in 0...list.length)
			if (list[i].toLowerCase() == name.toLowerCase()) return i;
		return -1;
	}

	function findSong(folder:String):SelectorSong {
		for (song in songs)
			if (song.folder == folder) return song;
		return null;
	}

	function isValidName(name:String):Bool
		return name.length > 0 && !name.contains('/') && !name.contains('\\') && !name.contains(',');

	function chartDifficulties(folder:String):Array<String> {
		var found:Array<String> = [];
		var dir = Paths.mods('$currentMod/data/$folder');
		if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return found;

		for (file in FileSystem.readDirectory(dir)) {
			var name = file.toLowerCase();
			if (!name.endsWith('.json')) continue;

			name = name.substr(0, name.length - 5);
			if (name == folder)
				found.push(Difficulty.getDefault());
			else if (name.startsWith('$folder-') && name != '$folder-events')
				found.push(CoolUtil.capitalize(name.substr(folder.length + 1)));
		}

		var sorted:Array<String> = [];
		for (dif in Difficulty.defaultList)
			if (found.contains(dif)) sorted.push(dif);
		for (dif in found)
			if (!sorted.contains(dif)) sorted.push(dif);
		return sorted;
	}

	function weekNames():Array<String> {
		var dir = Paths.mods('$currentMod/weeks');
		var names:Array<String> = [];
		if (!FileSystem.exists(dir)) return names;

		for (file in FileSystem.readDirectory(dir))
			if (file.endsWith('.json')) names.push(file.substr(0, file.length - 5));
		return names;
	}

	function readWeek(name:String):Dynamic {
		try {
			return tjson.TJSON.parse(File.getContent(Paths.mods('$currentMod/weeks/$name.json')));
		} catch (e:Dynamic) {
			return null;
		}
	}

	function weekDifficulties(week:Dynamic):Array<String> {
		var difs:Array<String> = [];
		var text:String = week.difficulties != null ? week.difficulties : '';
		for (dif in text.split(','))
			if (dif.trim().length > 0) difs.push(dif.trim());
		if (difs.length == 0) difs = Difficulty.defaultList.copy();
		return difs;
	}

	function reloadSongs() {
		songs = [];

		for (weekName in weekNames()) {
			var week:Dynamic = readWeek(weekName);
			if (week == null || week.songs == null) continue;

			var list:Array<Dynamic> = week.songs;
			for (song in list) {
				if (song[0] == null) continue;

				var folder = Paths.formatToSongPath(song[0]);
				if (findSong(folder) != null) continue;

				var color = song[2] != null ? FlxColor.fromRGB(song[2][0], song[2][1], song[2][2]) : DEFAULT_COLOR;

				var difs = weekDifficulties(week);
				for (dif in chartDifficulties(folder))
					if (indexOfName(difs, dif) < 0) difs.push(dif);

				songs.push({name: song[0], folder: folder, icon: song[1], color: color, week: weekName, difficulties: difs});
			}
		}

		var dataDir = Paths.mods('$currentMod/data');
		if (!FileSystem.exists(dataDir)) return;

		for (folder in FileSystem.readDirectory(dataDir)) {
			if (!FileSystem.isDirectory('$dataDir/$folder') || findSong(folder) != null) continue;

			var difs = chartDifficulties(folder);
			if (difs.length > 0)
				songs.push({name: folder, folder: folder, icon: 'face', color: DEFAULT_COLOR, week: null, difficulties: difs});
		}
	}

	function fileList(mainFolder:String, listFile:String):Array<String> {
		var result:Array<String> = [];
		for (entry in Mods.mergeAllTextsNamed(listFile)) {
			var name = entry.trim();
			if (name.length > 0 && !result.contains(name)) result.push(name);
		}

		for (directory in Mods.directoriesWithFile(Paths.getSharedPath(), mainFolder)) {
			for (file in FileSystem.readDirectory(directory)) {
				var ext = haxe.io.Path.extension(file); // Who was the dumbass that wanted compatibility with CNE xml characters? Right! It was me!
				var name = haxe.io.Path.withoutExtension(file);
				if ((ext == 'json' || ext == 'xml') && !file.startsWith('readme.') && !result.contains(name)) // Fucking readme
					result.push(name);
			}
		}
		return result;
	}

	function openChartPrompt(song:SelectorSong, ?difficulty:String) {
		Mods.currentModDirectory = currentMod;

		var chart:Dynamic = {};

		if (song != null) {
			for (dif in song.difficulties) {
				var path = Paths.mods('$currentMod/data/${chartFile(song.folder, dif)}.json');
				if (!FileSystem.exists(path)) continue;

				chart = Json.parse(File.getContent(path));
				if (chart.song != null && !Std.isOfType(chart.song, String)) chart = chart.song;
				break;
			}
		}

		var bpm:Float = chart.bpm != null ? chart.bpm : 150;
		var speed:Float = chart.speed != null ? chart.speed : 1;
		var mania:Int = chart.mania != null ? chart.mania : 3;
		var needsVoices:Bool = chart.needsVoices != null ? chart.needsVoices : true;
		var player:String = chart.player1 != null ? chart.player1 : 'bf';
		var opponent:String = chart.player2 != null ? chart.player2 : 'dad';
		var girlfriend:String = chart.gfVersion != null ? chart.gfVersion : 'gf';
		var stage:String = chart.stage != null ? chart.stage : 'stage';

		var characters:Array<String> = [];
		for (name in fileList('characters/', 'data/characterList.txt'))
			if (!name.endsWith('-dead') && !name.endsWith('-death')) characters.push(name);

		var stages = fileList('stages/', 'data/stageList.txt');
		var weeks = weekNames();
		var weekOptions:Array<String> = [(song == null) ? 'No week' : "Don't change weeks", 'New week'].concat(weeks);

		var confirmedPath:String = null;
		var sizeX:Float = 640;
		var sizeY:Float = 460;

		openSubState(new BasePrompt(sizeX, sizeY, '', function(state:BasePrompt) {
			var left = state.panel.x + 24;
			var right = state.panel.x + 340;
			var top = state.panel.y + 54;
			var row:Float = 46;

			var dropTitles = ['Player', 'Opponent', 'Girlfriend', 'Stage'];
			var dropValues = [player, opponent, girlfriend, stage];
			var dropLists = [characters, characters, characters, stages];

			var labels:Array<Array<Dynamic>> = [
				[left, top, 'Song name'],
				[left, top + row, 'Difficulty'],
				[left, top + row * 2, 'BPM'],
				[left + 100, top + row * 2, 'Scroll speed'],
				[left + 200, top + row * 2, 'Keys'],
				[right, top, 'Week'],
				[right, top + row, 'New week name (only for "New week")'],
				[right, top + row * 2, 'Freeplay icon (empty = opponent)'],
				[right, top + row * 3, 'Freeplay color']
			];
			for (i in 0...dropTitles.length)
				labels.push([left, top + row * (3 + i), dropTitles[i]]);

			for (label in labels) {
				var text = new FlxText(label[0], label[1] - 14, 0, label[2], 8);
				text.color = UIDraw.text2;
				state.add(text);
			}

			var nameInput:UIInputText = null;
			if (song == null) {
				nameInput = new UIInputText(left, top, 270, '', 8);
				state.add(nameInput);
			} else {
				state.add(new FlxText(left, top, 270, song.name, 12));
			}

			var firstDif = (difficulty != null) ? difficulty : (song == null ? Difficulty.getDefault() : '');
			var difInput = new UIInputText(left, top + row, 270, firstDif, 8);
			state.add(difInput);

			var bpmStepper = new UINumericStepper(left, top + row * 2, 1, bpm, 1, 400, 3);
			state.add(bpmStepper);

			var speedStepper = new UINumericStepper(left + 100, top + row * 2, 0.1, speed, 0.1, 10, 2);
			state.add(speedStepper);

			var keys = ExtraKeysHandler.instance.data;
			var keysStepper = new UINumericStepper(left + 200, top + row * 2, 1, mania + 1, keys.minKeys + 1, keys.maxKeys + 1, 0);
			state.add(keysStepper);

			var voicesCheck = new UICheckBox(left, top + row * 7, 'Needs voices', 100);
			voicesCheck.checked = needsVoices;
			state.add(voicesCheck);

			var weekNameInput = new UIInputText(right, top + row, 270, '', 8);
			state.add(weekNameInput);

			var iconInput = new UIInputText(right, top + row * 2, 270, (song != null && song.week != null) ? song.icon : '', 8);
			state.add(iconInput);

			var status = new FlxText(right, top + row * 5 + 10, 270, '', 10);
			status.color = 0xFFFF6B6B;
			state.add(status);

			var drops:Array<UIDropDownMenu> = [];
			for (i in 0...dropTitles.length) {
				var value = dropValues[i];
				var options = dropLists[i].copy();
				if (!options.contains(value)) options.unshift(value);

				var drop = new UIDropDownMenu(left, top + row * (3 + i), options, null, 250);
				drop.selectedLabel = value;
				drops.push(drop);
			}

			var weekDrop = new UIDropDownMenu(right, top, weekOptions.copy(), null, 250);
			weekDrop.selectedIndex = (song != null && song.week != null && weeks.contains(song.week)) ? weeks.indexOf(song.week) + 2 : 0;

			var colorPicker = new UIHSVPicker(right, top + row * 3, 120);
			colorPicker.setColorFromHex(FlxColor.fromInt(song != null ? song.color : DEFAULT_COLOR).toHexString(false, false));

			var buttonY = state.panel.y + sizeY - 36;
			state.add(new UIButton(state.panel.x + sizeX - 200, buttonY, 'Cancel', function() state.close()));

			state.add(new UIButton(state.panel.x + sizeX - 104, buttonY, 'Create', function() {
				var songName = (song == null) ? nameInput.text.trim() : song.name;
				var folder = (song == null) ? Paths.formatToSongPath(songName) : song.folder;
				var dif = difInput.text.trim();

				if (!isValidName(folder)) {
					status.text = 'Write a valid song name.';
					return;
				}
				if (!isValidName(dif)) {
					status.text = 'Write a valid difficulty name.';
					return;
				}

				var defaultIndex = indexOfName(Difficulty.defaultList, dif);
				if (defaultIndex >= 0) dif = Difficulty.defaultList[defaultIndex];

				var icon = iconInput.text.trim();
				if (icon.length == 0) icon = drops[1].selectedLabel;
				var entry:Array<Dynamic> = [songName, icon, colorPicker.value.copy()];

				var weekFile:String = null;
				var week:Dynamic = null;

				if (weekDrop.selectedIndex == 1) {
					var title = weekNameInput.text.trim();
					weekFile = Paths.formatToSongPath(title);
					if (!isValidName(weekFile)) {
						status.text = 'Write a valid week name.';
						return;
					}
					if (weeks.contains(weekFile)) {
						status.text = 'A week with that name already exists.';
						return;
					}

					week = WeekData.createWeekFile();
					week.songs = [entry];
					week.weekCharacters = [drops[1].selectedLabel, 'bf', 'gf'];
					week.weekBefore = '';
					week.storyName = title;
					week.weekName = title;
					week.freeplayColor = entry[2];
					week.difficulties = '';
					if (defaultIndex < 0) week.difficulties = Difficulty.defaultList.join(', ') + ', ' + dif;
				} else if (weekDrop.selectedIndex >= 2) {
					weekFile = weeks[weekDrop.selectedIndex - 2];
					week = readWeek(weekFile);
					if (week == null || week.songs == null) {
						status.text = 'Could not read that week file.';
						return;
					}

					var inWeek = false;
					var weekSongs:Array<Dynamic> = week.songs;
					for (weekSong in weekSongs)
						if (Paths.formatToSongPath(weekSong[0]) == folder) inWeek = true;
					if (!inWeek) weekSongs.push(entry);

					var difs = weekDifficulties(week);
					if (indexOfName(difs, dif) < 0) {
						difs.push(dif);
						week.difficulties = difs.join(', ');
					}
				}

				var path = Paths.mods('$currentMod/data/${chartFile(folder, dif)}.json');
				if (FileSystem.exists(path) && confirmedPath != path) {
					confirmedPath = path;
					status.text = 'That chart already exists. Press Create again to overwrite it.';
					return;
				}

				var newChart:Dynamic = {
					song: songName,
					notes: [],
					events: [],
					bpm: bpmStepper.value,
					mania: Std.int(keysStepper.value) - 1,
					needsVoices: voicesCheck.checked,
					gfStrums: false,
					player1: drops[0].selectedLabel,
					player2: drops[1].selectedLabel,
					gfVersion: drops[2].selectedLabel,
					speed: speedStepper.value,
					stage: drops[3].selectedLabel
				};

				try {
					ChartEditorState.ensureDirectory(haxe.io.Path.directory(path));
					File.saveContent(path, Json.stringify({song: newChart}, '\t'));

					if (week != null) {
						var weekPath = Paths.mods('$currentMod/weeks/$weekFile.json');
						ChartEditorState.ensureDirectory(haxe.io.Path.directory(weekPath));
						File.saveContent(weekPath, Json.stringify(week, '\t'));

						var listPath = Paths.mods('$currentMod/weeks/weekList.txt');
						if (weekDrop.selectedIndex == 1 && FileSystem.exists(listPath))
							File.saveContent(listPath, File.getContent(listPath).rtrim() + '\n' + weekFile + '\n');
					}
				} catch (e:haxe.Exception) {
					status.text = 'Could not save: ${e.message}';
					return;
				}

				state.close();
				reloadSongs();
				currentSong = findSong(folder);

				showList(2);
				curSelected = indexOfName(currentSong.difficulties, dif) + 1;
				descText.text = 'Chart created. Press ACCEPT to open it.';
			}));

			drops.reverse();
			for (drop in drops) state.add(drop);
			state.add(weekDrop);
			state.add(colorPicker);
		}, function(_, _) {
			ClientPrefs.toggleVolumeKeys(UIInputText.focusOn == null);
		}, function(_) {
			UIInputText.focusOn = null;
			ClientPrefs.toggleVolumeKeys(true);
		}, (song == null) ? 'New Song - $currentMod' : 'New Difficulty - ${song.name}'));
	}

	function openConfigPrompt(oldMod:String) {
		openSubState(new BasePrompt(FlxG.width / 2, 600, '', function(state:BasePrompt) {
			var pack:Dynamic = Mods.modPack;
			var x = state.panel.x + 20;
			var y = state.panel.y + 90;

			var titles = ['Mod Name:', 'Description:', 'Title State:', 'Main Menu State:', 'Story Menu State:', 'Freeplay State:', 'Pause Substate:', 'Discord RPC ID:', 'Default Transition:'];
			var values = ['', '', '', '', '', '', '', '', ''];
			var runsGlobally = false;
			var forceStates = false;

			if (pack != null) {
				values = [
					pack.name != null ? pack.name : '',
					pack.description != null ? pack.description : '',
					pack.titleState != null ? pack.titleState : '',
					pack.mainMenuState != null ? pack.mainMenuState : '',
					pack.storyMenuState != null ? pack.storyMenuState : '',
					pack.freeplayState != null ? pack.freeplayState : '',
					pack.pauseSubState != null ? pack.pauseSubState : '',
					pack.discordRPC != null ? pack.discordRPC : '',
					pack.defaultTransition != null ? pack.defaultTransition : ''
				];
				runsGlobally = pack.runsGlobally == true;
				forceStates = pack.forceStates == true;
			}

			var inputs:Array<UIInputText> = [];
			for (i in 0...titles.length) {
				state.add(new FlxText(x, y + 40 * i - 14, 0, titles[i], 10));

				var input = new UIInputText(x, y + 40 * i, 250, values[i]);
				state.add(input);
				inputs.push(input);
			}

			var checkY = y + 40 * titles.length - 5;
			var globallyCheck = new UICheckBox(x, checkY, 'Runs Globally?', 100);
			globallyCheck.checked = runsGlobally;
			state.add(globallyCheck);

			var forceCheck = new UICheckBox(x + 180, checkY, 'Forces its states?', 100);
			forceCheck.checked = forceStates;
			state.add(forceCheck);

			var saveBtn = new UIButton(x, checkY + 45, 'Save', function() {
				var newData = {
					name: inputs[0].text,
					description: inputs[1].text,
					titleState: inputs[2].text,
					mainMenuState: inputs[3].text,
					storyMenuState: inputs[4].text,
					freeplayState: inputs[5].text,
					pauseSubState: inputs[6].text,
					discordRPC: inputs[7].text,
					defaultTransition: inputs[8].text,
					runsGlobally: globallyCheck.checked,
					forceStates: forceCheck.checked
				};

				File.saveContent(Paths.mods('$currentMod/pack.json'), Json.stringify(newData, '\t'));
				Mods.currentLoadedMod = null;
				state.close();
			});
			state.add(saveBtn);

			state.add(new UIButton(saveBtn.x + 110, saveBtn.y, 'Cancel', function() state.close()));

			state.onClose = function(_) {
				Mods.currentLoadedMod = oldMod;
				if (skipMods) {
					leaving = true;
					MusicBeatState.switchState(new funkin.states.MainMenuState());
				}
			}
		}, null, null, 'Edit $currentMod Config File'));
	}
}