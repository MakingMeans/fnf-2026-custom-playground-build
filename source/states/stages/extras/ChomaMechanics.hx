package states.stages.extras;

import flixel.graphics.frames.FlxFrame;
import objects.Note;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.SoulAttack;
import states.stages.objects.SoulPhase;
import states.stages.objects.TrapNotes;

/**
 * Las mecanicas de Choma en el mapa (29/12/2026, el: en el nodo de Crossed Out, con las notas azules y naranjas de Sans, las distracciones de Bendy y batallas de
 * alma de todos los colores). En Freeplay, a donde se llega con el codigo CHOMASTERED, la cancion va como en su mod: sin nada de esto (`wanted`).
 *  - **Huesos** de Sans, desde que entra: los azules no se tocan (un cuarto de la barra) y los naranjas, que son notas de BF, no se fallan (un quinto).
 *  - **Tinta** de Bendy: tocarla mancha la pantalla, cada vez mas, y a la quinta seguida mata. Y sus recortes, que saltan delante con su sonido.
 *  - **Almas** (`ChomaSoul`): en ocho turnos del rival, la de cada color y otra vez la roja en la pesadilla.
 * Los dibujos y sonidos son los de Crossed Out (el mismo mod). Donde cae cada cosa: `data/choma_mechanics.json`, de tools/choma_mechanics.py.
 */
@:access(states.PlayState)
class ChomaMechanics
{
	static inline final IMG:String = 'crossedout/';
	static inline final NOTES:String = 'crossedout/UI/noteData/notes/';
	static inline final SPLASHES:String = 'crossedout/UI/noteData/splashes/';
	static inline final SND:String = 'crossedout/';
	static inline final BLUE:String = 'Blue Bone';
	static inline final ORANGE:String = 'Orange Bone';
	static inline final INK:String = 'Ink Drop';
	static inline final CUTOUTS:String = 'crossedout/bendy/Cutouts/BendyCutouts';
	/** Lo que quita tocar un hueso azul y fallar uno naranja (la barra entera es 2). */
	static inline final BLUE_DAMAGE:Float = 0.5;
	static inline final ORANGE_DAMAGE:Float = 0.4;
	/** La mancha se va a los 2 s; con cinco seguidas, muerte (como en Crossed Out). */
	static inline final INK_TIME:Float = 2;
	static inline final INK_DEATH:Int = 5;
	/** Donde salta cada recorte (HUD), como en Crossed Out. */
	static final CUTOUT_POS:Array<Array<Float>> = [[655, 197], [41, -159], [159, -131], [-19, -378]];
	/** Cuando se explican los huesos (entra Sans) y la tinta (entra Bendy): el turno del rival (ms). */
	static inline final BONES_HINT:Float = 99000;
	static inline final INK_HINT:Float = 222000;
	static inline final HINT_TIME:Float = 4500;

	var play:PlayState;
	var loader:BackgroundImageLoader;
	var soul:ChomaSoul;
	var ink:FlxSprite;
	var inkCount:Int = 0;
	var inkTimer:FlxTimer;
	var inkTween:FlxTween;
	var cutout:FlxSprite;
	var cutouts:Array<Float>;
	var hints:Array<{from:Float, parts:Array<FlxSprite>}> = [];
	var asked:Bool = false;

	/** Solo en el mapa (en las pruebas, con `-mechanics` o `-card`). */
	public static function wanted():Bool
	{
		#if debug
		var args:Array<String> = Sys.args();
		if (args.contains('-mechanics') || args.contains('-card')) return true;
		#end
		return states.OverworldState.fromOverworld;
	}

