package funkin.objects.ui;

import flixel.FlxBasic;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;

class UIDraw
{
	public static var radius:Int = 6;

	public static var panel:FlxColor = 0xFF1E1F26;
	public static var panel2:FlxColor = 0xFF2A2E39;
	public static var panel3:FlxColor = 0xFF3A3F4F;
	public static var inputBg:FlxColor = 0xFF15161B;
	public static var border:FlxColor = 0xFF3C3F4D;
	public static var border2:FlxColor = 0xFF5B6073;
	public static var text:FlxColor = 0xFFF1F1F5;
	public static var text2:FlxColor = 0xFFB8BCCB;
	public static var text3:FlxColor = 0xFF7F8394;
	public static var accent:FlxColor = 0xFFA855F7;
	public static var accentDark:FlxColor = 0xFF6D28D9;

	static inline function coverage(dis:Float):Float
		return Math.max(0, Math.min(1, 0.5 - dis));

	static function distance(pX:Float, pY:Float, boxWidth:Float, boxHeight:Float, cornerRadius:Float):Float
	{
		var disX:Float = Math.abs(pX - boxWidth * 0.5) - (boxWidth * 0.5 - cornerRadius);
		var disY:Float = Math.abs(pY - boxHeight * 0.5) - (boxHeight * 0.5 - cornerRadius);
		var outX:Float = Math.max(disX, 0);
		var outY:Float = Math.max(disY, 0);
		return Math.sqrt(outX * outX + outY * outY) + Math.min(Math.max(disX, disY), 0) - cornerRadius;
	}

	public static function roundedBitmap(w:Int, h:Int, r:Int, ring:Int = 0, inset:Int = 0, rgb:Int = 0xFFFFFF):BitmapData
	{
		var bitmap:BitmapData = new BitmapData(w, h, true, 0);
		var innerWidth:Int = w - inset * 2;
		var innerHeight:Int = h - inset * 2;
		if (innerWidth < 1 || innerHeight < 1)
			return bitmap;

		var radius:Int = Std.int(Math.max(0, Math.min(r, Math.min(innerWidth, innerHeight) / 2)));
		var hexColor:Int = 0xFF000000 | (rgb & 0xFFFFFF);

		bitmap.fillRect(new Rectangle(inset, inset, innerWidth, innerHeight), hexColor);
		if (ring > 0 && innerWidth > ring * 2 && innerHeight > ring * 2)
			bitmap.fillRect(new Rectangle(inset + ring, inset + ring, innerWidth - ring * 2, innerHeight - ring * 2), 0);

		if (radius > 0)
		{
			for (cornerX in [0, innerWidth - radius])
			{
				for (cornerY in [0, innerHeight - radius])
				{
					for (pixelY in 0...radius)
					{
						for (pixelX in 0...radius)
						{
							var curX:Float = cornerX + pixelX + 0.5;
							var curY:Float = cornerY + pixelY + 0.5;
							var dist:Float = distance(curX, curY, innerWidth, innerHeight, radius);
							var alphaCoverage:Float = coverage(dist);
							if (ring > 0)
								alphaCoverage = Math.max(0, alphaCoverage - coverage(dist + ring));
							var finalAlpha:Int = Std.int(alphaCoverage * 255 + 0.5);
							bitmap.setPixel32(inset + cornerX + pixelX, inset + cornerY + pixelY, (finalAlpha << 24) | (rgb & 0xFFFFFF));
						}
					}
				}
			}
		}
		return bitmap;
	}

	public static function rect(w:Int, h:Int, r:Int, ring:Int = 0, inset:Int = 0):FlxGraphic
	{
		var cacheKey:String = 'uirect_${w}_${h}_${r}_${ring}_${inset}';
		var cachedGraphic:FlxGraphic = FlxG.bitmap.get(cacheKey);
		if (cachedGraphic != null && cachedGraphic.bitmap != null)
			return cachedGraphic;
		return FlxG.bitmap.add(roundedBitmap(w, h, r, ring, inset), false, cacheKey);
	}

