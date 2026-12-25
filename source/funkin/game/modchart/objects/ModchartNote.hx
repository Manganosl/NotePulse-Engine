package funkin.game.modchart.objects;

import flixel.math.FlxPoint;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;

import funkin.objects.FunkinSprite;
import funkin.game.modchart.ModManager;
import funkin.game.modchart.math.DrawInstruction;
import funkin.game.modchart.math.MathUtil;

import flixel.graphics.tile.FlxDrawTrianglesItem.DrawData;
import openfl.geom.ColorTransform;

typedef CurveData = {
	var vertices:DrawData<Float>;
	var indices:DrawData<Int>;
	var UVT:DrawData<Float>;
	var samplesX:Array<Float>;
	var samplesY:Array<Float>;
	var topX:Array<Float>;
	var topY:Array<Float>;
	var botX:Array<Float>;
	var botY:Array<Float>;
	var point:FlxPoint;
	var transform:ColorTransform;
}

class ModchartNote extends FunkinSprite {
	static final noExclusions:Array<String> = [];

	public static var maxSegmentLength:Float = 150;
	public static var maxSubdivisions:Int = 5;
	public static var maxSamples:Int = 64;
	public static var breakLength:Float = 1500;

	public static inline function getHoldLength(initialCrochet:Float, overlap:Float):Float
		return Math.max((initialCrochet + overlap * 4) / 4, 10);

	public var vec3Cache:DrawInstruction = new DrawInstruction();
	public var defScale:FlxPoint = FlxPoint.get();

	public var z:Float = 0;

	public var mAngle:Float = 0;
	public var bAngle:Float = 0;
	public var visualLength:Float = 0;

	public var extraSusLength:Int = 0;
	public var modSpeed:Float = 1;
	public var followTicks:Int = -1;

	var _curveData:CurveData = {
		vertices: new DrawData<Float>(),
		indices: DrawData.ofArray([0, 1, 2, 1, 3, 2]),
		UVT: new DrawData<Float>(),
		samplesX: [],
		samplesY: [],
		topX: [],
		topY: [],
		botX: [],
		botY: [],
		point: FlxPoint.get(),
		transform: new ColorTransform()
	}

	var sampleAlphas:Array<Float> = [];
	var sampleHalfWidth:Array<Float> = [];
	var sampleGlowR:Array<Float> = [];
	var sampleGlowG:Array<Float> = [];
	var sampleGlowB:Array<Float> = [];
	var sampleVisualDiffs:Array<Float> = [];
	var sampleProgress:Array<Float> = [];
	var sampleBroken:Array<Bool> = [];

	var walkOffsets:Array<Float> = [];
	var walkX:Array<Float> = [];
	var walkY:Array<Float> = [];
	var walkAlpha:Array<Float> = [];
	var walkHalfWidth:Array<Float> = [];
	var walkGlowR:Array<Float> = [];
	var walkGlowG:Array<Float> = [];
	var walkGlowB:Array<Float> = [];
	var walkLengths:Array<Float> = [];

	var cameraTopX:Array<Float> = [];
	var cameraTopY:Array<Float> = [];
	var cameraBottomX:Array<Float> = [];
	var cameraBottomY:Array<Float> = [];

	var pointX:Float = 0;
	var pointY:Float = 0;
	var pointAlpha:Float = 1;
	var pointHalfWidth:Float = 1;
	var pointGlowR:Float = 0;
	var pointGlowG:Float = 0;
	var pointGlowB:Float = 0;

	var edgeTicks:Int = -1;
	var edgeSongPosition:Float = -1;
	var edgeX:Float = 0;
	var edgeY:Float = 0;
	var edgeAlpha:Float = 1;
	var edgeHalfWidth:Float = 0;
	var edgeGlowR:Float = 0;
	var edgeGlowG:Float = 0;
	var edgeGlowB:Float = 0;
	var edgeDirX:Float = 0;
	var edgeDirY:Float = 1;

	var usesStartEdge:Bool = false;
	var usesEndEdge:Bool = false;
	var extendsPastEnd:Bool = false;
	var startDirX:Float = 0;
	var startDirY:Float = 1;
	var endDirX:Float = 0;
	var endDirY:Float = 1;

