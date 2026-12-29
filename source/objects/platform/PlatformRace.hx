package objects.platform;

import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.math.FlxRect;
import objects.UndertaleUI;
import states.PlatformState;

/**
 * Las carreras contra MariSAD, la IA que Raymond esta creando a partir de Marisa (26 y 27/12/2026, ideas suyas; docs/specs/platforming.md, docs/PLAN_MARISAD.md):
 *  - Al final de Hakurei II: al llegar a la puerta le salen alas y se va volando; cae ella y reta a BF.
 *  - En The Uprising: la presenta Raymond (PlatformEvent), enciende las trampas del castillo y se corre con ellas en marcha.
 * Gana el primero que entre. Ya no hay mas puntos de control. Si llega ella, entra, la puerta acaba aplastada y se vuelve a la salida, sin repetir la escena.
 * No se teletransporta (el, 27/12/2026; eso es solo de Raymond): llega cayendo, corriendo o volando.
 *
 * Ella corre de verdad: es otro PlatformWorld del mismo nivel, con las mismas reglas que BF, al que se le dan las teclas de una solucion grabada
 * (data/platform/race/<nivel>.json, de tools/platform_check/marisa.py). Lo que ella toca no le cambia nada a BF, asi que en ese tramo solo hay piezas que van con el reloj.
 * Menos las puertas cerradas (el, 28/12/2026): coge su llave, se le ve llevarla, y la puerta que abre queda abierta para BF. La de BF sigue en su sitio.
 * No espera a nadie, pero se equivoca (el, 27/12/2026): hay varias carreras grabadas, cada una con sus tropiezos, y en cada intento sale una distinta.
 */
@:access(states.PlatformState)
class PlatformRace
{
	public static inline final MUSIC:String = 'platform/hakurei_race';
	public static inline final NAME:String = 'MariSAD';
	public static inline final COLOR:FlxColor = 0xFFFFE070;
	/** Su voz: el sonido, desde que numero, hasta cual y el volumen (RaymondDialogue.samples). */
	public static final VOICE:Array<Dynamic> = ['platform/marisa_', 1, 4, 0.55];

	static inline final TILE:Int = PlatformWorld.TILE;
	/** Casillas por delante de BF de las que sale ella: no se tapan. */
	static inline final AHEAD:Int = 3;
	/** El marcador: por donde va, lo que mide y lo que se agrandan las cabezas. */
	static inline final BAR_Y:Int = 40;
	static inline final BAR_W:Int = 500;
	/** A la derecha del marcador. */
	static inline final BAR_X:Float = 470;
	static inline final HEAD:Int = 3;

	/** Ya se ha visto la escena (empezada o acabada). */
	public var met:Bool = false;
	/** Se esta corriendo. */
	public var on(default, null):Bool = false;

	final state:PlatformState;
	final track:{hold:Int, acts:Array<Int>, ?runs:Array<Array<Int>>};
	/** La carrera que le toca esta vez. */
	var acts:Array<Int>;
	var picked:Int = -1;
	var rival:PlatformWorld;
	var at:Int = 0;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var stride:Float = 0;
	/** Pasos que lleva parada. */
	var still:Int = 0;
	/** Hacia donde derrapa (-1, 0 o 1): al frenar para esperar, al cambiar de lado y al llegar a la puerta. Su hoja si trae ese cuadro: los pies por delante. */
	var skid:Int = 0;
	var dusty:Float = 0;
	var facing:Bool = true;
	var pose:String = null;

	var her:FlxSprite;
	/** Su llave, siguiendola, y las puertas cerradas de la carrera. */
	var carried:FlxSprite;
	var locks:Array<Int> = [];
	var wings:Array<FlxSprite> = [];
	/** El pilar que aplasta la puerta, de arriba abajo, y los trozos de la puerta. */
	var pillar:Array<FlxSprite> = [];
	var shards:Array<{spr:FlxSprite, vx:Float, vy:Float}> = [];
	var bar:Array<FlxSprite> = [];
	var heads:Array<FlxSprite> = [];

