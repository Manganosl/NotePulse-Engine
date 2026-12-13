package funkin.substates.quickPanel;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.filters.ShaderFilter;
import flixel.util.FlxTimer;
import funkin.substates.quickPanel.QuickPanelButton;
import flixel.input.keyboard.FlxKey;
import funkin.substates.quickPanel.QuickPanelShader;
import funkin.substates.quickPanel.CircleWipeShader;
import funkin.game.shaders.BoilShader;
import funkin.backend.utils.PropertyAnimator;
import funkin.substates.quickPanel.QuickPanelGroup;
import funkin.states.editors.ModSelectorState;
import funkin.scripting.GlobalHandler;

class QuickPanelState extends MusicBeatSubstate
{
  /**
   * An extra camera for the state.
   */
  public var panelCam:FlxCamera;

  public var bg:FunkinSprite;

  var circleWipe:CircleWipeShader;
  var descriptionText:FlxText;
  var descriptionPanel:FunkinSprite;
  public var panel:QuickPanelGroup;
  var DESCRIPTION_PANEL_Y:Float = 0;
  var DESCRIPTION_TEXT_Y:Float = 0;
  var DESCRIPTION_OFFSET:Float = 100;

  public var paWipe:PropertyAnimator;
  public var paMiddle:PropertyAnimator;
  public var wipeSprite:FlxSprite;
  public var selectedIcon:FunkinSprite;
  public var selectedSplash:FunkinSprite;

  var left:Bool = false;

  public var debugMode:Bool = false;
  var pendingDebug:Bool = false;

  public static var freeplayAllowed:Bool = true;  // Unused rn
  public var panelButtonData:Array<QuickPanelButtonData> = [
    {
      text: 'Exit Mod',
      callback: () ->
      {
        QuickPanelGroup.stopMusic();
				Mods.currentModDirectory = null;
				Mods.currentLoadedMod = null;
				Mods.modPack = null;
				GlobalHandler.stopGlobalHX();
				FlxTween.cancelTweensOf(Main.fpsVar);
				Main.fpsVar.y = 10;
        FlxG.switchState(() -> new funkin.states.menus.TitleState());
      },
      icon: 'back',
      description: "Return to the base game's title screen.",
      disabled: ((Mods.currentLoadedMod == null || Mods.currentLoadedMod == "") || (Mods.modPack != null && Mods.modPack.forceStates && !Mods.multipleForcedMods))
    },
    {
      text: 'Mods',
      callback: () ->
      {
        QuickPanelGroup.stopMusic();
        FlxG.switchState(() -> new funkin.states.editors.ModSelectorState(funkin.states.scripted.ScriptedState, [null]));
      },
      icon: 'mods',
      description: "Select a mod to load.",
      disabled: (Mods.modPack != null && Mods.modPack.forceStates && !Mods.multipleForcedMods)
    },
    {
      text: 'Options',
      callback: () ->
      {
        QuickPanelGroup.playMenuMusic();
        FlxG.switchState(() -> new funkin.states.options.OptionsState());
      },
      icon: 'options',
      description: "Configure various gameplay and visual settings.",
      disabled: false
    }
  ];

