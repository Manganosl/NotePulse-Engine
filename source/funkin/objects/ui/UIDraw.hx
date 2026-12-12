package funkin.objects.ui;

import flixel.FlxBasic;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;

class UIDraw
{
	public static inline final SHADE_NONE:Int = 0;
	public static inline final SHADE_GRADIENT:Int = 1;
	public static inline final SHADE_INSET:Int = 2;

	public static var panel:FlxColor = 0xFF2C2F30;
	public static var panel2:FlxColor = 0xFF3E4142;
	public static var panel3:FlxColor = 0xFF434647;
	public static var panelDown:FlxColor = 0xFF393C3C;
	public static var panelSolid:FlxColor = 0xFF3D3F41;
	public static var inputBg:FlxColor = 0xFF313435;
	public static var border:FlxColor = 0xFF222426;
	public static var border2:FlxColor = 0xFF3E4142;
	public static var text:FlxColor = 0xFFBBBBBB;
	public static var text2:FlxColor = 0xFFAAAAAA;
	public static var accent:FlxColor = 0xFF3C5177;
	public static var accentDark:FlxColor = 0xFF334666;
	public static var selection:FlxColor = 0xFF415982;

	static function applyShade(bitmap:BitmapData, x:Int, y:Int, w:Int, h:Int, mode:Int):Void
	{
		if (mode == SHADE_GRADIENT)
		{
			for (row in 0...h)
			{
				var m:Float = 1 - 0.13 * (row / Math.max(1, h - 1));
				bitmap.colorTransform(new Rectangle(x, y + row, w, 1), new ColorTransform(m, m, m, 1, 0, 0, 0, 0));
			}
		}
		else if (mode == SHADE_INSET)
		{
			var rows:Array<Float> = [0.78, 0.9, 0.96];
			for (i in 0...rows.length)
			{
				if (i * 2 >= h || i >= w)
					break;
				var m:Float = rows[i];
				var ct:ColorTransform = new ColorTransform(m, m, m, 1, 0, 0, 0, 0);
				bitmap.colorTransform(new Rectangle(x + i, y + i, w - i, 1), ct);
				bitmap.colorTransform(new Rectangle(x + i, y + i + 1, 1, Math.max(0, h - i - 1)), ct);
			}
		}
	}

	public static function rect(w:Int, h:Int, ring:Int = 0, shade:Int = 0):FlxGraphic
	{
		var key:String = 'uirect_${w}_${h}_${ring}_${shade}';
		var cached:FlxGraphic = FlxG.bitmap.get(key);
		if (cached != null && cached.bitmap != null)
			return cached;

		var bitmap:BitmapData = new BitmapData(w, h, true, 0);
		bitmap.fillRect(new Rectangle(0, 0, w, h), 0xFFFFFFFF);
		if (ring > 0 && w > ring * 2 && h > ring * 2)
			bitmap.fillRect(new Rectangle(ring, ring, w - ring * 2, h - ring * 2), 0);
		else if (shade != SHADE_NONE)
			applyShade(bitmap, 0, 0, w, h, shade);
		return FlxG.bitmap.add(bitmap, false, key);
	}

	public static function glyphSheet(kind:String, size:Int, frames:Int = 2, height:Int = 0):FlxGraphic
	{
		var h:Int = (height > 0) ? height : size;
		var key:String = 'uiglyph_${kind}_${size}_${frames}_${h}';
		var cached:FlxGraphic = FlxG.bitmap.get(key);
		if (cached != null && cached.bitmap != null)
			return cached;

		var sheet:BitmapData = new BitmapData(size * frames, h, true, 0);
		for (i in 0...frames)
		{
			var flat:Bool = (kind == 'left' || kind == 'right');
			var fillColor:Int = flat ? ((i == 1) ? panel2 : panel) : ((i == 1) ? panelDown : panel2);
			var boxed:Bool = (kind != 'check' && kind != 'dot');

			if (flat)
				sheet.fillRect(new Rectangle(i * size, 0, size, h), 0xFF000000 | (fillColor & 0xFFFFFF));
			else if (boxed)
			{
				var ox:Int = i * size;
				sheet.fillRect(new Rectangle(ox, 0, size, h), 0xFF000000 | (border & 0xFFFFFF));
				sheet.fillRect(new Rectangle(ox + 1, 1, size - 2, h - 2), 0xFF000000 | (fillColor & 0xFFFFFF));
				if (i != 1)
					applyShade(sheet, ox + 1, 1, size - 2, h - 2, SHADE_GRADIENT);
			}

			var shape:Shape = new Shape();
			var g = shape.graphics;
			var c:Float = size * 0.5;
			var cy:Float = h * 0.5;
			var iconColor:Int = boxed ? (text2 & 0xFFFFFF) : 0xFFFFFF;

			g.lineStyle(1.5, iconColor, 1, true, openfl.display.LineScaleMode.NORMAL, openfl.display.CapsStyle.SQUARE, openfl.display.JointStyle.MITER);
			switch (kind)
			{
				case 'left':
					g.lineStyle();
					g.beginFill(iconColor);
					g.moveTo(c + size * 0.07, cy - size * 0.17);
					g.lineTo(c - size * 0.11, cy);
					g.lineTo(c + size * 0.07, cy + size * 0.17);
					g.lineTo(c + size * 0.07, cy - size * 0.17);
					g.endFill();
				case 'right':
					g.lineStyle();
					g.beginFill(iconColor);
					g.moveTo(c - size * 0.07, cy - size * 0.17);
					g.lineTo(c + size * 0.11, cy);
					g.lineTo(c - size * 0.07, cy + size * 0.17);
					g.lineTo(c - size * 0.07, cy - size * 0.17);
					g.endFill();
				case 'chevron':
					g.lineStyle();
					g.beginFill(iconColor);
					g.moveTo(c - size * 0.17, c - size * 0.07);
					g.lineTo(c + size * 0.17, c - size * 0.07);
					g.lineTo(c, c + size * 0.11);
					g.lineTo(c - size * 0.17, c - size * 0.07);
					g.endFill();
				case 'dot':
					g.lineStyle();
					g.beginFill(0xFFFFFF);
					g.drawCircle(c, c, size * 0.24);
					g.endFill();
				case 'check':
					g.lineStyle(2, iconColor, 1, true, openfl.display.LineScaleMode.NORMAL, openfl.display.CapsStyle.SQUARE, openfl.display.JointStyle.MITER);
					g.moveTo(size * 0.22, size * 0.52);
					g.lineTo(size * 0.44, size * 0.74);
					g.lineTo(size * 0.80, size * 0.28);
			}
			sheet.draw(shape, new Matrix(1, 0, 0, 1, i * size, 0), null, null, null, true);
		}
		return FlxG.bitmap.add(sheet, false, key);
	}

