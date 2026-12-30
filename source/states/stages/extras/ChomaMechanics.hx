package states.stages.extras;

import flixel.graphics.frames.FlxFrame;
import objects.Note;
import flixel.text.FlxText.FlxTextFormat;
import flixel.text.FlxText.FlxTextFormatMarkerPair;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.InkSplats;
import states.stages.objects.SoulAttack;
import states.stages.objects.SoulPhase;
import states.stages.objects.TrapNotes;

/**
 * Las mecanicas de Choma (29/12/2026, el: en el nodo de Crossed Out, con las notas azules y naranjas de Sans, las distracciones de Bendy y batallas de alma).
 * Desde el 30/12/2026, tambien en Freeplay (suyo): el mod no las lleva.
 *  - **Huesos** de Sans, desde que entra: los azules no se tocan (un cuarto de la barra) y los naranjas, que son notas de BF, no se fallan (un quinto).
 *  - **Tinta** de Bendy (`objects/InkSplats`): mancha la pantalla y a la quinta seguida mata.
 *  - **Carteles** de Bendy: solo en los descansos, tapan la caja al abrirse y los ataques empiezan cuando se van (el, 30/12/2026: antes caian sobre las notas).
 *  - **Almas** (`ChomaSoul`): seis en los turnos del rival y, desde que estan los tres, una en cada descanso (el, 30/12/2026).
 * Los dibujos y sonidos son los de Crossed Out (el mismo mod). Donde cae cada cosa: `data/choma_mechanics.json`, de tools/choma_mechanics.py.
 */
@:access(states.PlayState)
class ChomaMechanics
{
	static inline final NOTES:String = 'crossedout/UI/noteData/notes/';
	static inline final SPLASHES:String = 'crossedout/UI/noteData/splashes/';
	static inline final SND:String = 'crossedout/';
	static inline final BLUE:String = 'Blue Bone';
	static inline final ORANGE:String = 'Orange Bone';
	static inline final CUTOUTS:String = 'crossedout/bendy/Cutouts/BendyCutouts';
	/** Lo que quita tocar un hueso azul y fallar uno naranja (la barra entera es 2). */
	static inline final BLUE_DAMAGE:Float = 0.5;
	static inline final ORANGE_DAMAGE:Float = 0.4;
	/** Los tres carteles que tapan la caja entera (el otro es media cara pegada al borde): su animacion, donde va y el trozo de en medio que se salta,
		para que dure poco mas de un segundo. */
	static final POSTERS:Array<{anim:Int, x:Float, y:Float, cut:Int, back:Int, last:Int}> = [
		{anim: 2, x: 41, y: -159, cut: 16, back: 36, last: 45},
		{anim: 3, x: 159, y: -131, cut: 16, back: 47, last: 57},
		{anim: 4, x: -19, y: -378, cut: 16, back: 27, last: 36}
	];
	/** Cuando se explican los huesos (entra Sans) y la tinta (entra Bendy): el turno del rival (ms). */
	static inline final BONES_HINT:Float = 99000;
	static inline final INK_HINT:Float = 222000;
	static inline final HINT_TIME:Float = 4500;

	var play:PlayState;
	var loader:BackgroundImageLoader;
	var soul:ChomaSoul;
	var ink:InkSplats;
	var cutout:FlxSprite;
	/** Cuando sale cada uno, y por cual va. */
	var cutouts:Array<Float>;
	var poster:Int = 0;
	var hints:Array<{from:Float, parts:Array<FlxSprite>}> = [];
	var asked:Bool = false;