	public static function glyphSheet(kind:String, size:Int, frames:Int = 2):FlxGraphic
	{
		var cacheKey:String = 'uiglyph_${kind}_${size}_${frames}';
		var cachedGraphic:FlxGraphic = FlxG.bitmap.get(cacheKey);
		if (cachedGraphic != null && cachedGraphic.bitmap != null)
			return cachedGraphic;

		var spriteSheetData:BitmapData = new BitmapData(size * frames, size, true, 0);
		for (frameIndex in 0...frames)
		{
			var isPressed:Bool = (frameIndex == 1);
			var backgroundFillColor:Int = isPressed ? accentDark : panel2;
			var drawsContainerBox:Bool = (kind != 'check' && kind != 'dot');

			if (drawsContainerBox)
			{
				var fillBitmap:BitmapData = roundedBitmap(size, size, 5, 0, 1, backgroundFillColor & 0xFFFFFF);
				spriteSheetData.copyPixels(fillBitmap, fillBitmap.rect, new openfl.geom.Point(frameIndex * size, 0), null, null, true);
				var ringBitmap:BitmapData = roundedBitmap(size, size, 5, 1, 1, border2 & 0xFFFFFF);
				spriteSheetData.copyPixels(ringBitmap, ringBitmap.rect, new openfl.geom.Point(frameIndex * size, 0), null, null, true);
				fillBitmap.dispose();
				ringBitmap.dispose();
			}

			var vectorShape:Shape = new Shape();
			var graphicsContext = vectorShape.graphics;
			var centerCoord:Float = size * 0.5;
			var iconColor:Int = drawsContainerBox ? (text & 0xFFFFFF) : 0xFFFFFF;

			graphicsContext.lineStyle(2, iconColor, 1, true, openfl.display.LineScaleMode.NORMAL, openfl.display.CapsStyle.ROUND,
				openfl.display.JointStyle.ROUND);
			switch (kind) // All of this reminds me of the "glide to x and y" from scratch
			{
				case 'plus':
					graphicsContext.moveTo(centerCoord - size * 0.22, centerCoord);
					graphicsContext.lineTo(centerCoord + size * 0.22, centerCoord);
					graphicsContext.moveTo(centerCoord, centerCoord - size * 0.22);
					graphicsContext.lineTo(centerCoord, centerCoord + size * 0.22);
				case 'minus':
					graphicsContext.moveTo(centerCoord - size * 0.22, centerCoord);
					graphicsContext.lineTo(centerCoord + size * 0.22, centerCoord);
				case 'chevron':
					graphicsContext.moveTo(centerCoord - size * 0.2, centerCoord - size * 0.1);
					graphicsContext.lineTo(centerCoord, centerCoord + size * 0.12);
					graphicsContext.lineTo(centerCoord + size * 0.2, centerCoord - size * 0.1);
				case 'dot':
					graphicsContext.lineStyle();
					graphicsContext.beginFill(0xFFFFFF);
					graphicsContext.drawCircle(centerCoord, centerCoord, size * 0.24);
					graphicsContext.endFill();
				case 'check':
					graphicsContext.moveTo(size * 0.22, size * 0.52);
					graphicsContext.lineTo(size * 0.44, size * 0.74);
					graphicsContext.lineTo(size * 0.80, size * 0.28);
			}
			spriteSheetData.draw(vectorShape, new Matrix(1, 0, 0, 1, frameIndex * size, 0), null, null, null, true);
		}
		return FlxG.bitmap.add(spriteSheetData, false, cacheKey);
	}

	public static function glyph(sprite:FlxSprite, kind:String, size:Int = 16):FlxSprite
	{
		sprite.loadGraphic(glyphSheet(kind, size), true, size, size);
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

		var targetSprite:FlxSprite = Std.downcast(object, FlxSprite);
		if (targetSprite == null || targetSprite.clipRect == null)
			return true;

		var targetCamera:FlxCamera = (camera != null) ? camera : targetSprite.camera;
		FlxG.mouse.getPositionInCameraView(targetCamera, _mouse);
		targetSprite.getScreenPosition(_pos, targetCamera);

		var localMouseX:Float = (_mouse.x - _pos.x) / (targetSprite.scale.x == 0 ? 1 : targetSprite.scale.x);
		var localMouseY:Float = (_mouse.y - _pos.y) / (targetSprite.scale.y == 0 ? 1 : targetSprite.scale.y);
		var clipRectangle = targetSprite.clipRect;

		return localMouseX >= clipRectangle.x
			&& localMouseX < clipRectangle.x + clipRectangle.width
			&& localMouseY >= clipRectangle.y
			&& localMouseY < clipRectangle.y + clipRectangle.height;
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

		var overlayCamera:FlxCamera = _overlayArea.camera;
		if (camera == null)
		{
			var sprite:FlxSprite = Std.downcast(object, FlxSprite);
			camera = (sprite != null) ? sprite.camera : overlayCamera;
		}

		var cameras:Array<FlxCamera> = FlxG.cameras.list;
		if (cameras.indexOf(camera) > cameras.indexOf(overlayCamera))
			return false;

		return mouseOverOverlay();
	}

	public static function mouseOverlaps(object:FlxBasic, ?camera:FlxCamera):Bool
		return !isBlocked(object, camera) && FlxG.mouse.overlaps(object, camera);
}
