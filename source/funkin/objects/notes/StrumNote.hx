package funkin.objects.notes;

import flixel.FlxBasic;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import funkin.backend.InputFormatter;
import funkin.backend.ExtraKeysHandler;
import funkin.backend.animation.PsychAnimationController;

import funkin.objects.notes.PlayField;
import funkin.objects.notes.splashes.*;

import funkin.game.shaders.RGBPalette;
import funkin.game.shaders.RGBPalette.RGBShaderReference;

import funkin.objects.FunkinSprite;
import funkin.game.modchart.math.DrawInstruction;

class StrumNote extends FunkinSprite {
	public var vec3Cache:DrawInstruction = new DrawInstruction(); // for drawinstruction operations in modchart code
	public var defScale:FlxPoint = FlxPoint.get(); // for modcharts to keep the scaling
	
	public var zIndex:Float = 0;
	public var desiredZIndex:Float = 0;
	public var z:Float = 0;

	public var rgbShader:RGBShaderReference;
	public var resetAnim:Float = 0;
	public var noteData:Int = 0;
	public var direction:Float = 90;
	public var downScroll:Bool = false;
	public var cpuControlled(default, set):Bool = true;
	public var inControl(default, set):Bool = true;
	public var noteHitCallback:Note->Void;
	public var noteMissCallback:Note->Void;
	public var sustainReduce:Bool = true;
	public var trackedScale:Float = 0.7;
	private var player:Int;
	private var initialWidth:Float = 0;
	public var sustainSplash:SustainSplash;
	public var noteSpeed:Float = 1;

	public var parentField:PlayField = null;

	public var modPos:FlxPoint = new FlxPoint(0, 0);
	
	public var texture(default, set):String = null;
	private function set_texture(value:String):String {
		if(texture != value) {
			texture = value;
			reloadNote();
		}
		return value;
	}

	private function set_cpuControlled(value:Bool){
		playAnim('static');
		resetAnim = 0;
		return cpuControlled = value;
	}

	private function set_inControl(value:Bool){
		playAnim('static');
		resetAnim = 0;
		return inControl = value;
	}

	public var controls(default, set):Array<String> = [];
	public var holding:Bool = false;
	public var leaving:Bool = false;
	public var bindVersion(default, null):Int = 0;

	public dynamic function onBindChanged(strum:StrumNote):Void {}

	static var privateCount:Int = 0;
	var privateControl:String = null;
	function set_controls(value:Array<String>):Array<String> {
		controls = (value != null) ? value : [];
		if(parentField != null && parentField.keysArray != null && noteData < parentField.keysArray.length)
			parentField.keysArray[noteData] = controls.length > 0 ? controls[0] : null;
		bindVersion++;
		releaseInput();
		if(onBindChanged != null) onBindChanged(this);
		return controls;
	}

	public function defaultControl():String {
		var mania:Int = 3;
		if(parentField != null) mania = parentField.keyCount - 1;
		else if(PlayState.SONG != null) mania = PlayState.SONG.mania;
		return mania + '_key_' + noteData;
	}

	public function setControls(names:Dynamic):Bool {
		var list:Array<String> = [];
		if(Std.isOfType(names, Array)) {
			for(n in cast(names, Array<Dynamic>)) list.push(n.trim().toLowerCase().replace(' ', '_'));
		} else if(names != null) list.push(names.trim().toLowerCase().replace(' ', '_'));

		list = list.filter(function(name:String){
			return Controls.instance.keyboardBinds.exists(name) || Controls.instance.gamepadBinds.exists(name);
		});
		if(list.length < 1) return false;
		controls = list;
		return true;
	}

	public function setControl(name:String):Bool
		return setControls(name);

	public function resetKeys():Void
		controls = [defaultControl()];

	public function getKeys():Array<FlxKey> {
		var out:Array<FlxKey> = [];
		for(ctrl in controls) {
			var keys = Controls.instance.keyboardBinds.get(ctrl);
			if(keys != null) for(key in keys) if(!out.contains(key)) out.push(key);
		}
		return out;
	}