	override function destroy() {
		defScale.put();
		_curveData.point.put();
		super.destroy();
	}

	static inline function getBetween(values:Array<Float>, index:Int, howFar:Float):Float
		return values[index - 1] + (values[index] - values[index - 1]) * howFar;

	function getPointAtTime(note:Note, modManager:ModManager, player:Int, sampleTime:Float, visualDiff:Float){
		final timeDifference:Float = sampleTime - Conductor.songPosition;
		final sampleBeat:Float = Conductor.getStep(sampleTime) / 4;

		final pos:DrawInstruction = modManager.getPos(note.strumTime, visualDiff, timeDifference, sampleBeat, note.noteData, player, this, noExclusions, vec3Cache);
		var newX:Float = pos.x + note.offsetX;
		var newY:Float = pos.y + note.offsetY;
		if (note.parent != null) {
			newX += note.parent.width / 2 - width / 2;
			newY += note.parent.height / 2;
		}
		newY += note.strum.y - 50;

		pointX = newX + (origin.x - offset.x);
		pointY = newY + (origin.y - offset.y);
		pointAlpha = pos.alpha;
		pointHalfWidth = frameWidth * 0.5 * Math.abs(pos.scaleX * defScale.x);
		pointGlowR = pos.glowR;
		pointGlowG = pos.glowG;
		pointGlowB = pos.glowB;
	}

	function measureStartEdge(modManager:ModManager, player:Int, songSpeed:Float){
		if (edgeTicks == FlxG.game.ticks && edgeSongPosition == Conductor.songPosition) return;
		edgeTicks = FlxG.game.ticks;
		edgeSongPosition = Conductor.songPosition;

		final note:Note = cast this;
		final startVisualDiff:Float = modManager.getVisPos(Conductor.songPosition, note.strumTime, songSpeed);
		getPointAtTime(note, modManager, player, note.strumTime, startVisualDiff);

		edgeX = pointX;
		edgeY = pointY;
		edgeAlpha = pointAlpha;
		edgeHalfWidth = pointHalfWidth;
		edgeGlowR = pointGlowR;
		edgeGlowG = pointGlowG;
		edgeGlowB = pointGlowB;

		final laterTime:Float = note.strumTime + 1;
		getPointAtTime(note, modManager, player, laterTime, modManager.getVisPos(Conductor.songPosition, laterTime, songSpeed));

		final diffX:Float = pointX - edgeX;
		final diffY:Float = pointY - edgeY;
		final lineLength:Float = Math.sqrt(diffX * diffX + diffY * diffY);
		if (lineLength > 0.0001) {
			edgeDirX = diffX / lineLength;
			edgeDirY = diffY / lineLength;
		} else {
			edgeDirX = 0;
			edgeDirY = 1;
		}
	}

	inline function loadEdge(owner:ModchartNote){
		pointX = owner.edgeX;
		pointY = owner.edgeY;
		pointAlpha = owner.edgeAlpha;
		pointHalfWidth = owner.edgeHalfWidth;
		pointGlowR = owner.edgeGlowR;
		pointGlowG = owner.edgeGlowG;
		pointGlowB = owner.edgeGlowB;
	}

	inline function saveSamplePoint(visualDiff:Float, progress:Float):Void {
		_curveData.samplesX.push(pointX);
		_curveData.samplesY.push(pointY);
		sampleAlphas.push(pointAlpha);
		sampleHalfWidth.push(pointHalfWidth);
		sampleGlowR.push(pointGlowR);
		sampleGlowG.push(pointGlowG);
		sampleGlowB.push(pointGlowB);
		sampleVisualDiffs.push(visualDiff);
		sampleProgress.push(progress);
	}

	inline function saveWalkPoint():Void {
		walkX.push(pointX);
		walkY.push(pointY);
		walkAlpha.push(pointAlpha);
		walkHalfWidth.push(pointHalfWidth);
		walkGlowR.push(pointGlowR);
		walkGlowG.push(pointGlowG);
		walkGlowB.push(pointGlowB);
	}

