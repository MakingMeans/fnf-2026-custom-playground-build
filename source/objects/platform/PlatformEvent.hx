package objects.platform;

import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.sound.FlxSound;
import objects.UndertaleUI;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.PlatformState;

/**
 * Lo que hace Raymond en los castillos de plataformas (26/12/2026, ideas suyas; docs/specs/platforming.md). Al pisar la columna `event.at` del nivel, aparece, dice una
 * frase y hace una de estas tres cosas, que se quedan hechas:
 *  - 'bridge' (World of Chaos): corta con el cuchillo el final del puente por el que va BF. Las tablas se caen una a una hacia el. No mata: abajo sigue el nivel.
 *  - 'fire' (Cataclysm): tira una antorcha y el muro de fuego de W13 persigue a BF hasta la meta. No se apaga nunca: al morir, sale otra vez por detras.
 *  - 'engine' (The Uprising): se cuelga de la cuerda del motor de SMW y las trampas, que hasta entonces no hacian nada, se encienden.
 * La escena sale una vez por partida. Lo que mata y lo que se pisa lo lleva PlatformWorld (asi tools/platform_check lo cuenta); aqui, lo que se ve y se oye.
 * De momento solo en los niveles de prueba (`test_*`): los de los castillos los disena el.
 */
@:access(states.PlatformState)
class PlatformEvent
{
	public static inline final FIRE_MUSIC:String = 'platform/cataclysm_fire';
	static inline final TILE:Int = PlatformWorld.TILE;
	// el muro: la hoja de W13 (tools/build_world13_fire.py), por columnas, como en objects/events/WorldFire
	static inline final COL:Int = 16;
	static inline final COLS:Int = 28;
	static inline final BLOCK:Int = 128;
	static inline final EDGE:Int = 64;
	static inline final CHURN:Float = 0.08;
	static inline final RUN:Float = 150;
	/** Lo que asoma por delante de donde quema, y lo que sube cada pixel hacia atras: delante va bajo y detras lo tapa todo. */
	static inline final LICK:Float = 7;
	static inline final SLOPE:Float = 2.1;
	/** El motor: lo que cuelga sobre el suelo su punta de arriba. */
	static inline final HANG:Int = 105;

	/** La escena en marcha: el nivel se para. */
	public var frozen(default, null):Bool = false;

	final state:PlatformState;
	final kind:String;
	var spikes:Array<{spr:FlxSprite, x:Float, y:Float, dx:Int, dy:Int}> = [];
	var engine:FlxSprite;
	var engineY:Float = 0;
	/** Cuanto ha bajado la cuerda con ella colgada. */
	var pull:Float = 0;
	var prop:FlxSprite;
	var ground:Float = 0;
	/** Con las tablas ya cayendo: lo que tarda ella en irse. */
	var goes:Float = 0;
	/** Cuantos pinchos han salido ya: el golpe suena una vez. */
	var risen:Bool = false;

	var lit:Bool = false;
	var tall:Float = 0;
	var front:Float = 0;
	var frontWas:Float = 0;
	var wall:FlxSprite;
	var glow:FlxSprite;
	var sheet:BitmapData;
	var flips:Array<Bool> = [for (_ in 0...64) FlxG.random.bool()];
	var lifts:Array<Int> = [for (_ in 0...64) FlxG.random.int(0, 3) * 8];
	var churn:Float = 0;
	var flow:Float = 0;
	var roar:FlxSound;
	static final cut:Rectangle = new Rectangle();
	static final spot:Point = new Point();

	inline function world():PlatformWorld return state.world;

