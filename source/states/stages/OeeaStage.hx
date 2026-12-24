package states.stages;

import objects.Note;
import objects.StrumNote;
import states.stages.objects.SyncedVideo;

/**
 * "OEEA" (Vs OEEA Cat, Psych 1.0.x; tools/ports/oeea.py). Escenario 'oeea'.
 *
 * La cancion es un video (videos/oeea/cat.mp4) encima de todo en camGame, que lo tapa siempre, y un HUD que se
 * mueve con los eventos Lua del mod (custom_events/), hechos aqui:
 * - "Video Player" (Cat, camGame, capa 9999; saltable, a mitad de cancion, sin bucle): el video a escala 0.75 del
 *   original de 1920 (el Lua la pone en cada fotograma), centrado y fijo en pantalla, con el zoom de camGame.
 * - "Camera Zoom" (zoom, segundos): defaultCamZoom y camGame.zoom hasta el zoom con salida suave (quadOut); 0 s, de golpe.
 * - "HideHealthbar" (barra de vida e iconos ocultos en cada fotograma), "HideSongInfo" (barra y texto de tiempo),
 *   "HideScoreInfo" (puntuacion).
 * - "StrumControl" (off / dad yes / bf yes / mix [left|right|middle] / dad pos "X, Y, tamano"), "DadStrumTransform"
 *   (reset o "X,Y" + tamano) y "StrumBounce" (on N: rebote; on 0: al centro; off 0: bajada tipo middlescroll; off:
 *   de golpe a su sitio).
 * Los de la base (Screen Shake, Change Scroll Speed, Add Camera Zoom) los hace PlayState. Sin cuenta atras
 * (scripts/skipCountdown.lua).
 *
 * Diferencias a proposito: el video se precarga y va a la par de la musica (en el mod se abria con el evento y no se
 * recolocaba nunca); no se salta con ACEPTAR (el "saltable" de la cinematica); no se cargan el escenario ni BF, GF y
 * Dad, que el video tapa siempre.
 */
class OeeaStage extends BaseStage
{
	#if debug
	/** Para las pruebas sin capturas: eventos vistos y hasta donde se movieron las flechas. */
	var dbgEvents:Map<String, Int> = [];
	var dbgMinY:Float = 99999;
	var dbgMaxY:Float = -99999;
	var dbgMinX:Float = 99999;
	var dbgMaxX:Float = -99999;
	var dbgHudHidden:Int = 0;
	#end

	/** 0.75 del Lua sobre el video original de 1920 de ancho; el nuestro es de 1280. */
	static inline var VIDEO_SCALE:Float = 0.75 * 1920 / 1280;

	var video:SyncedVideo;

	// "Camera Zoom"
	var zoomActive:Bool = false;
	var zoomStart:Float = 1;
	var zoomTarget:Float = 1;
	var zoomTime:Float = 0;
	var zoomElapsed:Float = 0;

	// StrumControl.lua (lo leido en onCreatePost)
	var originalX:Array<Float> = [];
	var originalY:Array<Float> = [];
	var widths:Array<Float> = [];
	var offsets:Array<Float> = [];
	var dadX:Array<Float> = [];
	var dadY:Array<Float> = [];
	var dadW:Array<Float> = [];
	var dadH:Array<Float> = [];
	var dadScaleX:Array<Float> = [];
	var dadScaleY:Array<Float> = [];
	var originalSpacing:Float = 112;
	var dadScaled:Bool = false;
	var curDadSize:Float = 1;
	var notesDirty:Bool = false;

	// DadStrumTransform.lua
	var dstX:Array<Float> = [];
	var dstY:Array<Float> = [];
	var dstScaleX:Array<Float> = [];
	var dstScaleY:Array<Float> = [];
	var dstSpacing:Float = 112;

