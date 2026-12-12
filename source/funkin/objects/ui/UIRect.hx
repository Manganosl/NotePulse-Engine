package funkin.objects.ui;

class UIRect extends FlxSprite
{
	public var ring(default, set):Int;
	public var shade(default, set):Int;

	var _w:Int = 0;
	var _h:Int = 0;

	public function new(w:Int = 1, h:Int = 1, ring:Int = 0, shade:Int = 0)
	{
		super();
		@:bypassAccessor this.ring = ring;
		@:bypassAccessor this.shade = shade;
		active = false;
		moves = false;
		resizeRect(w, h);
	}

	public function resizeRect(w:Int, h:Int, force:Bool = false):Void
	{
		w = Std.int(Math.max(1, w));
		h = Std.int(Math.max(1, h));
		scale.set(1, 1);
		if (!force && w == _w && h == _h && graphic != null)
		{
			updateHitbox();
			return;
		}

		_w = w;
		_h = h;
		loadGraphic(UIDraw.rect(w, h, ring, shade));
		updateHitbox();
	}

	override function setGraphicSize(width:Float = 0, height:Float = 0):Void
	{
		var newW:Int = (width > 0 && width < 16384) ? Math.round(width) : _w;
		var newH:Int = (height > 0 && height < 16384) ? Math.round(height) : _h;
		resizeRect(newW, newH);
	}

	function set_ring(v:Int):Int
	{
		ring = v;
		resizeRect(_w, _h, true);
		return v;
	}

	function set_shade(v:Int):Int
	{
		if (shade == v)
			return v;
		shade = v;
		resizeRect(_w, _h, true);
		return v;
	}
}