	function makeSamples(note:Note, modManager:ModManager, player:Int, songSpeed:Float, segmentLength:Float, startFraction:Float, segmentCount:Int):Void {
		_curveData.samplesX.resize(0);
		_curveData.samplesY.resize(0);
		sampleAlphas.resize(0);
		sampleHalfWidth.resize(0);
		sampleGlowR.resize(0);
		sampleGlowG.resize(0);
		sampleGlowB.resize(0);
		sampleVisualDiffs.resize(0);
		sampleProgress.resize(0);

		final fullLength:Float = frameHeight * Math.abs(scale.y);

		usesStartEdge = startFraction <= 0;
		extendsPastEnd = !note.isSustainEnd;
		usesEndEdge = !note.isSustainEnd && extraSusLength == 0 && note.nextNote != null && note.nextNote.isSustainNote
			&& note.nextNote.exists && note.nextNote.followTicks == followTicks;

		if (usesStartEdge) {
			measureStartEdge(modManager, player, songSpeed);
			startDirX = edgeDirX;
			startDirY = edgeDirY;
		}
		if (usesEndEdge) {
			note.nextNote.measureStartEdge(modManager, player, songSpeed);
			endDirX = note.nextNote.edgeDirX;
			endDirY = note.nextNote.edgeDirY;
		}

		if(note.isSustainEnd){
			final startVisualDiff:Float = modManager.getVisPos(Conductor.songPosition, note.strumTime, songSpeed);
			final rawPixelsPerMs:Float = modManager.getVisPos(Conductor.songPosition, note.strumTime + 1, songSpeed) - startVisualDiff;
			final pixelsPerMs:Float = Math.abs(rawPixelsPerMs);
			final direction:Float = rawPixelsPerMs >= 0 ? 1 : -1;

			if(pixelsPerMs > 0.0001 && fullLength > 0.0001){
				walkOffsets.resize(0);
				walkX.resize(0);
				walkY.resize(0);
				walkAlpha.resize(0);
				walkHalfWidth.resize(0);
				walkGlowR.resize(0);
				walkGlowG.resize(0);
				walkGlowB.resize(0);
				walkLengths.resize(0);

				walkOffsets.push(0);
				walkLengths.push(0);
				if (usesStartEdge) loadEdge(this);
				else getPointAtTime(note, modManager, player, note.strumTime, startVisualDiff);
				saveWalkPoint();

				final stepLength:Float = fullLength / (segmentCount * 4);
				final maxSteps:Int = segmentCount * 4 * 8;
				var distanceWalked:Float = 0;
				var stepNumber:Int = 0;
				while (distanceWalked < fullLength && stepNumber < maxSteps) {
					stepNumber++;
					final pixelsFromStart:Float = stepLength * stepNumber;
					getPointAtTime(note, modManager, player, note.strumTime + pixelsFromStart / pixelsPerMs, startVisualDiff + direction * pixelsFromStart);

					final last:Int = walkX.length - 1;
					final diffX:Float = pointX - walkX[last];
					final diffY:Float = pointY - walkY[last];
					distanceWalked += Math.sqrt(diffX * diffX + diffY * diffY);

					walkOffsets.push(pixelsFromStart);
					saveWalkPoint();
					walkLengths.push(distanceWalked);
				}

				if (distanceWalked < fullLength) {
					final count:Int = walkX.length;
					final last:Int = count - 1;
					var endDirX:Float = 0;
					var endDirY:Float = 1;
					if (count >= 2) {
						final lastDiffX:Float = walkX[last] - walkX[count - 2];
						final lastDiffY:Float = walkY[last] - walkY[count - 2];
						final lineLength:Float = Math.sqrt(lastDiffX * lastDiffX + lastDiffY * lastDiffY);
						if (lineLength > 0.0001) {
							endDirX = lastDiffX / lineLength;
							endDirY = lastDiffY / lineLength;
						}
					}
					final missingLength:Float = fullLength - distanceWalked;
					walkOffsets.push(walkOffsets[last]);
					walkX.push(walkX[last] + endDirX * missingLength);
					walkY.push(walkY[last] + endDirY * missingLength);
					walkAlpha.push(walkAlpha[last]);
					walkHalfWidth.push(walkHalfWidth[last]);
					walkGlowR.push(walkGlowR[last]);
					walkGlowG.push(walkGlowG[last]);
					walkGlowB.push(walkGlowB[last]);
					walkLengths.push(fullLength);
				}

				var index:Int = 1;
				for (i in 0...segmentCount + 1) {
					final targetLength:Float = fullLength * (startFraction + (1 - startFraction) * (i / segmentCount));
					while (index < walkLengths.length - 1 && walkLengths[index] < targetLength) index++;

					final lengthBefore:Float = walkLengths[index - 1];
					final lengthAfter:Float = walkLengths[index];
					final howFar:Float = (lengthAfter - lengthBefore) > 0.00001 ? Math.max(0, Math.min(1, (targetLength - lengthBefore) / (lengthAfter - lengthBefore))) : 0;

					_curveData.samplesX.push(getBetween(walkX, index, howFar));
					_curveData.samplesY.push(getBetween(walkY, index, howFar));
					sampleAlphas.push(getBetween(walkAlpha, index, howFar));
					sampleHalfWidth.push(getBetween(walkHalfWidth, index, howFar));
					sampleGlowR.push(getBetween(walkGlowR, index, howFar));
					sampleGlowG.push(getBetween(walkGlowG, index, howFar));
					sampleGlowB.push(getBetween(walkGlowB, index, howFar));
					sampleVisualDiffs.push(startVisualDiff + direction * getBetween(walkOffsets, index, howFar));
					sampleProgress.push(startFraction + (1 - startFraction) * (i / segmentCount));
				}
				return;
			}
		}

		final firstTime:Float = note.strumTime + segmentLength * startFraction;
		final firstVisualDiff:Float = modManager.getVisPos(Conductor.songPosition, firstTime, songSpeed);
		if (usesStartEdge) loadEdge(this);
		else getPointAtTime(note, modManager, player, firstTime, firstVisualDiff);
		saveSamplePoint(firstVisualDiff, startFraction);

		for (i in 1...segmentCount + 1) {
			final fromProgress:Float = startFraction + (1 - startFraction) * ((i - 1) / segmentCount);
			final toProgress:Float = startFraction + (1 - startFraction) * (i / segmentCount);
			addSamplesUpTo(note, modManager, player, songSpeed, segmentLength, fromProgress, toProgress, 0, i == segmentCount);
		}
	}