	public function getButtons():Array<FlxGamepadInputID> {
		var out:Array<FlxGamepadInputID> = [];
		for(ctrl in controls){
			var buttons = Controls.instance.gamepadBinds.get(ctrl);
			if(buttons != null) for(btn in buttons) if(!out.contains(btn)) out.push(btn);
		}
		return out;
	}

	public function hasKey(key:FlxKey):Bool {
		if(leaving || key == FlxKey.NONE) return false;
		for(ctrl in controls) {
			var keys = Controls.instance.keyboardBinds.get(ctrl);
			if(keys != null) for(k in keys) if(k == key) return true;
		}
		return false;
	}

	function checkPrivateControl():String {
		if(privateControl == null){
			privateControl = '_strum' + (privateCount++);
			Controls.instance.setPrivate(privateControl, getKeys(), getButtons());
		}
		return privateControl;
	}

	public function setKeys(keys:Dynamic):Void {
		if(keys == null) { resetKeys(); return; }
		var name:String = checkPrivateControl();
		Controls.instance.keyboardBinds.set(name, Controls.parseKeys(keys));
		controls = [name];
	}

	public function setKey(key:Dynamic, ?slot:Int = -1):Void {
		var parsed:FlxKey = Controls.parseKey(key);
		if(slot < 0){
			setKeys([parsed]);
			return;
		}
		var arr:Array<FlxKey> = getKeys();
		while(arr.length <= slot) arr.push(FlxKey.NONE);
		arr[slot] = parsed;
		setKeys(arr);
	}

	public function setButtons(buttons:Dynamic):Void {
		var name:String = checkPrivateControl();
		Controls.instance.gamepadBinds.set(name, Controls.parseButtons(buttons));
		controls = [name];
	}

	function releaseInput():Void {
		holding = false;
		if(!inControl || cpuControlled) return;
		if(animation == null || animation.curAnim == null || animation.curAnim.name == 'static') return;
		playAnim('static', true);
		resetAnim = 0;
		if(sustainSplash != null && sustainSplash.animation != null && sustainSplash.animation.curAnim != null && sustainSplash.animation.curAnim.name != 'splash')
			sustainSplash.hide(true);
	}

	public function keyJustPressed():Bool {
		for(c in controls) if(Controls.instance.justPressed(c)) return true;
		return false;
	}
	public function keyPressed():Bool {
		for(c in controls) if(Controls.instance.pressed(c)) return true;
		return false;
	}
	public function keyJustReleased():Bool {
		for(c in controls) if(Controls.instance.justReleased(c)) return true;
		return false;
	}

	public var useRGBShader:Bool = true;
	public function new(x:Float, y:Float, leData:Int, player:Int, ?field:PlayField) {
		if(field != null) this.parentField = field;
		animation = new PsychAnimationController(this);

		var mania = 3;
		if (PlayState.SONG != null) mania = (field != null ? field.keyCount - 1 : PlayState.SONG.mania);

		rgbShader = new RGBShaderReference(this, Note.initializeGlobalRGBShader(leData, mania));
		rgbShader.enabled = false;
		if(PlayState.SONG != null && PlayState.SONG.disableNoteRGB) useRGBShader = false;
		
		var arrowRGBIndex = getIndex(mania, leData);

		var arr:Array<FlxColor> = ClientPrefs.data.arrowRGB[arrowRGBIndex];

		if(PlayState.isPixelStage) arr = ClientPrefs.data.arrowRGBPixel[arrowRGBIndex];
		
		@:bypassAccessor
		{
			rgbShader.r = arr[0];
			rgbShader.g = arr[1];
			rgbShader.b = arr[2];
		}

		noteData = leData;
		this.player = player;
		this.noteData = leData;
		super(x, y);

		var skin:String = null;
		if(PlayState.SONG != null && PlayState.SONG.arrowSkin != null && PlayState.SONG.arrowSkin.length > 1) skin = PlayState.SONG.arrowSkin;
		else skin = Note.defaultNoteSkin;

		var customSkin:String = skin + Note.getNoteSkinPostfix();
		if(Paths.fileExists('images/$customSkin.png', IMAGE)) skin = customSkin;

		texture = skin; //Load texture and anims
		controls = [defaultControl()];
		scrollFactor.set();
		sustainSplash = new SustainSplash(this);
	}

