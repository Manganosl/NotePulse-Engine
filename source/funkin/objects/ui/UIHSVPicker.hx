package funkin.objects.ui;

import openfl.display.BitmapData;
import flixel.util.FlxSpriteUtil;

class UIHSVPicker extends FlxSpriteGroup
{
	public var bg:UIRect;
	public var preview:UIRect;
	public var headerHeight(default, null):Int = 20;

	var inner:UIRect;
	var hexText:FlxText;
	var chevron:FlxSprite;

	var panelBorder:UIRect;
	var panelBG:UIRect;

	var svSquare:FlxSprite;
	var svRing:UIRect;
	var hueBar:FlxSprite;
	var hueRing:UIRect;

	var svCursor:FlxSprite;
	var hueCursor:FlxSprite;

	var hexLabel:FlxText;
	var hexField:UIInputText;
	var rgbLabels:Array<FlxText> = [];
	var rgbFields:Array<UIInputText> = [];
	var inputs:Array<UIInputText> = [];

	var curR:Int = 0;
	var curG:Int = 0;
	var curB:Int = 0;
	var _notifying:Bool = false;

	var _panel:Array<FlxSprite> = [];

	var dragSV:Bool = false;
	var dragHue:Bool = false;

	public var isOpen:Bool = false;

	public var hue:Float = 0;
	public var sat:Float = 1;
	public var val:Float = 1;

	public var value:Array<Int> = [255, 255, 255];
	public var onChange:Void->Void;

	var svSize:Int = 120;
	var hueHeight:Int = 14;
	var panelGap:Int = 3;
	var panelPadding:Int = 6;

	private var isPointer:Bool = false;

	public function new(x:Float, y:Float, ?width:Int = 100)
	{
		super(x, y);

		bg = new UIRect(width, headerHeight, UIDraw.radius);
		bg.color = UIDraw.border;
		add(bg);

		inner = new UIRect(width - 2, headerHeight - 2, UIDraw.radius - 1);
		inner.setPosition(1, 1);
		inner.color = UIDraw.inputBg;
		add(inner);

		preview = new UIRect(22, headerHeight - 8, 3);
		preview.setPosition(4, 4);
		add(preview);

		hexText = new FlxText(32, 0, Math.max(1, width - 36), '#FFFFFF', 8);
		hexText.color = UIDraw.text;
		hexText.y = (headerHeight - hexText.height) / 2;
		add(hexText);

		chevron = UIDraw.glyph(new FlxSprite(width - 1, 0), 'chevron', headerHeight);
		add(chevron);

		createPanel(width);

		generateHueBar();
		updateSVSquare();
		updateColor();
	}