	public static function glyph(sprite:FlxSprite, kind:String, size:Int = 16, height:Int = 0):FlxSprite
	{
		sprite.loadGraphic(glyphSheet(kind, size, 2, height), true, size, (height > 0) ? height : size);
		sprite.animation.add('normal', [0], false);
		sprite.animation.add('pressed', [1], false);
		sprite.animation.play('normal');
		return sprite;
	}

	static var _mouse:FlxPoint = FlxPoint.get();
	static var _pos:FlxPoint = FlxPoint.get();

	public static function overlaps(object:FlxBasic, ?camera:FlxCamera, ?ignoreOverlay:Bool = false):Bool
	{
		if (!ignoreOverlay && isBlocked(object, camera))
			return false;

		if (!FlxG.mouse.overlaps(object, camera))
			return false;

		var spr:FlxSprite = Std.downcast(object, FlxSprite);
		if (spr == null || spr.clipRect == null)
			return true;

		var cam:FlxCamera = (camera != null) ? camera : spr.camera;
		FlxG.mouse.getPositionInCameraView(cam, _mouse);
		spr.getScreenPosition(_pos, cam);

		var mx:Float = (_mouse.x - _pos.x) / (spr.scale.x == 0 ? 1 : spr.scale.x);
		var my:Float = (_mouse.y - _pos.y) / (spr.scale.y == 0 ? 1 : spr.scale.y);
		var clip = spr.clipRect;

		return mx >= clip.x && mx < clip.x + clip.width && my >= clip.y && my < clip.y + clip.height;
	}

	static var _overlayOwner:FlxBasic = null;
	static var _overlayArea:FlxSprite = null;
	static var _overlayFresh:Bool = false;
	static var _overlayHooked:Bool = false;

	public static function setOverlay(owner:FlxBasic, area:FlxSprite):Void
	{
		if (!_overlayHooked)
		{
			_overlayHooked = true;
			FlxG.signals.postUpdate.add(onOverlayPostUpdate);
		}
		_overlayOwner = owner;
		_overlayArea = area;
		_overlayFresh = true;
	}

	public static function releaseOverlay(owner:FlxBasic, immediate:Bool = false):Void
	{
		if (_overlayOwner == null || _overlayOwner != owner)
			return;

		_overlayFresh = false;
		if (immediate)
			clearOverlay();
	}

	static function clearOverlay():Void
	{
		_overlayOwner = null;
		_overlayArea = null;
		_overlayFresh = false;
	}

	static function onOverlayPostUpdate():Void
	{
		if (_overlayArea == null)
			return;

		if (_overlayFresh)
			_overlayFresh = false;
		else
			clearOverlay();
	}

	public static function mouseOverOverlay():Bool
	{
		if (_overlayArea == null || !_overlayArea.exists)
			return false;

		return FlxG.mouse.overlaps(_overlayArea, _overlayArea.camera);
	}

	public static function isBlocked(object:FlxBasic, ?camera:FlxCamera):Bool
	{
		if (_overlayArea == null || !_overlayArea.exists)
			return false;

		var overlayCam:FlxCamera = _overlayArea.camera;
		if (camera == null)
		{
			var spr:FlxSprite = Std.downcast(object, FlxSprite);
			camera = (spr != null) ? spr.camera : overlayCam;
		}

		var cameras:Array<FlxCamera> = FlxG.cameras.list;
		if (cameras.indexOf(camera) > cameras.indexOf(overlayCam))
			return false;

		return mouseOverOverlay();
	}

	public static function mouseOverlaps(object:FlxBasic, ?camera:FlxCamera):Bool
		return !isBlocked(object, camera) && FlxG.mouse.overlaps(object, camera);
}
