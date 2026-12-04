package funkin.game.modchart.modifiers;

class XModifier extends NoteModifier {
    override function getName()
        return 'xmod';

    override function shouldExecute(player:Int, val:Float)
        return true;

    var cXmod:Array<Modifier>;
    var sCmod:Modifier;
    var cCmod:Array<Modifier>;
    var sInX:Modifier;
    var sInY:Modifier;
    var sInZ:Modifier;
    var cInX:Array<Modifier>;
    var cInY:Array<Modifier>;
    var cInZ:Array<Modifier>;
    var _incoming:DrawInstruction = new DrawInstruction();

    override function bind() {
        cXmod = bindColumn('xmod');
        sCmod = submods.get('cmod');
        cCmod = bindColumn('cmod');
        sInX = submods.get('incomingAngleX');
        sInY = submods.get('incomingAngleY');
        sInZ = submods.get('incomingAngleZ');
        cInX = bindColumn('incomingAngleX');
        cInY = bindColumn('incomingAngleY');
        cInZ = bindColumn('incomingAngleZ');
    }

    override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:flixel.FlxSprite)
    {
        var xmod = getValue(player) * colVal(cXmod, data, player);
        var note:Note = (obj is Note) ? cast obj : null;
        var multSpeed:Float = (note != null) ? note.multSpeed : 1;

		var rev = modMgr.reverseMod;
		var reversePercent = rev != null ? rev.getReverseValue(data, player) : 0;
		var mult = MathUtil.scale(reversePercent, 0, 1, 1, -1);

        var speed = xmod * multSpeed;
        var travel = visualDiff * speed;

        var cmod = colVal(cCmod, data, player);
        if (cmod <= 0) cmod = subVal(sCmod, player);
        if (cmod > 0) travel = 0.45 * timeDiff * cmod * multSpeed;

        pos.y += (travel - visualDiff) * mult;

        var angleX = subVal(sInX, player) + colVal(cInX, data, player);
        var angleY = subVal(sInY, player) + colVal(cInY, data, player);
        var angleZ = subVal(sInZ, player) + colVal(cInZ, data, player);

        if (angleX != 0 || angleY != 0 || angleZ != 0) {
            var offset = travel * mult;
            var toRad = Math.PI / 180;
            _incoming.setTo(0, offset, 0);
            MathUtil.rotatePos3D(_incoming, 0, 0, 0, angleX * toRad, angleY * toRad, angleZ * toRad, 1280);
            pos.x += _incoming.x;
            pos.y += _incoming.y - offset;
            pos.z += _incoming.z;
        }

        return pos;
    }

    override function updateNote(beat:Float, daNote:Note, pos:DrawInstruction, player:Int)
    {
        var xmod = getValue(player) * colVal(cXmod, daNote.noteData, player);
        daNote.modSpeed = xmod;
    }

    override function getSubmods()
    {
        var subMods:Array<String> = ['cmod', 'incomingAngleX', 'incomingAngleY', 'incomingAngleZ'];
        for (i in 0...PlayState.SONG.mania+1) {
            subMods.push('xmod$i');
            subMods.push('cmod$i');
            subMods.push('incomingAngleX$i');
            subMods.push('incomingAngleY$i');
            subMods.push('incomingAngleZ$i');
        }

        return subMods;
    }
}