	public function new(play:PlayState, loader:BackgroundImageLoader)
	{
		this.play = play;
		this.loader = loader;
		var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/choma_mechanics.json'));
		for (note in TrapNotes.add(play, BLUE, NOTES + 'BLUENOTE_assets', data.blue)) bad(note, 'blueSplashes', BLUE_DAMAGE);
		for (note in TrapNotes.add(play, INK, NOTES + 'INKNOTE_choma', data.ink)) bad(note, 'sinSplashes', 0);
		makeOrange(data.orange);
		cutouts = [for (t in (data.cutouts : Array<Dynamic>)) (t : Float)];
		if (play.attackHits < 0) play.attackHits = 0;

		ink = new FlxSprite();
		ink.scrollFactor.set();
		ink.cameras = [play.camHUD];
		ink.alpha = 0;
		play.add(ink);

		soul = new ChomaSoul(play, play.camOther, data.soul);
		hint(BONES_HINT, [['BLUENOTE_assets', 'red', SoulAttack.COLORS[1]], ['ORANGENOTE_assets', 'red', SoulAttack.COLORS[2]]], 0);
		hint(INK_HINT, [['INKNOTE_choma', 'red', FlxColor.WHITE]], 2);
		for (sound in ['sans/hurt', 'sans/notice', 'bendy/inked', 'bendy/cutout']) Paths.sound(SND + sound);

		// se empieza a mitad (pruebas, puntos de control): lo ya pasado no salta de golpe
		while (cutouts.length > 0 && cutouts[0] < PlayState.startOnTime) cutouts.shift();
	}

	function bad(note:Note, splash:String, damage:Float)
	{
		note.missHealth = damage;
		note.noteSplashData.disabled = false;
		note.noteSplashData.texture = SPLASHES + splash;
	}

	/** Esas notas de BF pasan a hueso naranja: las mismas, en su sitio; solo cambian el dibujo y lo que cuesta fallarlas. */
	function makeOrange(list:Array<Dynamic>)
	{
		for (at in list)
			for (note in play.unspawnNotes)
				if (note.mustPress && !note.isSustainNote && note.noteData == Std.int(at[1]) && Math.abs(note.strumTime - at[0]) < 3 && note.noteType == '' && note.blockColor.length < 1)
				{
					note.noteType = ORANGE;
					note.texture = NOTES + 'ORANGENOTE_assets';
					note.noteSplashData.texture = SPLASHES + 'orangeSplashes';
					note.missHealth = ORANGE_DAMAGE;
					break;
				}
	}

	// ------------------------------------------------------------------ cada fotograma
	public function update(elapsed:Float)
	{
		soul.update(elapsed);
		if (play.isDead || play.endingSong || play.startingSong) return;
		var pos:Float = Conductor.songPosition;
		if (cutouts.length > 0)
		{
			if (!asked && pos > cutouts[0] - 14000)
			{
				asked = true;
				loader.request([CUTOUTS]);
			}
			if (cutout == null && pos > cutouts[0] - 1500) buildCutout();
			if (pos >= cutouts[0])
			{
				cutouts.shift();
				jump();
			}
		}
		for (hint in hints)
		{
			var at:Float = pos - hint.from;
			var alpha:Float = FlxMath.bound(Math.min(at / 250, (HINT_TIME - at) / 400), 0, 1);
			for (part in hint.parts)
			{
				if (!part.visible && alpha > 0 && part == hint.parts[0]) FlxG.sound.play(Paths.sound(SND + 'sans/notice'), 0.6);
				part.visible = alpha > 0;
				part.alpha = alpha * (part == hint.parts[0] ? 0.75 : 1);
			}
		}
	}

