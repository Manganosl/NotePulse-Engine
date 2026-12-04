package funkin.game.modchart.modifiers;

class SpiralModifier extends NoteModifier {
	override function getName() return 'spiralX';
	override function getSubmods() { return [ "spiralY", "spiralZ", "spiralXOffset", "spiralXPeriod", "spiralYOffset", "spiralYPeriod", "spiralZOffset", "spiralZPeriod",
		"schmovinSpiralX", "schmovinSpiralXSpeed", "schmovinSpiralXOffset", "schmovinSpiralXSpacing",
		"schmovinSpiralY", "schmovinSpiralYSpeed", "schmovinSpiralYOffset", "schmovinSpiralYSpacing",
		"schmovinSpiralZ", "schmovinSpiralZSpeed", "schmovinSpiralZOffset", "schmovinSpiralZSpacing" ]; } 

	var sY:Modifier;
	var sZ:Modifier;
	override function bind() {
		sY = submods.get("spiralY");
		sZ = submods.get("spiralZ");
	}

	override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite){
		var spiralX = getValue(player);
		var spiralY = subVal(sY, player); 
		var spiralZ = subVal(sZ, player) / 100; 

		if (spiralX != 0) { 
			var offset = getSubmodValue("spiralXOffset", player); 
			var period = getSubmodValue("spiralXPeriod", player); 
			var freq = (period + 1) * 0.01; 
			var phase = visualDiff * freq + offset; 

			pos.x += visualDiff * spiralX * 0.1 * Math.cos(phase); 
		} 
		if (spiralY != 0) { 
			var offset = getSubmodValue("spiralYOffset", player); 
			var period = getSubmodValue("spiralYPeriod", player);
			var freq = (period + 1) * 0.01; 
			var phase = visualDiff * freq + offset;

			pos.y += visualDiff * spiralY * 0.1 * Math.sin(phase); 
		} 
		if (spiralZ != 0) { 
			var offset = getSubmodValue("spiralZOffset", player); 
			var period = getSubmodValue("spiralZPeriod", player); 
			var freq = (period + 1) * 0.01; 
			var phase = visualDiff * freq + offset; 
			
			pos.z += visualDiff * spiralZ * 0.1 * Math.sin(phase); 
		} 
		
		var keyCount = PlayField.fields[player].keyCount;
		var column = keyCount > 0 ? data % keyCount : data;

		var amountX = getSubmodValue("schmovinSpiralX", player);
		if (amountX != 0)
			pos.x += Math.cos(getSchmovinAngle("X", beat, visualDiff, player)) * getSchmovinRadius("X", visualDiff, column, player) * amountX;

		var amountY = getSubmodValue("schmovinSpiralY", player);
		if (amountY != 0)
			pos.y += Math.sin(getSchmovinAngle("Y", beat, visualDiff, player)) * getSchmovinRadius("Y", visualDiff, column, player) * amountY;

		var amountZ = getSubmodValue("schmovinSpiralZ", player);
		if (amountZ != 0)
			pos.z += Math.sin(getSchmovinAngle("Z", beat, visualDiff, player)) * getSchmovinRadius("Z", visualDiff, column, player) * amountZ / 1280;

		return pos; 
	}

	function getSchmovinAngle(axis:String, beat:Float, visualDiff:Float, player:Int):Float {
		var speed = getSubmodValue('schmovinSpiral${axis}Speed', player);
		var offset = getSubmodValue('schmovinSpiral${axis}Offset', player);
		return -visualDiff / Conductor.crochet * Math.PI + (speed * beat + offset) * Math.PI / 4;
	}

	function getSchmovinRadius(axis:String, visualDiff:Float, column:Int, player:Int):Float
		return -visualDiff / 4 + getSubmodValue('schmovinSpiral${axis}Spacing', player) * 33.5 * column;
}