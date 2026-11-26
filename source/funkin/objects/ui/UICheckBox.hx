package funkin.objects.ui;

class UICheckBox extends FlxSpriteGroup
{
	public static final CLICK_EVENT = 'checkbox_click';

	public var name:String;
	public var box:UIRect;
	public var boxBorder:UIRect;
	public var tick:FlxSprite;
	public var text:FlxText;
	public var label(get, set):String;

	public var checked(default, set):Bool = false;
	public var onClick:Void->Void = null;

	public function new(x:Float, y:Float, label:String, ?textWid:Int = 100, ?callback:Void->Void)
	{
		super(x, y);

		box = new UIRect(16, 16, 5);
		add(box);

		boxBorder = new UIRect(16, 16, 5, 1);
		add(boxBorder);

		tick = UIDraw.glyph(new FlxSprite(), 'check', 16);
		add(tick);

		boxGraphic();

		text = new FlxText(box.width + 6, 0, textWid, label);
		text.y += box.height / 2 - text.height / 2;
		text.color = UIDraw.text2;
		add(text);

		this.onClick = callback;
	}

	public function boxGraphic()
	{
		var hover:Bool = isPointer;
		box.color = checked ? UIDraw.accentDark : (hover ? UIDraw.panel3 : UIDraw.inputBg);
		boxBorder.color = checked ? UIDraw.accent : (hover ? UIDraw.accent : UIDraw.border2);
		tick.visible = checked;
		if (text != null)
			text.color = hover ? UIDraw.text : UIDraw.text2;
	}

	public var broadcastCheckBoxEvent:Bool = true;

	private var isPointer:Bool = false;

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var screenPos:FlxPoint = getScreenPosition(null, camera);
		var mousePos:FlxPoint = FlxG.mouse.getPositionInCameraView(camera);
		var hitWidth:Float = box.width + 6 + Math.min(text.textField.textWidth + 6, text.width);
		var over:Bool = (mousePos.x >= screenPos.x && mousePos.x < screenPos.x + hitWidth)
			&& (mousePos.y >= screenPos.y && mousePos.y < screenPos.y + height);
		if (over && box.clipRect != null)
			over = UIDraw.overlaps(box, camera) || UIDraw.overlaps(text, camera);

		if (over != isPointer)
		{
			isPointer = over;
			Mouse.cursor = over ? MouseCursor.POINTER : MouseCursor.DEFAULT;
			boxGraphic();
		}

		if (over && FlxG.mouse.justPressed)
		{
			checked = !checked;
			if (onClick != null)
				onClick();
			if (broadcastCheckBoxEvent)
				UIEventHandler.event(CLICK_EVENT, this);
		}
	}

	function set_checked(v:Any)
	{
		var v:Bool = (v != null && v != false);
		checked = v;
		boxGraphic();
		return v;
	}

	function get_label():String
	{
		return text.text;
	}

	function set_label(v:String):String
	{
		return (text.text = v);
	}
}
