package objects.danmaku;

import backend.DanmakuData;
import flixel.math.FlxMath;
import objects.danmaku.DmPattern.DmEngine;
import objects.danmaku.DmSprite.DmTarget;
import openfl.filters.ShaderFilter;
import shaders.TimeStopShader;
import states.DanmakuState;

/** Un acompanante con vida propia (`hp` en `partners`): las hadas de Rin. */
typedef DmZombie =
{
	var partner:DmPartner;
	var hp:Float;
	var revive:Float;
	/** Lo que suelta al caer. */
	var last:String;
	var frames:String;
	var spirit:String;
	/** Lo que le queda en el suelo; menos de 0, de pie. */
	var down:Float;
}

/**
 * Lo que cada jefa de Touhou le hace al juego y no solo a sus balas (27/12/2026; el usuario: «la idea es hacer los danmakus muy fieles»). Va en su fase:
 * - `stop` {every, at, time, patterns}: Sakuya para el tiempo. Se queda todo quieto, tambien quien juega, sus disparos y el reloj; solo ella sigue, y coloca `patterns`.
 * - `slow` {every, at, time, to, dash, cut}: Youmu corta. Todo va a `to` de velocidad; con `dash` cruza de lado a lado y con `cut` parte las balas grandes, que se abren en ese patron.
 * - `frost` {every, at, time, to}: Cirno congela las balas que hay; se ponen blancas, esperan `time` y se van cada una por su lado.
 * - `pull` {force}: el sol de Utsuho tira de quien juega.
 * - `cloak` {every, at, time}: el camuflaje de Nitori: ella y su circulo casi no se ven.
 * - `recall` {"reimu0": {who, patterns}, ...}: Satori recuerda, y su carta cambia segun quien juega y con que disparo.
 * - `survive`: a Yuyuko no se le puede dar; aguantar hasta el final es ganarla. La barra baja con el tiempo.
 * - `rush` {every, at, times, step, low, high, patterns}: Aya sale por un lado y cruza el campo una y otra vez, cada carrera en lo que diga `times`, dejando caer lo suyo; sus otros patrones, solo entre medias.
 * - `stars` {every, at, time, size, steps, spots, pattern}: Sanae dibuja estrellas de cinco puntas linea a linea; acabadas, se abren sin perder la forma.
 * - `last`: el Last Spell de Kaguya: sin bombas, y un golpe no quita vida, solo acaba la carta.
 * - `hp`, `revive`, `last` y `spirit` en un acompanante: cae, suelta lo suyo y al rato se levanta (las hadas de Rin).
 * La ceguera de Mystia es el `veil` de siempre con `light` (lo que ve quien juega) y los saltos de Daiyousei, `move: "warp"`.
 * Los segundos de `every` y `at` son del juego: mientras el tiempo esta parado no corren, y por eso cuadran con las rafagas.
 */
@:access(states.DanmakuState)
class DmTricks
{
	var st:DanmakuState;
	var on:Bool = false;
	var clock:Float = 0;

	var stop:Dynamic = null;
	var stopAt:Float = 0;
	var stopLeft:Float = 0;
	var stopFull:Float = 1;
	var stopEngines:Array<DmEngine> = [];
	var stopSteps:Float = 0;

	var slow:Dynamic = null;
	var slowAt:Float = 0;
	var slowLeft:Float = 0;
	var slowFull:Float = 1;
	var side:Int = 1;
	var slashes:Array<FlxSprite> = [];

	var frost:Dynamic = null;
	var frostAt:Float = 0;

	var pull:Float = 0;
	var pullRing:Float = 0;

	var cloak:Dynamic = null;
	var cloakAt:Float = 0;
	var cloakLeft:Float = 0;
	var hidden:Float = 0;

	var rush:Dynamic = null;
	var rushAt:Float = 0;
	/** La carrera por la que va (-1: esta en su sitio). */
	var leg:Int = -1;
	var legTime:Float = 0;
	var legX:Float = 0;
	var legY:Float = 0;
	var rushSteps:Float = 0;
	var rushEngines:Array<DmEngine> = [];