	function createPanel(headerWidth:Int)
	{
		var panelW:Int = svSize + panelPadding * 2;
		var panelY:Int = headerHeight + panelGap;

		var svX:Int = panelPadding;
		var svY:Int = panelY + panelPadding;
		var hueY:Int = svY + svSize + panelPadding;
		var rowY:Int = hueY + hueHeight + panelPadding + 2;

		hexLabel = new FlxText(svX, 0, 30, 'HEX', 8);
		hexLabel.color = UIDraw.text2;

		hexField = new UIInputText(svX + 30, rowY, svSize + 2 - 30 - 2);
		hexField.filterMode = ONLY_HEXADECIMAL;
		hexField.onChange = function(old:String, curString:String)
		{
			if (curString.length != 6)
				return;

			var color:Null<FlxColor> = FlxColor.fromString('#' + curString);
			if (color == null)
				return;

			applyRGB(color.red, color.green, color.blue, 0);
		};
		hexField.unfocus = function()
		{
			hexField.text = hexString();
		};
		hexLabel.y = rowY + (hexField.bg.height - hexLabel.height) / 2;
		inputs = [hexField];

		var rgbY:Int = Std.int(rowY + hexField.bg.height + 4);
		var names:Array<String> = ['R', 'G', 'B'];
		for (i in 0...3)
		{
			var label:FlxText = new FlxText(svX + i * 40, 0, 10, names[i], 8);
			label.color = UIDraw.text2;

			var field:UIInputText = new UIInputText(svX + i * 40 + 10, rgbY, 26);
			field.filterMode = ONLY_NUMERIC;
			field.onChange = function(old:String, curString:String)
			{
				var parsed = Std.parseInt(curString);
				if (parsed == null)
					return;

				var channels:Array<Int> = [curR, curG, curB];
				channels[i] = Std.int(FlxMath.bound(parsed, 0, 255));
				applyRGB(channels[0], channels[1], channels[2], i + 1);
			};
			field.unfocus = function()
			{
				field.text = Std.string([curR, curG, curB][i]);
			};
			label.y = rgbY + (field.bg.height - label.height) / 2;

			rgbLabels.push(label);
			rgbFields.push(field);
			inputs.push(field);
		}

		for (input in inputs)
			input.ignoreOverlay = true;

		var panelH:Int = Std.int(rgbY + hexField.bg.height + panelPadding - panelY);

		panelBorder = new UIRect(panelW, panelH, UIDraw.radius);
		panelBorder.setPosition(0, panelY);
		panelBorder.color = UIDraw.border2;

		panelBG = new UIRect(panelW - 2, panelH - 2, UIDraw.radius - 1);
		panelBG.setPosition(1, panelY + 1);
		panelBG.color = UIDraw.panel;

		svSquare = new FlxSprite(svX, svY);
		svRing = new UIRect(svSize + 2, svSize + 2, 3, 1);
		svRing.setPosition(svX - 1, svY - 1);
		svRing.color = UIDraw.border2;

		hueBar = new FlxSprite(svX, hueY);
		hueRing = new UIRect(svSize + 2, hueHeight + 2, 3, 1);
		hueRing.setPosition(svX - 1, hueY - 1);
		hueRing.color = UIDraw.border2;

		svCursor = new FlxSprite();
		svCursor.makeGraphic(14, 14, FlxColor.TRANSPARENT);
		FlxSpriteUtil.drawCircle(svCursor, 7, 7, 5, FlxColor.TRANSPARENT, {thickness: 3, color: 0xFF14161C});
		FlxSpriteUtil.drawCircle(svCursor, 7, 7, 5, FlxColor.TRANSPARENT, {thickness: 1.5, color: FlxColor.WHITE});

		hueCursor = new FlxSprite();
		hueCursor.makeGraphic(4, hueHeight + 6, FlxColor.TRANSPARENT);
		FlxSpriteUtil.drawRect(hueCursor, 0, 0, 4, hueHeight + 6, 0xFF14161C);
		FlxSpriteUtil.drawRect(hueCursor, 1, 1, 2, hueHeight + 4, FlxColor.WHITE);

		_panel = [panelBorder, panelBG, svSquare, svRing, hueBar, hueRing, hexLabel, hexField];
		for (i in 0...3)
		{
			_panel.push(rgbLabels[i]);
			_panel.push(rgbFields[i]);
		}
		_panel.push(svCursor);
		_panel.push(hueCursor);
		for (member in _panel)
		{
			add(member);
			member.visible = false;
		}
		for (input in inputs)
			input.active = false;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var overHeader:Bool = UIDraw.overlaps(bg, camera) || UIDraw.overlaps(chevron, camera);
		if (overHeader)
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.POINTER;
		}
		else if (isPointer)
		{
			isPointer = false;
			Mouse.cursor = MouseCursor.DEFAULT;
		}
		bg.color = isOpen ? UIDraw.accent : (overHeader ? UIDraw.border2 : UIDraw.border);

		if (FlxG.mouse.justPressed && overHeader)
		{
			chevron.animation.play('pressed', true);
			toggleMenu();
		}
		else if (FlxG.mouse.released && chevron.animation.curAnim != null && chevron.animation.curAnim.name != 'normal')
			chevron.animation.play('normal', true);

		if (!isOpen)
			return;

		UIDraw.setOverlay(this, panelBG);

		if (FlxG.mouse.justPressed && !overHeader && !UIDraw.overlaps(panelBG, camera, true))
		{
			closeMenu();
			return;
		}

		var mouse = FlxG.mouse.getPositionInCameraView(camera);

		if (FlxG.mouse.justPressed)
		{
			if (UIDraw.overlaps(svSquare, camera, true))
				dragSV = true;

			if (UIDraw.overlaps(hueBar, camera, true))
				dragHue = true;
		}

		if (FlxG.mouse.justReleased)
		{
			dragSV = false;
			dragHue = false;
		}

		if (dragHue)
		{
			var lx = mouse.x - hueBar.x;
			hue = FlxMath.bound(lx / hueBar.width, 0, 1);

			updateSVSquare();
			updateColor();
			updateCursors();
		}