	public function reloadNote()
	{
		var lastAnim:String = null;
		if(animation.curAnim != null) lastAnim = animation.curAnim.name;

		if(PlayState.isPixelStage)
		{
			loadGraphic(Paths.image('pixelUI/' + texture));
			width = width / Note.getPixelColumns();
			height = height / 5;
			loadGraphic(Paths.image('pixelUI/' + texture), true, Math.floor(width), Math.floor(height));

			antialiasing = false;

			initialWidth = width;

			setGraphicSize(width * PlayState.daPixelZoom);

			var mania = 3;
			if (PlayState.SONG != null) mania = parentField != null ? parentField.keyCount - 1 : PlayState.SONG.mania;

			var noteAnimInt = getAnimSet(getIndex(mania, noteData)).pixel;

			var cols = Note.getPixelColumns();

			animation.add('purple', [cols]);
			animation.add('blue', [cols + 1]);
			animation.add('green', [cols + 2]);
			animation.add('red', [cols + 3]);

			if (cols >= 6) {
				animation.add('rombus', [cols + 4]);
				animation.add('circle', [cols + 5]);
			}

			animation.add('static', [noteAnimInt]);
			animation.add('pressed', [noteAnimInt + cols, noteAnimInt + (cols * 2)], 12, false);
			animation.add('confirm', [noteAnimInt + (cols * 3), noteAnimInt + (cols * 4)], 24, false);
		}
		else
		{
			frames = Paths.getSparrowAtlas(texture);
			animation.addByPrefix('green', 'arrowUP');
			animation.addByPrefix('blue', 'arrowDOWN');
			animation.addByPrefix('purple', 'arrowLEFT');
			animation.addByPrefix('red', 'arrowRIGHT');
			animation.addByPrefix('rombus', 'arrowROMBUS');
			animation.addByPrefix('circle', 'arrowCIRCLE');
			initialWidth = width;

			antialiasing = ClientPrefs.data.antialiasing;
			setGraphicSize(width * trackedScale);

			var mania = 3;
			if (PlayState.SONG != null) mania = parentField != null ? parentField.keyCount - 1 : PlayState.SONG.mania;

			animation.addByPrefix('static', 'arrow${getAnimSet(getIndex(mania, noteData)).strum}');
			animation.addByPrefix('pressed', '${getAnimSet(getIndex(mania, noteData)).anim} press', 24, false);
			animation.addByPrefix('confirm', '${getAnimSet(getIndex(mania, noteData)).anim} confirm', 24, false);
		}
		defScale.copyFrom(scale);
		updateHitbox();

		if(lastAnim != null)
		{
			playAnim(lastAnim, true);
		}
	}

	function refreshRGB():Void {
		var mania:Int = parentField != null ? parentField.keyCount - 1 : (PlayState.SONG != null ? PlayState.SONG.mania : 3);
		var index:Int = getIndex(mania, noteData);
		var arr:Array<FlxColor> = PlayState.isPixelStage ? ClientPrefs.data.arrowRGBPixel[index] : ClientPrefs.data.arrowRGB[index];
		@:bypassAccessor
		{
			rgbShader.r = arr[0];
			rgbShader.g = arr[1];
			rgbShader.b = arr[2];
		}
	}