	var stars:Dynamic = null;
	var starsAt:Float = 0;
	/** Puntos ya puestos de las estrellas que esta dibujando (-1: ninguna). */
	var starStep:Int = -1;
	var starTime:Float = 0;
	var starTilt:Float = 0;
	var starTurn:Int = 0;

	public var surviving(default, null):Bool = false;
	public var lastSpell(default, null):Bool = false;
	var zombies:Array<DmZombie> = [];

	/** El gris del tiempo parado y de la camara lenta: el mismo efecto que en las canciones de Sakuya. */
	var shader:TimeStopShader = null;
	var filterOn:Bool = false;
	var shade:Float = 0;
	/** Hasta donde llega el borde del color, en alturas del campo: con esto lo pasa entero desde cualquier sitio. */
	static inline final FAR:Float = 1.4;

	public function new(st:DanmakuState)
	{
		this.st = st;
		if (!ClientPrefs.data.shaders) return;
		shader = new TimeStopShader();
		shader.aspect(DanmakuState.FIELD_W / DanmakuState.FIELD_H);
		shaders.ShaderWarmup.one(shader);
	}

	/** La fase que empieza. Antes de hacer sus patrones: Satori los elige aqui. */
	public function start(attack:Dynamic)
	{
		clock = 0;
		on = true;
		stop = Reflect.field(attack, 'stop');
		slow = Reflect.field(attack, 'slow');
		frost = Reflect.field(attack, 'frost');
		cloak = Reflect.field(attack, 'cloak');
		rush = Reflect.field(attack, 'rush');
		stars = Reflect.field(attack, 'stars');
		pull = DanmakuData.num(Reflect.field(attack, 'pull'), 'force', 0);
		surviving = DanmakuData.flag(attack, 'survive', false);
		lastSpell = DanmakuData.flag(attack, 'last', false);
		stopAt = first(stop);
		slowAt = first(slow);
		frostAt = first(frost);
		cloakAt = first(cloak);
		rushAt = first(rush);
		starsAt = first(stars);
		leg = starStep = -1;
		starTurn = 0;
		stopLeft = slowLeft = cloakLeft = pullRing = 0;
		side = 1;
		if (surviving) st.notice(backend.GameLines.at('danmaku_play', 3), 0xFFFFC8E8);
		if (lastSpell) st.notice(backend.GameLines.at('danmaku_play', 4), 0xFFFFE0A0);
	}

	inline function first(trick:Dynamic):Float
		return trick == null ? 1e9 : DanmakuData.num(trick, 'at', 1);

	/** Se acabo la fase (o quien juega ha caido): el tiempo vuelve a correr y ella se ve. */
	public function end()
	{
		on = surviving = lastSpell = false;
		if (stopLeft > 0) freeze(false);
		stopLeft = slowLeft = cloakLeft = pull = 0;
		stop = slow = frost = cloak = rush = stars = null;
		leg = starStep = -1;
		zombies = [];
	}

	/** Los patrones de la carta: los suyos o, si recuerda, los de quien le toque. */
	public function patternsOf(attack:Dynamic):Array<Dynamic>
	{
		var memories:Dynamic = Reflect.field(attack, 'recall');
		var memory:Dynamic = memories == null ? null : Reflect.field(memories, st.who + (st.second ? 1 : 0));
		if (memory == null) return DanmakuData.list(attack, 'patterns');
		st.notice(backend.GameLines.at('danmaku_play', 5, ['WHO' => DanmakuData.str(memory, 'who', '???')]), 0xFFFFB0E0);
		return DanmakuData.list(attack, 'patterns').concat(DanmakuData.list(memory, 'patterns'));
	}