  public var debugPanelButtonData:Array<QuickPanelButtonData> = [
    {
      text: 'Chart Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.ChartEditorState, []));
      },
      icon: 'chartedit',
      description: "Load and edit charts and events.",
      disabled: false
    },
    {
      text: 'Character Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.CharacterEditorState, [null, false]));
      },
      icon: 'charedit',
      description: "Load and edit your characters.",
      disabled: false
    },
    {
      text: 'Week Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.WeekEditorState, []));
      },
      icon: 'freeplay',
      description: "Edit the weeks that will be loaded.",
      disabled: false
    },
    {
      text: 'Dialogue Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.DialogueEditorState, []));
      },
      icon: 'dialogueedit',
      description: "Create and edit dialogue sequences.",
      disabled: false
    },
    {
      text: 'Dialogue Character Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.DialogueCharacterEditorState, []));
      },
      icon: 'dialoguecharedit',
      description: "Configure characters for dialogue scenes.",
      disabled: false
    },
    {
      text: 'Menu Character Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.MenuCharacterEditorState, []));
      },
      icon: 'menucharedit',
      description: "Edit characters appearing in the story mode menu.",
      disabled: false
    },
    {
      text: 'Stage Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.StageEditorState, []));
      },
      icon: 'stageedit',
      description: "Design and position stage elements.",
      disabled: false
    },
    {
      text: 'Camera Editor',
      callback: () ->
      {
        //FlxG.switchState(new ModSelectorState(funkin.states.editors.CameraEditorState, []));  Most probable package
      },
      icon: 'cameraedit',
      description: "I'll do this sometime... Probably...",
      disabled: true
    },
    {
      text: 'Modchart Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.ModchartEditorState, []));
      },
      icon: 'modchartedit',
      description: "Edit and preview a modchart.",
      disabled: false
    },
    {
      text: 'Note Splash Debug',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.NoteSplashDebugState, []));
      },
      icon: 'splashdebug',
      description: "Debug and preview note splash animations.",
      disabled: false
    },
    {
      text: 'Mod Config Editor',
      callback: () ->
      {
        FlxG.switchState(new ModSelectorState(funkin.states.editors.content.Prompt.BasePrompt, []));
      },
      icon: 'options',
      description: "Configure mod properties.",
      disabled: false
    }
  ];

  public function getButtonData():Array<QuickPanelButtonData>
  {
    return debugMode ? debugPanelButtonData : panelButtonData;
  }

  public function openDebugPanel():Void
  {
    if (panel == null)
    {
      pendingDebug = true;
      return;
    }

    debugMode = true;
    panel.reloadButtons();

    if (panel.curState == PanelState.CLOSED)
    {
      FlxG.sound.play(Paths.sound('quick-panel/open-tab-click'));
      panel.openPanel();
    }
  }

  public function restoreNormalPanel():Void
  {
    if (!debugMode || panel == null) return;

    debugMode = false;
    panel.reloadButtons();
  }

  public function repositionSide(_left:Bool = false)
  {
    left = _left;

    var DESCRIPTION_TEXT_BASE_X = left ? FlxG.width + 443 : FlxG.width - 443;

    descriptionText.x = (DESCRIPTION_TEXT_BASE_X / 2) - descriptionText.width / 2;

    wipeSprite.flipX = left;

    panel.repositionSide(left);
  }

  public function new()
  {
    super();

    // dedicated camera for the ability to have our own zoom/scroll
    panelCam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
    panelCam.bgColor = FlxColor.TRANSPARENT;
    panelCam.zoom = 1;
    FlxG.cameras.add(panelCam, false);
  }

  override function create()
  {
    super.create();

    bg = new FunkinSprite(0, 0);
    bg.makeGraphic(camera.width * 2, camera.height * 2, 0xFF1A1A1A);
    bg.scrollFactor.set(0, 0);
    bg.alpha = 0;
    bg.updateHitbox();
    bg.screenCenter();
    add(bg);

    descriptionPanel = new FunkinSprite(0, 0);
    descriptionPanel.makeGraphic(camera.width * 2, 60, 0xFF0B0B0B);
    descriptionPanel.scrollFactor.set(0, 0);
    descriptionPanel.updateHitbox();
    descriptionPanel.screenCenter(X);
    DESCRIPTION_PANEL_Y = FlxG.height - descriptionPanel.height;
    descriptionPanel.y = DESCRIPTION_PANEL_Y + DESCRIPTION_OFFSET;
    add(descriptionPanel);

    descriptionText = new FlxText(0, 0, 800, 'lol', 30);
    descriptionText.setFormat(Paths.font('FunkinOptions.otf'), 30, 0xFFE6E6E6, CENTER);
    add(descriptionText);

    panel = new QuickPanelGroup(this);
    add(panel);

    DESCRIPTION_TEXT_Y = (DESCRIPTION_PANEL_Y + descriptionPanel.height / 2) - descriptionText.height / 2;
    descriptionText.y = DESCRIPTION_TEXT_Y;

    descriptionText.offset.y = -4;

    wipeSprite = new FlxSprite(0, 0).makeGraphic(camera.width, camera.height, 0x00FFFFFF);
    wipeSprite.scrollFactor.set(0, 0);
    wipeSprite.updateHitbox();
    wipeSprite.screenCenter();
    wipeSprite.visible = false;
    add(wipeSprite);

    circleWipe = new CircleWipeShader();
    wipeSprite.shader = circleWipe;

    selectedIcon = new FunkinSprite(0, 0);
    selectedIcon.scrollFactor.set(0, 0);
    selectedIcon.visible = false;
    add(selectedIcon);

    selectedSplash = new FunkinSprite(0, 0);
    selectedSplash.frames = Paths.getSparrowAtlas('quick-panel/splash');
    selectedSplash.animation.addByPrefix('splash', 'splash0', 24, false);
    selectedSplash.screenCenter();
    selectedSplash.visible = false;
    selectedSplash.scale.set(1.85, 1.85);
    add(selectedSplash);

    selectedIcon.color = 0xFFCCCCCC;
    selectedSplash.color = 0xFFCCCCCC;

    setupAnims();

    forEach(function(obj)
    {
      obj.cameras = [panelCam];
    });

    repositionSide(left);

    FlxG.state.persistentDraw = true;
    FlxG.state.persistentUpdate = true;
    if(FlxG.state.subState != null){
      FlxG.state.subState.persistentDraw = true;
      FlxG.state.subState.persistentUpdate = true;
    }

    if (pendingDebug)
    {
      pendingDebug = false;
      openDebugPanel();
    }
  }

  public function fadeScreen(out:Bool = false)
  {
    FlxTween.cancelTweensOf(bg);

    FlxTween.tween(bg, {
      alpha: out ? 0.0 : 0.6
    }, 0.3, {
      ease: FlxEase.expoOut
    });

    FlxTween.cancelTweensOf(descriptionPanel);
    FlxTween.cancelTweensOf(descriptionText);

    FlxTween.tween(descriptionPanel, {
      y: out ? DESCRIPTION_PANEL_Y + DESCRIPTION_OFFSET : DESCRIPTION_PANEL_Y
    }, 0.4, {
      ease: FlxEase.expoOut
    });

    FlxTween.tween(descriptionText, {
      y: out ? DESCRIPTION_TEXT_Y + DESCRIPTION_OFFSET : DESCRIPTION_TEXT_Y
    }, 0.4, {
      ease: FlxEase.expoOut
    });
  }

  public function setupAnims()
  {
    paWipe = new PropertyAnimator(circleWipe);

    paWipe.addAnimationByName('wipe', 24, false);

    paWipe.addProperty('wipe', 'circleRadius', [
      3.1,
      3.8,
      4.3,
      4.6,
      4.8,
      10
    ]);

    paWipe.setDefaultProperties();

    paMiddle = new PropertyAnimator(selectedIcon);

    paMiddle.addAnimationByName('bump', 24, false);

    paMiddle.addProperty('bump', 'scale.x', [
      1.4,
      1.4,
      1.6,
      1.6,
      1.55,
      1.55,
      1.1,
      1.1,
      1.17,
      1.17,
      1.2
    ]);

    paMiddle.addProperty('bump', 'scale.y', [
      1.4,
      1.4,
      1.6,
      1.6,
      1.55,
      1.55,
      1.1,
      1.1,
      1.17,
      1.17,
      1.2
    ]);

    paMiddle.addProperty('bump', 'angle', [
      2,
      2,
      2.2,
      2.2,
      1.9,
      1.9,
      0.5,
      0.5,
      0.1,
      0.1,
      0
    ]);

    paMiddle.setDefaultProperties();
  }

  public function updateDescription(_text:String)
  {
    descriptionText.text = _text;
  }

  public function startTransition(data:QuickPanelButtonData)
  {
    selectedIcon.loadGraphic(Paths.image('quick-panel/icons/${data.icon}'));
    selectedIcon.scale.set(1.4, 1.4);
    selectedIcon.antialiasing = true;
    selectedIcon.updateHitbox();
    selectedIcon.screenCenter();

    new FlxTimer().start(6 / 24, (_) ->
    {
      wipeSprite.visible = true;
      paWipe.playAnimation('wipe', true);
    });

    new FlxTimer().start(8 / 24, (_) ->
    {
      selectedIcon.visible = true;
      paMiddle.playAnimation('bump', true);

      selectedSplash.visible = true;
      selectedSplash.animation.play('splash');
    });

    new FlxTimer().start(22 / 24, (_) -> finish());
  }

  function finish()
  {
    FlxTween.tween(selectedIcon, {
      alpha: 0
    }, 8 / 24, {
      ease: FlxEase.expoOut
    });
    panel.currentButton.doCallback();
  }

  public override function update(elapsed:Float):Void
  {
    super.update(elapsed);

    if (FlxG.keys.justPressed.F)
    {
      repositionSide(!left);
    }
  }

  public override function destroy():Void
  {
    if (FlxG.sound.music != null)
    {
      FlxG.sound.music.volume = panel.rememberedVolume;
    }

    // cancel all tweens juuuust in case
    FlxTween.cancelTweensOf(bg);
    // FlxTween.cancelTweensOf(panel);

    super.destroy();
    // remove and destroy panel camera
    FlxG.cameras.remove(panelCam);
  }
}