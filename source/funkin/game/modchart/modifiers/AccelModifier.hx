package funkin.game.modchart.modifiers;

class AccelModifier extends NoteModifier
{ // this'll be boost in ModManager
	override function getName() return 'boost';

	var sWave:Modifier;
	var sBrake:Modifier;
	var sWavePeriod:Modifier;
	override function bind(){
		sWave = submods.get("wave");
		sBrake = submods.get("brake");
		sWavePeriod = submods.get("wavePeriod");
	}

	override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite){
		var wave = subVal(sWave, player);
		var brake = subVal(sBrake, player);
		var boost = getValue(player);
		var effectHeight = 500;
		
		var yAdjust:Float = 0;
		var rev = modMgr.reverseMod;
		var reversePercent = rev != null ? rev.getReverseValue(data, player) : 0;
		var mult = MathUtil.scale(reversePercent, 0, 1, 1, -1);
		
		if(brake != 0){
			var scale = MathUtil.scale(visualDiff, 0, effectHeight, 0, 1);
			var off = visualDiff * scale;
			yAdjust += MathUtil.clamp(brake * (off - visualDiff), -400, 400);
		}
		
		if(boost != 0){
			// ((fYOffset+fEffectHeight/1.2f)/fEffectHeight);
			var off = visualDiff * 1.5 / ((visualDiff + effectHeight / 1.2) / effectHeight);
			yAdjust += MathUtil.clamp(boost * (off - visualDiff), -400, 400);
		}
		
		var wavePeriod = subVal(sWavePeriod, player);
		if(wave != 0 && wavePeriod != -1)
			yAdjust += wave * 20 * Math.sin(visualDiff / (38 * (1 + wavePeriod)));
		
		pos.y += yAdjust * mult;
		return pos;
	}
	
	override function getSubmods(){
		var subMods:Array<String> = ["brake", "wave", "wavePeriod"];
		return subMods;
	}
}