	/** Lo que dice al ganar: todas antes de repetir. */
	var taunts:Array<Int> = [];

	/** El nivel lleva carrera y su camino esta buscado: sin el, se juega como si no la hubiera. */
	public static function ready(state:PlatformState):Bool
		return state.world.file.race != null && Paths.fileExists('data/platform/race/${state.level}.json', TEXT);

	public function new(state:PlatformState)
	{
		this.state = state;
		track = cast haxe.Json.parse(Paths.getTextFromFile('data/platform/race/${state.level}.json'));

		// el pilar, entre el fondo y la puerta no: por delante de todo menos de los personajes
		for (i in 0...12)
		{
			var piece:FlxSprite = state.sprite('platform/things', [['still', i == 11 ? 'skewer_down' : 'skewer_body', 1]]);
			piece.visible = false;
			pillar.push(piece);
			state.add(piece);
		}
		for (i in 0...6)
		{
			var shard:FlxSprite = state.sprite('platform/things', [['still', 'door_${state.level}', 1]]);
			shard.clipRect = new FlxRect(i % 2 * 16, Std.int(i / 2) * 16, 16, 16);
			shard.origin.set(i % 2 * 16 + 8, Std.int(i / 2) * 16 + 8);
			shard.visible = false;
			shards.push({spr: shard, vx: 0, vy: 0});
			state.add(shard);
		}
		for (i in 0...2)
		{
			var wing:FlxSprite = state.sprite('platform/marisa', [['flap', 'wing', 8]]);
			wing.flipX = i == 1;
			wing.visible = false;
			wings.push(wing);
			state.add(wing);
		}
		her = state.sprite(PlatformLevels.dressed('platform/marisa'), [['idle', 'idle', 1], ['walk', 'walk', 9], ['run', 'run', 15], ['up', 'up', 1], ['duck', 'duck', 1], ['jump', 'jump', 1], ['fall', 'fall', 1],
			['leap', 'leap', 1], ['skid', 'skid', 1], ['front', 'front', 1], ['back', 'back', 1], ['point', 'point', 1], ['lift', 'lift0000', 1]]);
		her.visible = false;
		state.add(her);
		for (i => thing in state.world.file.things) if (thing.kind == 'lock' && thing.x > state.world.file.race.x) locks.push(i);
		carried = state.sprite('platform/celeste', [['idle', 'key0', 10]]);
		carried.animation.play('idle');
		carried.visible = false;
		state.add(carried);
	}

	/** Con el traje que le acaban de elegir: ella y su cabeza del marcador. */
	public function dress()
	{
		var sheet:String = PlatformLevels.dressed('platform/marisa');
		PlatformState.swap(her, sheet);
		if (heads.length > 0) PlatformState.swap(heads[0], sheet);
	}

	/** El marcador va en la camara de los menus, debajo del velo: se crea cuando ya esta el resto. */
	public function makeBar()
	{
		var left:Float = BAR_X;
		bar.push(new FlxSprite(left - 4, BAR_Y - 4).makeGraphic(BAR_W + 8, 14, FlxColor.BLACK));
		bar.push(new FlxSprite(left, BAR_Y).makeGraphic(BAR_W, 6, FlxColor.WHITE));
		for (name in ['head_marisa', 'head_bf'])
		{
			var head:FlxSprite = state.sprite(PlatformLevels.dressed('platform/marisa'), [['still', name, 1]]);
			head.scale.set(HEAD, HEAD);
			head.updateHitbox();
			heads.push(head);
			bar.push(head);
		}
		for (spr in bar)
		{
			spr.cameras = [state.hud];
			spr.visible = false;
			state.add(spr);
		}
	}

	// ------------------------------------------------------------------ el reto
	inline function spotX():Float
		return state.world.file.race.x * TILE + TILE / 2;

	inline function ground():Float
		return (state.world.file.race.y + 1) * TILE;

	inline function middle():Float
		return state.world.state.x / 256 + PlatformWorld.WIDTH / 2;