	public function new(play:PlayState, loader:BackgroundImageLoader)
	{
		this.play = play;
		this.loader = loader;
		var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/choma_mechanics.json'));
		for (note in TrapNotes.add(play, BLUE, NOTES + 'BLUENOTE_assets', data.blue)) bad(note, 'blueSplashes', BLUE_DAMAGE);
		ink = new InkSplats(play, data.ink);
		makeOrange(data.orange);
		cutouts = [for (t in (data.cutouts : Array<Dynamic>)) (t : Float)];
		if (play.attackHits < 0) play.attackHits = 0;

		soul = new ChomaSoul(play, play.camOther, data.soul);
		hint(BONES_HINT, [['BLUENOTE_assets', 'red', SoulAttack.COLORS[1]], ['ORANGENOTE_assets', 'red', SoulAttack.COLORS[2]]], 0, FlxG.height / 2);
		// la tinta se explica con la primera batalla de los tres puesta: en el lado contrario a las flechas, sin pisar la caja
		hint(INK_HINT, [['INKNOTE_choma', 'red', FlxColor.WHITE]], 2, ClientPrefs.data.downScroll ? 76 : FlxG.height - 82);
		for (sound in ['sans/hurt', 'sans/notice', 'bendy/cutout']) Paths.sound(SND + sound);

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

	/** Que hace cada nota nueva: una fila por dibujo, con el centro de la banda en `middle`, mientras canta el rival. */
	function hint(from:Float, rows:Array<Array<Dynamic>>, line:Int, middle:Float)
	{
		var height:Int = 96 * rows.length + 24;
		var top:Float = middle - height / 2;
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
		if (note.noteType == BLUE || note.noteType == ORANGE && !note.isSustainNote) FlxG.sound.play(Paths.sound(SND + 'sans/hurt'), 0.7);
		ink.noteMiss(note);
	}

	// ------------------------------------------------------------------ carteles de Bendy
	function buildCutout()
	{
		loader.ensure([CUTOUTS]);
		cutout = new FlxSprite();
		cutout.frames = Paths.getSparrowAtlas(CUTOUTS);
		for (i => at in POSTERS)
		{
			var frames:Array<Int> = [for (n in 0...at.cut) n].concat([for (n in at.back...at.last + 1) n]);
			cutout.animation.addByIndices('cut$i', '0${at.anim} instance 1', frames, '', 24, false);
		}
		cutout.scale.set(640 / 304, 640 / 304); // como en Crossed Out: medio ancho de pantalla con el primer fotograma del atlas
		var first:FlxFrame = cutout.frames.frames[0];
		@:privateAccess cutout.frame = first;
		cutout.updateHitbox();
		cutout.scrollFactor.set();
		cutout.antialiasing = ClientPrefs.data.antialiasing;
		cutout.cameras = [play.camOther];
		cutout.alpha = 0.0001; // se dibuja ya: la textura sube a la grafica antes del susto
		cutout.animation.finishCallback = function(_)
		{
			cutout.alpha = 0.0001;
			if (cutouts.length < 1) cutout.visible = false;
		};
		play.add(cutout);
		soul.poster = cutout;
	}

	function jump()
	{
		if (cutout == null) buildCutout();
		FlxG.sound.play(Paths.sound(SND + 'bendy/cutout'), 0.45);
		if (play.distractionsHidden()) return; // suena, pero no tapa nada
		var at = POSTERS[poster % POSTERS.length];
		cutout.setPosition(at.x, at.y);
		cutout.alpha = 1;
		cutout.animation.play('cut${poster++ % POSTERS.length}', true);
	}

	// ------------------------------------------------------------------ pausa y muerte
	public function openSubState(state:flixel.FlxSubState)
	{
		soul.onSubState(state);
		ink.pause(true);
	}

	public function closeSubState()
	{
		soul.onPause(false);
		ink.pause(false);
	}

	public function destroy()
	{
		ink.destroy();
		soul.destroy();
		play = null;
	}
}

/**
 * Las batallas de alma de Choma: las cinco de Undertale (roja, azul, verde, amarilla y morada). El 30/12/2026 se quitaron la celeste y la naranja, que eran nuestras (el:
 * no son del juego original); los ataques celestes y naranjas de la roja si lo son y se quedan.
 * Cuphead dispara (sus estrellas verdes y su hadoken), Sans tira huesos y blasters y, en la de Bendy, corre tinta por los hilos.
 *
 * Para que ningun golpe venga de la nada (el, 30/12/2026):
 *  - Las estrellas y el hadoken hacen dano donde se ven: los dibujos del mod llevan el recorrido dentro, y la estrella salia hasta 150 px a un lado de su golpe. Ahora es
 *    una hoja centrada (`SoulStar`, de tools/choma_mechanics.py --estrella).
 *  - Lo que da se pone rojo un momento, y debajo de la caja va la vida, como en Undertale: en Choma la barra no se ve.
 *  - La regla de los colores y lo que hay que hacer en la amarilla se dicen cada vez, no solo la primera.
 */
@:access(states.PlayState)
class ChomaSoul extends SoulPhase
{
	static inline final BULL:String = 'crossedout/cup/bull/';
	static inline final STAR:String = BULL + 'SoulStar';
	/** Lo que espera el primer ataque, y lo que espera si antes sale un cartel de Bendy. */
	static inline final LEAD:Float = 0.7;
	static inline final POSTER_LEAD:Float = 1;
	static inline final HP_WIDTH:Int = 180;

	/** El cartel, para que quede por encima de la caja al abrirse. */
	public var poster:FlxSprite;

	/** De cada batalla: si la tapa un cartel, y sus patrones (vacio, los de su alma). */
	var covered:Array<Bool>;
	var sets:Array<Array<String>>;
	/** Amarilla: por donde va a salir el disparo. */
	var aim:FlxSprite;
	/** La vida, debajo de la caja: su nombre, lo perdido y lo que queda. */
	var hpText:FlxText;
	var hpBack:FlxSprite;
	var hpBar:FlxSprite;

