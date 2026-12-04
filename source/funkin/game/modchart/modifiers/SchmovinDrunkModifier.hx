package funkin.game.modchart.modifiers;

private class SchmovinTerm {
	public var kind:Int;
	public var axis:Int;
	public var tangent:Bool;
	public var amount:Modifier;
	public var offset:Modifier;
	public var speed:Modifier;
	public var period:Modifier;

	public function new(kind:Int, axis:Int, tangent:Bool) {
		this.kind = kind;
		this.axis = axis;
		this.tangent = tangent;
	}
}

class SchmovinDrunkModifier extends NoteModifier {
	override function getName() return 'schmovinDrunk';

	var terms:Array<SchmovinTerm>;

	static function termName(kind:Int, axis:Int, tangent:Bool):String
		return 'schmovin' + ['Drunk', 'Tipsy', 'Bumpy'][kind] + (tangent ? 'Tan' : '') + (axis == kind ? '' : ['X', 'Y', 'Z'][axis]);

	static function termParams(kind:Int):Array<String>
		return switch (kind) {
			case 0: ['Offset', 'Period', 'Speed'];
			case 1: ['Offset', 'Speed'];
			default: ['Offset', 'Period'];
		}

	override function bind() {
		terms = [];
		for (tangent in [false, true])
			for (kind in 0...3)
				for (axis in 0...3) {
					var name = termName(kind, axis, tangent);
					var term = new SchmovinTerm(kind, axis, tangent);
					term.amount = name == 'schmovinDrunk' ? this : submods.get(name);
					term.offset = submods.get(name + 'Offset');
					term.speed = submods.get(name + 'Speed');
					term.period = submods.get(name + 'Period');
					terms.push(term);
				}
	}

	override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite) {
		var keyCount = PlayField.fields[player].keyCount;
		var column = keyCount > 0 ? data % keyCount : data;

		for (term in terms) {
			var amount = subVal(term.amount, player);
			if (amount == 0) continue;

			var offset = subVal(term.offset, player);
			var speed = 1 + subVal(term.speed, player);
			var period = 1 + subVal(term.period, player);

			var angle:Float = 0;
			var size:Float = Note.swagWidth * 0.5;

			switch (term.kind) {
				case 0:
					angle = (beat * speed) / 4 * Math.PI + column * 0.5 + offset + (visualDiff * period) / 222 * Math.PI;
				case 1:
					angle = (beat * speed) / 4 * Math.PI + column + offset;
				default:
					var length = 300 + 300 * period;
					if (length == 0) continue;
					angle = visualDiff / length * Math.PI * 2 + offset;
					size = Note.swagWidth;
			}

			var value = (term.tangent ? Math.tan(angle) : Math.sin(angle)) * size * amount;

			switch (term.axis) {
				case 0: pos.x += value;
				case 1: pos.y += value;
				default: pos.z += value / 1280;
			}
		}

		return pos;
	}

	override function getSubmods() {
		var subMods:Array<String> = [];
		for (tangent in [false, true])
			for (kind in 0...3)
				for (axis in 0...3) {
					var name = termName(kind, axis, tangent);
					if (name != 'schmovinDrunk') subMods.push(name);
					for (param in termParams(kind))
						subMods.push(name + param);
				}
		return subMods;
	}
}