	function addSamplesUpTo(note:Note, modManager:ModManager, player:Int, songSpeed:Float, segmentLength:Float, fromProgress:Float, toProgress:Float, depth:Int, isLastInterval:Bool):Void {
		final sampleTime:Float = note.strumTime + segmentLength * toProgress;
		final visualDiff:Float = modManager.getVisPos(Conductor.songPosition, sampleTime, songSpeed);
		if (isLastInterval && usesEndEdge) loadEdge(note.nextNote);
		else getPointAtTime(note, modManager, player, sampleTime, visualDiff);

		final last:Int = _curveData.samplesX.length - 1;
		final diffX:Float = pointX - _curveData.samplesX[last];
		final diffY:Float = pointY - _curveData.samplesY[last];
		final distance:Float = Math.sqrt(diffX * diffX + diffY * diffY);

		final tooStretched:Bool = !(distance <= maxSegmentLength);
		if (tooStretched && depth < maxSubdivisions && _curveData.samplesX.length < maxSamples) {
			final middleProgress:Float = (fromProgress + toProgress) * 0.5;
			addSamplesUpTo(note, modManager, player, songSpeed, segmentLength, fromProgress, middleProgress, depth + 1, false);
			addSamplesUpTo(note, modManager, player, songSpeed, segmentLength, middleProgress, toProgress, depth + 1, isLastInterval);
			return;
		}

		saveSamplePoint(visualDiff, toProgress);
	}

	function moveToCamera(fromX:Array<Float>, fromY:Array<Float>, toX:Array<Float>, toY:Array<Float>, scrollX:Float, scrollY:Float, cameraCenterX:Float, cameraCenterY:Float, cosAngle:Float, sinAngle:Float):Void {
		toX.resize(0);
		toY.resize(0);
		for (i in 0...fromX.length) {
			final relX:Float = fromX[i] - scrollX - cameraCenterX;
			final relY:Float = fromY[i] - scrollY - cameraCenterY;
			toX.push(relX * cosAngle - relY * sinAngle + cameraCenterX);
			toY.push(relX * sinAngle + relY * cosAngle + cameraCenterY);
		}
	}