	// StrumBounce.lua
	var bouncing:Bool = false;
	var centering:Bool = false;
	var landing:Bool = false;
	var baseX:Array<Null<Float>> = [];
	var baseY:Array<Null<Float>> = [];
	var offX:Float = 0;
	var offY:Float = 0;
	var velocityX:Float = 240;
	var velocityY:Float = 190;
	var minX:Float = 0;
	var maxX:Float = 0;
	var minY:Float = 0;
	var maxY:Float = 0;
	var animationTime:Float = 0;
	var startOffsetX:Float = 0;
	var startOffsetY:Float = 0;
	var targetOffsetX:Float = 0;
	var targetOffsetY:Float = 0;
	var landTime:Float = 0;
	var landStartX:Array<Float> = [];
	var landStartY:Array<Float> = [];
	var landAboveY:Array<Float> = [];
	var landTargetX:Array<Float> = [];
	var landTargetY:Array<Float> = [];
	var speedMult:Float = 1;
	var targetVelY:Float = 190;
	var yTimer:Float = 0;
	var yNextChange:Float = 0.6;

	static inline var ANIMATION_DURATION:Float = 1;
	static inline var RISE_PHASE:Float = 0.35;
	static inline var LAND_DURATION:Float = 1.2;
	static inline var Y_SPEED_MIN:Float = 0.4;
	static inline var Y_SPEED_MAX:Float = 1.9;
	static inline var Y_CHANGE_MIN:Float = 0.25;
	static inline var Y_CHANGE_MAX:Float = 1.1;
	static inline var Y_SMOOTH:Float = 4;

	override function create()
	{
		game.skipCountdown = true; // scripts/skipCountdown.lua
		video = new SyncedVideo('oeea/cat', camGame, function(v)
		{
			v.scale.set(VIDEO_SCALE, VIDEO_SCALE);
			v.updateHitbox();
			v.screenCenter();
		});
	}

	override function createPost()
	{
		#if VIDEOS_ALLOWED
		if (video.sprite != null)
		{
			video.sprite.visible = false; // hasta su evento (en el segundo 0)
			add(video.sprite); // capa 9999 de camGame: encima de todo
		}
		#end
		for (char in [boyfriend, dad, gf])
			if (char != null) char.visible = false;
		hideHealthBar();

		// StrumControl.lua: onCreatePost
		for (i in 0...8)
		{
			var strum:StrumNote = game.strumLineNotes.members[i];
			originalX[i] = strum.x;
			originalY[i] = strum.y;
			widths[i] = strum.width;
		}
		for (i in 0...4)
		{
			offsets[i] = originalX[i] - originalX[0];
			offsets[i + 4] = originalX[i + 4] - originalX[4];
			var strum:StrumNote = game.opponentStrums.members[i];
			dadX[i] = strum.x;
			dadY[i] = strum.y;
			dadW[i] = strum.width;
			dadH[i] = strum.height;
			dadScaleX[i] = strum.scale.x > 0 ? strum.scale.x : 0.7;
			dadScaleY[i] = strum.scale.y > 0 ? strum.scale.y : 0.7;
			// DadStrumTransform.lua: onCreatePost
			dstX[i] = strum.x;
			dstY[i] = strum.y;
			dstScaleX[i] = strum.scale.x;
			dstScaleY[i] = strum.scale.y;
		}
		originalSpacing = dadX[1] - dadX[0];
		dstSpacing = dstX[1] - dstX[0];
	}

