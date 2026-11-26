package funkin.objects.ui;

class UIRect extends FlxSprite
{
	public var radius(default, set):Int;
	public var ring(default, set):Int;
	public var inset(default, set):Int;

	var _w:Int = 0;
	var _h:Int = 0;

	public function new(w:Int = 1, h:Int = 1, radius:Int = 6, ring:Int = 0, inset:Int = 0)
	{
		super();
		@:bypassAccessor this.radius = radius;
		@:bypassAccessor this.ring = ring;
		@:bypassAccessor this.inset = inset;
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
		loadGraphic(UIDraw.rect(w, h, radius, ring, inset));
		updateHitbox();
	}

	override function setGraphicSize(width:Float = 0, height:Float = 0):Void
	{
		var newW:Int = (width > 0 && width < 16384) ? Math.round(width) : _w;
		var newH:Int = (height > 0 && height < 16384) ? Math.round(height) : _h;
		resizeRect(newW, newH);
	}

	function set_radius(v:Int):Int
	{
		radius = v;
		resizeRect(_w, _h, true);
		return v;
	}

	function set_ring(v:Int):Int
	{
		ring = v;
		resizeRect(_w, _h, true);
		return v;
	}

	function set_inset(v:Int):Int
	{
		inset = v;
		resizeRect(_w, _h, true);
		return v;
	}
}
