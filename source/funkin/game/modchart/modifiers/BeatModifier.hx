package funkin.game.modchart.modifiers;

class BeatModifier extends NoteModifier {
    override function getName()return 'beat';
    var sOffset:Modifier;
    var sPeriod:Modifier;
    var sMult:Modifier;
    var sY:Modifier;
    var sYOffset:Modifier;
    var sYPeriod:Modifier;
    var sYMult:Modifier;
    var sZ:Modifier;
    var sZOffset:Modifier;
    var sZPeriod:Modifier;
    var sZMult:Modifier;

    override function bind(){
        sOffset = submods.get('beatOffset');
        sPeriod = submods.get('beatPeriod');
        sMult = submods.get('beatMult');
        sY = submods.get('beatY');
        sYOffset = submods.get('beatYOffset');
        sYPeriod = submods.get('beatYPeriod');
        sYMult = submods.get('beatYMult');
        sZ = submods.get('beatZ');
        sZOffset = submods.get('beatZOffset');
        sZPeriod = submods.get('beatZPeriod');
        sZMult = submods.get('beatZMult');
    }

    function getShift(visualDiff:Float, offset:Float, period:Float, multiplier:Float):Float {
        var accelTime:Float = 0.3;
        var totalTime:Float = 0.7;
        var beat = (Conductor.curDecBeat + accelTime + offset) * (1 + multiplier);
        var evenBeat = beat%2!=0;

        if(beat<0 || period == -1)return 0;

        beat -= Math.floor(beat);
        beat += 1;
        beat -= Math.floor(beat);
        if(beat>=totalTime)return 0;
        
        var amount:Float = 0;
        if(beat<accelTime){
            amount = MathUtil.scale(beat, 0, accelTime, 0, 1);
            amount *= amount;
        }else{
            amount = MathUtil.scale(beat, accelTime, totalTime, 1, 0);
            amount = 1 - (1-amount) * (1-amount);
        }
        if(evenBeat)amount*=-1;

        return 40*amount*Math.sin((visualDiff / (30 * (1 + period))) + Math.PI/2);
    }

    override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:DrawInstruction, data:Int, player:Int, obj:FlxSprite){
        var x = getValue(player);
        var y = subVal(sY, player);
        var z = subVal(sZ, player);

        if(x != 0)
            pos.x += x * getShift(visualDiff, subVal(sOffset, player), subVal(sPeriod, player), subVal(sMult, player));
        if(y != 0)
            pos.y += y * getShift(visualDiff, subVal(sYOffset, player), subVal(sYPeriod, player), subVal(sYMult, player));
        if(z != 0)
            pos.z += z * getShift(visualDiff, subVal(sZOffset, player), subVal(sZPeriod, player), subVal(sZMult, player)) / 1280;

        return pos;
    }

    override function getSubmods(){
        var subMods:Array<String> = [
            'beatOffset', 'beatPeriod', 'beatMult',
            'beatY', 'beatYOffset', 'beatYPeriod', 'beatYMult',
            'beatZ', 'beatZOffset', 'beatZPeriod', 'beatZMult'
        ];
        return subMods;
    }
}