	/** Se crea antes que el suelo: los pinchos del motor salen de detras de el. */
	public function new(state:PlatformState)
	{
		this.state = state;
		kind = world().file.event.kind;
		if (kind != 'fire' && PlatformLevels.seen(state.level)) world().arm();
		if (kind != 'engine') return;
		for (y in 0...world().lines)
			for (x in 0...world().columns)
			{
				var char:String = world().at(x, y);
				if (!PlatformWorld.isSpike(char) || !world().sprung(x)) continue;
				var spr:FlxSprite = state.sprite('platform/things', [['still', 'spike_$char', 1]]);
				state.add(spr);
				spikes.push({spr: spr, x: x * TILE, y: y * TILE, dx: char == 'L' ? 1 : char == 'R' ? -1 : 0, dy: char == 'A' ? 1 : char == 'V' ? -1 : 0});
			}
	}

	/** Ella, el motor y lo que lleva en la mano: detras de BF. */
	public function build()
	{
		var at:Int = world().file.event.at;
		if (kind == 'engine')
		{
			engine = state.sprite('platform/things', [['still', 'engine0000', 1], ['go', 'engine000', 14]]);
			ground = floorAt(at + 6);
			engineY = ground - HANG;
			engine.setPosition(at * TILE + 96, engineY);
			state.add(engine);
		}
		state.her = state.sprite('platform/raymond', [['idle', 'idle', 1], ['front', 'front', 1], ['back', 'back', 1], ['jump', 'jump', 1], ['fall', 'fall', 1], ['up', 'up', 1], ['duck', 'duck', 1]]);
		state.her.visible = false;
		state.add(state.her);
		if (kind == 'engine') return;
		prop = state.sprite('platform/things', kind == 'fire' ? [['still', 'torch000', 10]] : [['still', 'knife', 1]]);
		prop.visible = false;
		state.add(prop);
	}

	/** El fuego, por delante de todo. */
	public function cover()
	{
		if (kind != 'fire') return;
		sheet = Paths.image('overworld/events/firewall', null, false).bitmap;
		wall = new FlxSprite().makeGraphic(COLS * COL, Std.int(PlatformState.VIEW_H), FlxColor.TRANSPARENT, true);
		wall.antialiasing = false;
		wall.visible = false;
		state.add(wall);
		glow = new FlxSprite().makeGraphic(Std.int(PlatformState.VIEW_W) + 8, Std.int(PlatformState.VIEW_H) + 8, 0xFFFF6010);
		glow.blend = BlendMode.ADD;
		glow.visible = false;
		state.add(glow);
	}

	/** El primer suelo de esa columna con sitio encima, desde arriba. */
	function floorAt(x:Int):Float
	{
		for (y in 6...world().lines)
			if (world().at(x, y) == '#' && [for (k in 1...6) if (world().at(x, y - k) == '#') k].length == 0) return y * TILE;
		return world().lines * TILE;
	}

	// ------------------------------------------------------------------ el nivel, paso a paso
	/** Despues de cada paso de BF. */
	public function follow()
	{
		var s:PlatformState0 = world().state;
		if (s.event > 0 && s.event <= PlatformWorld.CALM) state.brake();
		if (s.event == 1) startle();
		else if (s.event == PlatformWorld.CALM && !frozen) play();
		if (kind == 'bridge' && s.event > PlatformWorld.CALM && s.event < PlatformWorld.OVER && s.ride < 0 && state.pose == 'skid') state.pose = null;
		if (kind == 'engine' && !risen && s.event > PlatformWorld.CALM && s.event < PlatformWorld.OVER)
		{
			risen = true;
			PlatformSounds.play('press_hit', 0.8);
			PlatformSounds.play('crack', 0.7);
			state.shake(0.008, 0.3);
		}
		if (lit) aim();
	}

	function aim()
	{
		var s:PlatformState0 = world().state;
		frontWas = front;
		front = s.fire > 0 || s.fire > s.x - 400 * 256 ? s.fire / 256 : s.x / 256 - PlatformWorld.FIRE_BACK;
		if (Math.abs(front - frontWas) > 24) frontWas = front;
	}