	public function relane(lane:Int, oldCount:Int):Void {
		var wasDefault:Bool = controls.length == 1 && controls[0] == (oldCount - 1) + '_key_' + noteData;
		noteData = lane;
		ID = lane;
		trackedScale = 0.7;
		refreshRGB();
		reloadNote();
		if(wasDefault) resetKeys();
		postAddedToGroup();
	}

	public function copyStateFrom(other:StrumNote):Void {
		downScroll = other.downScroll;
		direction = other.direction;
		noteSpeed = other.noteSpeed;
		sustainReduce = other.sustainReduce;
		cpuControlled = other.cpuControlled;
		inControl = other.inControl;
		noteHitCallback = other.noteHitCallback;
		noteMissCallback = other.noteMissCallback;
		texture = other.texture;
		scrollFactor.copyFrom(other.scrollFactor);
		cameras = other.cameras;
		visible = other.visible;
		alpha = other.alpha;
		y = other.y;
	}

	public function retryBound() {
		trackedScale = trackedScale * 0.85;
		setGraphicSize(initialWidth * (trackedScale * (PlayState.isPixelStage ? PlayState.daPixelZoom /** (1/ExtraKeysHandler.instance.data.pixelScales[PlayState.SONG.mania])) */: 1)));
		updateHitbox();
		defScale.copyFrom(scale);
		postAddedToGroup();
	}

	public function postAddedToGroup() {
		playAnim('static');
		var padding:Float = 0;
		var minPaddingStartThresh:Int = 4;
		if ((parentField != null ? parentField.keyCount - 1 : PlayState.SONG.mania) > minPaddingStartThresh) {
			padding = 4 * ((parentField != null ? parentField.keyCount - 1 : PlayState.SONG.mania) - minPaddingStartThresh);
			if (padding > 8) padding = 8;
		}
		ID = noteData;

		centerStrum(minPaddingStartThresh, padding);
		@:privateAccess sustainSplash.visible = false;
	}

	/**
	 * Please refrain from asking me what happens here
	 * @param maniaThresh I don't know
	 * @param padding I don't know
	 */
	public function centerStrum(maniaThresh:Int, padding:Float) {
		var sWidth = Note.swagWidthUnscaled;
		if (!ClientPrefs.data.middleScroll) {
			x = player == 0 ? 320 : 960;
			x += ((sWidth * trackedScale) - padding) * (-((parentField != null ? parentField.keyCount : PlayState.SONG.mania + 1) / 2) + noteData);
		} else {
			x = player == 0 ? 320 : 640;
			if (player == 0) {
				if (noteData > Math.floor(((parentField != null ? parentField.keyCount - 1 : PlayState.SONG.mania) / 2))) x = 960;
			}
			x += ((sWidth * trackedScale) - padding) * (-((parentField != null ? parentField.keyCount : PlayState.SONG.mania + 1) / 2) + noteData);
		}
	}

	override function update(elapsed:Float) {
		if(resetAnim > 0) {
			resetAnim -= elapsed;
			if(resetAnim <= 0) {
				playAnim('static');
				resetAnim = 0;
				if(sustainSplash != null)
					if(sustainSplash.animation.curAnim != null)
						if (sustainSplash.animation.curAnim.name != "splash")
							sustainSplash.hide(true);
			}
		}
		if(sustainSplash != null)
			if(sustainSplash.animation != null && sustainSplash.animation.curAnim != null)
				if (sustainSplash.animation.curAnim.name != "splash" && animation != null && animation.curAnim != null && animation.curAnim.name == "static" && !cpuControlled)
					sustainSplash.hide(true);  // You may ask, why 2 times? Well, BPM changes fucks with everything and I dont know why

		super.update(elapsed);
	}

	public function playAnim(anim:String, ?force:Bool = false) {
		animation.play(anim, force);
		if(animation.curAnim != null)
		{
			centerOffsets();
			centerOrigin();
		}
		if(useRGBShader) rgbShader.enabled = (animation.curAnim != null && animation.curAnim.name != 'static');
	}