	public function new(play:PlayState, cam:FlxCamera, list:Array<Dynamic>)
	{
		super(play, cam);
		windows = [for (item in list) [(item[0] : Float) / 1000, (item[1] : Float) / 1000]];
		modes = [for (item in list) Std.string(item[2])];
		covered = [for (item in list) item[3] == true];
		sets = [for (item in list) [for (name in (item[4] : Array<Dynamic>)) Std.string(name)]];
		lead = LEAD;
		tail = 1.5;
		paces = ['red' => 0.77, 'blue' => 1.15, 'yellow' => 0.77, 'purple' => 0.77];

		aim = part(new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE));
		aim.color = 0xFFFFE34A;
		aim.alpha = 0.35;
		hpBack = part(new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE));
		hpBack.color = 0xFFC00000;
		hpBar = part(new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE));
		hpBar.color = 0xFFFFE34A;
		hpText = new FlxText(0, 0, 0, 'HP', 20);
		hpText.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hpText.borderSize = 2;
		part(hpText);
		var y:Float = (FlxG.height + SoulPhase.BOX_H) / 2 + 12;
		var x:Float = (FlxG.width - HP_WIDTH - hpText.width - 10) / 2;
		hpText.setPosition(x, y - 3);
		stretch(hpBack, x + hpText.width + 10, y, HP_WIDTH, 16);
		help2.y = y + 28;
	}

	function part(spr:FlxSprite):FlxSprite
	{
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.visible = false;
		play.add(spr);
		return spr;
	}

	static function stretch(spr:FlxSprite, x:Float, y:Float, w:Float, h:Float)
	{
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.setPosition(x, y);
	}

	override function raise()
	{
		super.raise();
		for (spr in [aim, hpBack, hpBar, hpText, poster])
			if (spr != null)
			{
				play.remove(spr, true);
				play.add(spr);
			}
	}

	override function helpText(mode:String):String
	{
		if (mode != 'yellow') return super.helpText(mode);
		return backend.GameLines.at('choma_yellow', 0, ['SHOOT' => backend.InputFormatter.actionName('soul_shoot').toUpperCase()]);
	}

	override function open(start:Float)
	{
		var next:String = modes[current];
		if (sets[current].length > 0) patterns[next] = sets[current];
		lead = covered[current] ? POSTER_LEAD : LEAD;
		super.open(start);
		var rules:Array<FlxTextFormatMarkerPair> = [paint(SoulAttack.COLORS[1], '@'), paint(SoulAttack.COLORS[2], '#')];
		if (mode == 'yellow')
		{
			help.applyMarkup(helpText(mode), [paint(0xFFFFE34A, '~')]);
			help.fieldWidth = FlxG.width;
			help.setPosition(0, innerRect.y - SoulPhase.BORDER - 16 - help.height);
			help2.applyMarkup(backend.GameLines.at('choma_yellow', 1), rules);
		}
		else help2.applyMarkup(SoulPhase.rules(), rules);
		if (mode == 'yellow') help.visible = true;
		help2.visible = mode == 'yellow' || colored(mode);
	}

	static inline function paint(color:FlxColor, mark:String):FlxTextFormatMarkerPair
		return new FlxTextFormatMarkerPair(new FlxTextFormat(color), mark);

	/** Las lanzas de la verde, a ritmo: una larga y dos cortas. */
	override function pace():Float
	{
		if (mode != 'green') return super.pace();
		return Conductor.crochet / 1000 * (patternIndex % 3 == 0 ? 2 : 1);
	}

	override function draw()
	{
		super.draw();
		aim.visible = active && mode == 'yellow' && shown > 0.5;
		if (aim.visible) stretch(aim, soul.x + SoulPhase.SOUL_SIZE / 2 - 1, innerRect.y, 2, Math.max(1, soul.y - innerRect.y));
		var life:Float = FlxMath.bound(play.health / 2, 0, 1);
		for (spr in [hpText, hpBack, hpBar])
		{
			spr.visible = shown > 0.02;
			spr.alpha = shown;
		}
		if (life > 0) stretch(hpBar, hpBack.x, hpBack.y, HP_WIDTH * life, 16);
		else hpBar.visible = false;
	}

	/** Lo que ha dado se pone rojo un momento. */
	override function hurt()
	{
		var edge:Float = (SoulPhase.SOUL_SIZE - SoulPhase.SOUL_HIT) / 2;
		for (attack in attacks)
		{
			if (!attack.hits(soul.x + edge, soul.y + edge, SoulPhase.SOUL_HIT, moving, 0, innerRect)) continue;
			FlxTween.cancelTweensOf(attack.spr);
			attack.spr.color = 0xFFFF3030;
			FlxTween.color(attack.spr, 0.45, 0xFFFF3030, SoulAttack.COLORS[attack.kind]);
		}
		super.hurt();
	}

	override function spawn(pattern:String)
	{
		var ix:Float = innerRect.x, iy:Float = innerRect.y, iw:Float = innerRect.width, ih:Float = innerRect.height;
		switch (pattern)
		{
			case 'stars': // tres sueltas, que bajan meciendose
				var width:Float = iw / 3;
				for (k in 0...3) star(ix + width * k + random.float(22, width - 66), iy - 50 - k * 36, 16, k);
			case 'row': // una fila entera: apenas se cabe entre ellas, mejor abrirse paso de un tiro
				var width:Float = iw / 7;
				for (k in 0...7) star(ix + width * (k + 0.5) - 22, iy - 50, 0, k);
			case 'hadoken': // cruza a la altura del alma: se aparta uno
				var right:Bool = random.bool();
				var y:Float = FlxMath.bound(soul.y + SoulPhase.SOUL_SIZE / 2, iy + 34, iy + ih - 34);
				var warn:SoulAttack = plain(ix, y - 30, iw, 60, 0xFF35E0FF);
				warn.solid = false;
				warn.life = 0.6;
				warn.step = (a, _) -> a.spr.alpha = Std.int(a.age * 14) % 2 == 0 ? 0.4 : 0.16;
				var spr:FlxSprite = new FlxSprite();
				spr.frames = Paths.getSparrowAtlas(BULL + 'Cuphead Hadoken');
				spr.animation.addByPrefix('fly', 'Hadolen instance 1', 24, true);
				spr.animation.play('fly');
				spr.scale.set(0.24, 0.24);
				spr.width = 112;
				spr.height = 60;
				spr.centerOrigin(); // el origen era el del primer dibujo de la hoja (un destello mucho mayor) y la bola salia 230 px mas abajo
				spr.centerOffsets();
				spr.flipX = !right;
				spr.offset.x += right ? 36 : -36; // la bola va en la punta del dibujo; detras, solo la estela
				var shot:SoulAttack = add(new SoulAttack(spr)).inset(8, 8);
				shot.clips = false;
				spr.antialiasing = ClientPrefs.data.antialiasing;
				spr.setPosition(right ? -200 : FlxG.width + 200, y - 30);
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

	/** Una estrella de Cuphead, que baja y se rompe de un tiro. `sway`, lo que se mece a cada lado. */
	function star(x:Float, y:Float, sway:Float, turn:Int)
	{
		var iy:Float = innerRect.y, ih:Float = innerRect.height;
		var spr:FlxSprite = starSprite(x, y);
		spr.animation.play('spin', true, false, turn * 3 % 11);
		var star:SoulAttack = add(new SoulAttack(spr, 0, 150 * speed)).inset(9, 9);
		star.hp = 1;
		star.clips = false; // entra y sale fundida: el recorte no vale con tanto margen en el dibujo
		spr.visible = true; // `add` esconde lo que se mueve hasta su primer recorte, y aqui no lo hay: hasta el 30/12/2026 eran invisibles y daban igual
		spr.antialiasing = ClientPrefs.data.antialiasing;
		var phase:Float = random.float(0, 6);
		star.step = function(a, _)
		{
			if (sway > 0) a.spr.x = x + Math.sin(a.age * 3 + phase) * sway;
			a.spr.alpha = FlxMath.bound(Math.min((a.spr.y - iy + 30) / 30, (iy + ih - 34 - a.spr.y) / 20), 0, 1);
			a.solid = a.spr.alpha > 0.5;
			if (a.spr.y > iy + ih) a.dead = true;
		};
		star.step(star, 0);
	}

	static function starSprite(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(STAR), true, 192, 192);
		spr.animation.add('spin', [for (i in 0...11) i], 24, true);
		spr.animation.add('pop', [for (i in 11...16) i], 24, false);
		spr.scale.set(0.5, 0.5);
		spr.width = spr.height = 44;
		spr.centerOffsets();
		spr.setPosition(x, y);
		return spr;
	}

	/** Las estrellas se rompen con su dibujo; las placas y lo demas, en trozos. */
	override function shatter(from:FlxSprite)
	{
		if (!from.animation.exists('pop')) return super.shatter(from);
		var spr:FlxSprite = starSprite(from.x, from.y);
		spr.animation.play('pop');
		var bits:SoulAttack = add(new SoulAttack(spr));
		bits.solid = bits.clips = false;
		bits.life = 0.2;
		spr.antialiasing = ClientPrefs.data.antialiasing;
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
}
