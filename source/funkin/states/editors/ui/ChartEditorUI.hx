package funkin.states.editors.ui;

import flixel.group.FlxSpriteContainer;
import flixel.group.FlxSpriteGroup;
import funkin.backend.ChartEventParams;
import funkin.backend.ChartEventParams.ChartEventParam;
import funkin.backend.ChartEventParams.ChartParamType;
import flixel.util.FlxSave;
import funkin.objects.Character;
import funkin.backend.ExtraKeysHandler;
import flixel.util.FlxStringUtil;

import funkin.states.editors.content.MetaNote;
import funkin.states.editors.content.Prompt;
import funkin.states.editors.content.*;

import moonchart.formats.OsuMania;
import moonchart.formats.GuitarHero;
import moonchart.formats.StepMania;
import moonchart.formats.Quaver;
import moonchart.formats.fnf.legacy.FNFNotepulse;
import moonchart.formats.fnf.FNFCodename;
import moonchart.formats.fnf.FNFVSlice;

import haxe.Json;
import haxe.Exception;

import lime.utils.Assets;

import funkin.data.Song;
import funkin.data.StageData;
import funkin.backend.Difficulty;
import funkin.data.Section;

enum abstract WaveformTarget(String){
	var INST = 'inst';
	var PLAYER = 'voc';
	var OPPONENT = 'opp';
}

@:access(funkin.states.editors.ChartEditorState)
class ChartEditorUI extends FlxSpriteContainer implements UIEventHandler.UIEvent {
    private var charter:ChartEditorState;

	public var waveformTarget:WaveformTarget = INST;

	public var sliderIsDragging:Bool = false;
	public var sliderWasPlaying:Bool = false;

	public var songPosSlider:UIVerticalSlider;
	public var mainBox:UIBox;
	public var mainBoxPosition:FlxPoint = FlxPoint.get(920, 40);
	public var infoBox:UIBox;
	public var infoBoxPosition:FlxPoint = FlxPoint.get(1000, 360);
	public var upperBox:UIBox;

	public var infoText:FlxText;

	public var playerBoxes:Array<UIBox> = [];
	public var characterDropdowns:Array<UIDropDownMenu> = [];
	public var hitsoundSliders:Array<UISlider> = [];
	public var lanesBox:UIBox;

	public var characterBoxes:Array<UIBox> = [];
	public var characters:Array<Character> = [];

	public var songNameInputText:UIInputText;
	public var allowVocalsCheckBox:UICheckBox;

	public var bpmStepper:UINumericStepper;
	public var scrollSpeedStepper:UINumericStepper;
	public var audioOffsetStepper:UINumericStepper;

	public var stageDropDown:UIDropDownMenu;
	public var playerDropDown:UIDropDownMenu;
	public var opponentDropDown:UIDropDownMenu;
	public var girlfriendDropDown:UIDropDownMenu;
	public var lanesGfDropDown:UIDropDownMenu;
	public var pendingLaneAdd:Bool = false;
	public var pendingLaneRemoveIndex:Int = -1;

	public var beatLinesButton:UIButton;
	public var noteTypeLabelsButton:UIButton;
	public var vortexEditorButton:UIButton;

	public var playbackSlider:UISlider;
	public var mouseSnapCheckBox:UICheckBox;
	public var ignoreProgressCheckBox:UICheckBox;
	public var metronomeStepper:UINumericStepper;

	public var instVolumeStepper:UINumericStepper;
	public var instMuteCheckBox:UICheckBox;
	public var playerVolumeStepper:UINumericStepper;
	public var playerMuteCheckBox:UICheckBox;
	public var opponentVolumeStepper:UINumericStepper;
	public var opponentMuteCheckBox:UICheckBox;

	public var gameOverCharDropDown:UIDropDownMenu;
	public var gameOverSndInputText:UIInputText;
	public var gameOverLoopInputText:UIInputText;
	public var gameOverRetryInputText:UIInputText;
	public var noRGBCheckBox:UICheckBox;
	public var pixel4kTextureCheckBox:UICheckBox;
	public var noteTextureInputText:UIInputText;
	public var noteSplashesInputText:UIInputText;

	public var subdivisionsStepper:UINumericStepper;

	public var eventDropDown:UIDropDownMenu;
	public var eventParamsGroup:FlxSpriteGroup;
	public var eventParamValues:Array<String> = [];
	var eventParamsY:Float = 95;
	public var selectedEventText:FlxText;
	public var eventDescriptionText:FlxText;

	public var susLengthStepper:UINumericStepper;
	public var strumTimeStepper:UINumericStepper;
	public var noteTypeDropDown:UIDropDownMenu;

	public var altAnimSectionCheckBox:UICheckBox;

	public var beatsPerSecStepper:UINumericStepper;

    public function new(charter:ChartEditorState){
        super();

        this.charter = charter;
    }

	public function createUI(){
        createSongSlider();
        createUIBoxes();
	}

