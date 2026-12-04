package funkin.game.modchart.modifiers;

class WiggleModifier extends NoteModifier {
	override function getName() return 'wiggle';

	var sHolds:Modifier;
	var sSpeed:Modifier;

	override function bind() {
		sHolds = submods.get('wiggleHolds');
		sSpeed = submods.get('wiggleSpeed');
	}

	override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite) {
		var amount = getValue(player);
		var note:Note = (obj is Note) ? cast obj : null;
		if (note != null && note.isSustainNote)
			amount += subVal(sHolds, player);

		if (amount != 0)
			pos.x += Math.sin((visualDiff / FlxG.height) * subVal(sSpeed, player)) * amount * 250;

		return pos;
	}

	override function getSubmods()
		return ['wiggleHolds', 'wiggleSpeed'];
}
