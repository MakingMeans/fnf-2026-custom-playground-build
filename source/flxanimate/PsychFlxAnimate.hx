package flxanimate;

import flixel.util.FlxDestroyUtil;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flxanimate.frames.FlxAnimateFrames;
import flxanimate.data.AnimationData;
import flxanimate.FlxAnimate as OriginalFlxAnimate;

/** Un lienzo de filtros apartado: el dibujo y los dos mapas de bits con los que trabaja la libreria. */
private typedef FilterCanvas = {frame:flixel.graphics.frames.FlxFrame, bmp1:openfl.display.BitmapData, bmp2:openfl.display.BitmapData};

class PsychFlxAnimate extends OriginalFlxAnimate
{
	/** Marca que `tools/ports/vslice.py` pone en `IN` a los simbolos que Animate pinta en modo «sumar» (el fuego de la olla de Winter Horrorland). La
	 *  libreria solo sabe mezclar pasando cada simbolo por un lienzo aparte; aqui se cambia la mezcla de sus piezas y ya esta. */
	static inline var ADD_MARK:String = 'mz-add';
	var hasAdd:Bool = false;
	var adding:Bool = false;

	override function parseElement(instance:flxanimate.animate.FlxElement, m:flixel.math.FlxMatrix, colorFilter:openfl.geom.ColorTransform,
		?filterInstance:{?instance:flxanimate.animate.FlxElement} = null, ?cameras:Array<flixel.FlxCamera> = null, ?scrollFactor:flixel.math.FlxPoint = null)
	{
		if (!hasAdd || adding || instance == null || instance.symbol == null || instance.symbol.instance != ADD_MARK)
		{
			super.parseElement(instance, m, colorFilter, filterInstance, cameras, scrollFactor);
			return;
		}
		adding = true;
		super.parseElement(instance, m, colorFilter, filterInstance, cameras, scrollFactor);
		adding = false;
	}

	override function drawLimb(limb:flixel.graphics.frames.FlxFrame, _matrix:flixel.math.FlxMatrix, ?colorTransform:openfl.geom.ColorTransform = null,
		filterin:Bool = false, ?blendMode:openfl.display.BlendMode, ?scrollFactor:flixel.math.FlxPoint = null, cameras:Array<flixel.FlxCamera> = null)
	{
		if (adding && (blendMode == null || blendMode == openfl.display.BlendMode.NORMAL)) blendMode = openfl.display.BlendMode.ADD;
		if (limb != null && sent.indexOf(limb) < 0) sent.push(limb);
		super.drawLimb(limb, _matrix, colorTransform, filterin, blendMode, scrollFactor, cameras);
	}

	/** Los dibujos que ya se han mandado pintar en este fotograma, y los lienzos de los filtros (sombra, desenfoque) que esperan turno. */
	var sent:Array<flixel.graphics.frames.FlxFrame> = [];
	var sentTick:Int = -1;
	var spares:Map<{}, Array<FilterCanvas>> = new haxe.ds.ObjectMap<{}, Array<FilterCanvas>>();

	/**
	 * La libreria guarda un solo lienzo de filtros por capa. Si el mismo simbolo sale dos veces en un fotograma (los dos brazos), el segundo pinta encima del
	 * primero, que aun no ha llegado a la pantalla; y si no cabe, tira ese lienzo y el juego se cierra («Null Object Reference» al final del grito de Fate,
	 * 28/12/2026). Aqui el lienzo ya mandado pintar se aparta y el segundo usa otro; los apartados se vuelven a usar en el fotograma siguiente.
	 */
	override function renderFilter(filterInstance:flxanimate.interfaces.IFilterable, filters:Array<openfl.filters.BitmapFilter>,
		renderer:flxanimate.display.FlxAnimateFilterRenderer, ?mask:flixel.FlxCamera)
	{
		@:privateAccess
		if (filterInstance._filterFrame != null && sent.indexOf(filterInstance._filterFrame) >= 0)
		{
			var list:Array<FilterCanvas> = spares.get(cast filterInstance);
			if (list == null) spares.set(cast filterInstance, list = []);
			var free:FilterCanvas = null;
			for (canvas in list)
				if (sent.indexOf(canvas.frame) < 0)
				{
					free = canvas;
					break;
				}
			if (free != null) list.remove(free);
			list.push({frame: filterInstance._filterFrame, bmp1: filterInstance._bmp1, bmp2: filterInstance._bmp2});
			filterInstance._filterFrame = free == null ? null : free.frame;
			filterInstance._bmp1 = free == null ? null : free.bmp1;
			filterInstance._bmp2 = free == null ? null : free.bmp2;
		}
		super.renderFilter(filterInstance, filters, renderer, mask);
	}