	/** Que hace cada nota nueva: una fila por dibujo, en el centro de la pantalla, mientras canta el rival. */
	function hint(from:Float, rows:Array<Array<Dynamic>>, line:Int)
	{
		var height:Int = 96 * rows.length + 24;
		var top:Float = (FlxG.height - height) / 2;
		var back:FlxSprite = new FlxSprite(0, top).makeGraphic(1, 1, FlxColor.BLACK);
		back.setGraphicSize(FlxG.width, height);
		back.updateHitbox();
		var parts:Array<FlxSprite> = [back];
		for (i => row in rows)
		{
			var text:FlxText = new FlxText(0, 0, 0, backend.GameLines.at('choma_notes', line + i), 34);
			text.setFormat(Paths.font('vcr.ttf'), 34, row[2], LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			text.borderSize = 3;
			var icon:FlxSprite = new FlxSprite();
			icon.frames = Paths.getSparrowAtlas(NOTES + row[0]);
			icon.animation.addByPrefix('note', row[1] + '0', 24, false);
			icon.animation.play('note');
			icon.setGraphicSize(84);
			icon.updateHitbox();
			icon.antialiasing = ClientPrefs.data.antialiasing;
			var x:Float = (FlxG.width - icon.width - 22 - text.width) / 2, y:Float = top + 12 + 96 * i + 48;
			icon.setPosition(x, y - icon.height / 2);
			text.setPosition(x + icon.width + 22, y - text.height / 2);
			parts.push(icon);
			parts.push(text);
		}
		for (part in parts)
		{
			part.scrollFactor.set();
			part.cameras = [play.camOther];
			part.visible = false;
			play.add(part);
		}
		hints.push({from: from, parts: parts});
	}

	// ------------------------------------------------------------------ notas
	/** Se ha tocado una mala, o se ha fallado una naranja (el azul y la tinta llegan aqui porque cuentan como fallo). */
	public function noteMiss(note:Note)
	{
		if (note.isSustainNote) return;
		switch (note.noteType)
		{
			case BLUE | ORANGE:
				FlxG.sound.play(Paths.sound(SND + 'sans/hurt'), 0.7);
			case INK:
				splat();
		}
	}

	/** Una mancha mas en la pantalla; a la quinta antes de que se vaya, muerte. */
	function splat()
	{
		FlxG.sound.play(Paths.sound(SND + 'bendy/inked'), 0.45);
		play.camGame.shake(0.03, 0.05);
		if (inkTimer != null) inkTimer.cancel();
		if (inkTween != null) inkTween.cancel();
		if (inkCount < INK_DEATH - 1)
		{
			ink.loadGraphic(Paths.image(IMG + 'bendy/Damage0' + (inkCount + 1)));
			ink.setGraphicSize(FlxG.width, FlxG.height);
			ink.updateHitbox();
			ink.screenCenter();
		}
		ink.alpha = play.distractionsHidden() ? 0 : 1; // con la carta o el bloque verdes no se ve, pero la quinta mata igual
		if (++inkCount >= INK_DEATH) play.health -= 2;
		inkTimer = new FlxTimer().start(INK_TIME, function(_)
		{
			inkTween = FlxTween.tween(ink, {alpha: 0}, 1.2);
			inkCount = 0;
		});
	}

	// ------------------------------------------------------------------ recortes de Bendy
	function buildCutout()
	{
		loader.ensure([CUTOUTS]);
		cutout = new FlxSprite();
		cutout.frames = Paths.getSparrowAtlas(CUTOUTS);
		for (i in 0...4) cutout.animation.addByPrefix('cut$i', '0${i + 1} instance 1', 24, false);
		cutout.scale.set(640 / 304, 640 / 304); // como en Crossed Out: medio ancho de pantalla con el primer fotograma del atlas
		cutout.animation.play('cut0');
		cutout.animation.stop();
		var first:FlxFrame = cutout.frames.frames[0];
		@:privateAccess cutout.frame = first;
		cutout.updateHitbox();
		cutout.scrollFactor.set();
		cutout.antialiasing = ClientPrefs.data.antialiasing;
		cutout.cameras = [play.camHUD];
		cutout.alpha = 0.0001; // se dibuja ya: la textura sube a la grafica antes del susto
		cutout.animation.finishCallback = function(_)
		{
			cutout.alpha = 0.0001;
			if (cutouts.length < 1) cutout.visible = false;
		};
		play.add(cutout);
	}

	function jump()
	{
		if (cutout == null) buildCutout();
		FlxG.sound.play(Paths.sound(SND + 'bendy/cutout'), 0.45);
		if (play.distractionsHidden()) return; // suena, pero no tapa nada
		var i:Int = FlxG.random.int(0, 3);
		cutout.setPosition(CUTOUT_POS[i][0], CUTOUT_POS[i][1]);
		cutout.alpha = 1;
		cutout.animation.play('cut$i', true);
	}

	// ------------------------------------------------------------------ pausa y muerte
	public function openSubState(state:flixel.FlxSubState)
	{
		soul.onSubState(state);
		if (inkTimer != null) inkTimer.active = false;
	}

	public function closeSubState()
	{
		soul.onPause(false);
		if (inkTimer != null) inkTimer.active = true;
	}

	public function destroy()
	{
		if (inkTimer != null) inkTimer.cancel();
		if (inkTween != null) inkTween.cancel();
		soul.destroy();
		play = null;
	}
}

/**
 * Las batallas de alma de Choma: las cinco de Undertale (roja, azul, verde, amarilla y morada) y las otras dos de la historia, con reglas nuestras:
 *  - **Celeste** (paciencia): manda quedarse quieto mientras pasa lo celeste y, justo detras, llega un muro con un hueco.
 *  - **Naranja** (valentia): no se para nunca; sigue hacia donde iba y rebota en las paredes. Con las teclas solo se le cambia el rumbo.
 * Cuphead dispara (sus estrellas verdes y su hadoken), Sans tira huesos y blasters y, en la de Bendy, corre tinta por los hilos.
 */
@:access(states.PlayState)
class ChomaSoul extends SoulPhase
{
	static inline final BULL:String = 'crossedout/cup/bull/';
	/** Los patrones de la segunda roja, la de la pesadilla. */
	static final LAST:Array<String> = ['cross', 'blastCyan', 'cross', 'blastOrange'];