	// ------------------------------------------------------------------------------------------- el tiempo
	/** Lo deprisa que va el juego en este fotograma: 0, parado; 1, lo normal. Cuenta aqui, con los segundos de verdad. */
	public function flow(dt:Float):Float
	{
		var busy:Bool = !on || st.phase != 'attack' || st.declaring > 0;
		if (busy)
		{
			if (stopLeft > 0) freeze(false);
			stopLeft = slowLeft = 0;
			if (shade <= 0 && filterOn) filter(false);
			tint(dt, 0);
			return 1;
		}
		if (stopLeft > 0)
		{
			stopLeft -= dt;
			stopTint();
			if (stopLeft <= 0) resume();
			return stopLeft > 0 ? 0 : 1;
		}
		if (slowLeft > 0)
		{
			slowLeft -= dt;
			var into:Float = FlxMath.bound(Math.min((slowFull - slowLeft) / 0.06, slowLeft / 0.22), 0, 1);
			tint(dt, 0.55 * into);
			return FlxMath.lerp(1, DanmakuData.num(slow, 'to', 0.4), into);
		}
		tint(dt, 0);
		return 1;
	}

	/** Con el tiempo parado, solo se mueve ella: coloca lo suyo, que se queda en el aire hasta que vuelva a correr. */
	public function hold(dt:Float)
	{
		st.moveBoss(dt);
		st.boss.animation.update(dt);
		st.boss.place();
		st.circle.cx = st.boss.cx;
		st.circle.cy = st.boss.cy;
		st.circle.place();
		stopSteps += dt;
		while (stopSteps >= DmEngine.STEP)
		{
			stopSteps -= DmEngine.STEP;
			st.runEngines(stopEngines, st.boss.cx, st.boss.cy, 0);
		}
	}

	function freeze(value:Bool)
	{
		st.player.body.active = !value;
		for (list in [st.waves, st.bits]) if (list != null) list.active = !value;
	}

	function resume()
	{
		stopEngines = [];
		freeze(false);
		st.sfx.play('turn', st.boss.cx);
		st.ring(st.boss.cx, st.boss.cy, 20, 420, 0.45, 0xFFB0C8FF, 0.5);
	}

	/** El gris, entrando y saliendo deprisa. Sin shaders no hay gris, pero todo se para igual. */
	function tint(dt:Float, goal:Float)
	{
		if (shader == null || (goal == 0 && shade <= 0)) return;
		shade = goal > shade ? Math.min(goal, shade + dt * 9) : Math.max(goal, shade - dt * 7);
		filter(shade > 0);
		if (filterOn) shader.set(-1, 0, shade, 0, 0);
	}

	/** Al parar el tiempo, el color se recoge hacia ella y todo queda en gris; al volver, sale de ella otra vez. Sin los colores del reves de las canciones: aqui pasa cada pocos segundos. */
	function stopTint()
	{
		if (shader == null) return;
		shade = 0;
		filter(stopLeft > 0);
		if (!filterOn) return;
		shader.center(st.boss.cx / DanmakuState.FIELD_W, st.boss.cy / DanmakuState.FIELD_H);
		var closing:Float = Math.min(1, (stopFull - stopLeft) / 0.25);
		var opening:Float = 1 - stopLeft / 0.2;
		if (closing < 1) shader.set(FAR * (1 - closing), 0, 1, 0.05, ClientPrefs.data.flashing ? 0.7 : 0);
		else if (opening > 0) shader.set(FAR * opening, 0, 1, 0.03, 0, 0.1);
		else shader.set(-1, 0, 1, 0, 0);
	}

	function filter(value:Bool)
	{
		if (value == filterOn) return;
		filterOn = value;
		st.camField.filters = value ? [new ShaderFilter(shader)] : [];
	}