	public function getIndex(mania:Int, note:Int) {
		return ExtraKeysHandler.instance.data.keys[mania].notes[note];
	}

	public function getAnimSet(index:Int) {
		return ExtraKeysHandler.instance.data.animations[index];
	}

	override function set_camera(value:FlxCamera){
		sustainSplash.camera = value;
		return super.set_camera(value);
	}

	override function set_cameras(value:Array<FlxCamera>){
		sustainSplash.cameras = value;
		return super.set_cameras(value);
	}

	override function destroy(){
		if(privateControl != null) Controls.instance.removePrivate(privateControl);
		defScale.put();
		sustainSplash.destroy();
		return super.destroy();
	}

	/**
	 * Returns the screen position of this object.
	 * For StrumNote, this uses `modPos` instead of the usual `x` and `y`
	 *
	 * @param   result  Optional arg for the returning point
	 * @param   camera  The desired "screen" coordinate space. If `null`, `FlxG.camera` is used.
	 * @return  The screen position of this object.
	 */
	override public function getScreenPosition(?result:FlxPoint, ?camera:FlxCamera):FlxPoint {
		if (result == null)
			result = FlxPoint.get();

		if (camera == null)
			camera = FlxG.camera;

		result.set(modPos.x, modPos.y);
		if (pixelPerfectPosition)
			result.floor();

		return result.subtract(camera.scroll.x * scrollFactor.x, camera.scroll.y * scrollFactor.y);
	}

	/**
	 * Calculates the smallest globally aligned bounding box that encompasses this sprite's graphic as it
	 * would be displayed. Honors scrollFactor, rotation, scale, offset and origin.
	 * For StrumNote, this uses `modPos` instead of the usual `x` and `y`
	 * @param newRect Optional output `FlxRect`, if `null`, a new one is created.
	 * @param camera  Optional camera used for scrollFactor, if null `FlxG.camera` is used.
	 * @return A globally aligned `FlxRect` that fully contains the input sprite.
	 * @since 4.11.0
	 */
	override public function getScreenBounds(?newRect:FlxRect, ?camera:FlxCamera):FlxRect
	{
    	if (camera == null)
    	    camera = FlxG.camera;

    	if (newRect == null)
        	newRect = FlxRect.get();

    	newRect.setPosition(modPos.x, modPos.y);
    	if (pixelPerfectPosition)
        	newRect.floor();

    	_scaledOrigin.set(origin.x * scale.x, origin.y * scale.y);

    	newRect.x += -Std.int(camera.scroll.x * scrollFactor.x) - offset.x + origin.x - _scaledOrigin.x;
    	newRect.y += -Std.int(camera.scroll.y * scrollFactor.y) - offset.y + origin.y - _scaledOrigin.y;

    	if (isPixelPerfectRender(camera))
        	newRect.floor();

    	newRect.setSize(frameWidth * Math.abs(scale.x), frameHeight * Math.abs(scale.y));
    	newRect = newRect.getRotatedBounds(angle, _scaledOrigin, newRect);

    	if (__shouldDoZoomFactor())
    	{
       		newRect.x -= camera.width / 2;
        	newRect.y -= camera.height / 2;

        	var ratio = (camera.zoom > 0 ? Math.max : Math.min)(0, FlxMath.lerp(1 / camera.zoom, 1, zoomFactor));

        	newRect.x *= ratio;
        	newRect.y *= ratio;
        	newRect.width *= ratio;
        	newRect.height *= ratio;

        	newRect.x += camera.width / 2;
     	    newRect.y += camera.height / 2;
    	}

    	return newRect;
	}
}

class StrumBoundaries {
	public static var minBoundaryOpponent:FlxPoint = new FlxPoint(30, 50);
	public static var maxBoundaryOpponent:FlxPoint = new FlxPoint(630, 160);