	function hideHealthBar()
	{
		game.healthBar.visible = false;
		game.iconP1.visible = false;
		game.iconP2.visible = false;
		game.healthBar.alpha = 0;
		game.iconP1.alpha = 0;
		game.iconP2.alpha = 0;
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		#if debug
		var dbgKey:String = eventName + ' ' + value1;
		dbgEvents.set(dbgKey, (dbgEvents.exists(dbgKey) ? dbgEvents.get(dbgKey) : 0) + 1);
		#end
		switch (eventName)
		{
			case 'Video Player':
				#if VIDEOS_ALLOWED
				if (video.sprite != null) video.sprite.visible = true;
				#end
				video.start(strumTime);
			case 'Camera Zoom':
				var zoom:Float = parseNum(value1, 1);
				var time:Float = parseNum(value2, 0);
				zoom = FlxMath.bound(zoom, 0.1, 2);
				if (time <= 0)
				{
					zoomActive = false;
					game.defaultCamZoom = zoom;
					camGame.zoom = zoom;
				}
				else
				{
					zoomStart = game.defaultCamZoom;
					zoomTarget = zoom;
					zoomTime = time;
					zoomElapsed = 0;
					zoomActive = true;
				}
			case 'HideSongInfo':
				var v:String = value1 != null ? value1.toLowerCase() : '';
				var show:Bool = !(v == 'true' || v == '1');
				@:privateAccess game.timeTxt.visible = show;
				game.timeBar.visible = show;
			case 'HideScoreInfo':
				game.scoreTxt.visible = !(value1 == 'true' || value1 == '1');
			case 'StrumControl':
				strumControl(value1, value2);
			case 'DadStrumTransform':
				dadStrumTransform(value1, value2);
				bounceOnDadTransform(); // StrumBounce.lua tambien lo escucha (va despues en el orden de scripts)
			case 'StrumBounce':
				strumBounce(value1, value2);
		}
	}

	static function parseNum(value:String, fallback:Float):Float
	{
		var n:Float = Std.parseFloat(value != null ? value.trim() : '');
		return Math.isNaN(n) ? fallback : n;
	}

	// ------------------------------------------------------------------ StrumControl.lua
	function restoreDad()
	{
		for (i in 0...4)
		{
			var strum:StrumNote = game.opponentStrums.members[i];
			strum.scale.set(dadScaleX[i], dadScaleY[i]);
			strum.x = dadX[i];
			strum.y = dadY[i];
		}
		dadScaled = false;
		curDadSize = 1; // notesDirty sigue: updatePost hace un ultimo pase para devolverlas a su tamano
	}

	function restorePositions()
	{
		if (dadScaled) restoreDad();
		for (i in 0...8)
		{
			var strum:StrumNote = game.strumLineNotes.members[i];
			strum.x = originalX[i];
			strum.y = originalY[i];
		}
	}

	function arrangeMix(side:String)
	{
		var dadWidth:Float = offsets[3] + widths[3];
		var bfWidth:Float = offsets[7] + widths[7];
		if (side == 'middle')
		{
			var centerStart:Float = (FlxG.width - dadWidth) / 2;
			for (i in 0...4)
			{
				game.strumLineNotes.members[i].x = centerStart + offsets[i];
				game.strumLineNotes.members[i + 4].x = centerStart + offsets[i];
			}
		}
		else
		{
			var bfStart:Float = (FlxG.width - bfWidth) / 2;
			var dadStart:Float = side == 'left' ? 40 : FlxG.width - dadWidth - 40;
			for (i in 0...4)
			{
				game.strumLineNotes.members[i].x = dadStart + offsets[i];
				game.strumLineNotes.members[i + 4].x = bfStart + offsets[i + 4];
			}
		}
	}

	/** Modo "dad pos": value2 = "X, Y, tamano". Solo Dad. */
	function placeDad(params:String)
	{
		var parts:Array<String> = (params != null ? params : '').split(',');
		var x:Float = Std.parseFloat(parts[0] != null ? parts[0].trim() : '');
		var y:Float = Std.parseFloat(parts[1] != null ? parts[1].trim() : '');
		if (Math.isNaN(x) || Math.isNaN(y)) return;
		var size:Float = FlxMath.bound(parseNum(parts[2], 1), 0, 1);
		var spacing:Float = originalSpacing * size;
		dadScaled = true;
		curDadSize = size;
		notesDirty = true;
		for (i in 0...4)
		{
			var strum:StrumNote = game.opponentStrums.members[i];
			strum.scale.set(dadScaleX[i] * size, dadScaleY[i] * size);
			// sin updateHitbox el sprite encoge desde su centro: se compensa para que X,Y sea la esquina
			strum.x = (x + spacing * i) - dadW[i] * (1 - size) / 2;
			strum.y = y - dadH[i] * (1 - size) / 2;
			strum.visible = true;
			strum.alpha = 1;
		}
	}