	// ------------------------------------------------------------------------------------------- en cada fotograma, con el tiempo del juego
	public function update(dt:Float)
	{
		fadeSlashes(dt);
		if (!on || st.phase != 'attack' || st.declaring > 0)
		{
			paint(dt, false);
			return;
		}
		clock += dt;
		// con la jugable recien caida o en plena bomba no se para nada: seria injusto
		var fair:Bool = st.dying <= 0 && st.bombTime < 0;
		if (clock >= stopAt)
		{
			stopAt += DanmakuData.num(stop, 'every', 5);
			if (fair) halt();
		}
		if (clock >= slowAt)
		{
			slowAt += DanmakuData.num(slow, 'every', 5);
			if (fair) slash();
		}
		if (clock >= frostAt)
		{
			frostAt += DanmakuData.num(frost, 'every', 5);
			freezeAll();
		}
		if (clock >= cloakAt)
		{
			cloakAt += DanmakuData.num(cloak, 'every', 6);
			cloakLeft = DanmakuData.num(cloak, 'time', 2);
			st.sfx.play('sprout', st.boss.cx);
		}
		if (cloakLeft > 0) cloakLeft -= dt;
		if (rush != null) race(dt);
		if (stars != null) draw(dt);
		if (surviving) st.boss.hp = st.boss.maxHp * Math.max(0.001, 1 - st.attackTime / st.attackLimit);
		if (pull > 0)
		{
			pullRing -= dt;
			if (pullRing <= 0)
			{
				pullRing = 0.55;
				st.ring(st.boss.cx, st.boss.cy, 430, 50, 1.1, 0xFFFFE8B0, 0.5); // aros que se cierran sobre el sol: hacia ahi tira
			}
		}
		wake(dt);
		paint(dt, true);
	}

	/** Lo que tira de ella el sol en este fotograma (`axis`: 0, de lado; 1, de arriba abajo), en pixeles por segundo. */
	public function pullOf(axis:Int):Float
	{
		if (pull <= 0 || !on || st.phase != 'attack' || st.declaring > 0) return 0;
		var dx:Float = st.boss.cx - st.player.x;
		var dy:Float = st.boss.cy - st.player.y;
		var d:Float = Math.max(1, Math.sqrt(dx * dx + dy * dy));
		return (axis == 0 ? dx : dy) / d * pull * DmPlayer.K * Math.min(1, clock / 1.5);
	}

	// ------------------------------------------------------------------------------------------- Sakuya
	function halt()
	{
		stopLeft = stopFull = DanmakuData.num(stop, 'time', 1.2);
		stopSteps = 0;
		stopEngines = st.enginesFor(DanmakuData.list(stop, 'patterns'));
		freeze(true);
		FlxG.sound.play(Paths.sound('touhou-funkin/timestop'), 0.6);
		// se va a otro sitio mientras nadie la ve moverse
		var hop:Float = DanmakuData.num(stop, 'hop', 0) * DmPlayer.K;
		if (hop <= 0) return;
		var w:Float = DanmakuState.FIELD_W;
		var x:Float = w / 2 + (st.boss.cx > w / 2 ? -hop : hop);
		st.moveBossTo(x, st.boss.cy, Math.min(0.5, stopFull * 0.5));
	}

	// ------------------------------------------------------------------------------------------- Youmu
	function slash()
	{
		slowLeft = slowFull = DanmakuData.num(slow, 'time', 0.7);
		st.sfx.play('break', st.boss.cx);
		var fromX:Float = st.boss.cx;
		var fromY:Float = st.boss.cy;
		var dash:Float = DanmakuData.num(slow, 'dash', 0) * DmPlayer.K;
		if (dash > 0)
		{
			// cruza en un parpadeo; el rastro es la linea del corte
			side = fromX > DanmakuState.FIELD_W / 2 ? -1 : 1;
			var x:Float = DanmakuState.FIELD_W / 2 + side * dash;
			st.moveBossTo(x, fromY, 0.05);
			line(fromX, fromY + 6, x, fromY + 6, 10);
		}
		var cut:String = DanmakuData.str(slow, 'cut', '');
		if (cut == '' || DanmakuData.pattern(cut) == null) return;
		var parts:DmPattern = DanmakuData.pattern(cut);
		var big:Array<DmBullet> = [for (b in st.bullets.members) if (b != null && b.exists && !b.harmless && b.radius >= 5.5) b];
		for (b in big)
		{
			var tilt:Float = FlxG.random.float(-0.5, 0.5);
			line(b.cx - Math.cos(tilt) * 46, b.cy - Math.sin(tilt) * 46, b.cx + Math.cos(tilt) * 46, b.cy + Math.sin(tilt) * 46, 5);
			var along:Float = b.dir;
			var x:Float = b.cx;
			var y:Float = b.cy;
			b.kill();
			DmEngine.shotFrom(parts, x, y, st.player.x, st.player.y, 0, 1, along, function(p, bx, by, a, v) return st.spawnBullet(p, bx, by, a, v));
		}
	}