	public static function getMiddlePoint():FlxPoint {
		return new FlxPoint(Std.int(getBoundaryWidth().x/2),Std.int(getBoundaryWidth().y/2));
	}

	public static function getBoundaryWidth():FlxPoint {
		return new FlxPoint(Std.int((maxBoundaryOpponent.x - minBoundaryOpponent.x)),Std.int((maxBoundaryOpponent.y - minBoundaryOpponent.y)));
	}
}

class KeybindShowcase extends FlxTypedGroup<FlxBasic> {
	public var background:FlxSprite;
	public var keyText:FlxText;
	public var keyCodes:Array<Int>; // compatibility (I doubt it was used tho)
	public var linkedStrum:StrumNote;
	public dynamic function onComplete():Void {}

	var slot:Int = 0;
	var lastVersion:Int = 0;
	var lastControlsVersion:Int = 0;

	function keyAt(index:Int):Null<Int> {
		var keys:Array<Int> = (linkedStrum != null && linkedStrum.getKeys() != null) ? cast linkedStrum.getKeys() : keyCodes;
		return (keys != null && index < keys.length) ? keys[index] : null;
	}

	function slotName():String {
		var key = keyAt(slot);
		if(key == null) return '---';
		return InputFormatter.getKeyName(key);
	}

	function refreshText():Void {
		if(keyText == null || background == null) return;
		keyText.text = slotName();
		background.makeGraphic(Std.int(keyText.width + 8), Std.int(keyText.height + 8), 0xFF000000);
	}

	public function new(linkedStrum:StrumNote, keyCodes:Array<Int>, mania:Int) {
		super();

		this.keyCodes = keyCodes;
		this.linkedStrum = linkedStrum;
		this.lastVersion = linkedStrum.bindVersion;
		this.lastControlsVersion = Controls.version;

		var xOffset = linkedStrum.modPos.x + (linkedStrum.width / 2);
		var yOffset = ClientPrefs.data.downScroll ? linkedStrum.modPos.y - 30 : linkedStrum.modPos.y + linkedStrum.height + 5;
		
		var size = 20 - (mania - 3);

		keyText = new FlxText(xOffset + 4, yOffset + 4, slotName());
		keyText.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		keyText.x -= keyText.width / 2;
		xOffset = keyText.x;
		keyText.scrollFactor.set();

		background = new FunkinSprite(xOffset-4, yOffset);
		background.makeGraphic(Std.int(keyText.width + 8), Std.int(keyText.height + 8), 0xFF000000);
		background.alpha = 0.5;
		background.scrollFactor.set();

		add(background);
		add(keyText);

		new FlxTimer().start(2, function(tmr:FlxTimer) {
			FlxTween.tween(keyText, {alpha: 0}, 0.5, {ease: FlxEase.linear, onComplete: function(t) {
				slot = 1;
				refreshText();

				FlxTween.tween(keyText, {alpha: 1}, 0.5);

				new FlxTimer().start(2.5, function(tmr:FlxTimer) {
					FlxTween.tween(keyText, {alpha: 0}, 0.5, {ease: FlxEase.linear, onComplete: function(t) {
						if(onComplete != null) onComplete();
						destroy();
					}});
				});
			}});
		});
	}

	override public function update(elapsed:Float){
		super.update(elapsed);

		if(linkedStrum != null && (linkedStrum.bindVersion != lastVersion || Controls.version != lastControlsVersion)) {
			lastVersion = linkedStrum.bindVersion;
			lastControlsVersion = Controls.version;
			refreshText();
		}

		var xOffset = linkedStrum.modPos.x + (linkedStrum.width / 2);
		var yOffset = ClientPrefs.data.downScroll ? linkedStrum.modPos.y - 30 : linkedStrum.modPos.y + linkedStrum.height + 5;
		keyText.x = ((xOffset + 4) - (keyText.width / 2));
		keyText.y = yOffset;
		xOffset = keyText.x;
		background.x = xOffset - 4;
		background.y = yOffset;
	}
}