	function strumControl(value1:String, value2:String)
	{
		var mode:String = (value1 != null ? value1 : '').toLowerCase().trim();
		var side:String = (value2 != null ? value2 : '').toLowerCase().trim();
		if (!['off', 'dad yes', 'bf yes', 'mix', 'dad pos'].contains(mode)) return;
		if (mode == 'dad pos')
		{
			restoreDad();
			placeDad(value2);
			camHUD.visible = true;
			return;
		}
		restorePositions();
		var dadVisible:Bool = mode == 'dad yes' || mode == 'mix';
		var bfVisible:Bool = mode == 'bf yes' || mode == 'mix';
		for (i in 0...4)
		{
			game.opponentStrums.members[i].visible = dadVisible;
			game.playerStrums.members[i].visible = bfVisible;
		}
		if (mode == 'mix')
		{
			if (side == 'dad left' || side == 'left') arrangeMix('left');
			else if (side == 'dad right' || side == 'right') arrangeMix('right');
			else if (side == 'middle') arrangeMix('middle');
		}
		camHUD.visible = mode != 'off'; // sin flechas, fuera todo el HUD
	}

	// ------------------------------------------------------------------ DadStrumTransform.lua
	function dadStrumTransform(value1:String, value2:String)
	{
		if ((value1 != null ? value1 : '').toLowerCase().trim() == 'reset')
		{
			for (i in 0...4)
			{
				var strum:StrumNote = game.opponentStrums.members[i];
				strum.scale.set(dstScaleX[i], dstScaleY[i]);
				strum.updateHitbox();
				strum.x = dstX[i];
				strum.y = dstY[i];
				strum.visible = true;
				strum.alpha = 1;
			}
			camHUD.visible = true;
			return;
		}
		var parts:Array<String> = (value1 != null ? value1 : '').split(',');
		var x:Float = Std.parseFloat(parts[0] != null ? parts[0].trim() : '');
		var y:Float = Std.parseFloat(parts[1] != null ? parts[1].trim() : '');
		if (parts.length != 2 || Math.isNaN(x) || Math.isNaN(y)) return;
		var size:Float = Math.max(0, parseNum(value2, 1));
		var spacing:Float = dstSpacing * size;
		for (i in 0...4)
		{
			var strum:StrumNote = game.opponentStrums.members[i];
			strum.scale.set(dstScaleX[i] * size, dstScaleY[i] * size);
			strum.updateHitbox();
			strum.x = x + spacing * i;
			strum.y = y;
			strum.visible = true;
			strum.alpha = 1;
		}
		camHUD.visible = true;
	}

	// ------------------------------------------------------------------ StrumBounce.lua
	function bounceOnDadTransform()
	{
		// parar el rebote y devolver solo las flechas de BF a lo capturado (de Dad se encarga DadStrumTransform)
		bouncing = centering = landing = false;
		for (i in 4...8)
			if (baseX[i] != null && baseY[i] != null)
			{
				game.strumLineNotes.members[i].x = baseX[i];
				game.strumLineNotes.members[i].y = baseY[i];
			}
		offX = offY = 0;
	}

	function pickTargetVelY(?forceDir:Int = 0)
	{
		var dir:Int = forceDir != 0 ? forceDir : (FlxG.random.bool() ? -1 : 1);
		targetVelY = dir * 190 * speedMult * FlxG.random.float(Y_SPEED_MIN, Y_SPEED_MAX);
	}

	/** Con la carta o el bloque morado, las flechas se quedan donde estaban al empezar los rebotes. */
	function moveStrums()
	{
		var still:Bool = backend.Cards.on('purple');
		for (i in 0...8)
			if (baseX[i] != null && baseY[i] != null)
			{
				game.strumLineNotes.members[i].x = baseX[i] + (still ? 0 : offX);
				game.strumLineNotes.members[i].y = baseY[i] + (still ? 0 : offY);
			}
	}

