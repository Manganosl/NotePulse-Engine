package funkin.objects.ui;

import funkin.objects.ui.UIBox.UIStyleData;

class UIButton extends FlxSpriteGroup
{
	public static final CLICK_EVENT = 'button_click';

	public var name:String;
	public var label(default, set):String;
	public var bg:UIRect;
	public var text:FlxText;

	public var onChangeState:String->Void;
	public var onClick:Void->Void;

	public var clickStyle:UIStyleData = {
		bgColor: 0xFF6D28D9,
		textColor: 0xFFF1F1F5,
		bgAlpha: 1
	};
	public var hoverStyle:UIStyleData = {
		bgColor: 0xFF3A3F4F,
		textColor: 0xFFFFFFFF,
		bgAlpha: 1
	};
	public var normalStyle:UIStyleData = {
		bgColor: 0xFF2A2E39,
		textColor: 0xFFD6D8E2,
		bgAlpha: 1
	};

	public var border:UIRect;

	public var normalBorderColor:FlxColor = 0xFF3C3F4D;
	public var hoverBorderColor:FlxColor = 0xFFA855F7;
	public var disabledAlpha:Float = 0.4;
	public var disabled(default, set):Bool = false;

	public function new(x:Float = 0, y:Float = 0, label:String = '', ?onClick:Void->Void = null, ?wid:Int = 80, ?hei:Int = 20)
	{
		super(x, y);
		bg = new UIRect(wid, hei, 6);
		add(bg);
		bg.color = 0xFF2A2E39;
		border = new UIRect(wid, hei, 6, 1);
		border.color = normalBorderColor;
		add(border);

		text = new FlxText(0, 0, 1, '');
		text.alignment = CENTER;
		add(text);
		resize(wid, hei);
		this.label = label;

		this.onClick = onClick;
		forceCheckNext = true;
	}

	public var isClicked:Bool = false;
	public var forceCheckNext:Bool = false;
	public var broadcastButtonEvent:Bool = true;

	var _firstFrame:Bool = true;
	private var isPointer:Bool = false;

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (_firstFrame)
		{
			bg.color = normalStyle.bgColor;
			bg.alpha = normalStyle.bgAlpha;
			text.color = normalStyle.textColor;
			_firstFrame = false;
		}

		if (disabled)
			return;

		if (isClicked && FlxG.mouse.released)
		{
			forceCheckNext = true;
			isClicked = false;
		}

		if (forceCheckNext || FlxG.mouse.justMoved || FlxG.mouse.justPressed)
		{
			var overlapped:Bool = (UIDraw.overlaps(bg, camera));

			forceCheckNext = false;

			if (!isClicked)
			{
				var style:UIStyleData = (overlapped) ? hoverStyle : normalStyle;
				bg.color = style.bgColor;
				bg.alpha = style.bgAlpha;
				text.color = style.textColor;
				border.color = overlapped ? hoverBorderColor : normalBorderColor;
				text.y = bg.y + bg.height / 2 - text.height / 2;
			}

			if (overlapped)
			{
				Mouse.cursor = MouseCursor.POINTER;
				isPointer = true;
				if (FlxG.mouse.justPressed)
				{
					isClicked = true;
					bg.color = clickStyle.bgColor;
					bg.alpha = clickStyle.bgAlpha;
					text.color = clickStyle.textColor;
					border.color = normalBorderColor;
					text.y = bg.y + bg.height / 2 - text.height / 2 + 1;
					if (onClick != null)
						onClick();
					if (broadcastButtonEvent)
						UIEventHandler.event(CLICK_EVENT, this);
				}
			}
			else if (isPointer)
			{
				Mouse.cursor = MouseCursor.DEFAULT;
				isPointer = false;
			}
		}
	}

	public function resize(width:Int, height:Int)
	{
		bg.setGraphicSize(width, height);
		bg.updateHitbox();
		border.setGraphicSize(width, height);
		border.updateHitbox();
		text.fieldWidth = width;
		text.x = bg.x;
		text.y = bg.y + height / 2 - text.height / 2;
	}

	function set_disabled(v:Bool)
	{
		if (disabled == v)
			return v;
		disabled = v;
		isClicked = false;
		bg.color = normalStyle.bgColor;
		border.color = normalBorderColor;
		bg.alpha = v ? normalStyle.bgAlpha * disabledAlpha : normalStyle.bgAlpha;
		text.color = normalStyle.textColor;
		text.alpha = v ? disabledAlpha : 1;
		border.alpha = v ? disabledAlpha : 1;
		text.y = bg.y + bg.height / 2 - text.height / 2;
		forceCheckNext = true;
		if (isPointer)
		{
			Mouse.cursor = MouseCursor.DEFAULT;
			isPointer = false;
		}
		return v;
	}

	function set_label(v:String)
	{
		if (text != null && text.exists)
			text.text = v;
		return (label = v);
	}
}