	/** El filo: una linea blanca que se afina hasta irse. */
	function line(x0:Float, y0:Float, x1:Float, y1:Float, thick:Float)
	{
		var s:FlxSprite = null;
		for (old in slashes) if (!old.visible) s = old;
		if (s == null)
		{
			s = new FlxSprite().makeGraphic(64, 8, FlxColor.WHITE);
			s.blend = ADD;
			s.antialiasing = true;
			s.moves = false;
			slashes.push(s);
			st.addToField(s);
		}
		var dx:Float = x1 - x0;
		var dy:Float = y1 - y0;
		s.visible = true;
		s.alpha = 1;
		s.angle = Math.atan2(dy, dx) * 180 / Math.PI;
		s.scale.set(Math.sqrt(dx * dx + dy * dy) / 64 * 1.3, thick / 8);
		s.setPosition((x0 + x1) / 2 - 32, (y0 + y1) / 2 - 4);
	}

	function fadeSlashes(dt:Float)
	{
		for (s in slashes)
		{
			if (!s.visible) continue;
			s.alpha -= dt * 4.5;
			s.scale.y *= Math.max(0, 1 - dt * 7);
			if (s.alpha <= 0.02) s.visible = false;
		}
	}

	// ------------------------------------------------------------------------------------------- Aya
	/** Sale por un lado y vuelve a pasar, cada vez mas deprisa. Antes de cada pasada, una raya de viento dice por donde. */
	function race(dt:Float)
	{
		var w:Float = DanmakuState.FIELD_W;
		if (leg < 0)
		{
			if (clock < rushAt) return;
			rushAt += DanmakuData.num(rush, 'every', 12);
			leg = 0;
			legTime = 0;
			side = FlxG.random.sign();
			legX = st.boss.cx;
			legY = st.boss.cy;
			st.engines = [];
			st.bossMoveLength = 0;
			st.sfx.play('charge', legX);
			return;
		}
		legTime += dt;
		if (leg == 0) // coge carrerilla y se va por su lado
		{
			var t:Float = Math.min(1, legTime / 0.45);
			st.boss.cx = legX + (w / 2 + side * (w / 2 + 40) - legX) * t * t;
			if (t >= 1) nextLeg();
			return;
		}
		var times:Array<Dynamic> = DanmakuData.list(rush, 'times');
		var long:Float = times[leg - 1];
		var wait:Float = Math.max(0.24, DanmakuData.num(rush, 'step', 1) - long);
		if (legTime < wait) return;
		var done:Float = Math.min(1, (legTime - wait) / long);
		st.boss.cy = legY;
		st.boss.cx = w / 2 - side * (w / 2 + 40) * (1 - 2 * done);
		if (st.vulnerable())
		{
			var dx:Float = st.boss.cx - st.player.x;
			var dy:Float = st.boss.cy - st.player.y;
			if (dx * dx + dy * dy < 196) st.hitPlayer();
		}
		rushSteps += dt;
		while (rushSteps >= DmEngine.STEP)
		{
			rushSteps -= DmEngine.STEP;
			// entre fotograma y fotograma recorre mucho campo: cada paso, desde donde estaba en ese paso
			var back:Float = rushSteps / long * (w + 80) * side;
			var x:Float = st.boss.cx - back;
			if (x > -4 && x < w + 4) st.runEngines(rushEngines, x, st.boss.cy, 0);
		}
		if (done < 1) return;
		if (leg < times.length) nextLeg();
		else
		{
			leg = -1;
			st.moveBossTo(w / 2, DanmakuState.BOSS_Y, 0.9);
			st.engines = st.enginesFor(patternsOf(st.attack));
		}
	}

