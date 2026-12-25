package funkin.objects.notes;

import flixel.group.FlxGroup.FlxTypedGroup;
import funkin.game.modchart.ModManager;

/**
 * Super cool class that will handle the paths instead of having everything inside PlayField
 */
class NotePathGroup extends FlxTypedGroup<NotePath> {
	public var field:PlayField;
	public var show:Bool = false;
	public var samples:Int = 40;
	public var baseSegments:Int = 6;
	public var tolerance:Float = 0.75;
	public var colorTolerance:Float = 0.04;
	public var thickness:Float = 3.5;
	public var cameraMargin:Float = 48;
	public var maxLength:Float = 1450;
	public var color:Int = 0xFFFFFFFF;

	var paths:Map<Int, NotePath> = [];

	public function new(field:PlayField){
		super();
		this.field = field;
	}

	override public function destroy(){
		paths.clear();
		field = null;
		super.destroy();
	}
}