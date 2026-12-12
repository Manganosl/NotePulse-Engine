package funkin.states.editors.content;

import openfl.filters.ShaderFilter;
import funkin.states.editors.*;
import funkin.objects.ui.UIRect;
import funkin.objects.ui.UIDraw;

import funkin.game.shaders.BlurShader;

import flixel.util.FlxDestroyUtil;

// Exit confirmation prompt used on all editors, for convenience
class ExitConfirmationPrompt extends Prompt
{
	public function new(?finishCallback:Void->Void)
	{
		super('There\'s unsaved progress,\nare you sure you want to exit?', function()
		{
			FlxG.mouse.visible = false;
			MusicBeatState.switchState(new funkin.states.MainMenuState());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
			if(finishCallback != null) finishCallback();
		}, null, 'Exit');
	}
}

// A Simple Prompt with "OK" and "Cancel" that covers most case usages
class Prompt extends BasePrompt
{
	var yesFunction:Void->Void;
	var noFunction:Void->Void;
	var _yesTxt:String = 'OK';
	var _noTxt:String = 'Cancel';

	public function new(title:String, yesFunction:Void->Void, ?noFunction:Void->Void, ?_yesTxt:String, ?_noTxt:String, ?headerTitle:String = 'Confirm')
	{
		if(_yesTxt != null) this._yesTxt = _yesTxt;
		if(_noTxt != null) this._noTxt = _noTxt;
		this.yesFunction = yesFunction;
		this.noFunction = noFunction;
		super(420, 170, title, promptCreate, null, null, headerTitle);
		footerHeight = 44;
	}

	function promptCreate(_)
	{
		var btnY = Math.round(panelY + _sizeY - 1 - footerHeight + (footerHeight - 20) * 0.5);

		var btn:UIButton = new UIButton(0, btnY, _yesTxt, function() {
			if(yesFunction != null) yesFunction();
			yesFunction = null;
			close();
		});
		btn.normalStyle.bgColor = 0xFF5A1C28;
		btn.normalStyle.textColor = 0xFFE6E6E6;
		btn.hoverStyle.bgColor = 0xFF6A2230;
		btn.hoverStyle.textColor = 0xFFFFFFFF;
		btn.clickStyle.bgColor = 0xFF4A1721;
		btn.clickStyle.textColor = 0xFFE6E6E6;
		btn.normalBorderColor = 0xFF8B160E;
		btn.hoverBorderColor = 0xFF8B160E;
		btn.screenCenter(X);
		btn.x -= 100;
		btn.cameras = cameras;
		add(btn);

		var btnNo:UIButton = new UIButton(0, btnY, _noTxt, function() {
			close();
		});
		btnNo.screenCenter(X);
		btnNo.x += 100;
		btnNo.cameras = cameras;
		add(btnNo);
	}

	override function close()
	{
		if(noFunction != null) noFunction();
		super.close();
	}
}

class BasePrompt extends MusicBeatSubstate
{
	public static inline var HEADER_HEIGHT:Int = 32;

	var _sizeX:Float = 0;
	var _sizeY:Float = 0;
	var _title:String;
	var _headerTitle:String;

	var panelX:Float = 0;
	var panelY:Float = 0;

	public var footerHeight:Int = 0;

	public var onCreate:BasePrompt->Void;
	public var onUpdate:BasePrompt->Float->Void;
	public var onClose:BasePrompt->Void;

	public function new(?sizeX:Float = 420, ?sizeY:Float = 170, title:String, ?onCreate:BasePrompt->Void, ?onUpdate:BasePrompt->Float->Void, ?onClose:BasePrompt->Void, ?headerTitle:String = 'Prompt')
	{
		this._sizeX = sizeX;
		this._sizeY = sizeY;
		this._title = title;
		this._headerTitle = headerTitle;
		this.onCreate = onCreate;
		this.onUpdate = onUpdate;
		this.onClose = onClose;
		super();
	}

	public var dim:FlxSprite;
	public var panel:UIRect;
	public var panelBorder:UIRect;
	public var header:UIRect;
	public var footer:UIRect;
	public var headerLine:FlxSprite;
	public var titleText:FlxText;
	public var bodyText:FlxText;

	public var promptCam:FlxCamera;
	var blurShader:BlurShader;

