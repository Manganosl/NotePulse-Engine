package funkin.objects.ui;

import flixel.util.FlxSpriteUtil;

class UIBar extends FlxSpriteGroup
{
	public static final CHANGE_EVENT = "slider_change";

	public var bar:FlxSprite;
	public var barFilled:FlxSprite;
	public var minText:FlxText;
	public var maxText:FlxText;
	public var valueText:FlxText;
	public var handle:FlxSprite;
	public var label(get, set):String;
	public var labelText:FlxText;

	public var value(default, set):Float = 0;
	public var onDragStart:Float->Void;
	public var onDrag:Float->Void;
	public var onDragEnd:Float->Void;
	public var min(default, set):Float = -999;
	public var max(default, set):Float = 999;
	public var decimals(default, set):Int = 2;

	public function new(x:Float = 0, y:Float = 0, callback:Float->Void, def:Float = 0, min:Float = -999, max:Float = 999, wid:Float = 200,
			mainColor:FlxColor = 0xFF36383A, handleColor:FlxColor = 0xFFBBBBBB)
	{
		super(x, y);
		this.onDrag = callback;

		bar = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		bar.scale.set(wid, 6);
		bar.updateHitbox();
		bar.color = mainColor;
		add(bar);

		barFilled = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		barFilled.scale.set(0, 6);
		barFilled.updateHitbox();
		barFilled.color = UIDraw.accentDark;
		add(barFilled);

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
		valueText.color = handleColor;
		add(valueText);
		labelText = new FlxText(0, 0, wid, '', 8);
		labelText.alignment = CENTER;
		add(labelText);

		handle = new FlxSprite().makeGraphic(20, 20, FlxColor.TRANSPARENT);
		FlxSpriteUtil.drawRoundRect(handle, 4, 2, 12, 16, 2, 2, 0xFF222426);
		FlxSpriteUtil.drawRoundRect(handle, 5, 3, 10, 14, 1, 1, 0xFF3E4142);
		handle.updateHitbox();
		add(handle);

		this.min = min;
		this.max = max;
		this.value = def;
		_updatePositions();
		handle.y = bar.y + bar.height / 2 - handle.height / 2;
		forceNextUpdate = true;
	}

	public var movingHandle:Bool = false;
	public var forceNextUpdate:Bool = false;
	public var broadcastSliderEvent:Bool = true;

	private var isPointer:Bool = false;

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (UIDraw.mouseOverlaps(handle, camera))
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.RESIZE_WE;
		}
		else if (UIDraw.mouseOverlaps(bar, camera))
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.POINTER;
		}
		else if (isPointer)
		{
			isPointer = false;
			Mouse.cursor = MouseCursor.DEFAULT;
		}

		if (FlxG.mouse.justMoved || FlxG.mouse.justPressed || forceNextUpdate)
		{
			forceNextUpdate = false;
			if (FlxG.mouse.justPressed && (UIDraw.mouseOverlaps(bar, camera) || UIDraw.mouseOverlaps(handle, camera)))
			{
				if (this.onDragStart != null)
					this.onDragStart(value);
				movingHandle = true;
			}

			if (movingHandle)
			{
				var point:FlxPoint = getScreenPosition(null, camera);
				var lastValue:Float = FlxMath.roundDecimal(value, decimals);
				value = Math.max(min, Math.min(max, FlxMath.remapToRange(FlxG.mouse.getPositionInCameraView(camera).x, bar.x, bar.x + bar.width, min, max)));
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
			movingHandle = false; // In case it lags just that frame, rare but can happen
	}

	function _updatePositions()
	{
		minText.x = bar.x - minText.width / 2;
		maxText.x = bar.x + bar.width - maxText.width / 2;
		valueText.x = bar.x + bar.width / 2 - valueText.width / 2;

		labelText.x = bar.x + bar.width / 2 - labelText.width / 2;
		if (label.length > 0)
			bar.y = labelText.y + 24;

		barFilled.y = bar.y;

		minText.y = maxText.y = valueText.y = bar.y + 12;

		_updateHandleX();
	}

	function _updateHandleX()
	{
		var percent = FlxMath.remapToRange(FlxMath.roundDecimal(value, decimals), min, max, 0, 1);
		handle.x = bar.x - handle.width / 2 + (percent * bar.width);
		barFilled.x = bar.x;
		barFilled.scale.x = percent * bar.width;
		barFilled.updateHitbox();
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
		_updateHandleX();
		return min;
	}

	function set_max(v:Float)
	{
		if (v < min)
			min = v;
		max = v;
		maxText.text = Std.string(FlxMath.roundDecimal(max, decimals));
		_updateHandleX();
		return max;
	}

	public function set_value(v:Float)
	{
		value = Math.max(min, Math.min(max, v));
		valueText.text = Std.string(FlxMath.roundDecimal(value, decimals));
		_updateHandleX();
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
