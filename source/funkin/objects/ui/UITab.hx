package funkin.objects.ui;

import flixel.util.FlxDestroyUtil;
import flixel.math.FlxPoint;

class UITab extends UIRect
{
	public var name(default, set):String;
	public var text:FlxText;
	public var menu:FlxSpriteGroup = new FlxSpriteGroup();
	public var scrollY:Float = 0;
	public var scrollTarget:Float = 0;
	public var slide:Float = 0;

	public function new(name:String)
	{
		super(1, 1, 5, 0, 2);
		color = 0xFF3A3F4F;
		alpha = 0;

		@:bypassAccessor this.name = name;
		text = new FlxText(0, 0, 100, name);
		text.alignment = CENTER;
	}

	override function draw()
	{
		super.draw();

		if (visible && text != null && text.exists && text.visible)
		{
			text.x = x;
			text.y = y + height / 2 - text.height / 2;
			if (clipRect != null)
				text.clipRect = flixel.math.FlxRect.get(clipRect.x, clipRect.y - (text.y - y), clipRect.width, clipRect.height);
			else if (text.clipRect != null)
				text.clipRect = null;
			text.draw();
		}
	}

	override function destroy()
	{
		text = FlxDestroyUtil.destroy(text);
		menu = FlxDestroyUtil.destroy(menu);
		super.destroy();
	}

	public function updateMenu(parent:UIBox, elapsed:Float)
	{
		if (menu != null && menu.exists && menu.active)
		{
			menu.scrollFactor.set(parent.scrollFactor.x, parent.scrollFactor.y);
			menu.update(elapsed);
		}
	}

	public function drawMenu(parent:UIBox)
	{
		if (menu != null && menu.exists && menu.visible)
		{
			menu.x = parent.x;
			menu.y = parent.y + parent.tabHeight;
			parent.applyMenuClip(this);
			menu.draw();
		}
	}

	public function resize(width:Int, height:Int)
	{
		setGraphicSize(width, height);
		updateHitbox();
		text.fieldWidth = width;
	}

	function set_name(v:String)
	{
		text.text = v;
		return (name = v);
	}

	override function set_cameras(v:Array<FlxCamera>)
	{
		text.cameras = v;
		menu.cameras = v;
		return super.set_cameras(v);
	}

	override function set_camera(v:FlxCamera)
	{
		text.camera = v;
		menu.camera = v;
		return super.set_camera(v);
	}
}
