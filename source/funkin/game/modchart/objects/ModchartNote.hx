package funkin.game.modchart.objects;

import flixel.math.FlxPoint;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;

import funkin.objects.FunkinSprite;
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

/**
 * Custom sustain rendering made from reading FunkinModchart's and Troll Engine's code
 */
class ModchartNote extends FunkinSprite {
	static final noExclusions:Array<String> = [];

	public var vec3Cache:DrawInstruction = new DrawInstruction();
	public var defScale:FlxPoint = FlxPoint.get();

	public var z:Float = 0;

	public var mAngle:Float = 0;
	public var bAngle:Float = 0;
	public var visualLength:Float = 0;

	public var extraSusLength:Int = 0;
	public var modSpeed:Float = 1;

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
	var sampleGlowR:Array<Float> = [];
	var sampleGlowG:Array<Float> = [];
	var sampleGlowB:Array<Float> = [];
	var sampleVisualDiffs:Array<Float> = [];

	var walkOffsets:Array<Float> = [];
	var walkX:Array<Float> = [];
	var walkY:Array<Float> = [];
	var walkAlpha:Array<Float> = [];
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
	var pointGlowR:Float = 0;
	var pointGlowG:Float = 0;
	var pointGlowB:Float = 0;

	override function destroy() {
		defScale.put();
		_curveData.point.put();
		super.destroy();
	}

	static inline function getBetween(values:Array<Float>, index:Int, howFar:Float):Float
		return values[index - 1] + (values[index] - values[index - 1]) * howFar;

	function getPointAtTime(note:Note, modManager:Dynamic, player:Int, sampleTime:Float, visualDiff:Float):Void {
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
		pointGlowR = pos.glowR;
		pointGlowG = pos.glowG;
		pointGlowB = pos.glowB;
	}

	inline function saveSamplePoint(visualDiff:Float):Void {
		_curveData.samplesX.push(pointX);
		_curveData.samplesY.push(pointY);
		sampleAlphas.push(pointAlpha);
		sampleGlowR.push(pointGlowR);
		sampleGlowG.push(pointGlowG);
		sampleGlowB.push(pointGlowB);
		sampleVisualDiffs.push(visualDiff);
	}

	inline function saveWalkPoint():Void {
		walkX.push(pointX);
		walkY.push(pointY);
		walkAlpha.push(pointAlpha);
		walkGlowR.push(pointGlowR);
		walkGlowG.push(pointGlowG);
		walkGlowB.push(pointGlowB);
	}

	function makeSamples(note:Note, modManager:Dynamic, player:Int, songSpeed:Float, segmentLength:Float, startFraction:Float, segmentCount:Int):Void {
		_curveData.samplesX.resize(0);
		_curveData.samplesY.resize(0);
		sampleAlphas.resize(0);
		sampleGlowR.resize(0);
		sampleGlowG.resize(0);
		sampleGlowB.resize(0);
		sampleVisualDiffs.resize(0);

		final fullLength:Float = frameHeight * Math.abs(scale.y);

		if (note.isSustainEnd) {
			final startVisualDiff:Float = modManager.getVisPos(Conductor.songPosition, note.strumTime, songSpeed);
			final rawPixelsPerMs:Float = modManager.getVisPos(Conductor.songPosition, note.strumTime + 1, songSpeed) - startVisualDiff;
			final pixelsPerMs:Float = Math.abs(rawPixelsPerMs);
			final direction:Float = rawPixelsPerMs >= 0 ? 1 : -1;

			if (pixelsPerMs > 0.0001 && fullLength > 0.0001) {
				makeSamplesForEnd(note, modManager, player, startFraction, segmentCount, fullLength, startVisualDiff, pixelsPerMs, direction);
				return;
			}
		}

		for (i in 0...segmentCount + 1) {
			final progress:Float = startFraction + (1 - startFraction) * (i / segmentCount);
			final sampleTime:Float = note.strumTime + segmentLength * progress;
			final visualDiff:Float = modManager.getVisPos(Conductor.songPosition, sampleTime, songSpeed);

			getPointAtTime(note, modManager, player, sampleTime, visualDiff);
			saveSamplePoint(visualDiff);
		}
	}