	/** El rumbo de la naranja. */
	var goX:Int = 1;
	var goY:Int = 0;

	public function new(play:PlayState, cam:FlxCamera, list:Array<Dynamic>)
	{
		super(play, cam);
		windows = [for (item in list) [(item[0] : Float) / 1000, (item[1] : Float) / 1000]];
		modes = [for (item in list) Std.string(item[2])];
		lead = 0.7;
		tail = 1.5;
		paces = ['red' => 0.77, 'blue' => 1.15, 'yellow' => 0.77, 'purple' => 0.77, 'cyan' => 1.15, 'orange' => 0.77];
		patterns['red'] = ['wallR', 'low', 'cyanOrange', 'wallL'];
		patterns['blue'] = ['hop', 'gate', 'slam'];
		patterns['yellow'] = ['stars', 'stars', 'hadoken', 'stars'];
		patterns['purple'] = ['two', 'both', 'train', 'two'];
		patterns['cyan'] = ['patience', 'cyanR', 'patience'];
		patterns['orange'] = ['wallR', 'fallWall', 'wallL', 'riseWall'];
	}

	override function helpText(mode:String):String
	{
		return switch (mode)
		{
			case 'cyan' | 'orange': backend.GameLines.at('choma_souls', mode == 'cyan' ? 0 : 1, ['MOVE' => backend.DanmakuKeys.move('soul')]);
			default: super.helpText(mode);
		}
	}

	override function colored(mode:String):Bool
		return mode == 'cyan' || super.colored(mode);

	override function open(start:Float)
	{
		if (current == modes.length - 1) patterns['red'] = LAST;
		super.open(start);
		goX = 1;
		goY = 0;
	}

	/** Las lanzas de la verde, a ritmo: una larga y dos cortas. */
	override function pace():Float
	{
		if (mode != 'green') return super.pace();
		return Conductor.crochet / 1000 * (patternIndex % 3 == 0 ? 2 : 1);
	}