	/** BF ha llegado a la puerta que parece la meta. */
	public function reached():Bool
		return !met && state.event == null && state.world.state.air == 0 && Math.abs(state.world.state.y / 256 + PlatformWorld.HEIGHT - ground()) < 4 && middle() >= spotX() - 22;

	public function meet()
	{
		met = state.locked = true;
		state.hintTime = 0;
		state.barsIn();
		OverworldMusic.duck(0, 0.9);
		state.sounds.fade(0.5, 1);
		var t:Float = 0;
		state.act(function(dt:Float) // se pone delante de la puerta
		{
			t += dt;
			var off:Float = spotX() - middle();
			state.steer = Math.abs(off) < 7 ? 0 : off > 0 ? 1 : -1;
			if (state.steer != 0) state.facing = off > 0;
			return t > 1 && state.steer == 0 && state.world.state.vx == 0;
		}, sprout);
	}

	function sprout()
	{
		var door:FlxSprite = state.door;
		var homeX:Float = door.x;
		var t:Float = 0;
		state.facing = true;
		PlatformSounds.play('fall_shake', 0.7);
		state.act(function(dt:Float)
		{
			t += dt;
			door.x = homeX + (Std.int(t * 24) % 2 == 0 ? -1 : 1);
			return t > 0.7;
		}, function()
		{
			door.x = homeX;
			state.pose = 'oh';
			PlatformSounds.play('cloud_back', 0.8);
			for (i in 0...2) state.fx.burst(homeX + (i == 0 ? -4 : door.width + 4), door.y + 18, FlxColor.WHITE, 9, 50);
			fly(homeX, door.y);
		});
	}

	/** Aletea, sube un poco, y se va por la derecha. */
	function fly(homeX:Float, homeY:Float)
	{
		var door:FlxSprite = state.door;
		var t:Float = 0, beat:Float = 0, flap:Int = 0;
		var x:Float = 0, y:Float = 0, vx:Float = 0, vy:Float = 0;
		state.act(function(dt:Float)
		{
			t += dt;
			if ((beat -= dt) <= 0)
			{
				beat = t < 1.1 ? 0.2 : 0.15;
				if (door.x < state.viewX + PlatformState.VIEW_W + 40) PlatformSounds.play('flap_${flap++ % 4 + 1}', 0.5);
			}
			if (t < 1.1) y = -16 * FlxEase.sineInOut(t / 1.1);
			else
			{
				vx = Math.min(300, vx + dt * 260);
				vy = Math.max(-74, vy - dt * 66);
				x += vx * dt;
				y += vy * dt;
			}
			if (t > 1.9 && state.pose != null) state.pose = null;
			door.setPosition(PlatformState.fine(homeX + x), PlatformState.fine(homeY + y + Math.sin(t * 15) * 1.6));
			hangWings();
			return t > 2.9;
		}, function()
		{
			door.visible = false;
			for (wing in wings) wing.visible = false;
			var wait:Float = 0;
			state.act(function(dt:Float)
			{
				wait += dt;
				return wait > 0.9;
			}, land);
		});
	}

	/** Las alas, a los lados de la puerta: abiertas o plegadas. */
	function hangWings()
	{
		var door:FlxSprite = state.door;
		var open:Bool = Std.int(state.time * 9) % 2 == 0;
		for (i => wing in wings)
		{
			wing.visible = door.visible;
			wing.animation.frameIndex = wing.animation.getByName('flap').frames[open ? 0 : 1];
			var wide:Float = wing.frameWidth;
			wing.setPosition(i == 0 ? door.x - wide + 3 : door.x + door.width - 3, door.y + (open ? 4 : 13));
		}
	}

	/** Donde sale ella: unas casillas por delante de BF. */
	inline function herStart():Float
		return (state.world.file.race.x + AHEAD) * TILE + 3 + PlatformWorld.WIDTH / 2;

	/** Hakurei II: cae del cielo y reta a BF. Lo primero que dice, segun lo que sepa de el. */
	function land()
	{
		var known:Int = PlatformLevels.marisad(state.level);
		PlatformLevels.see('marisad_' + state.level);
		state.pickSuit(() -> drop(herStart(), ground(), () -> say(known == 0 ? 'meet_hakurei' : known == 1 ? 'meet_again' : 'meet_after', -1, () -> say('race_challenge', -1, set))),
			known == 0 ? 'suit_hakurei' : null);
	}