	override function create()
	{
		blurShader = new BlurShader();
		for(cam in FlxG.cameras.list)
		{
			if(cam.filters == null)
				cam.filters = [new ShaderFilter(blurShader)];
			else
				cam.filters.push(new ShaderFilter(blurShader));
		}
		FlxTween.num(0, 0.0075, 0.1, {ease: FlxEase.cubeOut}, function(v:Float) {
			blurShader.strength.value = [v];
		});

		promptCam = new FlxCamera();
		promptCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(promptCam, false);

		cameras = [promptCam];

		var w:Int = Math.round(_sizeX);
		var h:Int = Math.round(_sizeY);
		panelX = Math.round((FlxG.width - w) * 0.5);
		panelY = Math.round((FlxG.height - h) * 0.5);

		dim = new FlxSprite().makeGraphic(1, 1, 0xFF181A1B);
		dim.scale.set(FlxG.width, FlxG.height);
		dim.updateHitbox();
		dim.alpha = 0;
		dim.cameras = cameras;
		add(dim);
		FlxTween.tween(dim, {alpha: 0.5}, 0.1, {ease: FlxEase.cubeOut});

		panel = new UIRect(w, h);
		panel.color = UIDraw.panel;
		panel.setPosition(panelX, panelY);
		panel.cameras = cameras;
		add(panel);

		header = new UIRect(w - 2, HEADER_HEIGHT - 1);
		header.color = UIDraw.panelSolid;
		header.setPosition(panelX + 1, panelY + 1);
		header.cameras = cameras;
		add(header);

		if(footerHeight > 0)
		{
			footer = new UIRect(w - 2, footerHeight);
			footer.color = UIDraw.panelSolid;
			footer.setPosition(panelX + 1, panelY + h - 1 - footerHeight);
			footer.cameras = cameras;
			add(footer);
		}

		panelBorder = new UIRect(w, h, 1);
		panelBorder.color = UIDraw.border;
		panelBorder.setPosition(panelX, panelY);
		panelBorder.cameras = cameras;
		add(panelBorder);

		headerLine = new FlxSprite(panelX + 1, panelY + HEADER_HEIGHT - 1).makeGraphic(1, 1, UIDraw.border);
		headerLine.scale.set(w - 2, 1);
		headerLine.updateHitbox();
		headerLine.cameras = cameras;
		add(headerLine);

		titleText = new FlxText(panelX + 12, 0, w - 24, _headerTitle, 8);
		titleText.color = UIDraw.text2;
		titleText.y = panelY + (HEADER_HEIGHT - titleText.height) * 0.5 + 1;
		titleText.cameras = cameras;
		add(titleText);

		bodyText = new FlxText(panelX + 16, panelY + HEADER_HEIGHT + 14, w - 32, _title, 12);
		bodyText.color = UIDraw.text;
		bodyText.alignment = CENTER;
		bodyText.cameras = cameras;
		add(bodyText);

		if(onCreate != null)
			onCreate(this);
		super.create();
	}

	var _blockInput:Float = 0.1;
	override function update(elapsed:Float)
	{
		if(FlxG.mouse.justPressed || FlxG.mouse.justPressedRight || FlxG.mouse.justPressedMiddle) FlxG.sound.play(Paths.sound('chartingSounds/ClickDown'));
		if(FlxG.mouse.justReleased || FlxG.mouse.justReleasedRight || FlxG.mouse.justReleasedMiddle) FlxG.sound.play(Paths.sound('chartingSounds/ClickUp'));
		if(FlxG.keys.justPressed.ANY) FlxG.sound.play(Paths.sound('chartingSounds/keyboard${FlxG.random.int(1,3)}'));
		super.update(elapsed);

		_blockInput = Math.max(0, _blockInput - elapsed);
		if(_blockInput <= 0 && FlxG.keys.justPressed.ESCAPE)
		{
			close();
			return;
		}

		if(onUpdate != null)
			onUpdate(this, elapsed);
	}

	override function destroy()
	{
		if(promptCam != null)
		{
			FlxG.cameras.remove(promptCam, true);
			promptCam = null;
		}
		FlxTween.num(blurShader.strength.value[0], 0, 0.1, {ease: FlxEase.cubeOut, onComplete: function(tweener:FlxTween)
		{
			for(cam in FlxG.cameras.list)
			{
				if(cam.filters != null)
				{
					cam.filters = [for (f in cam.filters) if (!(f is ShaderFilter && cast(f, ShaderFilter).shader is BlurShader)) f];
					if (cam.filters.length == 0) cam.filters = null;
				}
			}
		}}, function(v:Float)
		{
			blurShader.strength.value = [v];
		});
		for (member in members) FlxDestroyUtil.destroy(member);
		super.destroy();
	}

	override public function close(){
		if(onClose != null) onClose(this);
		super.close();
	}
}