	function destroySpares()
	{
		for (list in spares)
			for (canvas in list)
			{
				flixel.FlxG.bitmap.remove(canvas.frame.parent);
				canvas.frame = FlxDestroyUtil.destroy(canvas.frame);
				for (bmp in [canvas.bmp1, canvas.bmp2])
					if (bmp != null)
					{
						flixel.FlxG.bitmap.remove(flixel.FlxG.bitmap.get(flixel.FlxG.bitmap.findKeyForBitmap(bmp)));
						bmp.dispose();
					}
			}
		spares.clear();
		sent.resize(0);
	}

	public function loadAtlasEx(img:FlxGraphicAsset, pathOrStr:String = null, myJson:Dynamic = null)
	{
		var animJson:AnimAtlas = null;
		if(myJson is String)
		{
			var trimmed:String = pathOrStr.trim();
			trimmed = trimmed.substr(trimmed.length - 5).toLowerCase();

			if(trimmed == '.json') myJson = File.getContent(myJson); //is a path
			animJson = cast haxe.Json.parse(_removeBOM(myJson));
		}
		else animJson = cast myJson;

		var isXml:Null<Bool> = null;
		var myData:Dynamic = pathOrStr;

		var trimmed:String = pathOrStr.trim();
		trimmed = trimmed.substr(trimmed.length - 5).toLowerCase();

		if(trimmed == '.json') //Path is json
		{
			myData = File.getContent(pathOrStr);
			isXml = false;
		}
		else if (trimmed.substr(1) == '.xml') //Path is xml
		{
			myData = File.getContent(pathOrStr);
			isXml = true;
		}
		myData = _removeBOM(myData);

		// Automatic if everything else fails
		switch(isXml)
		{
			case true:
				myData = Xml.parse(myData);
			case false:
				myData = haxe.Json.parse(myData);
			case null:
				try
				{
					myData = haxe.Json.parse(myData);
					isXml = false;
					//trace('JSON parsed successfully!');
				}
				catch(e)
				{
					myData = Xml.parse(myData);
					isXml = true;
					//trace('XML parsed successfully!');
				}
		}

		hasAdd = Reflect.field(animJson, 'mzAdd') == true;
		anim._loadAtlas(animJson);
		// _loadAtlas deja en `origin` el centro de giro del atlas, y al poner los fotogramas se pierde. No vale asignar
		// `symbol.transformationPoint`: es un FlxPoint.weak ya devuelto al monton, y el siguiente que pida un punto lo pisa (la cabeza de Lord X salia
		// en un sitio distinto en Fate y en Hellbent, 28/12/2026). Solo se nota en los dibujos con escala, giro o volteo.
		var pivotX:Float = origin.x, pivotY:Float = origin.y;
		if(!isXml) frames = FlxAnimateFrames.fromSpriteMap(cast myData, img);
		else frames = FlxAnimateFrames.fromSparrow(cast myData, img);
		origin.set(pivotX, pivotY);
	}

	override function draw()
	{
		if(anim.curInstance == null || anim.curSymbol == null) return;
		if (sentTick != flixel.FlxG.game.ticks) // puede dibujarse mas de una vez por fotograma (los espejos)
		{
			sentTick = flixel.FlxG.game.ticks;
			sent.resize(0);
		}
		super.draw();
	}

	override function destroy()
	{
		destroySpares();
		try
		{
			super.destroy();
		}
		catch(e:haxe.Exception)
		{
			anim.curInstance = FlxDestroyUtil.destroy(anim.curInstance);
			anim.stageInstance = FlxDestroyUtil.destroy(anim.stageInstance);
			//anim.metadata = FlxDestroyUtil.destroy(anim.metadata);
			anim.metadata.destroy();
			anim.symbolDictionary = null;
		}
	}

	function _removeBOM(str:String) //Removes BOM byte order indicator
	{
		if (str.charCodeAt(0) == 0xFEFF) str = str.substr(1); //myData = myData.substr(2);
		return str;
	}

	public function pauseAnimation()
	{
		if(anim.curInstance == null || anim.curSymbol == null) return;
		anim.pause();
	}
	public function resumeAnimation()
	{
		if(anim.curInstance == null || anim.curSymbol == null) return;
		anim.play();
	}
}