	function nextLeg()
	{
		leg++;
		legTime = rushSteps = 0;
		side = -side;
		legY = FlxG.random.float(DanmakuData.num(rush, 'high', 85), DanmakuData.num(rush, 'low', 165)) * DmPlayer.K;
		st.boss.cx = DanmakuState.FIELD_W / 2 - side * (DanmakuState.FIELD_W / 2 + 40);
		rushEngines = st.enginesFor(DanmakuData.list(rush, 'patterns'));
		line(-10, legY, DanmakuState.FIELD_W + 10, legY, 5);
		st.sfx.play('turn', st.boss.cx);
	}

	// ------------------------------------------------------------------------------------------- Sanae
	/** Una estrella en cada sitio de `spots`, a la vez: el trazo recorre las cinco lineas y cada bala sale con el paso que le toca para que la estrella crezca entera. */
	function draw(dt:Float)
	{
		if (starStep < 0)
		{
			if (clock < starsAt) return;
			starsAt += DanmakuData.num(stars, 'every', 4);
			starStep = 0;
			starTime = 0;
			starTilt = FlxG.random.float(0, Math.PI * 0.4);
			starTurn++;
			st.sfx.play('charge', st.boss.cx);
		}
		starTime += dt;
		var steps:Int = Std.int(DanmakuData.num(stars, 'steps', 45));
		var size:Float = DanmakuData.num(stars, 'size', 44) * DmPlayer.K;
		var goal:Int = Std.int(Math.min(steps, starTime / DanmakuData.num(stars, 'time', 0.9) * steps));
		var ink:DmPattern = DanmakuData.pattern(DanmakuData.str(stars, 'pattern', ''));
		var spots:Array<Dynamic> = DanmakuData.list(stars, 'spots');
		if (ink == null) return;
		while (starStep < goal)
		{
			for (n => spot in spots)
			{
				var hand:Int = (n + starTurn) % 2 == 0 ? 1 : -1;
				var x:Float = DanmakuState.FIELD_W / 2 + spot[0] * DmPlayer.K;
				var y:Float = DanmakuState.BOSS_Y + spot[1] * DmPlayer.K;
				// de punta en punta, saltandose una: las cinco lineas de una estrella
				var along:Float = starStep * 5 / steps;
				var from:Int = Std.int(along);
				var a0:Float = starTilt * hand - Math.PI / 2 + hand * from * Math.PI * 0.8;
				var a1:Float = a0 + hand * Math.PI * 0.8;
				var part:Float = along - from;
				var px:Float = (Math.cos(a0) + (Math.cos(a1) - Math.cos(a0)) * part) * size;
				var py:Float = (Math.sin(a0) + (Math.sin(a1) - Math.sin(a0)) * part) * size;
				DmBullet.nextHand = hand;
				DmBullet.nextOrder = starStep;
				var skin:String = hand < 0 && ink.shotData.mirrorSkin != '' ? ink.shotData.mirrorSkin : ink.skin;
				st.spawnBullet(ink.dyed(ink.color, skin), x + px, y + py, Math.atan2(py, px), ink.speed * Math.sqrt(px * px + py * py) / size);
			}
			DmBullet.nextHand = 1;
			DmBullet.nextOrder = 0;
			starStep++;
		}
		if (starStep >= steps) starStep = -1;
	}

