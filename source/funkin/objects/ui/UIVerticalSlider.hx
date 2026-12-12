package funkin.objects.ui;

class UIVerticalSlider extends FlxSpriteGroup
{
	public static final CHANGE_EVENT = "slider_change";

	public var bar:UIRect;
	public var barBorder:UIRect;
	public var handleBorder:UIRect;
	public var minText:FlxText;
	public var maxText:FlxText;
	public var valueText:FlxText;
	public var handle:UIRect;

	public var hoverHandleColor:FlxColor = 0xFF434647;

	var _handleColor:FlxColor;

	public var label(get, set):String;
	public var labelText:FlxText;

	public var value(default, set):Float = 0;
	public var onDragStart:Float->Void;
	public var onDrag:Float->Void;
	public var onDragEnd:Float->Void;
	public var min(default, set):Float = -999;
	public var max(default, set):Float = 999;
	public var decimals(default, set):Int = 2;

	public function new(x:Float = 0, y:Float = 0, callback:Float->Void, def:Float = 0, min:Float = -999, max:Float = 999, height:Float = 200,
			mainColor:FlxColor = 0xFF36383A, handleColor:FlxColor = 0xFF3E4142)
	{
		super(x, y);
		this.onDrag = callback;
		_handleColor = handleColor;

		bar = new UIRect(20, Std.int(height), 0, UIDraw.SHADE_INSET);
		bar.color = mainColor;
		add(bar);

		barBorder = new UIRect(20, Std.int(height), 1);
		barBorder.color = UIDraw.border;
		add(barBorder);

		// Labels
		minText = new FlxText(0, 0, 80, '', 8);
		minText.alignment = CENTER;
		minText.color = UIDraw.text2;
		add(minText);

		maxText = new FlxText(0, 0, 80, '', 8);
		maxText.alignment = CENTER;
		maxText.color = UIDraw.text2;
		add(maxText);

		valueText = new FlxText(0, 0, 80, '', 8);
		valueText.alignment = CENTER;
		valueText.color = UIDraw.text;
		add(valueText);

		labelText = new FlxText(0, 0, 100, '', 8);
		labelText.alignment = CENTER;
		labelText.color = UIDraw.text2;
		add(labelText);

		handleBorder = new UIRect(22, 10);
		handleBorder.color = UIDraw.border;
		add(handleBorder);

		handle = new UIRect(20, 8, 0, UIDraw.SHADE_GRADIENT);
		handle.color = handleColor;
		add(handle);

		this.min = min;
		this.max = max;
		this.value = def;
		_updatePositions();
		forceNextUpdate = true;
	}

	public var movingHandle:Bool = false;
	public var forceNextUpdate:Bool = false;
	public var broadcastSliderEvent:Bool = true;

	private var isPointer:Bool = false;

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var overHandle:Bool = UIDraw.overlaps(handle, camera);
		var overBar:Bool = overHandle || UIDraw.overlaps(bar, camera);
		if (overHandle)
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.RESIZE_NS;
		}
		else if (overBar)
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.POINTER;
		}
		else if (isPointer)
		{
			isPointer = false;
			Mouse.cursor = MouseCursor.DEFAULT;
		}

		var active:Bool = overBar || movingHandle;
		handle.color = active ? hoverHandleColor : _handleColor;
		handleBorder.color = active ? UIDraw.accent : UIDraw.border;

		if (FlxG.mouse.justMoved || FlxG.mouse.justPressed || forceNextUpdate)
		{
			forceNextUpdate = false;
			if (FlxG.mouse.justPressed && overBar)
			{
				if (this.onDragStart != null)
					this.onDragStart(value);
				movingHandle = true;
			}

			if (movingHandle)
			{
				var lastValue:Float = FlxMath.roundDecimal(value, decimals);
				value = Math.max(min, Math.min(max, FlxMath.remapToRange(FlxG.mouse.getPositionInCameraView(camera).y, bar.y, bar.y + bar.height, min, max)));
				if (this.onDrag != null && lastValue != value)
				{
					this.onDrag(FlxMath.roundDecimal(value, decimals));
					if (broadcastSliderEvent)
						UIEventHandler.event(CHANGE_EVENT, this);
				}
			}
		}

		if (FlxG.mouse.justReleased && movingHandle && this.onDragEnd != null)
		{
			movingHandle = false;
			this.onDragEnd(value);
		}
		if (movingHandle && FlxG.mouse.released)
			movingHandle = false;
	}

	function _updatePositions()
	{
		minText.x = bar.x + bar.width / 2 - minText.width / 2;
		maxText.x = bar.x + bar.width / 2 - maxText.width / 2;
		valueText.x = bar.x + bar.width + 4;

		labelText.x = bar.x + bar.width / 2 - labelText.width / 2;
		if (label.length > 0)
			bar.y = labelText.y + 24;

		minText.y = bar.y + bar.height - minText.height / 2;
		maxText.y = bar.y - maxText.height / 2;

		_updateHandleY();
	}

	function _updateHandleY()
	{
		var travel:Float = Math.max(0, bar.height - handle.height);
		var t:Float = (max == min) ? 0 : (FlxMath.roundDecimal(value, decimals) - min) / (max - min);
		t = Math.max(0, Math.min(1, t));

		handle.y = bar.y + travel * t;
		handle.x = bar.x + bar.width / 2 - handle.width / 2;
		valueText.y = handle.y + handle.height / 2 - valueText.height / 2;
		handleBorder.x = handle.x - 1;
		handleBorder.y = handle.y - 1;
		barBorder.x = bar.x;
		barBorder.y = bar.y;
	}

	function set_decimals(v:Int)
	{
		decimals = v;
		minText.text = Std.string(FlxMath.roundDecimal(min, decimals));
		maxText.text = Std.string(FlxMath.roundDecimal(max, decimals));
		valueText.text = Std.string(FlxMath.roundDecimal(value, decimals));
		if (this.onDrag != null)
			this.onDrag(FlxMath.roundDecimal(value, decimals));
		_updatePositions();
		return decimals;
	}

	function set_min(v:Float)
	{
		if (v > max)
			max = v;
		min = v;
		minText.text = Std.string(FlxMath.roundDecimal(min, decimals));
		_updateHandleY();
		return min;
	}

	function set_max(v:Float)
	{
		if (v < min)
			min = v;
		max = v;
		maxText.text = Std.string(FlxMath.roundDecimal(max, decimals));
		_updateHandleY();
		return max;
	}

	function set_value(v:Float)
	{
		value = Math.max(min, Math.min(max, v));
		valueText.text = Std.string(FlxMath.roundDecimal(value, decimals));
		_updateHandleY();
		return value;
	}

	function set_label(v:String)
	{
		labelText.text = v;
		_updatePositions();
		return labelText.text;
	}

	function get_label()
		return labelText.text;
}