	override function spawn(pattern:String)
	{
		var ix:Float = innerRect.x, iy:Float = innerRect.y, iw:Float = innerRect.width, ih:Float = innerRect.height;
		switch (pattern)
		{
			case 'patience': // quieto con lo celeste y, a los 0,8 s, por el hueco
				var run:Float = 289;
				var right:Bool = patternIndex % 4 == 0;
				bone(right ? ix + iw + 4 : ix - 24, iy, ih, false, right ? -run : run, 0, SoulAttack.CYAN);
				wallX(right ? ix + iw + 4 + 235 : ix - 24 - 235, right ? -run : run);
			case 'stars': // tres estrellas que bajan girando: se rompen de un tiro
				var width:Float = iw / 3;
				for (k in 0...3)
				{
					var x:Float = ix + width * k + random.float(6, width - 50);
					var spr:FlxSprite = new FlxSprite();
					spr.frames = Paths.getSparrowAtlas(BULL + 'GreenShit');
					spr.animation.addByIndices('spin', 'GreenShit0${k % 2 + 1} instance 1', [for (n in 0...11) n], '', 24, true);
					spr.animation.play('spin', true, false, k * 3);
					spr.scale.set(0.34, 0.34);
					spr.width = 44;
					spr.height = 44;
					spr.centerOrigin();
					spr.centerOffsets();
					spr.setPosition(x, iy - 50 - k * 36);
					var star:SoulAttack = add(new SoulAttack(spr, 0, 150 * speed)).inset(9, 9);
					star.hp = 1;
					star.clips = false; // el recorte no vale en un dibujo con tanto margen: entra y sale fundido
					spr.antialiasing = ClientPrefs.data.antialiasing;
					var phase:Float = random.float(0, 6);
					star.step = function(a, _)
					{
						a.spr.x = x + Math.sin(a.age * 3 + phase) * 16;
						a.spr.alpha = FlxMath.bound(Math.min((a.spr.y - iy + 30) / 30, (iy + ih - 34 - a.spr.y) / 20), 0, 1);
						a.solid = a.spr.alpha > 0.5;
						if (a.spr.y > iy + ih) a.dead = true;
					};
					star.step(star, 0);
				}
			case 'hadoken': // cruza a la altura del alma: se aparta uno
				var right:Bool = random.bool();
				var y:Float = FlxMath.bound(soul.y + SoulPhase.SOUL_SIZE / 2, iy + 34, iy + ih - 34);
				var warn:SoulAttack = plain(ix, y - 26, iw, 52, 0xFF35E0FF);
				warn.solid = false;
				warn.life = 0.6;
				warn.step = (a, _) -> a.spr.alpha = Std.int(a.age * 14) % 2 == 0 ? 0.3 : 0.12;
				var spr:FlxSprite = new FlxSprite();
				spr.frames = Paths.getSparrowAtlas(BULL + 'Cuphead Hadoken');
				spr.animation.addByPrefix('fly', 'Hadolen instance 1', 24, true);
				spr.animation.play('fly');
				spr.scale.set(0.24, 0.24);
				spr.width = 110;
				spr.height = 48;
				spr.centerOrigin(); // el origen era el del primer dibujo de la hoja (un destello mucho mayor) y la bola salia 230 px mas abajo
				spr.centerOffsets();
				spr.flipX = !right;
				var shot:SoulAttack = add(new SoulAttack(spr)).inset(8, 8);
				shot.clips = false;
				spr.antialiasing = ClientPrefs.data.antialiasing;
				spr.setPosition(right ? -200 : FlxG.width + 200, y - 24);
				shot.from = 0.6;
				shot.step = function(a, elapsed)
				{
					if (a.age < 0.45) return;
					a.vx = right ? 900 : -900;
				};
				shot.life = 2.3;
				FlxG.sound.play(Paths.sound('crossedout/cup/pre_shoot'), 0.5);
			default: super.spawn(pattern);
		}
	}