	function captureStrums()
	{
		var left:Float = 99999;
		var right:Float = -99999;
		var top:Float = 99999;
		var bottom:Float = -99999;
		for (i in 0...8)
		{
			var strum:StrumNote = game.strumLineNotes.members[i];
			baseX[i] = strum.x;
			baseY[i] = strum.y;
			left = Math.min(left, strum.x);
			right = Math.max(right, strum.x + strum.width);
			top = Math.min(top, strum.y);
			bottom = Math.max(bottom, strum.y + strum.height);
		}
		targetOffsetX = (FlxG.width - (right - left)) / 2 - left;
		targetOffsetY = (FlxG.height - (bottom - top)) / 2 - top;
		minX = -left;
		maxX = FlxG.width - right;
		minY = -top; // arriba, hasta el borde de la pantalla
		maxY = targetOffsetY; // abajo, solo hasta que quedan centradas en vertical
		startOffsetY = -bottom - 20; // todo el conjunto por encima de la pantalla
	}

	/** "off 0": subir fuera de pantalla y bajar a la posicion final tipo middlescroll. */
	function startLanding()
	{
		if (baseX[0] == null) captureStrums();
		var w:Float = game.strumLineNotes.members[4].width;
		var leftBF:Float = (FlxG.width - ((baseX[7] + w) - baseX[4])) / 2; // las de BF, centradas
		for (i in 0...8)
		{
			var strum:StrumNote = game.strumLineNotes.members[i];
			landStartX[i] = strum.x;
			landStartY[i] = strum.y;
			landAboveY[i] = -strum.height - 20;
			landTargetY[i] = baseY[i];
			if (i >= 4) landTargetX[i] = leftBF + (baseX[i] - baseX[4]);
			else if (i <= 1) landTargetX[i] = baseX[i]; // Dad: dos a la izquierda, donde estaban
			else landTargetX[i] = FlxG.width - (baseX[3 - i] + w); // y dos a la derecha, en espejo
		}
		landTime = 0;
		landing = true;
	}

	function strumBounce(value1:String, value2:String)
	{
		if (value1 == 'on')
		{
			landing = false;
			captureStrums();
			var speed:Float = parseNum(value2, 1);
			if (speed == 0)
			{
				bouncing = false;
				centering = true;
				animationTime = 0;
				startOffsetX = 0;
				offX = startOffsetX;
				offY = 0;
			}
			else
			{
				bouncing = true;
				centering = false;
				offX = offY = 0;
				speedMult = speed;
				velocityX = 240 * speed;
				pickTargetVelY();
				velocityY = targetVelY;
				yTimer = 0;
				yNextChange = FlxG.random.float(Y_CHANGE_MIN, Y_CHANGE_MAX);
			}
		}
		else if (value1 == 'off')
		{
			bouncing = centering = false;
			if (Std.parseFloat(value2) == 0) startLanding();
			else
			{
				landing = false;
				offX = offY = 0;
				moveStrums();
			}
		}
	}

	static inline function smooth(p:Float):Float
		return p * p * (3 - 2 * p);