	/** The Uprising: quien es, o que ya se conocen. */
	public function introduce(then:Void->Void)
	{
		var known:Int = PlatformLevels.marisad(state.level);
		PlatformLevels.see('marisad_' + state.level);
		say(known == 0 ? 'meet_uprising' : known == 1 ? 'meet_again' : 'meet_after', -1, then);
	}

	/** The Uprising: va corriendo a la cuerda del motor, se cuelga y tira (`on`, cuando arranca). `rope`: donde cuelga. */
	public function pullCord(rope:Float, floor:Float, on:Void->Void, then:Void->Void)
	{
		walkTo(rope, floor, function()
		{
			var t:Float = 0, going:Bool = false;
			PlatformSounds.play('jump', 0.35);
			her.animation.play('jump');
			state.act(function(dt:Float)
			{
				t += dt;
				var held:Float = t - 0.22; // colgada
				var low:Float = held < 0 ? 0 : held < 0.16 ? 9 * held / 0.16 : Math.max(0, 9 - (held - 0.16) * 30);
				state.event.sag(low);
				if (held >= 0 && her.animation.name != 'lift') her.animation.play('lift');
				place(rope, t < 0.22 ? floor - 12 * Math.sin(t / 0.22 * Math.PI / 2) : held < 0.7 ? floor - 12 + low : Math.min(floor, floor - 12 + (held - 0.7) * 90));
				if (held > 0 && held - dt <= 0) PlatformSounds.play('zip_go', 0.7);
				if (!going && held > 0.2)
				{
					going = true;
					on();
				}
				if (going && Std.int(t * 8) != Std.int((t - dt) * 8)) state.fx.dust(rope - 3, floor - 100, 2, 0xFFE8E8F0, 20);
				if (held > 0.84 && her.animation.name != 'front') her.animation.play('front');
				return held > 1.5;
			}, then);
		});
	}

	/** Va hasta ahi, corriendo si esta lejos, y se para. */
	function walkTo(to:Float, floor:Float, then:Void->Void)
	{
		var x:Float = her.x + her.frameWidth / 2, fast:Bool = Math.abs(to - x) > 40, steps:Float = 0;
		her.flipX = to < x;
		if (Math.abs(to - x) > 2) her.animation.play(fast ? 'run' : 'walk');
		state.act(function(dt:Float)
		{
			var by:Float = dt * (fast ? 118 : 60);
			x = to > x ? Math.min(to, x + by) : Math.max(to, x - by);
			if ((steps += dt) > (fast ? 0.17 : 0.3))
			{
				steps = 0;
				PlatformSounds.play('step', 0.35);
			}
			place(x, floor);
			return x == to;
		}, function()
		{
			her.animation.play('idle');
			then();
		});
	}

	/** The Uprising: los dos a la salida, y ya. */
	public function lineUp()
	{
		met = true;
		var from:Float = state.focusNow(), t:Float = 0;
		walkTo(herStart(), ground(), function()
		{
			her.flipX = true;
			state.act(function(dt:Float)
			{
				t += dt;
				var off:Float = spotX() - middle();
				state.steer = Math.abs(off) < 7 ? 0 : off > 0 ? 1 : -1;
				if (state.steer != 0) state.facing = off > 0;
				state.focus = FlxMath.lerp(from, middle(), FlxEase.sineInOut(Math.min(1, t / 0.6)));
				return t > 0.7 && state.steer == 0 && state.world.state.vx == 0;
			}, function()
			{
				state.facing = true;
				say('engine_go', -1, set);
			});
		});
	}