	/** Por los hilos de Bendy corre tinta: sus notas, pequenas y mirando hacia donde van. */
	override function sprite(x:Float, y:Float, art:String, w:Int, h:Int, scale:Float):FlxSprite
	{
		if (art != 'spider') return super.sprite(x, y, art, w, h, scale);
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('crossedout/UI/noteData/notes/INKNOTE_choma');
		spr.animation.addByPrefix('left', 'purple0', 24, false);
		spr.animation.addByPrefix('right', 'red0', 24, false);
		spr.animation.play('right');
		spr.setGraphicSize(38, 38);
		spr.updateHitbox();
		return spr;
	}

	override function runner(line:Int, right:Bool, away:Float, speed:Float, art:String):SoulAttack
	{
		var made:SoulAttack = super.runner(line, right, away, speed, art);
		if (art == 'spider')
		{
			made.spr.animation.play(right ? 'right' : 'left');
			made.spr.antialiasing = ClientPrefs.data.antialiasing;
			made.inset(9, 9);
		}
		return made;
	}

	// ------------------------------------------------------------------ la naranja
	override function moveOwn(elapsed:Float, dx:Int, dy:Int):Bool
	{
		if (mode != 'orange') return false;
		if (dx != 0 || dy != 0)
		{
			goX = dx;
			goY = dy;
		}
		var k:Float = goX != 0 && goY != 0 ? 0.7071 : 1;
		var step:Float = SoulPhase.SOUL_SPEED * k * 0.92 * elapsed;
		soul.x += goX * step * SoulPhase.SX;
		soul.y += goY * step * SoulPhase.SY;
		var right:Float = innerRect.right - SoulPhase.SOUL_SIZE, bottom:Float = innerRect.bottom - SoulPhase.SOUL_SIZE;
		if (soul.x < innerRect.x || soul.x > right) goX = -goX;
		if (soul.y < innerRect.y || soul.y > bottom) goY = -goY;
		soul.x = FlxMath.bound(soul.x, innerRect.x, right);
		soul.y = FlxMath.bound(soul.y, innerRect.y, bottom);
		return true;
	}

	/** El bot de la naranja: de los ocho rumbos (y los mismos cambiando a los 0,25 s), el que mas tarda en salir mal. */
	override function thinkOwn():Bool
	{
		if (mode != 'orange') return false;
		var best:Float = -999, wasX:Int = goX, wasY:Int = goY;
		var midX:Float = innerRect.x + (innerRect.width - SoulPhase.SOUL_SIZE) / 2, midY:Float = innerRect.y + (innerRect.height - SoulPhase.SOUL_SIZE) / 2;
		for (dx in [0, -1, 1]) for (dy in [0, -1, 1]) for (turn in [9.0, 0.15, 0.35])
		{
			if (dx == 0 && dy == 0) continue;
			var x:Float = soul.x, y:Float = soul.y, gx:Int = dx, gy:Int = dy, at:Float = 0, turned:Bool = false;
			while (at < 1.1)
			{
				at += 0.05;
				if (!turned && at > turn) // y luego, hacia el otro lado: dar vueltas en el sitio
				{
					turned = true;
					gx = -gx;
					gy = -gy;
				}
				var step:Float = SoulPhase.SOUL_SPEED * (gx != 0 && gy != 0 ? 0.7071 : 1) * 0.92 * 0.05;
				x += gx * step * SoulPhase.SX;
				y += gy * step * SoulPhase.SY;
				if (x < innerRect.x || x > innerRect.right - SoulPhase.SOUL_SIZE) gx = -gx;
				if (y < innerRect.y || y > innerRect.bottom - SoulPhase.SOUL_SIZE) gy = -gy;
				x = FlxMath.bound(x, innerRect.x, innerRect.right - SoulPhase.SOUL_SIZE);
				y = FlxMath.bound(y, innerRect.y, innerRect.bottom - SoulPhase.SOUL_SIZE);
				if (danger(x, y, true, at)) break;
			}
			var value:Float = at * 10 - (Math.abs(x - midX) + Math.abs(y - midY)) * 0.002 + (dx == wasX && dy == wasY ? 0.1 : 0);
			if (value <= best) continue;
			best = value;
			botX = dx;
			botY = dy;
		}
		return true;
	}
}