	function startle()
	{
		state.facing = true;
		state.hintTime = 0;
		if (!PlatformLevels.seen(state.level))
		{
			state.barsIn();
			state.pose = 'skid'; // frena derrapando, y asi se queda mientras ella habla (el, 26/12/2026)
		}
		OverworldMusic.duck(kind == 'fire' ? 0 : 0.35, 0.6);
	}

	/** Al volver de una caida: el fuego, otra vez por detras. */
	public function reset()
	{
		if (world().state.event == 0) return;
		pull = 0;
		state.her.visible = false;
		if (kind == 'fire')
		{
			light(1);
			aim();
			frontWas = front;
		}
	}

	// ------------------------------------------------------------------ la escena
	function play()
	{
		frozen = state.locked = true;
		var brief:Bool = PlatformLevels.seen(state.level);
		PlatformLevels.see(state.level);
		ground = state.feetY();
		var here:Float = state.feetX();
		switch (kind)
		{
			case 'engine':
				ground = floorAt(world().file.event.at + 6);
				state.herX = engine.x + 15;
				state.herY = ground - 12;
				meet('jump', 'engine', yank);
			case 'fire':
				if (brief)
				{
					blaze();
					return;
				}
				state.herX = here + 88;
				state.herY = ground;
				meet('idle', 'fire', throwTorch);
			default:
				var bridge:PlatformThing = null;
				for (thing in world().file.things) if (thing.kind == 'bridge') bridge = thing;
				state.herX = (bridge.x + bridge.w) * TILE + 20;
				state.herY = bridge.y * TILE;
				meet('idle', 'bridge', chop);
		}
	}

