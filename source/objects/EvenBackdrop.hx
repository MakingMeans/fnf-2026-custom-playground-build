package objects;

import flixel.addons.display.FlxBackdrop;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxMatrix;

using flixel.util.FlxColorTransformUtil;

/**
 * Un FlxBackdrop para dibujos animados con el atlas recortado (24/12/2026, por Unbeatable): el de flixel-addons 3.2.2 separa las copias por el trozo
 * recortado del fotograma, asi que salen mas juntas de lo que tocan y bailan al animarse. Este las separa siempre por el fotograma entero, que es con
 * lo que ya calcula donde empieza la fila.
 */
class EvenBackdrop extends FlxBackdrop
{
	override function drawComplex(camera:FlxCamera)
	{
		if (repeatAxes == NONE || drawBlit || !FlxG.renderTile)
		{
			super.drawComplex(camera);
			return;
		}
		_frame.prepareMatrix(_matrix, FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);
		if (bakedRotationAngle <= 0)
		{
			updateTrig();
			if (angle != 0) _matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}
		var tinted:Bool = alpha != 1 || color != 0xffffff;
		var offsets:Bool = colorTransform != null && colorTransform.hasRGBAOffsets();
		var item = camera.startQuadBatch(graphic, tinted, offsets, blend, antialiasing, shader);

		getScreenPosition(_point, camera).subtractPoint(offset);
		var tileX:Float = (frameWidth + spacing.x) * scale.x;
		var tileY:Float = (frameHeight + spacing.y) * scale.y;
		var countX:Int = 1;
		var countY:Int = 1;
		final view = camera.getViewMarginRect();
		final bounds = getScreenBounds(camera);
		if (repeatAxes.x)
		{
			final left:Float = modMin(bounds.right, tileX, view.left) - bounds.width;
			final right:Float = modMax(bounds.left, tileX, view.right) + tileX;
			countX = Math.round((right - left) / tileX);
			_point.x = left + _point.x - bounds.x;
		}
		if (repeatAxes.y)
		{
			final top:Float = modMin(bounds.bottom, tileY, view.top) - bounds.height;
			final bottom:Float = modMax(bounds.top, tileY, view.bottom) + tileY;
			countY = Math.round((bottom - top) / tileY);
			_point.y = top + _point.y - bounds.y;
		}
		view.put();
		bounds.put();
		_point.addPoint(origin);

		final mat:FlxMatrix = new FlxMatrix();
		for (cx in 0...countX) for (cy in 0...countY)
		{
			mat.copyFrom(_matrix);
			mat.translate(_point.x + tileX * cx, _point.y + tileY * cy);
			if (isPixelPerfectRender(camera))
			{
				mat.tx = Math.floor(mat.tx);
				mat.ty = Math.floor(mat.ty);
			}
			item.addQuad(_frame, mat, colorTransform);
		}
	}
}