		if (dragSV)
		{
			var lx = mouse.x - svSquare.x;
			var ly = mouse.y - svSquare.y;

			sat = FlxMath.bound(lx / svSquare.width, 0, 1);
			val = 1 - FlxMath.bound(ly / svSquare.height, 0, 1);

			updateColor();
			updateCursors();
		}
	}

	override function draw()
	{
		if (isOpen)
			clipRect = null;

		super.draw();
	}

	override function destroy()
	{
		UIDraw.releaseOverlay(this, true);
		if (isPointer)
		{
			isPointer = false;
			Mouse.cursor = MouseCursor.DEFAULT;
		}
		super.destroy();
	}

	function setPanelVisible(v:Bool)
	{
		for (member in _panel)
			member.visible = v;

		for (input in inputs)
			input.active = v;
	}

	function toggleMenu()
	{
		if (isOpen)
			closeMenu();
		else
			openMenu();
	}

	function openMenu()
	{
		isOpen = true;
		setPanelVisible(true);
		UIDraw.setOverlay(this, panelBG);
		updateCursors();
	}

	function closeMenu()
	{
		isOpen = false;
		setPanelVisible(false);
		dragSV = dragHue = false;

		if (inputs.indexOf(UIInputText.focusOn) != -1)
			UIInputText.focusOn = null;

		UIDraw.releaseOverlay(this);
	}

	public function hexString():String
	{
		return FlxColor.fromRGB(curR, curG, curB).toHexString(false, false);
	}

	function updateColor()
	{
		var rgb = CoolUtil.hsvToRgb(hue, sat, val);
		setValue(rgb.r, rgb.g, rgb.b, -1, true);
	}

	function applyRGB(r:Int, g:Int, b:Int, keep:Int, notify:Bool = true)
	{
		var color:FlxColor = FlxColor.fromRGB(r, g, b);
		if (color.saturation > 0 && color.brightness > 0)
			hue = color.hue / 360;
		sat = color.saturation;
		val = color.brightness;

		updateSVSquare();
		setValue(r, g, b, keep, notify);
		updateCursors();
	}

	function setValue(r:Int, g:Int, b:Int, keep:Int, notify:Bool)
	{
		curR = r;
		curG = g;
		curB = b;
		value = [r, g, b];

		var color:FlxColor = FlxColor.fromRGB(r, g, b);
		preview.color = color;
		hexText.text = '#' + color.toHexString(false, false);

		if (keep != 0)
			hexField.text = color.toHexString(false, false);

		var channels:Array<Int> = [r, g, b];
		for (i in 0...3)
		{
			if (keep != i + 1)
				rgbFields[i].text = Std.string(channels[i]);
		}

		if (notify)
		{
			_notifying = true;
			if (onChange != null)
				onChange();
			_notifying = false;
		}
	}

	function updateCursors()
	{
		svCursor.x = svSquare.x + sat * svSquare.width - svCursor.width / 2;
		svCursor.y = svSquare.y + (1 - val) * svSquare.height - svCursor.height / 2;

		hueCursor.x = hueBar.x + hue * hueBar.width - hueCursor.width / 2;
		hueCursor.y = hueBar.y - 3;
	}

	function generateHueBar()
	{
		var bmp = new BitmapData(svSize, hueHeight, false);

		for (x in 0...svSize)
		{
			var h = x / svSize;
			var rgb = CoolUtil.hsvToRgb(h, 1, 1);
			var c = FlxColor.fromRGB(rgb.r, rgb.g, rgb.b);

			for (y in 0...hueHeight)
				bmp.setPixel(x, y, c);
		}

		hueBar.pixels = bmp;
		hueBar.dirty = true;
	}

	function updateSVSquare()
	{
		var bmp = new BitmapData(svSize, svSize, false);

		for (x in 0...svSize)
		{
			for (y in 0...svSize)
			{
				var s = x / svSize;
				var v = 1 - (y / svSize);

				var rgb = CoolUtil.hsvToRgb(hue, s, v);
				bmp.setPixel(x, y, FlxColor.fromRGB(rgb.r, rgb.g, rgb.b));
			}
		}

		svSquare.pixels = bmp;
		svSquare.dirty = true;
	}

	public function setColorFromHex(hex:String):Void
	{
		if (_notifying)
			return;

		var color:Null<FlxColor> = FlxColor.fromString('#' + hex);
		if (color == null || (color.red == curR && color.green == curG && color.blue == curB))
			return;

		applyRGB(color.red, color.green, color.blue, -1);
	}
}