	/** Aparece de golpe (como en Hakurei II) y dice lo suyo. BF se queda en el centro; si ella queda muy lejos (un puente largo), la vista se corre lo justo. */
	function meet(look:String, lines:String, then:Void->Void)
	{
		var from:Float = state.focusNow(), to:Float = Math.max(from, state.herX - PlatformState.ASIDE), t:Float = 0;
		state.act(function(dt:Float)
		{
			t += dt;
			if (to > from) state.focus = FlxMath.lerp(from, to, FlxEase.sineInOut(Math.min(1, t / 0.6)));
			return t > 0.75;
		}, function()
		{
			PlatformSounds.play('appear', 0.8);
			state.her.visible = true;
			state.her.flipX = true;
			state.her.animation.play(look);
			state.pose = 'skid';
			var wait:Float = 0;
			state.act(dt -> (wait += dt) > 0.5, () -> state.speak(Raymond.read(Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/raymond/castles.json')), lines) ?? []), then));
		});
	}

	/** Tira de la cuerda y el motor arranca. */
	function yank()
	{
		var t:Float = 0, going:Bool = false;
		state.her.animation.play('jump');
		PlatformSounds.play('zip_go', 0.7);
		state.act(function(dt:Float)
		{
			t += dt;
			pull = t < 0.16 ? 9 * t / 0.16 : Math.max(0, 9 - (t - 0.16) * 30);
			state.herY = ground - 12 + pull;
			if (!going && t > 0.2)
			{
				going = true;
				engine.animation.play('go');
				PlatformSounds.play('mover', 0.8);
				state.shake(0.005, 0.8);
			}
			if (going && Std.int(t * 8) != Std.int((t - dt) * 8)) state.fx.dust(engine.x + 12, engineY + 2, 2, 0xFFE8E8F0, 20);
			return t > 1;
		}, () -> goBack(true));
	}

	/** La antorcha pasa por encima de BF y cae detras. */
	function throwTorch()
	{
		var fromX:Float = state.herX - 8, fromY:Float = state.herY - 22, toX:Float = state.feetX() - PlatformWorld.FIRE_BACK + 22, t:Float = 0;
		state.her.animation.play('jump');
		PlatformSounds.play('jump', 0.4);
		prop.visible = true;
		state.act(function(dt:Float)
		{
			t += dt;
			var k:Float = Math.min(1, t / 0.75);
			prop.setPosition(PlatformState.fine(FlxMath.lerp(fromX, toX, k) - 8), PlatformState.fine(FlxMath.lerp(fromY, ground - 8, k) - Math.sin(k * Math.PI) * 58 - 8));
			prop.angle = -k * 540;
			state.fx.trail(prop.x + 8, prop.y + 8, 0, 0, 0xFFFFB040);
			state.herY = ground - Math.max(0, Math.sin(Math.min(1, t / 0.4) * Math.PI)) * 12;
			if (t > 0.4) state.her.animation.play('idle');
			if (k > 0.45) state.facing = false;
			return k >= 1;
		}, function()
		{
			prop.visible = false;
			FlxG.sound.play(Paths.sound('events/fire_catch'), 0.8);
			blaze();
		});
	}

	/** Prende: el muro se levanta de donde ha caido. */
	function blaze()
	{
		light(0);
		aim();
		frontWas = front;
		FlxG.sound.play(Paths.sound('events/fire_wall'), 0.7);
		OverworldMusic.play(FIRE_MUSIC);
		state.shake(0.008, 0.9);
		if (ClientPrefs.data.flashing) state.cam.flash(0x55FFA040, 0.3);
		var t:Float = 0;
		state.act(function(dt:Float)
		{
			t += dt;
			tall = FlxEase.quadOut(Math.min(1, t / 0.7));
			return t > 0.85;
		}, () -> goBack(state.her.visible));
	}

	/** Le da al final del puente. */
	function chop()
	{
		var t:Float = 0, hit:Bool = false;
		prop.visible = true;
		prop.origin.set(2, 14); // por el mango
		state.act(function(dt:Float)
		{
			t += dt;
			prop.setPosition(PlatformState.fine(state.herX - 12), PlatformState.fine(state.herY - 26));
			prop.angle = t < 0.45 ? 20 * t / 0.45 : FlxMath.lerp(20, -115, FlxEase.quadIn(Math.min(1, (t - 0.45) / 0.12)));
			if (!hit && t > 0.57)
			{
				hit = true;
				state.her.animation.play('duck');
				PlatformSounds.play('crack', 0.9);
				PlatformSounds.play('press_hit', 0.4);
				state.shake(0.007, 0.2);
				state.fx.debris(state.herX - 26, state.herY, 12, 0xFFD8A038, 8);
			}
			return t > 0.95;
		}, function()
		{
			prop.visible = false;
			state.her.animation.play('front');
			goBack(false);
			state.pose = 'skid'; // hasta que se quede sin suelo
			goes = 1.6;
		});
	}

	/** La vista vuelve a BF y se sigue jugando. */
	function goBack(vanish:Bool)
	{
		if (vanish)
		{
			PlatformSounds.play('appear', 0.6);
			state.her.visible = false;
		}
		var from:Float = state.focus, t:Float = 0;
		state.facing = true;
		if (kind != 'bridge') state.pose = null;
		state.barsOut();
		OverworldMusic.duck(1, 0.8);
		state.act(function(dt:Float)
		{
			t += dt;
			if (from >= 0) state.focus = FlxMath.lerp(from, state.feetX(), FlxEase.sineInOut(Math.min(1, t / 0.45)));
			return t > 0.45;
		}, function()
		{
			state.walk = null;
			state.focus = -1;
			frozen = state.locked = false;
		});
	}

	// ------------------------------------------------------------------ lo que se ve
	function light(from:Float)
	{
		lit = true;
		tall = from;
		if (roar == null)
		{
			roar = FlxG.sound.load(Paths.sound('events/fire_chase'), 0, true);
			roar.play();
		}
	}

	public function animate(elapsed:Float)
	{
		if (engine != null)
		{
			engine.setPosition(engine.x, PlatformState.fine(engineY + pull + (engine.animation.name == 'go' ? Std.int(state.time * 16) % 2 : 0)));
			if (world().live(world().state) && engine.animation.name != 'go') engine.animation.play('go');
		}
		if (goes > 0 && (goes -= elapsed) <= 0)
		{
			PlatformSounds.play('appear', 0.5);
			state.her.visible = false;
		}
		if (!lit) return;
		churn += elapsed;
		flow += RUN * elapsed;
		if (churn > CHURN)
		{
			churn = 0;
			for (i in 0...flips.length)
			{
				if (FlxG.random.bool(40)) flips[i] = !flips[i];
				if (FlxG.random.bool(40)) lifts[i] = Std.int(FlxMath.bound(lifts[i] + (FlxG.random.bool() ? 8 : -8), 0, 24));
			}
		}
	}

	/** `k`: lo que se lleva del paso siguiente. */
	public function draw(k:Float)
	{
		var s:PlatformState0 = world().state;
		for (one in spikes)
		{
			var out:Float = !world().live(s) ? 0 : s.event >= PlatformWorld.OVER ? 1 : Math.min(1, (s.event - PlatformWorld.CALM) / PlatformWorld.RISE_SPIKES);
			one.spr.visible = out > 0;
			one.spr.setPosition(PlatformState.fine(one.x + one.dx * TILE * (1 - out)), PlatformState.fine(one.y + one.dy * TILE * (1 - out)));
		}
	}

	/** El muro y su luz: despues de mover la camara. */
	public function drawFire(k:Float)
	{
		if (wall == null) return;
		var edge:Float = FlxMath.lerp(frontWas, front, k);
		var gap:Float = edge - state.viewX;
		// se oye toda la persecucion, y mas cuanto mas cerca (el, 26/12/2026); con el menu abierto, de lejos
		if (roar != null) roar.volume = state.leaving ? Math.max(0, roar.volume - 0.03) : tall * FlxMath.bound(0.95 + gap / 260, 0.45, 0.95) * (state.menu != null ? 0.3 : 1);
		glow.visible = lit;
		wall.visible = lit && gap > -LICK;
		if (!lit) return;
		glow.setPosition(state.viewX - 4, state.viewY - 4);
		glow.alpha = tall * FlxMath.bound(0.11 + gap / 1600, 0.05, 0.2) * (1 + 0.15 * Math.sin(state.time * 17));
		if (!wall.visible) return;
		var first:Int = Math.floor(state.viewX / COL);
		wall.setPosition(first * COL, state.viewY);
		var canvas:BitmapData = wall.pixels;
		canvas.fillRect(canvas.rect, FlxColor.TRANSPARENT);
		var slide:Int = Std.int(flow) % BLOCK;
		for (i in 0...COLS)
		{
			var deep:Float = edge + LICK - (first + i) * COL;
			if (deep <= 0) continue;
			var own:Int = (first + i) & 63;
			var high:Float = tall * (18 + deep * SLOPE + lifts[own]);
			var top:Int = Std.int(Math.max(-EDGE, PlatformState.VIEW_H - high));
			var sx:Int = ((first + i) * COL) % BLOCK;
			if (flips[own]) sx = BLOCK * 2 - COL - sx;
			strip(canvas, i * COL, top, sx, 0, EDGE);
			var at:Int = top + EDGE;
			while (at < PlatformState.VIEW_H)
			{
				var from:Int = (at + slide) % BLOCK;
				strip(canvas, i * COL, at, sx, EDGE + from, BLOCK - from);
				at += BLOCK - from;
			}
		}
		wall.dirty = true;
	}

	function strip(canvas:BitmapData, x:Int, y:Int, sx:Int, sy:Int, high:Int)
	{
		if (y >= PlatformState.VIEW_H || y + high <= 0) return;
		cut.setTo(sx, sy, COL, high);
		spot.setTo(x, y);
		canvas.copyPixels(sheet, cut, spot);
	}

	public function stop()
	{
		if (roar == null) return;
		roar.stop();
		FlxG.sound.list.remove(roar, true);
		roar.destroy();
		roar = null;
	}
}

private typedef PlatformState0 = backend.platform.PlatformWorld.PlatformState;
