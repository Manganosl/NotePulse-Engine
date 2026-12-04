package funkin.game.modchart.modifiers;

class FieldModifier extends NoteModifier {
	override function getName() return 'fieldX';
	override function getOrder() return Modifier.ModifierOrder.LAST + 50;

	var sY:Modifier;
	var sZ:Modifier;
	var sPitch:Modifier;
	var sYaw:Modifier;
	var sRoll:Modifier;

	override function bind() {
		sY = submods.get('fieldY');
		sZ = submods.get('fieldZ');
		sPitch = submods.get('fieldPitch');
		sYaw = submods.get('fieldYaw');
		sRoll = submods.get('fieldRoll');
	}

	override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite) {
		var pitch = subVal(sPitch, player);
		var yaw = subVal(sYaw, player);
		var roll = subVal(sRoll, player);

		if (pitch != 0 || yaw != 0 || roll != 0) {
			var toRad = Math.PI / 180;
			var halfSize = Note.swagWidth / 2;
			MathUtil.rotatePos3D(pos, (FlxG.width / 2) - halfSize, (FlxG.height / 2) - halfSize, 0, pitch * toRad, yaw * toRad, roll * toRad, 1280);

			var note:Note = (obj is Note) ? cast obj : null;
			if (note == null || !note.isSustainNote)
				pos.addAngle(pitch, yaw, roll);
		}

		pos.x += getValue(player);
		pos.y += subVal(sY, player);
		pos.z += subVal(sZ, player) / 1280;

		return pos;
	}

	override function getSubmods()
		return ['fieldY', 'fieldZ', 'fieldPitch', 'fieldYaw', 'fieldRoll'];
}