	function drawSustain(){
		final note:Note = cast this;
		if (frames == null || frame == null) {
			super.draw();
			return;
		}

		final noteHost:NoteHost = note.createdFrom;
		final modManager:ModManager = noteHost.getModManager();
		final player:Int = note.playField != null ? note.playField.player : 0;
		final songSpeed:Float = noteHost.getSongSpeed();

		var segmentLength:Float = getHoldLength(noteHost.getInitialCrochet(), 0);
		if (!note.isSustainEnd && note.nextNote != null && note.nextNote.isSustainNote)
			segmentLength = Math.max(note.nextNote.strumTime - note.strumTime + extraSusLength, 1);

		var startFraction:Float = 0;
		if(clipRect != null && frameHeight > 0)
			startFraction = Math.max(0, Math.min(1, clipRect.y / frameHeight));
		if(startFraction >= 1) return;

		final segmentCount:Int = note.playField.sustainSegments;
		makeSamples(note, modManager, player, songSpeed, segmentLength, startFraction, segmentCount);

		sampleBroken.resize(0);
		sampleBroken.push(false);
		for (i in 1..._curveData.samplesX.length) {
			final diffX:Float = _curveData.samplesX[i] - _curveData.samplesX[i - 1];
			final diffY:Float = _curveData.samplesY[i] - _curveData.samplesY[i - 1];
			final distance:Float = Math.sqrt(diffX * diffX + diffY * diffY);
			sampleBroken.push(!(distance <= breakLength));
		}

		final allX:Array<Float> = _curveData.samplesX;
		final allY:Array<Float> = _curveData.samplesY;
		final count:Int = allX.length;

		_curveData.topX.resize(0);
		_curveData.topY.resize(0);
		_curveData.botX.resize(0);
		_curveData.botY.resize(0);

		for(i in 0...count){
			var dirX:Float;
			var dirY:Float;
			if(i == 0 && usesStartEdge){
				dirX = startDirX;
				dirY = startDirY;
			} else if(i == count - 1 && usesEndEdge){
				dirX = endDirX;
				dirY = endDirY;
			} else {
				final before:Int = (i > 0 && !sampleBroken[i]) ? i - 1 : i;
				final after:Int = (i < count - 1 && !sampleBroken[i + 1]) ? i + 1 : i;

				dirX = allX[after] - allX[before];
				dirY = allY[after] - allY[before];
				final lineLength:Float = Math.sqrt(dirX * dirX + dirY * dirY);
				if(lineLength > 0.0001){
					dirX /= lineLength;
					dirY /= lineLength;
				} else {
					dirX = 0;
					dirY = 1;
				}
			}

			final halfWidth:Float = sampleHalfWidth[i];
			final sideX:Float = -dirY * halfWidth;
			final sideY:Float = dirX * halfWidth;

			final pushForward:Float = (i == count - 1 && extendsPastEnd) ? 1 : 0;
			final forwardX:Float = dirX * pushForward;
			final forwardY:Float = dirY * pushForward;

			_curveData.topX.push(allX[i] + sideX + forwardX);
			_curveData.topY.push(allY[i] + sideY + forwardY);
			_curveData.botX.push(allX[i] - sideX + forwardX);
			_curveData.botY.push(allY[i] - sideY + forwardY);
		}

		final shaderFrame:FlxFrame = (shaders != null && shaders.length > 1) ? renderShaders() : null;
		final textureFrame:FlxFrame = shaderFrame != null ? shaderFrame : frame;
		final textureGraphic:FlxGraphic = textureFrame.parent;
		final shaderToUse:Dynamic = shaderFrame != null ? null : shader;

		final textureWidth:Float = textureGraphic.width;
		final textureHeight:Float = textureGraphic.height;
		final insetU:Float = textureWidth;
		final insetV:Float = textureHeight;
		final leftU:Float = textureFrame.frame.x / textureWidth + insetU;
		final rightU:Float = (textureFrame.frame.x + textureFrame.frame.width) / textureWidth - insetU;
		final topV:Float = textureFrame.frame.y / textureHeight + insetV;
		final bottomV:Float = (textureFrame.frame.y + textureFrame.frame.height) / textureHeight - insetV;

		final sampleCount:Int = _curveData.samplesX.length;
		final vertices:DrawData<Float> = _curveData.vertices;
		final uvs:DrawData<Float> = _curveData.UVT;
		final strumAlpha:Float = note.copyAlpha ? note.strum.alpha : 1;
		final skipPassedPieces:Bool = note.strum.sustainReduce && note.wasGoodHit;

		for (camera in cameras) {
			if (camera == null || !camera.visible || !camera.exists) continue;

			final cameraAngleRad:Float = camera.angle * (Math.PI / 180);
			final cosAngle:Float = Math.cos(cameraAngleRad);
			final sinAngle:Float = Math.sin(cameraAngleRad);
			final scrollX:Float = camera.scroll.x * scrollFactor.x;
			final scrollY:Float = camera.scroll.y * scrollFactor.y;
			final cameraCenterX:Float = camera.width * 0.5;
			final cameraCenterY:Float = camera.height * 0.5;

			moveToCamera(_curveData.topX, _curveData.topY, cameraTopX, cameraTopY, scrollX, scrollY, cameraCenterX, cameraCenterY, cosAngle, sinAngle);
			moveToCamera(_curveData.botX, _curveData.botY, cameraBottomX, cameraBottomY, scrollX, scrollY, cameraCenterX, cameraCenterY, cosAngle, sinAngle);

			final cameraAlpha:Float = MathUtil.clamp(alpha * camera.alpha, 0, 1);

			_curveData.point.set(0, 0);

			for (i in 1...sampleCount) {
				if (sampleBroken[i]) continue;
				if (skipPassedPieces && sampleVisualDiffs[i - 1] <= 0 && sampleVisualDiffs[i] <= 0) continue;

				final pieceTopV:Float = topV + (bottomV - topV) * sampleProgress[i - 1];
				final pieceBottomV:Float = topV + (bottomV - topV) * sampleProgress[i];

				vertices.length = 0;
				vertices.push(cameraTopX[i - 1]);
				vertices.push(cameraTopY[i - 1]);
				vertices.push(cameraBottomX[i - 1]);
				vertices.push(cameraBottomY[i - 1]);
				vertices.push(cameraTopX[i]);
				vertices.push(cameraTopY[i]);
				vertices.push(cameraBottomX[i]);
				vertices.push(cameraBottomY[i]);

				uvs.length = 0;
				uvs.push(leftU);
				uvs.push(pieceTopV);
				uvs.push(rightU);
				uvs.push(pieceTopV);
				uvs.push(leftU);
				uvs.push(pieceBottomV);
				uvs.push(rightU);
				uvs.push(pieceBottomV);

				final colorTransform:ColorTransform = _curveData.transform;
				colorTransform.redMultiplier = 1 - (sampleGlowR[i - 1] + sampleGlowR[i]) * 0.5;
				colorTransform.greenMultiplier = 1 - (sampleGlowG[i - 1] + sampleGlowG[i]) * 0.5;
				colorTransform.blueMultiplier = 1 - (sampleGlowB[i - 1] + sampleGlowB[i]) * 0.5;
				colorTransform.redOffset = 255 * (sampleGlowR[i - 1] + sampleGlowR[i]) * 0.5;
				colorTransform.greenOffset = 255 * (sampleGlowG[i - 1] + sampleGlowG[i]) * 0.5;
				colorTransform.blueOffset = 255 * (sampleGlowB[i - 1] + sampleGlowB[i]) * 0.5;
				colorTransform.alphaMultiplier = (sampleAlphas[i - 1] + sampleAlphas[i]) * 0.5 * cameraAlpha * strumAlpha;
				colorTransform.alphaOffset = 0;

				camera.drawTriangles(textureGraphic, vertices, _curveData.indices, uvs, null,
					_curveData.point, blend, true, antialiasing, _curveData.transform, shaderToUse);
			}
		}
	}
}