	public var outputGroup:Array<FlxText> = [];
	public function showOutput(message:String, isError:Bool = false, isSave:Bool = false){
		var outputTxt = new FlxText(25, FlxG.height - 50, FlxG.width - 50, '', 20);
		outputTxt.borderSize = 2;
		outputTxt.borderStyle = OUTLINE_FAST;
		outputTxt.scrollFactor.set();
		outputTxt.alpha = 1;
		outputTxt.text = message;
		outputTxt.y = FlxG.height - outputTxt.height - 30;
		add(outputTxt);
		outputGroup.push(outputTxt);
		for(txt in outputGroup)
		{
			if(txt == null) continue;
			if(txt == outputTxt) continue;
			FlxTween.cancelTweensOf(txt, ["y"]);
			FlxTween.tween(txt, {y: txt.y - 35}, 0.2, {ease: FlxEase.cubeOut});
		}
		if(isError)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			outputTxt.color = FlxColor.RED;
		}
		else if(isSave)
		{
			FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
			outputTxt.color = FlxColor.GREEN;
		}
		else
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			outputTxt.color = FlxColor.WHITE;
		}
		FlxTween.tween(outputTxt, {alpha: 0}, 5, {ease: FlxEase.cubeIn, onComplete: function(twn:FlxTween)
		{
			outputGroup.remove(outputTxt);
			outputTxt.destroy();
		}});
	}

	public function isOverlapping():Bool {
		var overlapsUI:Bool = false;

		if(FlxG.mouse.overlaps(mainBox.bg, charter.camUI) || FlxG.mouse.overlaps(infoBox.bg, charter.camUI) || FlxG.mouse.overlaps(lanesBox.bg, FlxG.camera)) overlapsUI = true;
		for(box in playerBoxes) if(FlxG.mouse.overlaps(box.bg, FlxG.camera)) overlapsUI = true;
		for(box in characterBoxes) if(box.visible && FlxG.mouse.overlaps(box.bg, charter.camUI)) overlapsUI = true;
		for(dropdown in characterDropdowns) if(FlxG.mouse.overlaps(dropdown.bg, FlxG.camera)) overlapsUI = true;
		if(lanesGfDropDown != null && FlxG.mouse.overlaps(lanesGfDropDown.bg, FlxG.camera)) overlapsUI = true;
		
		if(!overlapsUI && mainBox.visible && !mainBox.isMinimized && mainBox.selectedTab != null)
			overlapsUI = isMouseOverMembers(mainBox.selectedTab.menu, charter.camUI);
		return overlapsUI;
	}

	function isMouseOverMembers(group:FlxSpriteGroup, cam:FlxCamera):Bool {
		for(obj in group.members){
			if(obj == null || !obj.exists || !obj.visible) continue;
			var drop:UIDropDownMenu = Std.downcast(obj, UIDropDownMenu);
			if(drop != null){
				if(FlxG.mouse.overlaps(drop.bg, cam)) return true;
				continue;
			}
			var sub:FlxSpriteGroup = Std.downcast(obj, FlxSpriteGroup);
			if(sub != null){
				if(isMouseOverMembers(sub, cam)) return true;
			}
			else if(FlxG.mouse.overlaps(obj, cam)) return true;
		}
		return false;
	}
	
	function addSongTab()
	{
		var tab_group = mainBox.getTab('Song').menu;
		var objX = 10;
		var objY = 34;

		songNameInputText = new UIInputText(objX, objY, 100, 'None', 8);
		songNameInputText.onChange = function(old:String, cur:String) PlayState.SONG.song = cur;

		allowVocalsCheckBox = new UICheckBox(objX, objY + 24, 'Allow Vocals', 80, function()
		{
			PlayState.SONG.needsVoices = allowVocalsCheckBox.checked;
			charter.loadMusic();
		});
		var reloadAudioButton:UIButton = new UIButton(objX + 130, objY, 'Reload Audio', function() charter.loadMusic(true), 80);

		#if mac
		var reloadJsonButton:UIButton = new UIButton(objX + 130, objY + 24, 'Reload JSON', function()
		{
			var cur = Paths.formatToSongPath(songNameInputText.text);
			var curdiff = Highscore.formatSong(cur, PlayState.storyDifficulty);
			var diff = false;
			var loadedChart:SwagSong = try {
				diff = true;
				Song.getChart(curdiff, cur);
			} catch (e) {
				diff = false;
				Song.getChart(cur, cur);
			}
			if(loadedChart == null || !Reflect.hasField(loadedChart, 'song')) //Check if chart is ACTUALLY a chart and valid
			{
				showOutput('Error: File loaded is not a Psych Engine/FNF 0.2.x.x chart.', true);
				return;
			}

			var func:Void->Void = function()
			{
				loadChart(loadedChart);
				Song.chartPath = diff ? curdiff : cur;
				reloadNotesDropdowns();
				prepareReload();
				showOutput('Opened chart "${diff ? curdiff : cur}" successfully!');
			}
					
			if(!ignoreProgressCheckBox.checked){
				FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
				openSubState(new Prompt('Warning: Any unsaved progress\nwill be lost.', func));
			} else func();
		}, 80);
		#end

		objY += 78;
		//(x:Float = 0, y:Float = 0, step:Float = 1, defValue:Float = 0, min:Float = -999, max:Float = 999, decimals:Int = 0, ?wid:Int = 60, ?isPercent:Bool = false)
		bpmStepper = new UINumericStepper(objX, objY, 1, 1, 1, 400, 3);
		bpmStepper.onValueChange = function()
		{
			PlayState.SONG.bpm = bpmStepper.value;
		};

		scrollSpeedStepper = new UINumericStepper(objX + 90, objY, 0.1, 1, 0.1, 10, 2);
		scrollSpeedStepper.onValueChange = function() PlayState.SONG.speed = scrollSpeedStepper.value;

		var stepperMania = new UINumericStepper(objX + 180, objY, 1, PlayState.SONG.mania, ExtraKeysHandler.instance.data.minKeys, ExtraKeysHandler.instance.data.maxKeys, 1);
		stepperMania.value = PlayState.SONG.mania;
		stepperMania.onValueChange = function(){
			var oldColumns:Int = ChartEditorState.GRID_COLUMNS_PER_PLAYER;
			var newMania:Int = Std.int(stepperMania.value);
			var newColumns:Int = newMania + 1;

			if(oldColumns == newColumns) return;

			for (section in PlayState.SONG.notes){ // We need to remap the notes ig
				for (note in section.sectionNotes){
					if(note == null) continue;

					var daID:Int = (note[4] == null) ? Std.int(note[1] / oldColumns) : Std.int(note[4]);
					var daNoteData:Int = Std.int(note[1] % oldColumns);

					if(daNoteData >= newColumns) daNoteData = newColumns - 1;

					note[4] = daID;
					note[1] = daNoteData + (daID * newColumns);
				}
			}

			PlayState.SONG.mania = newMania;
			ChartEditorState.GRID_COLUMNS_PER_PLAYER = newColumns;
			charter.createGrids();
			charter.reloadNotes();
			charter.loadSection();
			remove(charter.mustHitIndicator); add(charter.mustHitIndicator);
		};

		audioOffsetStepper = new UINumericStepper(objX, objY + 36, 1, 0, -500, 500, 0);
		audioOffsetStepper.onValueChange = function(){
			Reflect.setField(PlayState.SONG, "offset", audioOffsetStepper.value);
			Conductor.offset = audioOffsetStepper.value;
			charter.updateWaveform();
		};

		addLabel(tab_group, songNameInputText, 'Song Name:', 80);
		addHeader(tab_group, objX, 4, 280, 'Song');
		addHeader(tab_group, objX, 80, 280, 'Timing');
		addHeader(tab_group, objX, 174, 280, 'Stage');
		tab_group.add(songNameInputText);
		tab_group.add(allowVocalsCheckBox);
		tab_group.add(reloadAudioButton);
		#if mac
		tab_group.add(reloadJsonButton);
		#end

		// Find characters
		var characters:Array<String> = [];
		//
		
		objY += 40;
		stageDropDown = new UIDropDownMenu(objX, objY + 52, [''], function(id:Int, stage:String)
		{
			PlayState.SONG.stage = stage;
			StageData.loadDirectory(PlayState.SONG);
		});
		
		addLabel(tab_group, stepperMania, 'Mania:', 80);
		addLabel(tab_group, bpmStepper, 'BPM:', 50);
		addLabel(tab_group, scrollSpeedStepper, 'Scroll Speed:', 80);
		addLabel(tab_group, audioOffsetStepper, 'Audio Offset (ms):', 100);
		tab_group.add(stepperMania);
		tab_group.add(bpmStepper);
		tab_group.add(scrollSpeedStepper);
		tab_group.add(audioOffsetStepper);
		addLabel(tab_group, stageDropDown, 'Stage:', 80);
		tab_group.add(stageDropDown);
	}

	function addFileTab()
	{
		var tab = upperBox.getTab('File');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		var btn:UIButton = new UIButton(btnX, btnY, '  New', function()
		{
			var func:Void->Void = function()
			{
				charter.openNewChart();
				reloadNotesDropdowns();
				charter.prepareReload();
			}

			if(!ignoreProgressCheckBox.checked){
				FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
				charter.openSubState(new Prompt('Are you sure you want to start over?', func));
			} else func();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if(ChartEditorState.SHOW_EVENT_COLUMN)
		{
			btnY++;
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Open Events...', function()
			{
				if(!charter.fileDialog.completed) return;
				upperBox.isMinimized = true;
				upperBox.bg.visible = false;
	
				charter.fileDialog.open(function()
				{
					try
					{
						var filePath:String = charter.fileDialog.path.replace('\\', '/');
						var raw:Dynamic = Json.parse(charter.fileDialog.data);

						if (raw == null || raw.song == null || raw.song.events == null || raw.songSpeed != null)
						{
							showOutput('Error: File loaded is not a Psych Engine events file.', true);
							return;
						}
	
						var loadedEvents:Array<Dynamic> = raw.song.events;
						if(loadedEvents.length < 1)
						{
							showOutput('Events file loaded is empty.', true);
							return;
						}
	
						FlxG.sound.play(Paths.sound('chartingSounds/openWindow'));
						charter.openSubState(new BasePrompt('Events Found! Choose an action.',
							function(state:BasePrompt)
							{
								var btnY = 390;
								var btn:UIButton = new UIButton(0, btnY, 'Replace All', function()
								{
									for (event in charter.events)
									{
										if(event != null)
										{
											event.destroy();
											charter.selectedNotes.remove(event);
										}
									}
									charter.undoActions = [];
									charter.events = [];
	
									for (event in loadedEvents)
										charter.events.push(charter.createEvent(event));
	
									charter.softReloadNotes();
									state.close();
									showOutput('Events loaded successfully!');
								});
								btn.normalStyle.bgColor = FlxColor.RED;
								btn.normalStyle.textColor = FlxColor.WHITE;
								btn.screenCenter(X);
								btn.x -= 125;
								btn.cameras = state.cameras;
								state.add(btn);
								
								var btn:UIButton = new UIButton(0, btnY, 'Add', function()
								{
									for (event in loadedEvents)
										charter.events.push(charter.createEvent(event));
	
									charter.softReloadNotes();
									state.close();
									showOutput('Events added successfully!');
								});
								btn.screenCenter(X);
								btn.cameras = state.cameras;
								state.add(btn);
						
								var btn:UIButton = new UIButton(0, btnY, 'Cancel', state.close);
								btn.screenCenter(X);
								btn.x += 125;
								btn.cameras = state.cameras;
								state.add(btn);
							}
						));
					}
					catch(e:Exception)
					{
						showOutput('Error: ${e.message}', true);
					}
				});
			}, btnWid);
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Save', function()
		{
			if(!charter.fileDialog.completed) return;
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;

			charter.saveChart();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Save as...', function()
		{
			if(!charter.fileDialog.completed) return;
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;

			charter.saveChart(false);
		},btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if(ChartEditorState.SHOW_EVENT_COLUMN)
		{
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Save Events...', function()
			{
				if(!charter.fileDialog.completed) return;
				upperBox.isMinimized = true;
	
				charter.updateChartData();
				charter.fileDialog.save('events.json', PsychJsonPrinter.print({events: PlayState.SONG.events, format: 'notepulse'}, ['events']),
					function() showOutput('Events saved successfully to: ${charter.fileDialog.path}', false, true), null,
					function() showOutput('Error on saving events!', true));
			}, btnWid);
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Reload Chart', function()
		{
			var func:Void->Void = function()
			{
				if(Song.chartPath == null)
				{
					showOutput('You must save/load a Chart first to Reload it!', true);
					return;
				}
	
				if(FileSystem.exists(Song.chartPath))
				{
					try
					{
						MusicBeatState.switchState(new LoadingState(new ChartEditorState(), true));
						LoadingState.prepareToSong();
					}
					catch(e:Exception)
					{
						showOutput('Error: ${e.message}', true);
					}
				}
				else showOutput('You must save/load a Chart first to Reload it!', true);
			}

			if(!ignoreProgressCheckBox.checked){
				FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
				charter.openSubState(new Prompt('Warning: Any unsaved progress will be lost', func));
		    } else func();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from V-Slice', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var jsonFilter:openfl.net.FileFilter = new openfl.net.FileFilter("JSON Files (*.json)", "*.json");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null || pathToChart.toLowerCase().contains('meta')) {
					showOutput('Error: Please select the chart file first.', true);
					return;
				}
				
				var metaFile:openfl.net.FileReference = new openfl.net.FileReference();
				
				metaFile.addEventListener(openfl.events.Event.SELECT, function(e2:openfl.events.Event)
				{
					var pathToMeta:String = @:privateAccess metaFile.__path;
					if (pathToMeta == null || !pathToMeta.toLowerCase().contains('meta')) {
						showOutput('Error: The file must be a valid metadata file.', true);
						return;
					}

					try {
						var vsliceChart = new FNFVSlice().fromFile(pathToChart, pathToMeta);
						var finalChart = new FNFNotepulse().fromFormat(vsliceChart);
						
						if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
							showOutput('Error: The chart data conversion failed.', true);
							return;
						}
						
						var loadedChart:SwagSong = cast finalChart.data.song;
						
						if(!Reflect.hasField(loadedChart, 'notes'))
						{
							showOutput('Error: The loaded chart does not contain valid notes.', true);
							return;
						}
						
						var func:Void->Void = function()
						{
							var formattedPath:String = pathToChart.replace('\\', '/');
							charter.loadChart(loadedChart);
							Song.chartPath = null;
							reloadNotesDropdowns();
							charter.prepareReload();
							showOutput('Imported V-Slice chart successfully!');
						}
						
						var ignoreProgress:Bool = false;
						if(ignoreProgressCheckBox != null) {
							ignoreProgress = ignoreProgressCheckBox.checked;
						}
						
						if(!ignoreProgress)
						{
							if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
							charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
						}
						else func();
					}
					catch(err:Dynamic)
					{
						showOutput('ERROR: ${err}', true);
					}
				});

				metaFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
					showOutput('Metadata file selection cancelled.', true);
				});

				metaFile.browse([jsonFilter]);
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([jsonFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from CNE', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var jsonFilter:openfl.net.FileFilter = new openfl.net.FileFilter("JSON Files (*.json)", "*.json");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null || pathToChart.toLowerCase().contains('meta')) {
					showOutput('Error: Please select the chart file first.', true);
					return;
				}
				
				var metaFile:openfl.net.FileReference = new openfl.net.FileReference();
				
				metaFile.addEventListener(openfl.events.Event.SELECT, function(e2:openfl.events.Event)
				{
					var pathToMeta:String = @:privateAccess metaFile.__path;
					if (pathToMeta == null || !pathToMeta.toLowerCase().contains('meta')) {
						showOutput('Error: The file must be a valid metadata file.', true);
						return;
					}

					try
					{
						var cneChart = new FNFCodename().fromFile(pathToChart, pathToMeta);
						var finalChart = new FNFNotepulse().fromFormat(cneChart);
						
						if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
							showOutput('Error: The chart data conversion failed.', true);
							return;
						}
						
						var loadedChart:SwagSong = cast finalChart.data.song;
						
						if(!Reflect.hasField(loadedChart, 'notes'))
						{
							showOutput('Error: The loaded chart does not contain valid notes.', true);
							return;
						}
						
						var func:Void->Void = function()
						{
							var formattedPath:String = pathToChart.replace('\\', '/');
							charter.loadChart(loadedChart);
							Song.chartPath = null;
							reloadNotesDropdowns();
							charter.prepareReload();
							showOutput('Imported Codename Engine chart successfully!');
						}
						
						var ignoreProgress:Bool = false;
						if(ignoreProgressCheckBox != null) {
							ignoreProgress = ignoreProgressCheckBox.checked;
						}
						
						if(!ignoreProgress)
						{
							if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
							charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
						}
						else func();
					}
					catch(err:Dynamic)
					{
						showOutput('ERROR: ${err}', true);
					}
				});

				metaFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
					showOutput('Metadata file selection cancelled.', true);
				});

				metaFile.browse([jsonFilter]);
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([jsonFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from Osu', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var oszFilter:openfl.net.FileFilter = new openfl.net.FileFilter("OSU Files (*.osu)", "*.osu");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null) {
					showOutput('Error: Please select a valid Osu Mania chart file.', true);
					return;
				}
				
				try {
					var osuChart = new OsuMania().fromFile(pathToChart);
					var finalChart = new FNFNotepulse().fromFormat(osuChart);
						
					if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
						showOutput('Error: The chart data conversion failed.', true);
						return;
					}
						
					var loadedChart:SwagSong = cast finalChart.data.song;
						
					if(!Reflect.hasField(loadedChart, 'notes'))
					{
						showOutput('Error: The loaded chart does not contain valid notes.', true);
						return;
					}
						
					var func:Void->Void = function()
					{
						var formattedPath:String = pathToChart.replace('\\', '/');
						charter.loadChart(loadedChart);
						Song.chartPath = null;
						reloadNotesDropdowns();
						charter.prepareReload();
						showOutput('Imported Osu Mania chart successfully!');
					}
						
					var ignoreProgress:Bool = false;
					if(ignoreProgressCheckBox != null) {
						ignoreProgress = ignoreProgressCheckBox.checked;
					}
						
					if(!ignoreProgress)
					{
						if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
						charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
					}
					else func();
				}
				catch(err:Dynamic){
					showOutput('ERROR: ${err}', true);
				}
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([oszFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from Guitar', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var chartFilter:openfl.net.FileFilter = new openfl.net.FileFilter("Guitar Hero Files (*.chart)", "*.chart");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null) {
					showOutput('Error: Please select a valid Guitar Hero chart file.', true);
					return;
				}
				
				try {
					var guitarChart = new GuitarHero().fromFile(pathToChart);
					var finalChart = new FNFNotepulse().fromFormat(guitarChart);
						
					if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
						showOutput('Error: The chart data conversion failed.', true);
						return;
					}
						
					var loadedChart:SwagSong = cast finalChart.data.song;
						
					if(!Reflect.hasField(loadedChart, 'notes'))
					{
						showOutput('Error: The loaded chart does not contain valid notes.', true);
						return;
					}
						
					var func:Void->Void = function()
					{
						var formattedPath:String = pathToChart.replace('\\', '/');
						charter.loadChart(loadedChart);
						Song.chartPath = null;
						reloadNotesDropdowns();
						charter.prepareReload();
						showOutput('Imported Guitar Hero chart successfully!');
					}
						
					var ignoreProgress:Bool = false;
					if(ignoreProgressCheckBox != null) {
						ignoreProgress = ignoreProgressCheckBox.checked;
					}
						
					if(!ignoreProgress)
					{
						if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
						charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
					}
					else func();
				}
				catch(err:Dynamic){
					showOutput('ERROR: ${err}', true);
				}
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([chartFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from SM', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var smFilter:openfl.net.FileFilter = new openfl.net.FileFilter("Step Mania Files (*.sm)", "*.sm");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null) {
					showOutput('Error: Please select a valid Step Mania chart file.', true);
					return;
				}
				
				try {
					var guitarChart = new StepMania().fromFile(pathToChart);
					var finalChart = new FNFNotepulse().fromFormat(guitarChart);
						
					if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
						showOutput('Error: The chart data conversion failed.', true);
						return;
					}
						
					var loadedChart:SwagSong = cast finalChart.data.song;
						
					if(!Reflect.hasField(loadedChart, 'notes'))
					{
						showOutput('Error: The loaded chart does not contain valid notes.', true);
						return;
					}
						
					var func:Void->Void = function()
					{
						var formattedPath:String = pathToChart.replace('\\', '/');
						charter.loadChart(loadedChart);
						Song.chartPath = null;
						reloadNotesDropdowns();
						charter.prepareReload();
						showOutput('Imported Step Mania chart successfully!');
					}
						
					var ignoreProgress:Bool = false;
					if(ignoreProgressCheckBox != null) {
						ignoreProgress = ignoreProgressCheckBox.checked;
					}
						
					if(!ignoreProgress)
					{
						if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
						charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
					}
					else func();
				}
				catch(err:Dynamic){
					showOutput('ERROR: ${err}', true);
				}
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([smFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Import from Quaver', function()
		{
			if(upperBox != null) {
				upperBox.isMinimized = true;
				if(upperBox.bg != null) upperBox.bg.visible = false;
			}

			var chartFile:openfl.net.FileReference = new openfl.net.FileReference();
			var quaFilter:openfl.net.FileFilter = new openfl.net.FileFilter("Quaver Files (*.qua)", "*.qua");

			chartFile.addEventListener(openfl.events.Event.SELECT, function(e:openfl.events.Event)
			{
				var pathToChart:String = @:privateAccess chartFile.__path;
				if (pathToChart == null) {
					showOutput('Error: Please select a valid Quaver chart file.', true);
					return;
				}
				
				try {
					var guitarChart = new Quaver().fromFile(pathToChart);
					var finalChart = new FNFNotepulse().fromFormat(guitarChart);
						
					if (finalChart == null || finalChart.data == null || finalChart.data.song == null) {
						showOutput('Error: The chart data conversion failed.', true);
						return;
					}
						
					var loadedChart:SwagSong = cast finalChart.data.song;
						
					if(!Reflect.hasField(loadedChart, 'notes'))
					{
						showOutput('Error: The loaded chart does not contain valid notes.', true);
						return;
					}
						
					var func:Void->Void = function()
					{
						var formattedPath:String = pathToChart.replace('\\', '/');
						charter.loadChart(loadedChart);
						Song.chartPath = null;
						reloadNotesDropdowns();
						charter.prepareReload();
						showOutput('Imported Quaver chart successfully!');
					}
						
					var ignoreProgress:Bool = false;
					if(ignoreProgressCheckBox != null) {
						ignoreProgress = ignoreProgressCheckBox.checked;
					}
						
					if(!ignoreProgress)
					{
						if(FlxG.sound != null) FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
						charter.openSubState(new Prompt('Warning: This will overwrite the current chart.\nAny unsaved progress\nwill be lost.', func));
					}
					else func();
				}
				catch(err:Dynamic){
					showOutput('ERROR: ${err}', true);
				}
			});

			chartFile.addEventListener(openfl.events.Event.CANCEL, function(e:openfl.events.Event) {
				showOutput('Chart file selection cancelled.', true);
			});

			chartFile.browse([quaFilter]);

		}, btnWid);

		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Preview (F12)', charter.editorPlayStatePrompt, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Playtest (Enter)', charter.goToPlayState, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Exit', function()
		{
			if(!ignoreProgressCheckBox.checked){
				FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
				charter.openSubState(new Prompt("Are you sure you want to exit the Chart Editor?\nAny unsaved progress will be lost.", function() {
					PlayState.chartingMode = false;
					MusicBeatState.switchState(new MainMenuState());
					FlxG.sound.playMusic(Paths.music('freakyMenu'));
				}));
			} else {
				PlayState.chartingMode = false;
				MusicBeatState.switchState(new MainMenuState());
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
			}
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
	}

	function addEditTab()
	{
		var tab = upperBox.getTab('Edit');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		var btn:UIButton = new UIButton(btnX, btnY, '  Undo', charter.undo, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Redo', charter.redo, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Select All', function()
		{
			var sel = charter.selectedNotes;
			charter.selectedNotes = charter.getSectionItems();
			charter.addUndoAction(SELECT_NOTE, {old: sel, current: charter.selectedNotes.copy()});
			charter.onSelectNote();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if(ChartEditorState.SHOW_EVENT_COLUMN)
		{
			btnY++;
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Lock Events', btnWid);
			btn.onClick = function()
			{
				charter.lockedEvents = !charter.lockedEvents;
				if(charter.lockedEvents) btn.text.text = '  Unlock Events';
				else btn.text.text = '  Lock Events';
				charter.eventLockOverlay.visible = charter.lockedEvents;
	
				if(charter.selectedNotes.length >= 1)
				{
					var sel = charter.selectedNotes;
					var onlyNotes = charter.selectedNotes.filter((note:MetaNote) -> !note.isEvent);
					charter.resetSelectedNotes();
					charter.selectedNotes = onlyNotes;
					charter.addUndoAction(SELECT_NOTE, {old: sel, current: charter.selectedNotes.copy()});
					if(charter.selectedNotes.length == 1) charter.onSelectNote();
				}
				charter.softReloadNotes();
			};
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}
		
		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Autosave Settings...', btnWid);
		btn.onClick = function()
		{
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;
			FlxG.sound.play(Paths.sound('chartingSounds/openWindow'));
			charter.openSubState(new BasePrompt(400, 160, 'Autosave Settings',
				function(state:BasePrompt)
				{
					var btn:UIButton = new UIButton(state.panel.x + state.panel.width - 40, state.panel.y, 'X', state.close, 40);
					btn.cameras = state.cameras;
					state.add(btn);

					var checkbox:UICheckBox = null;
					var timeStepper:UINumericStepper = null;

					timeStepper = new UINumericStepper(state.panel.x + 50, state.panel.y + 90, 1, charter.autoSaveCap, 1, 30, 0);
					timeStepper.onValueChange = function() {
						charter.autoSaveTime = 0;
						checkbox.checked = true;
						charter.autoSaveCap = charter.chartEditorSave.data.autoSave = Std.int(timeStepper.value);
					};
					timeStepper.cameras = state.cameras;

					checkbox = new UICheckBox(timeStepper.x + 80, timeStepper.y, 'Enabled', 60, function() {
						charter.autoSaveTime = 0;
						charter.autoSaveCap = charter.chartEditorSave.data.autoSave = checkbox.checked ? Std.int(timeStepper.value) : 0;
					});
					checkbox.checked = (charter.autoSaveCap > 0);
					checkbox.cameras = state.cameras;
					
					var maxFileStepper:UINumericStepper = new UINumericStepper(checkbox.x + 140, checkbox.y, 1, charter.backupLimit, 0, 50, 0);
					maxFileStepper.onValueChange = function() {
						charter.autoSaveTime = 0;
						checkbox.checked = true;
						charter.chartEditorSave.data.backupLimit = charter.backupLimit = Std.int(maxFileStepper.value);
					};
					maxFileStepper.cameras = state.cameras;

					var txt1:FlxText = new FlxText(timeStepper.x, timeStepper.y - 15, 100, 'Time (in minutes):');
					txt1.cameras = state.cameras;
					var txt2:FlxText = new FlxText(maxFileStepper.x, maxFileStepper.y - 15, 100, 'File Limit:');
					txt2.cameras = state.cameras;

					state.add(txt1);
					state.add(txt2);
					state.add(checkbox);
					state.add(timeStepper);
					state.add(maxFileStepper);
				}
			));

		};
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Clear All Notes', function()
		{
			var func:Void->Void = function()
			{
				charter.resetSelectedNotes();
				charter.addUndoAction(DELETE_NOTE, {notes: charter.notes.copy()});
				charter.notes = [];
				charter.loadSection();
			}

			if(!ignoreProgressCheckBox.checked){
				FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
				charter.openSubState(new Prompt('Delete all Notes in the song?', func));
			} else func();
		}, btnWid);
		btn.normalStyle.bgColor = FlxColor.RED;
		btn.normalStyle.textColor = FlxColor.WHITE;
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if(ChartEditorState.SHOW_EVENT_COLUMN)
		{
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Clear All Events', function()
			{
				var func:Void->Void = function()
				{
					charter.resetSelectedNotes();
					charter.addUndoAction(DELETE_NOTE, {events: charter.events.copy()});
					charter.events = [];
					charter.loadSection();
				}
	
				if(!ignoreProgressCheckBox.checked){
					FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
					charter.openSubState(new Prompt('Delete all Events in the song?', func));
				} else func();
			}, btnWid);
			btn.normalStyle.bgColor = FlxColor.RED;
			btn.normalStyle.textColor = FlxColor.WHITE;
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}
	}

	function addViewTab()
	{
		var tab = upperBox.getTab('View');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		if(charter.chartEditorSave.data.waveformEnabled != null)
			charter.waveformEnabled = charter.chartEditorSave.data.waveformEnabled;
		if(charter.chartEditorSave.data.waveformTarget != null)
			waveformTarget = charter.chartEditorSave.data.waveformTarget;
		if(charter.chartEditorSave.data.waveformColor != null)
			charter.waveformSprite.color = CoolUtil.colorFromString(charter.chartEditorSave.data.waveformColor);

		beatLinesButton = new UIButton(btnX, btnY, '', function()
		{
			charter.showBeatLines = !charter.showBeatLines;
			charter.updateGridVisibility();
		}, btnWid);
		beatLinesButton.text.alignment = LEFT;
		tab_group.add(beatLinesButton);

		btnY++;
		btnY += 20;
		noteTypeLabelsButton = new UIButton(btnX, btnY, '', function()
		{
			charter.showNoteTypeLabels = !charter.showNoteTypeLabels;
			charter.updateGridVisibility();
		}, btnWid);
		noteTypeLabelsButton.text.alignment = LEFT;
		tab_group.add(noteTypeLabelsButton);

		btnY++;
		btnY += 20;
		vortexEditorButton = new UIButton(btnX, btnY, charter.vortexEnabled ? '  Vortex Editor ON' : '  Vortex Editor OFF', function()
		{
			charter.vortexEnabled = !charter.vortexEnabled;
			charter.chartEditorSave.data.vortex = charter.vortexEnabled;
			charter.vortexIndicator.visible = charter.strumLineNotes.visible = charter.strumLineNotes.active = charter.vortexEnabled;
			vortexEditorButton.text.text = charter.vortexEnabled ? '  Vortex Editor ON' : '  Vortex Editor OFF';

			for (note in charter.strumLineNotes)
			{
				note.playAnim('static');
				note.resetAnim = 0;
			}
			charter.gridBg.vortexLineEnabled = charter.vortexEnabled;
		}, btnWid);
		vortexEditorButton.text.alignment = LEFT;
		tab_group.add(vortexEditorButton);
		
		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Waveform...', function()
		{
			ClientPrefs.toggleVolumeKeys(false);
			FlxG.sound.play(Paths.sound('chartingSounds/openWindow'));
			charter.openSubState(new BasePrompt(320, 200, 'Waveform Settings',
				function(state:BasePrompt) {
					upperBox.isMinimized = true;
					upperBox.bg.visible = false;

					var btn:UIButton = new UIButton(state.panel.x + state.panel.width - 40, state.panel.y, 'X', state.close, 40);
					btn.cameras = state.cameras;
					state.add(btn);

					var check:UICheckBox = new UICheckBox(state.panel.x + 40, state.panel.y + 80, 'Enabled', 60);
					check.onClick = function()
					{
						charter.chartEditorSave.data.waveformEnabled = charter.waveformEnabled = check.checked;
						charter.updateWaveform();
					};
					check.cameras = state.cameras;
					check.checked = charter.waveformEnabled;
					state.add(check);

					var waveformC:String = '6600FF';
					if(charter.chartEditorSave.data.waveformColor != null)
						waveformC = charter.chartEditorSave.data.waveformColor;

					var input:UIInputText = new UIInputText(check.x, check.y + 50, 60, waveformC, 10);
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.waveformColor = cur;
						charter.waveformSprite.color = CoolUtil.colorFromString(cur);
					}
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.cameras = state.cameras;
					input.forceCase = UPPER_CASE;

					var options:Array<WaveformTarget> = [INST, PLAYER, OPPONENT];
					var radioGrp:UIRadioGroup = new UIRadioGroup(check.x + 120, check.y, ['Instrumental', 'Main Vocals', 'Opponent Vocals']);
					radioGrp.cameras = state.cameras;
					radioGrp.onClick = function()
					{
						waveformTarget = charter.chartEditorSave.data.waveformTarget = options[radioGrp.checked];
						charter.updateWaveform();
					};
					radioGrp.checked = options.indexOf(waveformTarget);
					state.add(radioGrp);

					var txt1:FlxText = new FlxText(input.x, input.y - 15, 80, 'Color (Hex):');
					txt1.cameras = state.cameras;
					state.add(txt1);
					state.add(input);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Go to...', function()
		{
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;
			FlxG.sound.play(Paths.sound('chartingSounds/openWindow'));
			charter.openSubState(new BasePrompt(420, 200, 'Go to Time/Section:',
				function(state:BasePrompt)
				{
					var curTime:Float = Conductor.songPosition;
					var currentSec:Int = charter.curSec;

					var timeStepper:UINumericStepper = new UINumericStepper(state.panel.x + 100, state.panel.y + 90, 1, Math.floor(curTime)/1000, 0, FlxG.sound.music.length/1000 - 0.01, 2, 80);
					timeStepper.cameras = state.cameras;
					var sectionStepper:UINumericStepper = new UINumericStepper(timeStepper.x + 160, timeStepper.y, 1, currentSec, 0, PlayState.SONG.notes.length - 1, 0);
					sectionStepper.cameras = state.cameras;

					var txt1:FlxText = new FlxText(timeStepper.x, timeStepper.y - 15, 100, 'Time (in seconds):');
					var txt2:FlxText = new FlxText(sectionStepper.x, sectionStepper.y - 15, 100, 'Section:');
					txt1.cameras = state.cameras;
					txt2.cameras = state.cameras;
					state.add(txt1);
					state.add(txt2);
					state.add(timeStepper);
					state.add(sectionStepper);

					var timeTxt:FlxText = new FlxText(15, state.panel.y + state.panel.height - 75, 230, '', 16);
					timeTxt.alignment = CENTER;
					timeTxt.screenCenter(X);
					timeTxt.cameras = state.cameras;
					state.add(timeTxt);
					function updateTime()
					{
						var tm:String = FlxStringUtil.formatTime(curTime / 1000, true);
						var ln:String = FlxStringUtil.formatTime(FlxG.sound.music.length / 1000, true);
						timeTxt.text = '$tm / $ln';
					}
					updateTime();

					timeStepper.onValueChange = function()
					{
						curTime = timeStepper.value * 1000;
						for (i => time in charter.cachedSectionTimes)
						{
							if(time <= curTime)
								currentSec = i;
							else break;
						}
						updateTime();
					};
					sectionStepper.onValueChange = function()
					{
						currentSec = Std.int(sectionStepper.value);
						curTime = charter.cachedSectionTimes[currentSec] + 0.000001;
						updateTime();
					};

					var btn:UIButton = new UIButton(0, timeTxt.y + 30, 'Go To', function()
					{
						charter.curSec = currentSec;
						FlxG.sound.music.time = FlxMath.bound(curTime, 0, FlxG.sound.music.length - 1);
						charter.loadSection();
						state.close();
					});
					btn.cameras = state.cameras;
					btn.screenCenter(X);
					btn.x -= 60;
					state.add(btn);

					var btn:UIButton = new UIButton(0, btn.y, 'Cancel', state.close);
					btn.cameras = state.cameras;
					btn.screenCenter(X);
					btn.x += 60;
					state.add(btn);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Theme...', function()
		{
			if(!charter.fileDialog.completed) return;
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;

			FlxG.sound.play(Paths.sound('chartingSounds/openWindow'));
			charter.openSubState(new BasePrompt(500, 260, 'Chart Editor Theme',
				function(state:BasePrompt)
				{
					var btn:UIButton = new UIButton(state.panel.x + state.panel.width - 40, state.panel.y, 'X', state.close, 40);
					btn.cameras = state.cameras;
					state.add(btn);

					var btnY = 320;
					var btn:UIButton = new UIButton(0, btnY, 'Light', charter.changeTheme.bind(LIGHT));
					btn.screenCenter(X);
					btn.x -= 180;
					btn.cameras = state.cameras;
					state.add(btn);
			
					var btn:UIButton = new UIButton(0, btnY, 'Dark', charter.changeTheme.bind(DARK));
					btn.screenCenter(X);
					btn.x -= 60;
					btn.cameras = state.cameras;
					state.add(btn);
					
					var btn:UIButton = new UIButton(0, btnY, 'Default', charter.changeTheme.bind(DEFAULT));
					btn.screenCenter(X);
					btn.cameras = state.cameras;
					btn.x += 60;
					state.add(btn);
			
					var btn:UIButton = new UIButton(0, btnY, 'V-Slice', charter.changeTheme.bind(VSLICE));
					btn.screenCenter(X);
					btn.x += 180;
					btn.cameras = state.cameras;
					state.add(btn);

					btnY += 60;
					var btn:UIButton = new UIButton(0, btnY, 'Custom', charter.changeTheme.bind(CUSTOM));
					btn.screenCenter(X);
					btn.x -= 180;
					btn.cameras = state.cameras;
					state.add(btn);

					var customBgC:String = '303030';
					if(charter.chartEditorSave.data.customBgColor != null)
						customBgC = charter.chartEditorSave.data.customBgColor;

					var input:UIInputText = new UIInputText(0, btnY, 80, customBgC, 10);
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.forceCase = UPPER_CASE;
					input.screenCenter(X);
					input.x -= 60;
					input.cameras = state.cameras;
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.customBgColor = cur;
						charter.changeTheme(CUSTOM);
					}

					var txt:FlxText = new FlxText(input.x, input.y - 15, 120, 'BG Color:');
					txt.cameras = state.cameras;
					state.add(txt);
					state.add(input);

					var customGridC:Array<String> = ['DFDFDF', 'BFBFBF'];
					if(charter.chartEditorSave.data.customGridColors != null && charter.chartEditorSave.data.customGridColors.length > 1)
						customGridC = charter.chartEditorSave.data.customGridColors;

					var input:UIInputText = new UIInputText(0, btnY, 80, customGridC[0], 10);
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.forceCase = UPPER_CASE;
					input.screenCenter(X);
					input.x += 60;
					input.cameras = state.cameras;
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.customGridColors[0] = cur;
						charter.changeTheme(CUSTOM);
					}

					var txt:FlxText = new FlxText(input.x, input.y - 15, 120, 'Grid Colors:');
					txt.cameras = state.cameras;
					state.add(txt);
					state.add(input);

					var input:UIInputText = new UIInputText(0, btnY + 30, 80, customGridC[1], 10);
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.forceCase = UPPER_CASE;
					input.screenCenter(X);
					input.x += 60;
					input.cameras = state.cameras;
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.customGridColors[1] = cur;
						charter.changeTheme(CUSTOM);
					}
					state.add(input);

					var customGridOtherC:Array<String> = ['5F5F5F', '4A4A4A'];
					if(charter.chartEditorSave.data.customNextGridColors != null && charter.chartEditorSave.data.customNextGridColors.length > 1)
						customGridOtherC = charter.chartEditorSave.data.customNextGridColors;

					var input:UIInputText = new UIInputText(0, btnY, 80, customGridOtherC[0], 10);
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.forceCase = UPPER_CASE;
					input.screenCenter(X);
					input.x += 180;
					input.cameras = state.cameras;
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.customNextGridColors[0] = cur;
						charter.changeTheme(CUSTOM);
					}

					var txt:FlxText = new FlxText(input.x, input.y - 15, 120, 'Alt. Section Colors:');
					txt.cameras = state.cameras;
					state.add(txt);
					state.add(input);

					var input:UIInputText = new UIInputText(0, btnY + 30, 80, customGridOtherC[1], 10);
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.forceCase = UPPER_CASE;
					input.screenCenter(X);
					input.x += 180;
					input.cameras = state.cameras;
					input.onChange = function(old:String, cur:String)
					{
						charter.chartEditorSave.data.customNextGridColors[1] = cur;
						charter.changeTheme(CUSTOM);
					}
					state.add(input);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Reset UI Boxes', function()
		{
			mainBox.setPosition(mainBoxPosition.x, mainBoxPosition.y);
			infoBox.setPosition(infoBoxPosition.x, infoBoxPosition.y);
			UIEvent(UIBox.DROP_EVENT, btn); //to force a save
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
	}

    function createUIBoxes(){
		infoBox = new UIBox(infoBoxPosition.x, infoBoxPosition.y, 220, 220, ['Information']);
		infoBox.scrollFactor.set();
		infoText = new FlxText(15, 15, 230, '', 16);
		infoText.scrollFactor.set();
		infoBox.getTab('Information').menu.add(infoText);
		add(infoBox);

		mainBox = new UIBox(mainBoxPosition.x, mainBoxPosition.y, 300, 280, ['Song', 'Charting', 'Section', 'Note', 'Events', 'Data']);
		mainBox.selectedName = 'Charting';
		mainBox.scrollFactor.set();
		add(mainBox);

		// save data positions for the UI boxes
		if(charter.chartEditorSave.data.mainBoxPosition != null && charter.chartEditorSave.data.mainBoxPosition.length > 1)
			mainBox.setPosition(charter.chartEditorSave.data.mainBoxPosition[0], charter.chartEditorSave.data.mainBoxPosition[1]);
		if(charter.chartEditorSave.data.infoBoxPosition != null && charter.chartEditorSave.data.infoBoxPosition.length > 1)
			infoBox.setPosition(charter.chartEditorSave.data.infoBoxPosition[0], charter.chartEditorSave.data.infoBoxPosition[1]);

		upperBox = new UIBox(40, 40, 330, 330, ['File', 'Edit', 'View']);
		upperBox.scrollFactor.set();
		upperBox.isMinimized = true;
		upperBox.minimizeOnFocusLost = true;
		upperBox.canMove = false;
		upperBox.border.visible = false;
		upperBox.bg.visible = false;
		upperBox.shadow.visible = upperBox.headerLine.visible = false;
		add(upperBox);

		////// for main box
		addChartingTab();
		addDataTab();
		addEventsTab();
		addNoteTab();
		addSectionTab();
		addSongTab();
		
		////// for upper box
		addFileTab();
		addEditTab();
		addViewTab();
		//
    }

    function createSongSlider(){
		songPosSlider = new UIVerticalSlider(0, 0, null, (FlxG.sound.music != null && FlxG.sound.music.length > 0) ? (Conductor.songPosition / FlxG.sound.music.length) * FlxG.height : 0, 0, FlxG.height, FlxG.height, 0xFF4D4D4D, FlxColor.WHITE);
		songPosSlider.valueText.visible = false;
		songPosSlider.minText.visible = false;
		songPosSlider.maxText.visible = false;
		songPosSlider.angle = 180;
		songPosSlider.x = FlxG.width - 20;
		songPosSlider.bar.alpha = 0.5;
		songPosSlider.value = (FlxG.sound.music != null && FlxG.sound.music.length > 0) ? (Conductor.songPosition / FlxG.sound.music.length) * FlxG.height : 0;
		songPosSlider.scrollFactor.set();
		add(songPosSlider);

		songPosSlider.onDragStart = (v:Float) -> {
			sliderIsDragging = true;
			if(FlxG.sound.music.playing) sliderWasPlaying = true;
			charter.setSongPlaying(false);
		}

		songPosSlider.onDrag = (v:Float) -> {
			var songLen:Float = (FlxG.sound.music != null ? FlxG.sound.music.length : 0.0001);
			var t:Float = (v / FlxG.height) * songLen;
			FlxG.sound.music.time = t;
			Conductor.songPosition = FlxG.sound.music.time;
		}

		songPosSlider.onDragEnd = (v:Float) -> {
			if(sliderWasPlaying) charter.setSongPlaying(true);
			sliderIsDragging = false;
			sliderWasPlaying = false;
		}
    }

	function addChartingTab()
	{
		var tab_group = mainBox.getTab('Charting').menu;
		var objX = 10;
		var objY = 6;

		var txt = new FlxText(objX, objY, 280, "Any options here won't actually affect gameplay!");
		txt.alignment = CENTER;
		txt.color = 0xFF8A8FA3;
		tab_group.add(txt);

		objY += 24;
		playbackSlider = new UISlider(50, objY, function(v:Float) charter.setPitch(charter.playbackRate = v), 1, 0.1, 5.0, 200);
		playbackSlider.label = 'Playback Rate';
		
		objY += 60;
		mouseSnapCheckBox = new UICheckBox(objX, objY, 'Mouse Scroll Snap', 100, function() charter.chartEditorSave.data.mouseScrollSnap = mouseSnapCheckBox.checked);
		mouseSnapCheckBox.checked = charter.chartEditorSave.data.mouseScrollSnap;

		ignoreProgressCheckBox = new UICheckBox(objX + 150, objY, 'Ignore Progress Warnings', 100, function() charter.chartEditorSave.data.ignoreProgressWarns = ignoreProgressCheckBox.checked);
		ignoreProgressCheckBox.checked = charter.chartEditorSave.data.ignoreProgressWarns;

		objY += 56;
		instVolumeStepper = new UINumericStepper(objX, objY, 0.1, 0.6, 0, 1, 1);
		instVolumeStepper.onValueChange = charter.updateAudioVolume;
		playerVolumeStepper = new UINumericStepper(objX + 100, objY, 0.1, 1, 0, 1, 1);
		playerVolumeStepper.onValueChange = charter.updateAudioVolume;
		opponentVolumeStepper = new UINumericStepper(objX + 200, objY, 0.1, 1, 0, 1, 1);
		opponentVolumeStepper.onValueChange = charter.updateAudioVolume;

		objY += 25;
		instMuteCheckBox = new UICheckBox(objX, objY, 'Mute', 60, charter.updateAudioVolume);
		playerMuteCheckBox = new UICheckBox(objX + 100, objY, 'Mute', 60, charter.updateAudioVolume);
		opponentMuteCheckBox = new UICheckBox(objX + 200, objY, 'Mute', 60, charter.updateAudioVolume);

		objY += 50;
		metronomeStepper = new UINumericStepper(objX + 100, objY, 0.2, 0, 0, 1, 1);

		addHeader(tab_group, objX, 112, 280, 'Mixer');
		tab_group.add(playbackSlider);
		tab_group.add(mouseSnapCheckBox);
		tab_group.add(ignoreProgressCheckBox);

		addLabel(tab_group, metronomeStepper, 'Metronome:', 100);
		tab_group.add(metronomeStepper);
		
		addLabel(tab_group, instVolumeStepper, 'Inst. Volume:', 100);
		addLabel(tab_group, playerVolumeStepper, 'Main Vocals:', 100);
		addLabel(tab_group, opponentVolumeStepper, 'Opp. Vocals:', 100);
		tab_group.add(instVolumeStepper);
		tab_group.add(instMuteCheckBox);
		tab_group.add(playerVolumeStepper);
		tab_group.add(playerMuteCheckBox);
		tab_group.add(opponentVolumeStepper);
		tab_group.add(opponentMuteCheckBox);
	}

	function addDataTab()
	{
		var tab_group = mainBox.getTab('Data').menu;
		var objX = 10;
		var objY = 36;
		gameOverCharDropDown = new UIDropDownMenu(objX, objY, [''], function(id:Int, character:String)
		{
			PlayState.SONG.gameOverChar = character;
			if(character.length < 1) Reflect.deleteField(PlayState.SONG, 'gameOverChar');
		});

		objY += 36;
		gameOverSndInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverSndInputText.onChange = function(old:String, cur:String)
		{
			PlayState.SONG.gameOverSound = cur;
			if(cur.trim().length < 1) Reflect.deleteField(PlayState.SONG, 'gameOverSound');
		}
		objY += 36;
		gameOverLoopInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverLoopInputText.onChange = function(old:String, cur:String)
		{
			PlayState.SONG.gameOverLoop = cur;
			if(cur.trim().length < 1) Reflect.deleteField(PlayState.SONG, 'gameOverLoop');
		}
		objY += 36;
		gameOverRetryInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverRetryInputText.onChange = function(old:String, cur:String)
		{
			PlayState.SONG.gameOverEnd = cur;
			if(cur.trim().length < 1) Reflect.deleteField(PlayState.SONG, 'gameOverEnd');
		}

		objY += 42;
		noRGBCheckBox = new UICheckBox(objX, objY, 'Disable Note RGB', 100, charter.updateNotesRGB);
		pixel4kTextureCheckBox = new UICheckBox(objX + 140, objY, 'Pixel 4K Texture', 100, charter.updatePixelTexture);
		
		objY += 38;
		noteTextureInputText = new UIInputText(objX, objY, 120, '');
		noteTextureInputText.unfocus = function()
		{
			var changed:Bool = false;
			if(PlayState.SONG.arrowSkin != noteTextureInputText.text) changed = true;
			PlayState.SONG.arrowSkin = noteTextureInputText.text.trim();
			if(PlayState.SONG.arrowSkin.trim().length < 1) PlayState.SONG.arrowSkin = null;

			if(changed)
			{
				var textureLoad:String = 'images/${noteTextureInputText.text}.png';
				if(Paths.fileExists(textureLoad, IMAGE) || noteTextureInputText.text.trim() == '')
				{
					for (note in charter.notes)
					{
						if(note == null) continue;
						note.reloadNote(note.texture);
		
						if(note.width > note.height)
							note.setGraphicSize(ChartEditorState.GRID_SIZE);
						else
							note.setGraphicSize(0, ChartEditorState.GRID_SIZE);
		
						note.updateHitbox();
					}
					if(noteTextureInputText.text.trim().length > 0) showOutput('Reloaded notes to: "$textureLoad"');
					else showOutput('Reloaded notes to default texture');
					
				}
				else showOutput('ERROR: "$textureLoad" not found.', true);
			}
		};

		noteSplashesInputText = new UIInputText(objX + 140, objY, 120, '');
		noteSplashesInputText.onChange = function(old:String, cur:String)
		{
			PlayState.SONG.splashSkin = cur;
			if(cur.trim().length < 1) PlayState.SONG.splashSkin = null;
		}
	
		addLabel(tab_group, gameOverCharDropDown, 'Game Over Character:', 120);
		addLabel(tab_group, gameOverSndInputText, 'Game Over Death Sound (sounds/):', 180);
		addLabel(tab_group, gameOverLoopInputText, 'Game Over Loop Music (music/):', 180);
		addLabel(tab_group, gameOverRetryInputText, 'Game Over Retry Music (music/):', 180);
		addHeader(tab_group, objX, 4, 280, 'Game Over');
		addHeader(tab_group, objX, 164, 280, 'Notes');
		tab_group.add(gameOverSndInputText);
		tab_group.add(gameOverLoopInputText);
		tab_group.add(gameOverRetryInputText);
		tab_group.add(noRGBCheckBox);
		tab_group.add(pixel4kTextureCheckBox);

		addLabel(tab_group, noteTextureInputText, 'Note Texture:', 100);
		addLabel(tab_group, noteSplashesInputText, 'Note Splashes Texture:', 120);
		tab_group.add(noteTextureInputText);
		tab_group.add(noteSplashesInputText);

		tab_group.add(gameOverCharDropDown); //lowest priority to display properly
	}

    function addEventsTab()
	{
		var tab_group = mainBox.getTab('Events').menu;
		var objX = 10;
		var objY = 25;

		eventDropDown = new UIDropDownMenu(objX, objY, [], function(id:Int, character:String)
		{
			var eventSelected:Array<String> = charter.eventsList[id];
			var eventName:String = eventSelected[0];
			var description:String = eventSelected[1];
			eventDescriptionText.text = description;

			var definition:Array<ChartEventParam> = ChartEventParams.get(eventName);
			var shown:Array<String> = null;

			function rebuild(old:Array<String>):Array<String> {
				var entry:Array<String>;
				if(definition != null)
					entry = [eventName].concat(ChartEventParams.defaults(definition));
				else if(ChartEventParams.get(old[0]) == null)
					entry = [eventName, old[1] != null ? old[1] : '', old[2] != null ? old[2] : ''];
				else
					entry = [eventName, '', ''];
				shown = entry.slice(1);
				return entry;
			}

			if(charter.selectedNotes.length > 1){
				for(note in charter.selectedNotes){
					if(note == null || !note.isEvent) continue;

					var event:EventMetaNote = cast (note, EventMetaNote);
					var last:Int = event.events.length - 1;
					event.events[last] = rebuild(event.events[last]);
					event.updateEventText();
				}
			} else if(charter.selectedNotes.length == 1 && charter.selectedNotes[0].isEvent){
				var event:EventMetaNote = cast (charter.selectedNotes[0], EventMetaNote);
				var idx:Int = Std.int(FlxMath.bound(charter.curEventSelected, 0, event.events.length - 1));
				event.events[idx] = rebuild(event.events[idx]);
				event.updateEventText();
			}

			buildEventParams(eventName, shown);
		});

		function genericEventButton(func:EventMetaNote->Void)
		{
			if(charter.selectedNotes.length == 1)
			{
				if(charter.selectedNotes[0].isEvent)
				{
					var event:EventMetaNote = cast (charter.selectedNotes[0], EventMetaNote);
					func(event);
					charter.updateSelectedEventText();
				}
				else showOutput('Note selected must be an Event!', true);
			}
			else showOutput('You must select a single event to press this button.', true);
		}

		var objX2 = 140;
		var removeButton:UIButton = new UIButton(objX2, objY, '-', function()
		{
			genericEventButton(function(event:EventMetaNote)
			{
				if(event.events.length > 1)
				{
					var selectedEvent = event.events[charter.curEventSelected];
					if(selectedEvent != null)
					{
						event.events.remove(selectedEvent);
						event.updateEventText();
						charter.curEventSelected--;
					}
					else showOutput('No event is selected when you deleted it?? Weird.', true);
				}
				else
				{
					charter.selectedNotes.remove(event);
					charter.events.remove(event);
					charter.visibleNotes.remove(event, true);
					charter.addUndoAction(DELETE_NOTE, {events: [event]});
				}
			});
		}, 20);
		var addButton:UIButton = new UIButton(objX2 + 30, objY, '+', function()
		{
			genericEventButton(function(event:EventMetaNote)
			{
				event.events.push([charter.eventsList[Std.int(Math.max(eventDropDown.selectedIndex, 0))][0]].concat(eventParamValues));
				event.updateEventText();
				charter.curEventSelected++;
			});
		}, 20);
		var leftButton:UIButton = new UIButton(objX2 + 80, objY, '<', function()
		{
			genericEventButton(function(event:EventMetaNote) charter.curEventSelected = FlxMath.wrap(charter.curEventSelected - 1, 0, event.events.length - 1));
		}, 20);
		var rightButton:UIButton = new UIButton(objX2 + 110, objY, '>', function()
		{
			genericEventButton(function(event:EventMetaNote) charter.curEventSelected = FlxMath.wrap(charter.curEventSelected + 1, 0, event.events.length - 1));
		}, 20);
		removeButton.normalStyle.bgColor = FlxColor.RED;
		removeButton.normalStyle.textColor = FlxColor.WHITE;
		addButton.normalStyle.bgColor = FlxColor.GREEN;
		addButton.normalStyle.textColor = FlxColor.WHITE;

		selectedEventText = new FlxText(150, objY + 30, 150, '');
		selectedEventText.visible = false;

		objY += 70;
		eventParamsY = objY;
		eventParamsGroup = new FlxSpriteGroup(0, 0);

		objY += 80;
		eventDescriptionText = new FlxText(objX, objY, 280, ChartEditorState.defaultEvents[0][1]);

		addLabel(tab_group, eventDropDown, 'Event:', 80);

		tab_group.add(removeButton);
		tab_group.add(addButton);
		tab_group.add(leftButton);
		tab_group.add(rightButton);
		tab_group.add(selectedEventText);

		tab_group.add(eventDescriptionText);
		tab_group.add(eventParamsGroup);
		
		tab_group.add(eventDropDown); //lowest priority to display properly

		buildEventParams('', null);
	}

	function changeEventsValue(str:String, n:Int){
		var targets:Array<MetaNote> = [];
		if(charter.selectedNotes.length > 1)
			targets = charter.selectedNotes;
		else if(charter.selectedNotes.length == 1)
			targets = [charter.selectedNotes[0]];

		for(note in targets){
			if(note == null || !note.isEvent) continue;

			var event:EventMetaNote = cast (note, EventMetaNote);
			var idx:Int = targets.length > 1 ? event.events.length - 1 : Std.int(FlxMath.bound(charter.curEventSelected, 0, event.events.length - 1));
			while(event.events[idx].length <= n) event.events[idx].push('');
			event.events[idx][n] = str;
			event.updateEventText();
		}
	}

	function setEventParam(index:Int, value:String){
		while(eventParamValues.length <= index) eventParamValues.push('');
		eventParamValues[index] = value;
		changeEventsValue(value, index + 1);
	}

	public function getEventParamValues():Array<String> {
		return eventParamValues.copy();
	}

	public function clearEventParams(){
		buildEventParams('', null);
	}

	public function loadEventParams(eventName:String, myEvent:Array<String>){
		var definition:Array<ChartEventParam> = ChartEventParams.get(eventName);
		var values:Array<String> = [];
		if(definition != null){
			for (n => p in definition)
				values.push(myEvent[n + 1] != null ? myEvent[n + 1] : ChartEventParams.defaultOf(p));
		} else
			values = ChartEventParams.legacyValuesOf(cast myEvent, eventName);
		buildEventParams(eventName, values);
	}

	function buildEventParams(eventName:String, values:Array<String>){
		for(m in eventParamsGroup.members.copy()){
			eventParamsGroup.remove(m, true);
			if(m != null) m.destroy();
		}

		var definition:Array<ChartEventParam> = ChartEventParams.get(eventName);
		if(definition == null)
			definition = [
				{name: 'Value 1', type: ChartParamType.TString, defaultValue: ''},
				{name: 'Value 2', type: ChartParamType.TString, defaultValue: ''}
			];

		eventParamValues = [];
		for (n => p in definition)
			eventParamValues.push(values != null && values[n] != null ? values[n] : ChartEventParams.defaultOf(p));

		var dropDowns:Array<UIDropDownMenu> = [];
		var pickers:Array<UIHSVPicker> = [];
		for(n => p in definition){
			var wx:Float = 10 + (n % 2) * 150;
			var wy:Float = eventParamsY + Std.int(n / 2) * 40;
			var current:String = eventParamValues[n];
			var widget:FlxSprite = null;
			var hasLabel:Bool = true;

			switch(p.type){
				case TString:
					var input:UIInputText = new UIInputText(wx, wy, 120, current, 8);
					input.onChange = function(old:String, cur:String) setEventParam(n, cur);
					widget = input;
				case TBool:
					var box:UICheckBox = new UICheckBox(wx, wy, p.name, 120);
					box.checked = (current.toLowerCase() == 'true');
					box.onClick = function() setEventParam(n, Std.string(box.checked));
					widget = box;
					hasLabel = false;
				case TInt(min, max, step):
					var parsed:Null<Int> = Std.parseInt(current);
					var stepper:UINumericStepper = new UINumericStepper(wx, wy, step, parsed == null ? 0 : parsed, min, max, 0, 120);
					stepper.onValueChange = function() setEventParam(n, Std.string(Std.int(stepper.value)));
					widget = stepper;
				case TFloat(min, max, step, precision):
					var parsed:Float = Std.parseFloat(current);
					var stepper:UINumericStepper = new UINumericStepper(wx, wy, step, Math.isNaN(parsed) ? 0 : parsed, min, max, precision, 120);
					stepper.onValueChange = function() setEventParam(n, Std.string(stepper.value));
					widget = stepper;
				case TPlayer:
					var parsed:Null<Int> = Std.parseInt(current);
					var drop:UIDropDownMenu = new UIDropDownMenu(wx, wy, ChartEventParams.playerNames(), function(id:Int, label:String) setEventParam(n, Std.string(id)), 120);
					drop.selectedIndex = parsed == null ? 0 : parsed;
					dropDowns.push(drop);
					widget = drop;
				case TPlayerAll:
					var parsed:Null<Int> = Std.parseInt(current);
					var names:Array<String> = ['All'].concat(ChartEventParams.playerNames());
					var drop:UIDropDownMenu = new UIDropDownMenu(wx, wy, names, function(id:Int, label:String) setEventParam(n, Std.string(id - 1)), 120);
					drop.selectedIndex = parsed == null || parsed < 0 ? 0 : parsed + 1;
					dropDowns.push(drop);
					widget = drop;
				case TDropDown(choices):
					var drop:UIDropDownMenu = new UIDropDownMenu(wx, wy, choices, function(id:Int, label:String) setEventParam(n, label), 120);
					drop.selectedLabel = current;
					dropDowns.push(drop);
					widget = drop;
				case TColor:
					var picker:UIHSVPicker = new UIHSVPicker(wx, wy, 120);
					picker.setColorFromHex(current);
					picker.onChange = function() setEventParam(n, picker.hexString());
					pickers.push(picker);
					widget = picker;
			}
			if(hasLabel) addLabel(eventParamsGroup, widget, p.name, 120);
			if(!Std.isOfType(widget, UIDropDownMenu) && !Std.isOfType(widget, UIHSVPicker)) eventParamsGroup.add(widget);
		}
		for(d in dropDowns) eventParamsGroup.add(d);
		for(c in pickers) eventParamsGroup.add(c);

		var bottom:Float = eventParamsY;
		for(m in eventParamsGroup.members){
			if(m == null) continue;
			var picker:UIHSVPicker = Std.downcast(m, UIHSVPicker);
			var mBottom:Float = picker != null ? picker.y + picker.headerHeight : m.y + m.height;
			if(mBottom > bottom) bottom = mBottom;
		}

		eventDescriptionText.y = bottom + 20;
	}

	function addNoteTab()
	{
		var tab_group = mainBox.getTab('Note').menu;
		var objX = 10;
		var objY = 25;

		susLengthStepper = new UINumericStepper(objX, objY, Conductor.stepCrochet / 2, 0, 0, Conductor.stepCrochet * 128, 1, 80);
		susLengthStepper.onValueChange = function()
		{
			var halfStep:Float = (charter.stepCrochetAt(Conductor.songPosition) / 2);
			var val:Float = Math.round(susLengthStepper.value / halfStep) * halfStep;
			susLengthStepper.value = val;
			if(charter.susLengthLastVal != susLengthStepper.value)
			{
				if(charter.selectedNotes.length > 1)
				{
					for (note in charter.selectedNotes)
					{
						if(note == null || note.isEvent) continue;
						note.setSustainLength(note.sustainLength + (susLengthStepper.value - charter.susLengthLastVal), charter.stepCrochetAt(note.strumTime), charter.curZoom);
					}
				}
				else if(charter.selectedNotes.length == 1) charter.selectedNotes[0].setSustainLength(susLengthStepper.value, charter.stepCrochetAt(charter.selectedNotes[0].strumTime), charter.curZoom);
				charter.susLengthLastVal = susLengthStepper.value;
				charter.softReloadNotes();
			}
		};

		objY += 40;
		strumTimeStepper = new UINumericStepper(objX, objY, Conductor.stepCrochet, 0, -5000, Math.POSITIVE_INFINITY, 3, 120);
		strumTimeStepper.onValueChange = function()
		{
			if(charter.selectedNotes.length < 1) return;

			var firstTime:Float = charter.selectedNotes[0].strumTime;
			for (note in charter.selectedNotes)
			{
				if(note == null) continue;

				note.setStrumTime(Math.max(-5000, strumTimeStepper.value + (note.strumTime - firstTime)));
				charter.positionNoteYOnTime(note, charter.curSec);

				if(note.isEvent)
				{
					cast (note, EventMetaNote).updateEventText();
				}
			}
			charter.softReloadNotes();
		};
		
		objY += 40;
		noteTypeDropDown = new UIDropDownMenu(objX, objY, [], function(id:Int, changeToType:String)
		{
			var newSelected:Array<MetaNote> = [];
			var typeSelected:String = charter.noteTypes[id].trim();
			for (note in charter.selectedNotes)
			{
				if(note == null || note.isEvent) continue;

				if(typeSelected != null && typeSelected.length > 0)
					note.songData[3] = typeSelected;
				else
					note.songData.remove(note.songData[3]);

				var id:Int = charter.notes.indexOf(note);
				if(id > -1)
				{
					charter.notes[id] = charter.createNote(note.songData, charter.curSec);
					charter.actionReplaceNotes(note, charter.notes[id]);
					newSelected.push(charter.notes[id]);
					note.destroy();
				}
			}
			charter.selectedNotes = newSelected;
			charter.softReloadNotes();
		}, 150);
		
		addLabel(tab_group, susLengthStepper, 'Sustain length:', 80);
		addLabel(tab_group, strumTimeStepper, 'Note Hit time (ms):', 100);
		addLabel(tab_group, noteTypeDropDown, 'Note Type:', 80);
		tab_group.add(susLengthStepper);
		tab_group.add(strumTimeStepper);
		tab_group.add(noteTypeDropDown);
	}

	function swapDaSection(pAm:Int){
		var maxData:Int = ChartEditorState.GRID_COLUMNS_PER_PLAYER * pAm;
		for (note in charter.getSectionItems())
		{
			if(note != null && !note.isEvent)
			{
				var data:Int = note.songData[1] + ChartEditorState.GRID_COLUMNS_PER_PLAYER;
				if(data >= maxData) data -= maxData;
				note.changeNoteData(data);
				charter.positionNoteXByData(note);
			}
		}
		charter.softReloadNotes(true);
	}

	function addSectionTab()
	{
		var affectNotes:UICheckBox = null;
		var affectEvents:UICheckBox = null;
		var copyLastSecStepper:UINumericStepper = null;
		var tab_group = mainBox.getTab('Section').menu;
		var objX = 10;
		var objY = 10;
		function copyNotesOnSection(?secOff:Int = 0, ?showMessage:Bool = true) //Used on "Copy Section" and "Copy Last Section" buttons
		{
			var curSectionTime:Null<Float> = charter.cachedSectionTimes[charter.curSec - secOff];
			if(curSectionTime == null)
			{
				//showOutput('ERROR: Unknown section??', true);
				return;
			}

			var nextSectionTime:Null<Float> = charter.cachedSectionTimes[charter.curSec - secOff + 1];
			if(nextSectionTime == null) Math.POSITIVE_INFINITY;

			var notesCopyNum:Int = 0;
			if(affectNotes.checked)
			{
				charter.copiedNotes = [];
				for (note in charter.notes)
				{
					if(note.strumTime >= curSectionTime && note.strumTime < nextSectionTime)
					{
						var dataCopy:Array<Dynamic> = charter.makeNoteDataCopy(note.songData, false);
						dataCopy[0] = note.strumTime - curSectionTime;
						charter.copiedNotes.push(dataCopy);
						notesCopyNum++;
					}
				}
			}

			var eventsCopyNum:Int = 0;
			if(affectEvents.checked)
			{
				charter.copiedEvents = [];
				for (event in charter.events)
				{
					if(event.strumTime >= curSectionTime && event.strumTime < nextSectionTime)
					{
						var dataCopy:Array<Dynamic> = charter.makeNoteDataCopy(event.songData, true);
						dataCopy[0] = event.strumTime - curSectionTime;
						charter.copiedEvents.push(dataCopy);
						eventsCopyNum++;
					}
				}
			}

			if(showMessage)
			{
				if(notesCopyNum == 0 && eventsCopyNum == 0)
				{
					showOutput('Nothing to copy!', true);
					return;
				}

				var str:String = '';
				if(notesCopyNum > 0) str += 'Notes Copied: $notesCopyNum';
				if(eventsCopyNum > 0)
				{
					if(str.length > 0) str += '\n';
					str += 'Events Copied: $eventsCopyNum';
				}
	
				if(str.length > 0) showOutput(str);
			}
		}

		altAnimSectionCheckBox = new UICheckBox(objX + 200, objY, 'Alt Anim', 70, function()
		{
			var sec = charter.getCurChartSection();
			if(sec != null) sec.altAnim = altAnimSectionCheckBox.checked;
		});

		objY += 40;
		objY += 25;
		beatsPerSecStepper = new UINumericStepper(objX + 200, objY, 1, 4, 1, 16, 2);
		beatsPerSecStepper.onValueChange = function()
		{
			beatsPerSecStepper.value = Math.round(beatsPerSecStepper.value * 4) / 4;
			var sec = charter.getCurChartSection();
			if(sec != null)
			{
				var oldRows:Array<Int> = charter.cachedSectionRow.copy();
				sec.sectionBeats = beatsPerSecStepper.value;
				charter.adaptNotesToNewRows(oldRows);
			}
		};

		objY += 40;
		var copyButton:UIButton = new UIButton(objX, objY, 'Copy Section', copyNotesOnSection.bind());
		var pasteButton:UIButton = new UIButton(objX + 100, objY, 'Paste Section', function()
		{
			charter.pasteCopiedNotesToSection(affectNotes.checked, affectEvents.checked);
		});
		var clearButton:UIButton = new UIButton(objX + 200, objY, 'Clear', function()
		{
			for (note in charter.getSectionItems())
			{
				if(note == null) continue;

				if(!note.isEvent && affectNotes.checked)
					charter.notes.remove(note);
				if(note.isEvent && affectEvents.checked)
					charter.events.remove(cast (note, EventMetaNote));

				charter.selectedNotes.remove(note);
			}
			charter.softReloadNotes(true);
		});
		clearButton.normalStyle.bgColor = FlxColor.RED;
		clearButton.normalStyle.textColor = FlxColor.WHITE;

		objY += 25;
		affectNotes = new UICheckBox(objX, objY, 'Notes', 60);
		affectNotes.checked = true;
		affectEvents = new UICheckBox(objX + 100, objY, 'Events', 60);

		objY += 32;
		var copyLastSecButton:UIButton = new UIButton(objX, objY, 'Copy Last Section', function()
		{
			var lastCopiedNotes = charter.copiedNotes;
			var lastCopiedEvents = charter.copiedEvents;
			copyNotesOnSection(Std.int(copyLastSecStepper.value), false);
			charter.pasteCopiedNotesToSection(affectNotes.checked, affectEvents.checked);
			charter.copiedNotes = lastCopiedNotes;
			charter.copiedEvents = lastCopiedEvents;
		});
		copyLastSecButton.resize(80, 26);
		copyLastSecStepper = new UINumericStepper(objX + 110, objY + 2, 1, 1, -999, 999, 0);
		
		objY += 40;
		var swapSectionButton:UIButton = new UIButton(objX, objY, 'Swap Section', function()
		{
			swapDaSection(PlayState.SONG.lanes); // CHANGE LATER
		});
		var duetSectionButton:UIButton = new UIButton(objX + 100, objY, 'Duet Section', function()
		{
			var side:Int = -1;
			for (note in charter.getSectionItems())
			{
				if(note == null || note.isEvent) continue;

				//First figure out if there are notes on more than one player's sides to cancel operation early
				if(side > -1)
				{
					if(Math.floor(note.songData[1] / ChartEditorState.GRID_COLUMNS_PER_PLAYER) != side)
					{
						showOutput('You cannot press this button with notes on more than one side.');
						return;
					}
				}
				else side = Math.floor(note.songData[1] / ChartEditorState.GRID_COLUMNS_PER_PLAYER);
			}

			var pushedNotes:Array<MetaNote> = [];
			for (note in charter.getSectionItems())
			{
				if(note == null || note.isEvent) continue;

				for (i in 0...ChartEditorState.GRID_PLAYERS)
				{
					if(i == side) continue;

					var songDataCopy:Array<Dynamic> = note.songData.copy();
					songDataCopy[1] = note.noteData + note.fieldID * ChartEditorState.GRID_COLUMNS_PER_PLAYER;
					var newNote = charter.createNote(songDataCopy);
					charter.notes.push(newNote);
					pushedNotes.push(newNote);
				}
			}
			charter.notes.sort(CoolUtil.sortByTime);
			charter.softReloadNotes(true);
			
			charter.addUndoAction(ADD_NOTE, {notes: pushedNotes});
		});
		var mirrorNotesButton:UIButton = new UIButton(objX + 200, objY, 'Mirror Notes', function()
		{
			var maxData:Int = ChartEditorState.GRID_COLUMNS_PER_PLAYER * ChartEditorState.GRID_PLAYERS;
			for (note in charter.getSectionItems())
			{
				if(note == null || note.isEvent) continue;

				var data:Int = Std.int(note.songData[1]);
				note.changeNoteData((Math.floor(data / ChartEditorState.GRID_COLUMNS_PER_PLAYER) * ChartEditorState.GRID_COLUMNS_PER_PLAYER) + ChartEditorState.GRID_COLUMNS_PER_PLAYER - note.noteData - 1);
				charter.positionNoteXByData(note);
			}
			charter.softReloadNotes(true);
		});

		tab_group.add(altAnimSectionCheckBox);

		addLabel(tab_group, beatsPerSecStepper, 'Beats per Section:', 100);
		tab_group.add(beatsPerSecStepper);
		
		tab_group.add(copyButton);
		tab_group.add(pasteButton);
		tab_group.add(clearButton);
		tab_group.add(affectNotes);
		tab_group.add(affectEvents);

		tab_group.add(copyLastSecButton);
		tab_group.add(copyLastSecStepper);

		tab_group.add(swapSectionButton);
		tab_group.add(duetSectionButton);
		tab_group.add(mirrorNotesButton);
	}

	public function reloadNotesDropdowns()
	{
		if(eventDropDown != null)
		{
			ChartEventParams.clearCache();
			charter.eventsList = [];
			var eventFiles:Array<String> = charter.loadFileList('custom_events/', ['.txt', '.json']);
			for (file in eventFiles)
			{
				var desc:String = Paths.fileExists('custom_events/$file.txt', TEXT) ? Paths.getTextFromFile('custom_events/$file.txt') : 'No description.';
				charter.eventsList.push([file, desc]);
			}

			for (id => event in ChartEditorState.defaultEvents)
				if(!charter.eventsList.contains(event))
					charter.eventsList.insert(id, event);
			
			var displayEventsList:Array<String> = [];
			for (id => data in charter.eventsList)
			{
				if(id > 0)
					displayEventsList[id] = '$id. ${data[0]}';
				else
					displayEventsList.push('');
			}

			var lastSelected:String = eventDropDown.selectedLabel;
			eventDropDown.list = displayEventsList;
			eventDropDown.selectedLabel = lastSelected;
		}

		// Note type drop down
		if(noteTypeDropDown != null)
		{
			var exts:Array<String> = ['.txt'];
			#if LUA_ALLOWED exts.push('.lua'); #end
			#if HSCRIPT_ALLOWED exts.push('.hx'); #end
			charter.noteTypes = charter.loadFileList('custom_notetypes/', exts);
			for (id in 0...ChartEditorState.noteTypeList.length)
			{
				var noteType = ChartEditorState.noteTypeList[id];
				if(!charter.noteTypes.contains(noteType))
					charter.noteTypes.insert(id, noteType);
			}

			if(Song.chartPath != null && Song.chartPath.length > 0)
			{
				var parentFolder:String = Song.chartPath.replace('\\', '/');
				parentFolder = parentFolder.substr(0, Song.chartPath.lastIndexOf('/')+1);
				var notetypeFile:Array<String> = CoolUtil.coolTextFile(parentFolder + 'notetypes.txt');
				if(notetypeFile.length > 0)
				{
					for (ntTyp in notetypeFile)
					{
						var name:String = ntTyp.trim();
						if(!charter.noteTypes.contains(name))
							charter.noteTypes.push(name);
					}
				}
			}
			
			var displayNoteTypes:Array<String> = charter.noteTypes.copy();
			for (id => key in displayNoteTypes){
				if(id == 0) continue;
				displayNoteTypes[id] = '$id. $key';
			}
			
			var lastSelected:String = noteTypeDropDown.selectedLabel;
			noteTypeDropDown.list = displayNoteTypes;
			noteTypeDropDown.selectedLabel = lastSelected;
		}
	}

	public function createCharacterBoxes(){
		for(char in characters){
			char.destroy();
			characters.remove(char);
		}
		for(charBox in characterBoxes){
			charBox.destroy();
			characterBoxes.remove(charBox);
		}
		characters = [];
		characterBoxes = [];

		for(fieldIndex in 0...ChartEditorState.GRID_PLAYERS){
			var char:String = fieldIndex == 0 ? PlayState.SONG.player2 : fieldIndex == 1 ? PlayState.SONG.player1 : fieldIndex == 2 ? PlayState.SONG.gfVersion : PlayState.SONG.extraPlayers[fieldIndex - 3];
			var character = new Character(0, 0, char, fieldIndex == 1);
			character.limitSize(250, 250);
			character.updateHitbox();

			var scaleX:Float = character.scale.x;
			var scaleY:Float = character.scale.y;

			var minOffX:Float = 0;
			var minOffY:Float = 0;
			var first:Bool = true;
			for(offset in character.animOffsets){
				if(first){
					minOffX = offset[0];
					minOffY = offset[1];
					first = false;
				} else {
					if(offset[0] < minOffX) minOffX = offset[0];
					if(offset[1] < minOffY) minOffY = offset[1];
				}
			}
			for(key in character.animOffsets.keys()){
				var offset = character.animOffsets.get(key);
				character.animOffsets.set(key, [
					(offset[0] - minOffX) * scaleX,
					(offset[1] - minOffY) * scaleY
				]);
			}
			character.dance();
			characters.push(character);

			var charBox = new UIBox(0, 0, Std.int((character.frameWidth*character.scale.x)*1.5), Std.int((character.frameHeight*character.scale.y)*1.75), [char]);
			charBox.scrollFactor.set(1, 0);
			charBox.canMove = true;
			charBox.canMinimize = true;
			charBox.isMinimized = false;
			charBox.minimizeOnFocusLost = false;
			charBox.visible = false;
			add(charBox);
			characterBoxes.push(charBox);

			charBox.getTab(char).menu.add(character);
		}
	}

	public function createPlayerBoxes(){
		var boxWidth:Int = Std.int(ChartEditorState.GRID_SIZE * ChartEditorState.GRID_COLUMNS_PER_PLAYER);

		if(charter.lastplayerBoxesColumns != ChartEditorState.GRID_COLUMNS_PER_PLAYER){
			for(playerBox in playerBoxes)
				if(playerBox != null) playerBox.destroy();
			playerBoxes = [];
			characterDropdowns = [];
			hitsoundSliders = [];
			charter.lastplayerBoxesColumns = ChartEditorState.GRID_COLUMNS_PER_PLAYER;
		}

		while(playerBoxes.length > ChartEditorState.GRID_PLAYERS){
			var extraBox = playerBoxes.pop();
			if(extraBox != null) extraBox.destroy();
			characterDropdowns.pop();
			hitsoundSliders.pop();
		}

		for(i in 0...ChartEditorState.GRID_PLAYERS){
			var fieldIndex:Int = i;
			var thisBoxWidth:Int = boxWidth;
			var includeHitsound:Bool = true;
			var thisBoxHeight:Int = 275;
			var boxX:Float = charter.gridBg.x + (ChartEditorState.GRID_SIZE * ChartEditorState.GRID_COLUMNS_PER_PLAYER * i) + ChartEditorState.GRID_SIZE;

			if(i < playerBoxes.length){
				var playerBox = playerBoxes[i];
				playerBox.x = boxX;
				playerBox.y = 0;
				playerBox.resize(thisBoxWidth, thisBoxHeight);
				playerBox.isMinimized = true;
				playerBox.minimizeOnFocusLost = true;
				playerBox.border.visible = false;
				continue;
			}

			var boxName:String = ((i == 0) ? PlayState.SONG.player2 : ((i == 1) ? PlayState.SONG.player1 : ((i == 2) ? PlayState.SONG.gfVersion : ((PlayState.SONG.extraPlayers[i-3] != null && PlayState.SONG.extraPlayers[i-3] != "") ? PlayState.SONG.extraPlayers[i-3] : 'Player ${i+1}'))));
			var playerBox = new UIBox(boxX, 0, thisBoxWidth, thisBoxHeight, [boxName]);
			playerBox.scrollFactor.set(1, 0);
			playerBox.canMove = false;
			playerBox.canMinimize = true;
			playerBox.border.visible = false;
			playerBox.isMinimized = true;
			playerBox.minimizeOnFocusLost = true;
			add(playerBox);
			playerBoxes.push(playerBox);

			var tab_group = playerBox.getTab(boxName).menu;

			var hitsoundSlider:UISlider = null;
			if(includeHitsound){
				hitsoundSlider = new UISlider(10, 100, function(v:Float) {}, 0, 0, 1, thisBoxWidth - 20);
				hitsoundSlider.label = 'Hitsound Volume';
				tab_group.add(hitsoundSlider);
			}
			hitsoundSliders.push(hitsoundSlider);

			var leftBound:Float = fieldIndex >= 3 ? 35 : 10;
			var rightBound:Float = thisBoxWidth - 10;
			var dropDownY:Float = includeHitsound ? 175 : 100;

			var charDropDown:UIDropDownMenu = new UIDropDownMenu(leftBound, dropDownY, charter.cachedCharacterList, function(id:Int, character:String){
				if(characterBoxes[fieldIndex] != null && characters[fieldIndex] != null && characters[fieldIndex].curCharacter != character){
					var newChar = new Character(0, 0, character, fieldIndex == 1);
					newChar.limitSize(300, 300);
					newChar.updateHitbox();

					var scaleX:Float = newChar.scale.x;
					var scaleY:Float = newChar.scale.y;

					var minOffX:Float = 0;
					var minOffY:Float = 0;
					var first:Bool = true;
					for(offset in newChar.animOffsets){
						if(first){
							minOffX = offset[0];
							minOffY = offset[1];
							first = false;
						} else {
							if(offset[0] < minOffX) minOffX = offset[0];
							if(offset[1] < minOffY) minOffY = offset[1];
						}
					}
					for(key in newChar.animOffsets.keys()){
						var offset = newChar.animOffsets.get(key);
						newChar.animOffsets.set(key, [
							(offset[0] - minOffX) * scaleX,
							(offset[1] - minOffY) * scaleY
						]);
					}
					newChar.dance();
					characterBoxes[fieldIndex].resize(newChar.width * 1.5, newChar.height * 1.75);
					characterBoxes[fieldIndex].tabs[0].name = character;
					var oldChar = characters[fieldIndex];
					characters[fieldIndex] = newChar;
					characterBoxes[fieldIndex].getTab(character).menu.remove(oldChar);
					characterBoxes[fieldIndex].getTab(character).menu.add(newChar);
					oldChar.destroy();
				}

				switch(fieldIndex){
					case 0:
						PlayState.SONG.player2 = character;
						charter.updateJsonData();
						charter.updateHeads(true);
						charter.loadMusic();
					case 1:
						PlayState.SONG.player1 = character;
						charter.updateJsonData();
						charter.updateHeads(true);
						charter.loadMusic();
					case 2:
						PlayState.SONG.gfVersion = character;
						charter.updateJsonData();
						charter.updateHeads(true);
					default:
						var extraChars:Array<String> = Reflect.hasField(PlayState.SONG, 'extraPlayers') ? Reflect.field(PlayState.SONG, 'extraPlayers') : null;
						if(extraChars == null) extraChars = [];
						while(extraChars.length <= fieldIndex - 3)
							extraChars.push('');
						extraChars[fieldIndex - 3] = character;
						Reflect.setField(PlayState.SONG, 'extraPlayers', extraChars);
						charter.updateJsonData();
						charter.updateHeads(true);
				}
				playerBoxes[fieldIndex].tabs[0].name = character;
			});
			charDropDown.x = leftBound + ((rightBound - leftBound) - charDropDown.width) / 2;

			switch(fieldIndex){
				case 0: charDropDown.selectedLabel = PlayState.SONG.player2;
				case 1: charDropDown.selectedLabel = PlayState.SONG.player1;
				case 2: charDropDown.selectedLabel = PlayState.SONG.gfVersion;
				default:
					var extraChars:Array<String> = Reflect.hasField(PlayState.SONG, 'extraPlayers') ? Reflect.field(PlayState.SONG, 'extraPlayers') : null;
					charDropDown.selectedLabel = (extraChars != null && extraChars.length > fieldIndex - 3) ? extraChars[fieldIndex - 3] : '';
			}

			if(fieldIndex >= 3){
				var deleteCharBtn:UIButton = new UIButton(10, dropDownY, 'X', function(){
					charDropDown.selectedLabel = '';
					switch(fieldIndex){
						case 0: PlayState.SONG.player2 = '';
						case 1: PlayState.SONG.player1 = '';
						case 2: PlayState.SONG.gfVersion = '';
						default:
							var extraChars:Array<String> = Reflect.hasField(PlayState.SONG, 'extraPlayers') ? Reflect.field(PlayState.SONG, 'extraPlayers') : null;
							if(extraChars != null && extraChars.length > fieldIndex - 3)
								extraChars[fieldIndex - 3] = '';
					}
					charter.updateJsonData();
					charter.updateHeads(true);
					playerBoxes[fieldIndex].tabs[0].name = ((fieldIndex == 0) ? PlayState.SONG.player2 : ((fieldIndex == 1) ? PlayState.SONG.player1 : ((fieldIndex == 2) ? PlayState.SONG.gfVersion : ((PlayState.SONG.extraPlayers[fieldIndex-3] != null && PlayState.SONG.extraPlayers[fieldIndex-3] != "") ? PlayState.SONG.extraPlayers[fieldIndex-3] : 'Player ${fieldIndex+1}'))));
				}, 20);
				deleteCharBtn.normalStyle.bgColor = FlxColor.RED;
				deleteCharBtn.normalStyle.textColor = FlxColor.WHITE;
				tab_group.add(deleteCharBtn);
			}

			var showCharBoxBtn:UIButton = new UIButton(0, 230, characterBoxes[fieldIndex].visible ? '  Hide Character Box' : '  Show Character Box', function(){
				characterBoxes[fieldIndex].visible = !characterBoxes[fieldIndex].visible;
			}, Std.int(playerBoxes[fieldIndex].bg.width));
			showCharBoxBtn.text.alignment = CENTER;
			tab_group.add(showCharBoxBtn);

			if(fieldIndex >= 2){
				showCharBoxBtn.y -= 20;
				var btn:UIButton = new UIButton(0, 230, '  Remove Lane', function(){
					if(ChartEditorState.GRID_PLAYERS - 1 < 2) return;

					var confirmFunc:Void->Void = function(){
						pendingLaneRemoveIndex = fieldIndex;
					}

					if(!ignoreProgressCheckBox.checked){
						FlxG.sound.play(Paths.sound('chartingSounds/exitWindow'));
						charter.openSubState(new Prompt('Warning: Removing this lane\nwill delete all notes in it.', confirmFunc));
					} else confirmFunc();
				}, Std.int(playerBoxes[fieldIndex].bg.width));
				btn.normalStyle.bgColor = FlxColor.RED;
				btn.normalStyle.textColor = FlxColor.WHITE;
				btn.text.alignment = CENTER;
				tab_group.add(btn);
			}

			tab_group.add(new FlxText(charDropDown.x, charDropDown.y - 15, rightBound - leftBound, 'Character:'));
			tab_group.add(charDropDown);
			characterDropdowns.push(charDropDown);
		}

		createLanesTab();

		opponentDropDown = characterDropdowns.length > 0 ? characterDropdowns[0] : null;
		playerDropDown = characterDropdowns.length > 1 ? characterDropdowns[1] : null;
		girlfriendDropDown = characterDropdowns.length > 2 ? characterDropdowns[2] : null;
	}

	function createLanesTab(){
		if(lanesBox == null){
			lanesBox = new UIBox(0, 0, 120, 300, ['Lanes']);
			lanesBox.scrollFactor.set(1, 0);
			lanesBox.isMinimized = true;
			lanesBox.minimizeOnFocusLost = true;
			lanesBox.canMove = false;
			add(lanesBox);
		}
		var tab_group = lanesBox.getTab("Lanes").menu;

		for(item in tab_group.members){
			if(item == null) continue;
			tab_group.remove(item);
			item.destroy();
		}
		lanesGfDropDown = null;

		var tab = lanesBox.getTab('Lanes');
		var tab_group = tab.menu;
		var btnX = tab.x - lanesBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		if(ChartEditorState.GRID_PLAYERS <= 2)
			lanesBox.resize(btnWid, 80);
		else
			lanesBox.resize(btnWid, 20);

		lanesBox.isMinimized = true;
		lanesBox.bg.visible = true;

		var btn:UIButton = new UIButton(btnX, btnY, 'Add new lane', function(){
			if(ChartEditorState.GRID_PLAYERS + 1 > 999) return;
			pendingLaneAdd = true;
		}, btnWid);
		btn.normalStyle.bgColor = FlxColor.GREEN;
		btn.normalStyle.textColor = FlxColor.WHITE;
		btn.text.alignment = CENTER;
		tab_group.add(btn);

		btnY += 40;
		var charDropDown:UIDropDownMenu = new UIDropDownMenu(btnX, btnY, charter.cachedCharacterList, function(id:Int, character:String){
			PlayState.SONG.gfVersion = character;
			charter.updateJsonData();
			charter.updateHeads(true);
		});
		charDropDown.selectedLabel = PlayState.SONG.gfVersion;
		if(ChartEditorState.GRID_PLAYERS >= 3) charDropDown.visible = false;
		if(ChartEditorState.GRID_PLAYERS < 3) tab_group.add(new FlxText(charDropDown.x, charDropDown.y - 15, btnWid, 'Girlfriend:'));
		tab_group.add(charDropDown);
		lanesGfDropDown = charDropDown;

		lanesBox.x = playerBoxes[playerBoxes.length - 1].x + playerBoxes[playerBoxes.length - 1].width;
	}

	public function UIEvent(id:String, sender:Dynamic){
		switch(id)
		{
			case UIButton.CLICK_EVENT, UIDropDownMenu.CLICK_EVENT:
				charter.ignoreClickForThisFrame = true;

			case UIBox.CLICK_EVENT:
				charter.ignoreClickForThisFrame = true;
				if(sender == upperBox) updateUpperBoxBg();

			case UIBox.MINIMIZE_EVENT:
				if(sender == upperBox)
				{
					upperBox.bg.visible = !upperBox.isMinimized;
					updateUpperBoxBg();
				}

			case UIBox.DROP_EVENT:
				charter.chartEditorSave.data.mainBoxPosition = [mainBox.x, mainBox.y];
				charter.chartEditorSave.data.infoBoxPosition = [infoBox.x, infoBox.y];
		}
	}

	function addLabel(group:FlxSpriteGroup, target:flixel.FlxObject, text:String, width:Int = 120){
		var label:FlxText = new FlxText(target.x, target.y - 14, width, text, 8);
		label.color = 0xFFB8BCCB;
		group.add(label);
		return label;
	}

	function addHeader(group:FlxSpriteGroup, x:Float, y:Float, width:Int, title:String){
		var label:FlxText = new FlxText(x, y, width, title.toUpperCase(), 8);
		label.color = 0xFFA855F7;
		group.add(label);

		var line:FlxSprite = new FlxSprite(x, y + 12).makeGraphic(1, 1, 0xFF3A3F52);
		line.setGraphicSize(width, 1);
		line.updateHitbox();
		group.add(line);
	}

	function updateUpperBoxBg(){
		if(upperBox.selectedTab != null){
			var menu = upperBox.selectedTab.menu;
			upperBox.bg.x = upperBox.x + upperBox.selectedIndex * (upperBox.width/upperBox.tabs.length);
			upperBox.bg.setGraphicSize(menu.width, menu.height + 21);
			upperBox.bg.updateHitbox();
		}
	}
}
