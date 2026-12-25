package funkin.objects.notes;

import flixel.util.FlxColor;
import funkin.game.modchart.ModManager;
import funkin.game.modchart.math.DrawInstruction;
import funkin.objects.audio.MeshRender;

class NotePath extends MeshRender {
	static var noExclusions:Array<String> = [];

	public var lane:Int;

	var group:NotePathGroup;
	var modManager:ModManager;
	var strum:StrumNote;
	var player:Int = 0;
	var beat:Float = 0;
	var songPosition:Float = 0;
	var songSpeed:Float = 1;
	var maxTimeDiff:Float = 0;
	var centerX:Float = 0;
	var centerY:Float = 0;

	var vecCache:DrawInstruction = new DrawInstruction();

	var pointX:Array<Float> = [];
	var pointY:Array<Float> = [];
	var pointAlpha:Array<Float> = [];
	var pointGlowR:Array<Float> = [];
	var pointGlowG:Array<Float> = [];
	var pointGlowB:Array<Float> = [];
	var pointCount:Int = 0;
	var pathLength:Float = 0;
	var stopped:Bool = false;

	var evalX:Float = 0;
	var evalY:Float = 0;
	var evalAlpha:Float = 1;
	var evalGlowR:Float = 0;
	var evalGlowG:Float = 0;
	var evalGlowB:Float = 0;

	public function new(lane:Int, group:NotePathGroup){
		super(0, 0, FlxColor.WHITE);
		this.lane = lane;
		this.group = group;
		alpha = 0;
	}

	override public function destroy(){
		group = null;
		modManager = null;
		strum = null;
		pointX = null;
		pointY = null;
		pointAlpha = null;
		pointGlowR = null;
		pointGlowG = null;
		pointGlowB = null;
		super.destroy();
	}

	function buildMesh(){
		restart();

		if(pointCount < 2){
			finish();
			return;
		}

		final half:Float = group.thickness * 0.5;
		final baseColor:Int = group.color;
		final baseRed:Int = (baseColor >> 16) & 0xFF;
		final baseGreen:Int = (baseColor >> 8) & 0xFF;
		final baseBlue:Int = baseColor & 0xFF;

		var sideX:Float = 0;
		var sideY:Float = half;

		for(i in 0...pointCount){
			final before:Int = i > 0 ? i - 1 : i;
			final after:Int = i < pointCount - 1 ? i + 1 : i;
			final dirX:Float = pointX[after] - pointX[before];
			final dirY:Float = pointY[after] - pointY[before];
			final dirLength:Float = Math.sqrt(dirX * dirX + dirY * dirY);
			if(dirLength > 0.001){
				sideX = -dirY / dirLength * half;
				sideY = dirX / dirLength * half;
			}

			final red:Int = Std.int(baseRed + (255 - baseRed) * pointGlowR[i]);
			final green:Int = Std.int(baseGreen + (255 - baseGreen) * pointGlowG[i]);
			final blue:Int = Std.int(baseBlue + (255 - baseBlue) * pointGlowB[i]);
			final color:Int = (Std.int(pointAlpha[i] * 255) << 24) | (red << 16) | (green << 8) | blue;

			final left:Int = build_vertex(pointX[i] + sideX, pointY[i] + sideY);
			final right:Int = build_vertex(pointX[i] - sideX, pointY[i] - sideY);
			set_vertex_color(left, color);
			set_vertex_color(right, color);

			if(i > 0){
				add_tri(left - 2, right - 2, left);
				add_tri(right - 2, right, left);
			}
		}

		finish();
	}
}