	// ------------------------------------------------------------------------------------------- Cirno
	function freezeAll()
	{
		var hold:Float = DanmakuData.num(frost, 'time', 1);
		var to:Float = DanmakuData.num(frost, 'to', 56);
		var n:Int = 0;
		for (b in st.bullets.members)
		{
			if (b == null || !b.exists || b.harmless) continue;
			b.frostOver(hold, to);
			if (n++ % 6 == 0) st.spark(b.cx, b.cy, 0xFFC0F0FF);
		}
		if (n == 0) return;
		st.sfx.play('shield');
		st.ring(st.boss.cx, st.boss.cy, 20, 620, 0.5, 0xFFC0F0FF, 0.6);
		if (ClientPrefs.data.flashing) st.camField.flash(0x40D8F4FF, 0.25);
	}

	// ------------------------------------------------------------------------------------------- Nitori y Yuyuko
	/** Lo que se ve de ella: casi nada con el camuflaje; una sombra mientras solo queda aguantar. */
	function paint(dt:Float, live:Bool)
	{
		var goal:Float = live && cloakLeft > 0 ? 0.93 : (live && surviving ? 0.6 : 0);
		if (hidden == 0 && goal == 0) return;
		hidden = goal > hidden ? Math.min(goal, hidden + dt * 3) : Math.max(goal, hidden - dt * 3);
		var shown:Float = 1 - hidden;
		st.boss.alpha = shown;
		st.circle.alpha *= shown;
		st.runeRing.alpha *= shown;
	}

	// ------------------------------------------------------------------------------------------- Rin
	/** Un acompanante recien puesto: si tiene vida propia, aqui se apunta. */
	public function enlist(partner:DmPartner, p:Dynamic)
	{
		var hp:Float = DanmakuData.num(p, 'hp', 0);
		if (hp <= 0) return;
		partner.sprite.hp = hp;
		zombies.push({partner: partner, hp: hp, revive: DanmakuData.num(p, 'revive', 3), last: DanmakuData.str(p, 'last', ''), frames: DanmakuData.str(p, 'frames', ''),
			spirit: DanmakuData.str(p, 'spirit', ''), down: -1});
	}

	/** Si es una de las suyas, el golpe se lo lleva ella y no la jefa. */
	public function hurt(t:DmTarget, amount:Float):Bool
	{
		for (z in zombies)
		{
			if (z.partner.sprite != t) continue;
			if (z.down >= 0) return true;
			t.damage(amount);
			if (t.hp <= 0) fall(z);
			return true;
		}
		return false;
	}

	public function resting(partner:DmPartner):Bool
	{
		for (z in zombies) if (z.partner == partner) return z.down >= 0;
		return false;
	}

	function fall(z:DmZombie)
	{
		var t:DmTarget = z.partner.sprite;
		z.down = z.revive;
		t.open = false;
		st.boom(t.cx, t.cy);
		st.sfx.play('kill', t.cx);
		dress(t, z.spirit);
		var last:DmPattern = DanmakuData.pattern(z.last);
		if (last != null)
			DmEngine.shotFrom(last, t.cx, t.cy, st.player.x, st.player.y, 0, 1, Math.NaN, function(p, bx, by, a, v) return st.spawnBullet(p, bx, by, a, v));
	}

	function wake(dt:Float)
	{
		for (z in zombies)
		{
			var t:DmTarget = z.partner.sprite;
			if (z.down < 0) continue;
			z.down -= dt;
			t.alpha = z.down < 0.8 ? 0.35 + 0.35 * Math.abs(Math.sin(z.down * 18)) : 0.35; // parpadea justo antes de levantarse
			if (z.down >= 0) continue;
			z.down = -1;
			t.hp = z.hp;
			t.alpha = 1;
			t.open = true;
			dress(t, z.frames);
			st.burst(t.cx, t.cy, 0xFF80F0FF, 10);
			st.sfx.play('sprout', t.cx);
			for (e in z.partner.engines) e.reset();
		}
	}

	static function dress(t:DmTarget, frames:String)
	{
		if (frames == '') return;
		t.animation.destroyAnimations();
		t.animation.addByPrefix('idle', frames, 8, true);
		t.animation.play('idle');
		t.updateHitbox();
	}

	public function destroy()
	{
		if (filterOn) st.camField.filters = [];
		shader = null;
	}
}