	function makeSamplesForEnd(note:Note, modManager:Dynamic, player:Int, startFraction:Float, segmentCount:Int, fullLength:Float, startVisualDiff:Float, pixelsPerMs:Float, direction:Float):Void {
		walkOffsets.resize(0);
		walkX.resize(0);
		walkY.resize(0);
		walkAlpha.resize(0);
		walkGlowR.resize(0);
		walkGlowG.resize(0);
		walkGlowB.resize(0);
		walkLengths.resize(0);

		walkOffsets.push(0);
		walkLengths.push(0);
		getPointAtTime(note, modManager, player, note.strumTime, startVisualDiff);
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
			sampleGlowR.push(getBetween(walkGlowR, index, howFar));
			sampleGlowG.push(getBetween(walkGlowG, index, howFar));
			sampleGlowB.push(getBetween(walkGlowB, index, howFar));
			sampleVisualDiffs.push(startVisualDiff + direction * getBetween(walkOffsets, index, howFar));
		}
	}

	function makeStripEdges(halfWidth:Float):Void {
		final allX:Array<Float> = _curveData.samplesX;
		final allY:Array<Float> = _curveData.samplesY;
		final count:Int = allX.length;

		_curveData.topX.resize(0);
		_curveData.topY.resize(0);
		_curveData.botX.resize(0);
		_curveData.botY.resize(0);

		for (i in 0...count) {
			final before:Int = (i > 0) ? i - 1 : i;
			final after:Int = (i < count - 1) ? i + 1 : i;

			var dirX:Float = allX[after] - allX[before];
			var dirY:Float = allY[after] - allY[before];
			final lineLength:Float = Math.sqrt(dirX * dirX + dirY * dirY);
			if (lineLength > 0.0001) {
				dirX /= lineLength;
				dirY /= lineLength;
			} else {
				dirX = 0;
				dirY = 1;
			}

			final sideX:Float = -dirY * halfWidth;
			final sideY:Float = dirX * halfWidth;

			_curveData.topX.push(allX[i] + sideX);
			_curveData.topY.push(allY[i] + sideY);
			_curveData.botX.push(allX[i] - sideX);
			_curveData.botY.push(allY[i] - sideY);
		}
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

	inline function setPieceColor(glowR:Float, glowG:Float, glowB:Float, alphaMultiplier:Float):Void {
		final colorTransform:ColorTransform = _curveData.transform;
		colorTransform.redMultiplier = 1 - glowR;
		colorTransform.greenMultiplier = 1 - glowG;
		colorTransform.blueMultiplier = 1 - glowB;
		colorTransform.redOffset = 255 * glowR;
		colorTransform.greenOffset = 255 * glowG;
		colorTransform.blueOffset = 255 * glowB;
		colorTransform.alphaMultiplier = alphaMultiplier;
		colorTransform.alphaOffset = 0;
	}

	function drawSustain() {
		final note:Note = cast this;
		if (frames == null || frame == null) {
			super.draw();
			return;
		}

		final playStateRef:Dynamic = note.createdFrom;
		final modManager:Dynamic = playStateRef.modManager;
		final player:Int = note.playField != null ? note.playField.player : 0;
		final songSpeed:Float = playStateRef.songSpeed;

		var segmentLength:Float = Math.max((playStateRef.initialCrochet + 8) / 4, 10);
		if (!note.isSustainEnd && note.nextNote != null && note.nextNote.isSustainNote)
			segmentLength = Math.max(note.nextNote.strumTime - note.strumTime + 2 + extraSusLength, 1);

		var startFraction:Float = 0;
		if (clipRect != null && frameHeight > 0)
			startFraction = Math.max(0, Math.min(1, clipRect.y / frameHeight));
		if (startFraction >= 1) return;

		final segmentCount:Int = note.playField.sustainSegments;

		makeSamples(note, modManager, player, songSpeed, segmentLength, startFraction, segmentCount);
		makeStripEdges(frameWidth * 0.5 * Math.abs(scale.x));

		final shaderFrame:FlxFrame = (shaders != null && shaders.length > 1) ? renderShaders() : null;
		final textureFrame:FlxFrame = shaderFrame != null ? shaderFrame : frame;
		final textureGraphic:FlxGraphic = textureFrame.parent;
		final shaderToUse:Dynamic = shaderFrame != null ? null : shader;

		final textureWidth:Float = textureGraphic.width;
		final textureHeight:Float = textureGraphic.height;
		final leftU:Float = textureFrame.frame.x / textureWidth;
		final rightU:Float = (textureFrame.frame.x + textureFrame.frame.width) / textureWidth;
		final topV:Float = textureFrame.frame.y / textureHeight;
		final bottomV:Float = (textureFrame.frame.y + textureFrame.frame.height) / textureHeight;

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
				if (skipPassedPieces && sampleVisualDiffs[i - 1] <= 0 && sampleVisualDiffs[i] <= 0) continue;

				final pieceTopV:Float = topV + (bottomV - topV) * (startFraction + (1 - startFraction) * ((i - 1) / segmentCount));
				final pieceBottomV:Float = topV + (bottomV - topV) * (startFraction + (1 - startFraction) * (i / segmentCount));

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

				setPieceColor((sampleGlowR[i - 1] + sampleGlowR[i]) * 0.5, (sampleGlowG[i - 1] + sampleGlowG[i]) * 0.5, (sampleGlowB[i - 1] + sampleGlowB[i]) * 0.5, (sampleAlphas[i - 1] + sampleAlphas[i]) * 0.5 * cameraAlpha * strumAlpha);

				camera.drawTriangles(textureGraphic, vertices, _curveData.indices, uvs, null, _curveData.point, blend, true, antialiasing, _curveData.transform, shaderToUse);
			}
		}
	}
}