	function updateBounce(elapsed:Float)
	{
		if (landing)
		{
			landTime += elapsed;
			var t:Float = Math.min(landTime / LAND_DURATION, 1);
			var still:Bool = backend.Cards.on('purple'); // no se van arriba ni al centro
			if (still) moveStrums();
			for (i in 0...(still ? 0 : 8))
			{
				var strum:StrumNote = game.strumLineNotes.members[i];
				if (t < RISE_PHASE)
				{
					var s:Float = smooth(t / RISE_PHASE);
					strum.x = landStartX[i] + (landTargetX[i] - landStartX[i]) * s;
					strum.y = landStartY[i] + (landAboveY[i] - landStartY[i]) * s;
				}
				else
				{
					var s:Float = smooth((t - RISE_PHASE) / (1 - RISE_PHASE));
					strum.x = landTargetX[i];
					strum.y = landAboveY[i] + (landTargetY[i] - landAboveY[i]) * s;
				}
			}
			if (t >= 1) landing = false;
			return;
		}
		if (centering)
		{
			animationTime += elapsed;
			var t:Float = Math.min(animationTime / ANIMATION_DURATION, 1);
			if (t < RISE_PHASE)
			{
				var s:Float = smooth(t / RISE_PHASE);
				offX = startOffsetX + (targetOffsetX - startOffsetX) * s;
				offY = startOffsetY * s;
			}
			else
			{
				var s:Float = smooth((t - RISE_PHASE) / (1 - RISE_PHASE));
				offX = targetOffsetX;
				offY = startOffsetY + (targetOffsetY - startOffsetY) * s;
			}
			moveStrums();
			if (t >= 1)
			{
				centering = false;
				offX = targetOffsetX;
				offY = targetOffsetY;
				moveStrums();
			}
			return;
		}
		if (!bouncing) return;
		offX += velocityX * elapsed;
		yTimer += elapsed;
		if (yTimer >= yNextChange)
		{
			pickTargetVelY();
			yTimer = 0;
			yNextChange = FlxG.random.float(Y_CHANGE_MIN, Y_CHANGE_MAX);
		}
		velocityY += (targetVelY - velocityY) * Math.min(1, elapsed * Y_SMOOTH);
		offY += velocityY * elapsed;
		if (offX >= maxX)
		{
			offX = maxX;
			velocityX = -Math.abs(velocityX);
		}
		else if (offX <= minX)
		{
			offX = minX;
			velocityX = Math.abs(velocityX);
		}
		if (offY >= maxY)
		{
			offY = maxY;
			pickTargetVelY(-1);
			velocityY = -Math.abs(velocityY);
		}
		else if (offY <= minY)
		{
			offY = minY;
			pickTargetVelY(1);
			velocityY = Math.abs(velocityY);
		}
		moveStrums();
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		// onUpdate de los Lua (va antes de que PlayState coloque las notas)
		if (!game.paused)
		{
			if (zoomActive)
			{
				zoomElapsed += elapsed;
				var t:Float = Math.min(zoomElapsed / zoomTime, 1);
				var z:Float = zoomStart + (zoomTarget - zoomStart) * (1 - (1 - t) * (1 - t));
				game.defaultCamZoom = z;
				camGame.zoom = z;
				if (t >= 1) zoomActive = false;
			}
			updateBounce(elapsed);
		}
		video.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		hideHealthBar(); // HideHealthbar.lua, en cada fotograma
		#if debug
		for (strum in PlayState.instance.strumLineNotes.members)
		{
			if (strum == null || !strum.visible || strum.alpha <= 0) continue;
			dbgMinY = Math.min(dbgMinY, strum.y);
			dbgMaxY = Math.max(dbgMaxY, strum.y);
			dbgMinX = Math.min(dbgMinX, strum.x);
			dbgMaxX = Math.max(dbgMaxX, strum.x);
		}
		if (!camHUD.visible) dbgHudHidden++;
		#end
		// StrumControl.lua: el tamano de las notas de Dad
		if (!notesDirty) return;
		var notes:FlxTypedGroup<Note> = PlayState.instance.notes;
		for (note in notes.members)
		{
			if (note == null || !note.exists || note.mustPress) continue;
			var nd:Int = note.noteData;
			note.scale.x = (nd >= 0 && nd < 4 ? dadScaleX[nd] : 0.7) * curDadSize;
			if (!note.isSustainNote) note.scale.y = (nd >= 0 && nd < 4 ? dadScaleY[nd] : 0.7) * curDadSize;
		}
		if (!dadScaled) notesDirty = false;
	}

	override function openSubState(SubState:flixel.FlxSubState)
		video.onSubState(true, SubState);

	override function closeSubState()
		video.onSubState(false);

	override function destroy()
	{
		#if debug
		trace('oeea: eventos $dbgEvents; flechas visibles entre x ${Std.int(dbgMinX)}-${Std.int(dbgMaxX)}, y ${Std.int(dbgMinY)}-${Std.int(dbgMaxY)}; HUD oculto $dbgHudHidden fotogramas');
		#end
		video.destroy();
		super.destroy();
	}
}