	/** Cae del cielo. */
	public function drop(x:Float, floor:Float, then:Void->Void)
	{
		var y:Float = state.viewY - 6, vy:Float = 60;
		her.visible = true;
		her.flipX = true;
		her.animation.play('fall');
		state.act(function(dt:Float)
		{
			vy = Math.min(330, vy + dt * 700);
			y = Math.min(floor, y + vy * dt);
			place(x, y);
			return y >= floor;
		}, function()
		{
			state.sounds.land(state.sounds.ground, true);
			PlatformSounds.play('crack', 0.35);
			state.shake(0.005, 0.16);
			state.fx.dust(x, y, 12, PlatformState.DUSTS.get(state.sounds.ground), 48);
			her.animation.play('duck');
			state.pose = 'oh';
			var wait:Float = 0;
			state.act(function(dt:Float)
			{
				wait += dt;
				if (wait > 0.3 && her.animation.name == 'duck') her.animation.play('idle');
				if (wait > 0.6) state.pose = null;
				return wait > 1;
			}, then);
		});
	}

	/** data/raymond/marisa.json, con la forma de los guiones de Raymond: se cambian en dialogos.bat. */
	static function lines(key:String):Array<RaymondLine>
		return Raymond.read(Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/raymond/marisa.json')), key) ?? []);

	/** Para PlatformEvent: lo que dice ella de `key`. */
	public function tell(key:String, then:Void->Void)
		say(key, -1, then);

	/** Sus frases: todas las de `key`, o solo la numero `one`. */
	function say(key:String, one:Int, then:Void->Void)
	{
		var said:Array<RaymondLine> = lines(key);
		if (one > -1) said = [said[one]];
		state.speak(said, then, her);
		state.talk.setName(NAME, COLOR);
		state.talk.samples = VOICE;
	}

	/** Se da la vuelta y suena su musica: a correr. */
	function set()
	{
		her.animation.play('idle');
		her.flipX = false;
		state.barsOut();
		OverworldMusic.play(MUSIC);
		state.sounds.fade(1, 1);
		var t:Float = 0;
		state.act(dt -> (t += dt) > 0.8, start);
	}

	// ------------------------------------------------------------------ correr
	public function start()
	{
		var world:PlatformWorld = state.world;
		var x:Int = world.state.x;
		state.walk = null;
		state.focus = -1;
		world.startRace();
		if (state.demo == null && Math.abs(x - world.state.x) < 9 * 256) world.state.x = x; // sin dar un saltito
		state.remember();
		rival = new PlatformWorld(world.file, []); // los bloques de colores no son cosa suya: con otros interruptores, sus saltos no saldrian
		rival.skill = 940; // con lo que se busco su solucion
		rival.startRace(AHEAD);
		for (spr in bar) spr.visible = true;
		state.startLap();
		reset();
		state.locked = false;
	}

	/** Otra vez desde la salida: ella tambien, y la puerta, entera. */
	public function reset()
	{
		if (rival == null) return;
		on = true;
		carried.visible = false;
		acts = track.acts;
		if (track.runs != null && track.runs.length > 1) // otra distinta de la de antes
		{
			var next:Int = FlxG.random.int(0, track.runs.length - 1);
			if (next == picked) next = (next + 1) % track.runs.length;
			acts = track.runs[picked = next];
		}
		rival.raceAgain(); // y no restart: ella tambien toca los puntos de control, y saldria del ultimo
		at = still = skid = 0;
		dusty = 0;
		stride = 0;
		facing = true;
		pose = null;
		her.visible = true;
		her.alpha = 1;
		lastX = rival.state.x;
		lastY = rival.state.y;
		state.placeDoor();
		state.door.visible = true;
		for (piece in pillar) piece.visible = false;
		for (one in shards) one.spr.visible = false;
		for (wing in wings) wing.visible = false;
	}

	/** BF vuelve a su bandera con la carrera en marcha: los pilares y las tablas, por donde los lleva ella, que si no se la veria atravesarlos. */
	public function pace()
		state.world.state.frame = rival.state.frame;

	/** Un paso de ella. BF ya ha dado el suyo: si llegan a la vez, gana el. */
	public function step()
	{
		if (!on) return;
		for (i in locks) // tambien tras caerse, que BF vuelve a como estaba todo en su bandera
			if (rival.state.memory[i] > 0 && state.world.state.memory[i] == 0) state.world.openFor(i, rival.state.memory[i]);
		lastX = rival.state.x;
		lastY = rival.state.y;
		if (rival.state.won) finish(); // ha llegado con BF en el aire o cayendose: en cuanto se pueda
		if (rival.state.won || rival.state.dead) return;
		var act:Int = Std.int(at++ / track.hold);
		var keys:Array<Bool> = PlatformWorld.ACTS[act < acts.length ? acts[act] : 4];
		if (keys[0] != keys[1] && rival.state.lock == 0) facing = keys[1];
		var speed:Int = rival.state.vy;
		rival.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
		var s:PlatformState0 = rival.state;
		still = s.air == 0 && s.vx == 0 ? still + 1 : 0;
		var wish:Int = (keys[1] ? 1 : 0) - (keys[0] ? 1 : 0), next:Int = act + 1 < acts.length ? acts[act + 1] : 0;
		var brakes:Bool = s.vx * wish < 0 || (keys == PlatformWorld.ACTS[4] && next == 4); // un toque suelto sin teclas no es frenar
		if (s.air == 0 && brakes && Math.abs(s.vx) > (skid == 0 ? 300 : 40)) slip(s.vx > 0 ? 1 : -1);
		else skid = 0;
		if (Math.abs(x() - state.viewX - PlatformState.VIEW_W / 2) < PlatformState.VIEW_W / 2 + 12) listen(speed);
		#if debug if (s.dead) backend.SelfShots.note('CARRERA: Marisa se ha matado en la columna ${Std.int(s.x / 256 / TILE)}: hay que volver a pasar tools/platform_check/marisa.py'); #end
		if (s.won) finish();
	}

	/** Ella esta en la puerta: se ha perdido, si BF no esta a medias de caerse, de irse o de ganar. */
	function finish()
	{
		if (on && !state.falling && !state.leaving && !state.world.state.won && !state.world.state.dead) lose();
	}

	/** Derrapa, con el polvo por delante de los pies. */
	function slip(way:Int)
	{
		skid = way;
		if (state.time < dusty) return;
		dusty = state.time + 0.07;
		state.fx.dust(x() + way * 6, rival.state.y / 256 + PlatformWorld.HEIGHT, 3, PlatformState.DUSTS.get(state.sounds.ground), 30);
	}

	/** Lo que se le oye, si esta a la vista: flojo. */
	function listen(speed:Int)
	{
		var s:PlatformState0 = rival.state;
		for (what in rival.heard)
			switch (what)
			{
				case 'jump': PlatformSounds.play('jump', 0.22);
				case 'spring': PlatformSounds.play('spring', 0.3);
				case 'wall': PlatformSounds.play('wallspring', 0.3);
				case 'key':
					PlatformSounds.play('key', 0.35);
					state.fx.burst(x(), s.y / 256 + 8, 0xFFFFE060, 8, 45);
				case 'unlock': PlatformSounds.play('unlock', 0.4);
				case 'kickleft' | 'kickright':
					facing = what == 'kickleft';
					PlatformSounds.play(what == 'kickleft' ? 'walljump_left' : 'walljump_right', 0.4);
				case 'land': state.fx.dust(x(), s.y / 256 + PlatformWorld.HEIGHT, speed > 700 ? 6 : 3, PlatformState.DUSTS.get(state.sounds.ground), 24);
				default:
			}
	}

	inline function x():Float
		return rival.state.x / 256 + PlatformWorld.WIDTH / 2;

	inline function place(x:Float, y:Float)
		her.setPosition(PlatformState.fine(x - her.frameWidth / 2), PlatformState.fine(y - her.frameHeight));

	/** `k`: lo que se lleva del paso siguiente. */
	public function draw(k:Float)
	{
		if (rival == null) return;
		var s:PlatformState0 = rival.state;
		if (pose == null)
		{
			var fast:Bool = Math.abs(s.vx) > 440;
			var name:String = skid != 0 ? 'skid' : s.air > 0 ? (fast ? 'leap' : s.vy < 0 ? 'jump' : 'fall') : Math.abs(s.vx) > 20 ? (fast ? 'run' : 'walk') : still > 14 ? 'front' : 'idle';
			if (her.animation.name != name) her.animation.play(name);
		}
		else her.animation.play(pose);
		her.flipX = skid != 0 ? skid < 0 : !facing;
		place(FlxMath.lerp(lastX, s.x, k) / 256 + PlatformWorld.WIDTH / 2, FlxMath.lerp(lastY, s.y, k) / 256 + PlatformWorld.HEIGHT);

		drawKey();

		var from:Float = spotX(), far:Float = goalX() - from, left:Float = BAR_X;
		for (i => at in [x(), middle()])
		{
			var share:Float = FlxMath.bound((at - from) / far, 0, 1);
			heads[i].setPosition(Math.round(left + BAR_W * share - heads[i].width / 2), BAR_Y + 3 - heads[i].height / 2 - (i == 0 ? 8 : -8));
		}
	}

	/** Su llave: a rastras detras de la cabeza, como la de BF, y volando a la cerradura al abrir. */
	function drawKey()
	{
		var before:Bool = carried.visible;
		carried.visible = on && her.visible && rival.keysHeld(rival.state) > 0;
		var toX:Float = her.x + her.frameWidth / 2 - carried.frameWidth / 2 + (her.flipX ? 12 : -12), toY:Float = her.y - 6 + Math.sin(state.time * 4) * 2;
		if (carried.visible)
		{
			if (!before) carried.setPosition(toX, toY);
			else carried.setPosition(carried.x + (toX - carried.x) * 0.15, carried.y + (toY - carried.y) * 0.15);
			return;
		}
		for (i in locks)
		{
			var used:Int = rival.state.memory[i];
			if (!on || used < 1 || used > PlatformState.LOCK_KEY) continue;
			var thing = rival.file.things[i], go:Float = FlxEase.quadIn(used / PlatformState.LOCK_KEY);
			carried.visible = true;
			carried.setPosition(PlatformState.fine(FlxMath.lerp(toX, thing.x * TILE + 16 - carried.frameWidth / 2, go)), PlatformState.fine(FlxMath.lerp(toY, thing.y * TILE + 16 - carried.frameHeight / 2, go)));
		}
	}

	inline function goalX():Float
		return state.world.doorAt()[0] * TILE + TILE / 2;

	/** Los trozos de la puerta, volando. */
	public function animate(elapsed:Float)
		for (one in shards)
			if (one.spr.visible)
			{
				one.vy += elapsed * 420;
				one.spr.x += one.vx * elapsed;
				one.spr.y += one.vy * elapsed;
				one.spr.angle += one.vx * 4 * elapsed;
			}

	// ------------------------------------------------------------------ ha llegado ella antes
	var gloated:Bool = false;

	function lose()
	{
		on = carried.visible = false;
		PlatformLevels.bump('mari_won');
		state.locked = true;
		state.sliding = false;
		state.sounds.rubbing(false);
		#if debug backend.SelfShots.note('CARRERA: llega ella, en el paso $at; BF, en la columna ${Std.int(middle() / TILE)}'); #end
		OverworldMusic.duck(0.3, 0.5);
		pose = 'skid'; // llega corriendo y frena delante de la puerta
		facing = true;
		skid = 0;
		var came:Float = rival.state.x, stop:Float = (goalX() - PlatformWorld.WIDTH / 2) * 256;
		var door:FlxSprite = state.door;
		var floor:Float = (state.world.doorAt()[1] + 1) * TILE;
		var from:Float = state.focusNow(), far:Float = Math.abs(goalX() - from), long:Float = FlxMath.bound(far / 1400, 0.35, 1.1), t:Float = 0;
		state.focusFeet = floor;
		state.act(function(dt:Float)
		{
			t += dt;
			rival.state.x = Std.int(FlxMath.lerp(came, stop, FlxEase.quadOut(Math.min(1, t / 0.3))));
			lastX = rival.state.x;
			if (t < 0.24) slip(1);
			else skid = 0;
			if (t > 0.36) pose = 'back';
			state.focusMuch = FlxEase.sineInOut(Math.min(1, t / long));
			state.focus = FlxMath.lerp(from, goalX(), state.focusMuch);
			clear();
			return t > long + 0.15;
		}, function()
		{
			PlatformSounds.play('door', 0.8);
			t = 0;
			state.act(function(dt:Float)
			{
				t += dt;
				clear();
				her.alpha = t < 0.3 ? 1 : Math.max(0, 1 - (t - 0.3) * 6);
				return t > 0.75;
			}, () -> crush(door, floor));
		});
	}

	/** Si BF esta delante de la puerta, se aparta: ahi va a caer el pilar. Y si perdio en pleno salto y no llego a tierra, ya no se le ve. */
	function clear()
	{
		if (state.world.state.dead)
		{
			if (state.bf.visible) state.fx.death(state.feetX(), state.feetY() - 10, PlatformState.HAIR);
			state.bf.visible = false;
			return;
		}
		var off:Float = middle() - goalX();
		state.steer = Math.abs(off) > 46 ? 0 : off < 0 ? -1 : 1;
		state.facing = state.steer == 0 ? off < 0 : state.steer > 0;
	}

	/** El pilar con puas de los castillos, de golpe encima de la puerta. */
	function crush(door:FlxSprite, floor:Float)
	{
		her.visible = false;
		state.steer = 0;
		state.facing = middle() < goalX();
		var high:Float = 0; // la punta
		for (i => piece in pillar) high += i == pillar.length - 1 ? 16 : 32;
		var y:Float = state.viewY - 10, vy:Float = 420, t:Float = 0, hit:Bool = false;
		PlatformSounds.play('press_go', 0.7);
		state.act(function(dt:Float)
		{
			t += dt;
			if (!hit)
			{
				vy += dt * 2600;
				y = Math.min(floor, y + vy * dt);
				for (i => piece in pillar)
				{
					piece.visible = true;
					piece.setPosition(goalX() - 24, PlatformState.fine(y - high + i * 32));
				}
				if (y >= floor)
				{
					hit = true;
					t = 0;
					door.visible = false;
					state.pose = 'oh';
					PlatformSounds.play('press_hit', 0.9);
					PlatformSounds.play('crack', 0.8);
					state.shake(0.014, 0.4);
					for (i => one in shards)
					{
						one.spr.visible = true;
						one.spr.angle = 0;
						one.spr.setPosition(door.x, door.y);
						one.vx = (i % 2 == 0 ? -1 : 1) * FlxG.random.float(40, 120);
						one.vy = -FlxG.random.float(90, 210);
					}
					state.fx.debris(goalX() - 20, floor - 8, 40, 0xFFB03828, 10);
					state.fx.debris(goalX() - 20, floor - 8, 40, 0xFFF8D870, 6);
					state.fx.dust(goalX(), floor, 14, 0xFFD8D0C8, 60);
				}
			}
			return hit && t > 1.05;
		}, function()
		{
			if (taunts.length < 1)
			{
				taunts = [for (i in 0...lines('race_lost').length) i];
				FlxG.random.shuffle(taunts);
			}
			state.pose = null;
			state.speakAlone = 1.5; // esta pasa sola: se vuelve a la salida sin tocar nada
			var over = function()
			{
				state.speakAlone = 0;
				state.act(_ -> false, () -> {});
				FlxTween.tween(state.veil, {alpha: 1}, 0.24, {onComplete: function(_)
				{
					state.walk = null;
					state.focus = state.focusFeet = -1;
					state.falls++;
					OverworldMusic.duck(1, 0.6);
					state.comeBack();
				}});
			};
			var first:Bool = !gloated; // la primera vez, Raymond le contesta (el, 28/12/2026)
			gloated = true;
			say('race_lost', taunts.pop(), first ? () -> PlatformDuet.play(state, 'race_gloat', null, her, over, 1.6) : over);
		});
	}
}

private typedef PlatformState0 = backend.platform.PlatformWorld.PlatformState;
