package states.stages.objects;

import states.stages.PreyStage;

/**
 * Los peligros y anillos de Prey (port de data/prey/mechanic.lua de Vs Sonic.exe). En cada seccion, si la mecanica
 * esta encendida (preyEvent "mech") y se puede saltar (pulsos 96-379 y 448-823), con un 65 % de probabilidad sale:
 *  - 1-30: una fila de 3 o 5 anillos (a ras de suelo o 500 px mas arriba) sobre un tramo llano;
 *  - 31-67 y lo que no quepa: de 3 a 9 pinchos en un hueco libre (aviso "!" y luego otra seccion sin nada);
 *  - 68-72: un badnik pajaro que baja con su gancho hasta Sonic;
 *  - 73-80: un badnik que rueda por el suelo y embiste a los 2 pulsos (con flechas rojas en su carril);
 *  - 81-100: una abeja que trae una caja de fuego y la suelta delante (luego otra seccion sin nada).
 * Saltando se rompen los badniks (explosion, un animal ardiendo y rebote); tocarlos sin saltar, o tocar pinchos o
 * fuego, hace dano (PreyStage.hurtSonic). Con botplay salta solo en el momento justo (los botJump del mod), y
 * ademas, si algo le va a dar sin estar saltando, salta (red de seguridad para las pruebas automaticas).
 * Las posiciones salen del suelo que habra debajo (PreyStage.floorSpot, con los perfiles de PreyFloors).
 * Cartas y objetos (23/12/2026): la carta o el bloque cafe saltan solos cuando algo va a dar a Sonic (la misma red de seguridad que el
 * bot), y con las Cat Ears el aviso «!» sale medio segundo antes: pinchos, pajaro y embestida llegan ese medio segundo mas tarde y el de
 * la caja de la abeja suena antes de soltarla.
 */
@:access(states.PlayState)
class PreyHazards
{
	static final BOX_AT_Y:Array<Int> = [38, 38, 37, 36, 37];
	static final HOOK_BOTTOM:Array<Int> = [65, 66, 67, 63, 58];
	static inline final RUSH_LANE:Int = 20;
	static inline final PATH:String = 'prey/enemies/';
	static inline final PIXEL:Float = 6;

	var stage:PreyStage;
	var play:PlayState;

	public var mech:Bool = false;
	var skipSections:Int = 0;
	var spikeGroups:Array<SpikeGroup> = [];
	var brokenSpikes:Array<Timed> = [];
	var rings:Array<FlxSprite> = [];
	var badniks:Array<Badnik> = [];
	/** Sprites que se borran solos al acabar su tiempo (explosiones, anillos recogidos o perdidos). */
	var timed:Array<Timed> = [];
	var warnings:Array<Timed> = [];
	var botJumps:Array<Float> = [];
	var lane:Array<FlxSprite> = [];
	var breakSound:Float = 0;
	#if debug
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#else
	static inline final noDodge:Bool = false;
	#end

	public function new(stage:PreyStage, play:PlayState)
	{
		this.stage = stage;
		this.play = play;
		for (i in 0...RUSH_LANE)
		{
			var chevron:FlxSprite = new FlxSprite().loadGraphic(Paths.image('prey/chevron'));
			chevron.scale.set(3, 3);
			chevron.updateHitbox();
			chevron.antialiasing = false;
			chevron.flipX = true;
			chevron.cameras = [play.camOther];
			chevron.visible = false;
			play.add(chevron);
			lane.push(chevron);
		}
		for (sound in ['badnickfast', 'breakbadnik', 'dropbox', 'mini-hit', 'warning', 'warnin', 'sonicJump', 'Ringer', 'loseRings', 'hit'])
			Paths.sound('prey/' + sound);
		for (image in ['prey/spike', 'prey/ring', 'prey/warning']) Paths.image(image);
		for (atlas in ['Badnik_1', 'Badnik_2', 'Badnik_3', 'Fire_Box', 'Explosion', 'Animal_Burning', 'Animal_Burning2'])
			Paths.getSparrowAtlas(PATH + atlas);
	}

	// ------------------------------------------------------------ utilidades
	inline function beat():Float
		return Conductor.crochet / 1000;

	function sprite(image:String, x:Float, y:Float, ?atlas:Bool = false):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (atlas) spr.frames = Paths.getSparrowAtlas(image);
		else spr.loadGraphic(Paths.image(image));
		return spr;
	}

	function finish(spr:FlxSprite, scale:Float = 6):FlxSprite
	{
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.antialiasing = false;
		return spr;
	}

	/** Delante de todo (addLuaSprite(tag, true)). */
	function front(spr:FlxSprite):FlxSprite
	{
		play.add(spr);
		return spr;
	}

	/** Justo detras del primer suelo (setObjectOrder(tag, getObjectOrder('floorGroup[0]'))). */
	function behindFloor(spr:FlxSprite):FlxSprite
	{
		var index:Int = play.members.indexOf(stage.floorGroup[0]);
		if (index < 0) play.add(spr);
		else play.insert(index, spr);
		return spr;
	}

	function moveBehindFloor(spr:FlxSprite)
	{
		play.remove(spr, true);
		behindFloor(spr);
	}

	function kill(spr:FlxSprite)
	{
		if (spr == null) return;
		play.remove(spr, true);
		spr.destroy();
	}

	function sound(name:String, volume:Float = 1)
		FlxG.sound.play(Paths.sound('prey/' + name), volume);

	function touches(spr:FlxSprite, x0:Float, y0:Float, x1:Float, y1:Float):Bool
	{
		var box = stage.hitbox;
		return box.x < spr.x + x1 && box.x + box.width > spr.x + x0 && box.y < spr.y + y1 && box.y + box.height > spr.y + y0;
	}

	function overlapsBox(spr:FlxSprite):Bool
		return touches(spr, 0, 0, spr.width, spr.height);

	function botJump(delay:Float)
	{
		if (play.autoMechanics && !noDodge) botJumps.push(delay);
	}

	function hazardWindow(beats:Int):Bool
	{
		var beat:Int = stage.curBeat;
		beats += Math.ceil(play.warnAhead() / this.beat()); // Cat Ears: el peligro llega ese rato mas tarde
		return (beat >= 96 && beat + beats < 379) || (beat >= 448 && beat + beats < 823);
	}

	/** findFloor del mod: el primer sitio desde `start` (de 48 en 48) con suelo llano para `width`. */
	function findFloor(start:Float, width:Float, clear:Bool):Null<{x:Float, surf:Float}>
	{
		for (step in 0...31)
		{
			var x:Float = start + step * 48;
			var surf:Float = stage.floorSpot(x, x + width, clear);
			if (surf > 0) return {x: x, surf: surf};
		}
		return null;
	}

	// ------------------------------------------------------------ aparicion (onSectionHit del mod)
	public function sectionHit()
	{
		if (!(mech && stage.canJump)) return;
		if (skipSections > 0)
		{
			skipSections--;
			return;
		}
		if (!FlxG.random.bool(65)) return;

		var roll:Int = FlxG.random.int(1, 100);
		if (roll > 67 && roll <= 72 && hazardWindow(4))
		{
			spawnBird();
			return;
		}
		if (roll > 72 && roll <= 80 && hazardWindow(4))
		{
			spawnRush();
			return;
		}
		if (roll > 80 && hazardWindow(6) && spawnBee())
		{
			skipSections = 1;
			return;
		}
		if (roll <= 30) spawnRings();
		else if (spawnSpikes()) skipSections = 1;
	}

	function spawnRings()
	{
		var speed:Float = stage.floorSpeed();
		if (speed < 500) return;
		var count:Int = FlxG.random.int(3, 5, [4]);
		var spot = findFloor(stage.sonicCenterX() + speed * beat() * 3, count * 192, false);
		if (spot == null) return;

		var lift:Float = FlxG.random.bool(50) ? 0 : 500;
		for (i in 0...count)
		{
			var ring:FlxSprite = sprite('prey/ring', spot.x + i * 32 * PIXEL + 8 * PIXEL, spot.surf - 192 - lift, true);
			ring.animation.addByPrefix('idle', 'ring', 8, true);
			ring.animation.addByPrefix('sparkle', 'sparkle', 8, true);
			ring.animation.play('idle', true);
			finish(ring);
			ring.velocity.x = stage.floorVelocity();
			behindFloor(ring);
			rings.push(ring);
		}
	}

	function spawnSpikes():Bool
	{
		var speed:Float = stage.floorSpeed();
		if (speed < 500) return false;
		var count:Int = FlxG.random.int(3, 9);
		var spot = findFloor(stage.sonicCenterX() + speed * (beat() * 3 + play.warnAhead()), count * 48, true);
		if (spot == null) return false;

		var group:SpikeGroup = {spikes: [], detect: true};
		for (i in 0...count)
		{
			var spike:FlxSprite = finish(sprite('prey/spike', spot.x + i * 48, spot.surf - 192));
			spike.velocity.x = stage.floorVelocity();
			behindFloor(spike);
			group.spikes.push(spike);
		}
		spikeGroups.push(group);
		showWarning();
		botJump(Math.max(0.05, (spot.x - stage.hitbox.x - 160) / speed - 0.12));
		return true;
	}

	function spawnRush()
	{
		var spr:FlxSprite = sprite(PATH + 'Badnik_3', 1700, stage.floorY - 45, true);
		spr.animation.addByPrefix('spin', 'Badnik_3', 10, true);
		spr.animation.play('spin', true);
		front(finish(spr));
		badniks.push(new Badnik(Rush, spr));
		showWarning();
		sound('warning', 0.7);
		botJump(beat() * 2 + play.warnAhead());
	}

	function spawnBee():Bool
	{
		var beatTime:Float = beat();
		var speed:Float = stage.floorSpeed();
		if (speed < 500) return false;

		var sonicX:Float = stage.sonicCenterX();
		var arrive:Float = beatTime * 5;
		var landX:Float = Math.NaN;
		var land:Float = 0;
		var surf:Float = 0;
		for (x in [1150.0, 1050.0, 1250.0, 950.0])
		{
			var t:Float = arrive - (x - sonicX) / speed;
			var spot:Float = stage.floorSpot(x + speed * t - 300, x + speed * t + 300, false);
			if (t - beatTime >= beatTime * 1.75 && spot > 0)
			{
				landX = x;
				land = t;
				surf = spot;
				break;
			}
		}
		if (Math.isNaN(landX)) return false;

		var hoverY:Float = Math.max(surf - 652, stage.floorY - 770);
		var box:FlxSprite = sprite(PATH + 'Fire_Box', 1600, hoverY, true);
		box.animation.addByPrefix('box', 'box', 10, true);
		box.animation.addByPrefix('explosion', 'explosion', 10, false);
		box.animation.addByPrefix('burned', 'burned', 10, true);
		box.animation.play('box', true);
		front(finish(box));

		var bee:FlxSprite = sprite(PATH + 'Badnik_2', 1600, hoverY, true);
		bee.animation.addByPrefix('fly', 'Badnik_2', 10, true);
		bee.animation.play('fly', true);
		front(finish(bee));

		var b:Badnik = new Badnik(Bee, bee);
		b.box = box;
		b.surf = surf;
		b.hoverX = landX - 333;
		b.hoverY = hoverY;
		b.drop = land - beatTime;
		badniks.push(b);
		botJump(arrive - 0.25);
		return true;
	}

	function spawnBird()
	{
		var y0:Float = stage.floorY - 1100;
		var spr:FlxSprite = sprite(PATH + 'Badnik_1', 1600, y0, true);
		spr.animation.addByPrefix('fly', 'Badnik_1', 10, true);
		spr.animation.play('fly', true);
		front(finish(spr));
		var b:Badnik = new Badnik(Bird, spr);
		b.y0 = y0;
		b.t = -play.warnAhead(); // Cat Ears: espera arriba, a la derecha, ese medio segundo
		badniks.push(b);
		showWarning();
		botJump(beat() * 3 - 0.18 + play.warnAhead());
	}

	/** El "!" sobre el suelo: suena, cambia de dibujo al pulso y se va al siguiente. */
	function showWarning()
	{
		var spr:FlxSprite = sprite('prey/warning', 500, stage.floorY - 420, true);
		spr.animation.addByPrefix('1', '1', 12, false);
		spr.animation.addByPrefix('2', '2', 12, false);
		spr.animation.play('1', true);
		front(finish(spr, 2));
		sound('warnin', 0.8);
		warnings.push({spr: spr, t: 0});
	}

	function badnikBoom(cx:Float, cy:Float)
	{
		var spr:FlxSprite = sprite(PATH + 'Explosion', cx - 58 * PIXEL, cy - 60 * PIXEL, true);
		spr.animation.addByPrefix('boom', 'Explosion', 12.5, false);
		spr.animation.play('boom', true);
		front(finish(spr));
		spr.velocity.x = stage.floorVelocity();
		timed.push({spr: spr, t: 0.5});
	}

	function spawnAnimal(cx:Float, cy:Float)
	{
		var name:String = FlxG.random.bool(50) ? 'Animal_Burning' : 'Animal_Burning2';
		var spr:FlxSprite = sprite(PATH + name, cx - 25 * PIXEL, cy - 22 * PIXEL, true);
		spr.animation.addByPrefix('burn', name, 10, true);
		spr.animation.play('burn', true);
		front(finish(spr));
		spr.velocity.x = stage.floorVelocity();
		spr.velocity.y = -720;
		spr.acceleration.y = PreyStage.GRAVITY;
		var b:Badnik = new Badnik(Animal, spr);
		b.floor = stage.floorY + 164;
		badniks.push(b);
	}

	/** Saltando encima: explota, suelta un animal y Sonic rebota (killBadnik del mod). */
	function killBadnik(spr:FlxSprite, cx:Float, cy:Float)
	{
		badnikBoom(cx, cy);
		spawnAnimal(cx, cy);
		sound('breakbadnik', 0.8);
		var bf = play.boyfriend;
		var vy:Float = bf.velocity.y;
		if (vy >= 0) vy = stage.hitbox.y + 85 < cy ? -vy : vy - 360;
		else vy += 360;
		bf.velocity.y = vy;
		kill(spr);
	}

	function breakSpike(spike:FlxSprite)
	{
		spike.velocity.x = stage.floorVelocity() + FlxG.random.int(500, 1100);
		spike.velocity.y = -FlxG.random.int(900, 1500);
		spike.acceleration.y = 4000;
		spike.angularVelocity = FlxG.random.int(-720, 720);
		// delante de los suelos
		play.remove(spike, true);
		var index:Int = 0;
		for (floor in stage.floorGroup) index = Std.int(Math.max(index, play.members.indexOf(floor)));
		play.insert(index + 1, spike);
		if (breakSound <= 0)
		{
			sound('mini-hit', 0.45);
			breakSound = 0.08;
		}
		brokenSpikes.push({spr: spike, t: 0});
	}

	/** Anillos que salen despedidos (al recibir dano o al fallar una nota). */
	public function scatterRings(count:Int)
	{
		var bf = play.boyfriend;
		for (i in 0...count)
		{
			var ring:FlxSprite = sprite('prey/ring', bf.x, bf.y, true);
			ring.animation.addByPrefix('idle', 'ring', 8, true);
			ring.animation.play('idle', true);
			front(finish(ring));
			ring.velocity.x = FlxG.random.int(-500, 500);
			ring.acceleration.x = stage.floorVelocity();
			ring.maxVelocity.x = Math.abs(stage.floorVelocity());
			ring.velocity.y = -FlxG.random.int(1500, 2000);
			ring.acceleration.y = PreyStage.GRAVITY;
			timed.push({spr: ring, t: 1});
		}
	}

	// ------------------------------------------------------------ cada fotograma
	public function update(elapsed:Float)
	{
		// botJump: con botplay salta en el momento que calculo el mod al crear cada peligro
		var i:Int = botJumps.length;
		while (i-- > 0)
		{
			botJumps[i] -= elapsed;
			if (botJumps[i] <= 0)
			{
				botJumps.splice(i, 1);
				if (play.autoMechanics && !stage.isJumping) stage.autoJump();
			}
		}

		// red de seguridad antes de mirar los choques (p. ej. al aterrizar justo encima de unos pinchos)
		// (sin el bot, lo mismo hacen la carta y el bloque cafe)
		if (!stage.isJumping && dangerAhead()
			&& (play.autoMechanics && !noDodge || !stage.invulnerable && play.autoDodge())) stage.autoJump();

		updateWarnings(elapsed);
		updateSpikes(elapsed);
		var j:Int = badniks.length;
		while (j-- > 0)
		{
			var b:Badnik = badniks[j];
			switch (b.kind)
			{
				case Rush: updateRush(b, elapsed);
				case Bee: updateBee(b, elapsed);
				case Bird: updateBird(b, elapsed);
				case Animal: updateAnimal(b, elapsed);
			}
			if (b.done) badniks.splice(j, 1);
		}
		updateRings();
		updateTimed(elapsed);
	}

	function updateWarnings(elapsed:Float)
	{
		var i:Int = warnings.length;
		var b:Float = beat();
		while (i-- > 0)
		{
			var w:Timed = warnings[i];
			var before:Float = w.t;
			w.t += elapsed;
			if (before < b && w.t >= b)
			{
				w.spr.animation.play('2', true);
				sound('warnin', 0.8);
			}
			if (w.t >= b * 2)
			{
				kill(w.spr);
				warnings.splice(i, 1);
			}
		}
	}

	function updateSpikes(elapsed:Float)
	{
		breakSound -= elapsed;
		var body:Array<Float> = stage.opponentBody();
		var g:Int = spikeGroups.length;
		while (g-- > 0)
		{
			var group:SpikeGroup = spikeGroups[g];
			var k:Int = group.spikes.length;
			while (k-- > 0)
			{
				var spike:FlxSprite = group.spikes[k];
				if (body != null && spike.x < body[2] && spike.x + 48 > body[0] && spike.y < body[3] && spike.y + 192 > body[1])
				{
					breakSpike(spike);
					group.spikes.splice(k, 1);
				}
				else if (group.detect && !stage.invulnerable && !stage.isJumping && overlapsBox(spike))
				{
					group.detect = false;
					stage.hurtSonic();
				}
				else if (spike.x < -1400)
				{
					kill(spike);
					group.spikes.splice(k, 1);
				}
			}
			if (group.spikes.length == 0) spikeGroups.splice(g, 1);
		}

		var i:Int = brokenSpikes.length;
		while (i-- > 0)
		{
			var b:Timed = brokenSpikes[i];
			b.t += elapsed;
			if (b.t > 2)
			{
				kill(b.spr);
				brokenSpikes.splice(i, 1);
			}
		}
	}

	function hideLane()
	{
		for (chevron in lane) chevron.visible = false;
	}

	function updateRushLane(b:Badnik)
	{
		var spr:FlxSprite = b.spr;
		var zoom:Float = play.camGame.zoom;
		var cam = play.camFollow;
		var midY:Float = (spr.y + 105 - cam.y) * zoom + FlxG.height / 2;
		var stop:Float = (stage.sonicCenterX() + 160 - cam.x) * zoom + FlxG.width / 2;
		var march:Float = (b.t * 140) % 36;
		var pulse:Float = 0.55 + 0.45 * Math.abs(Math.sin(b.t * 12));
		for (i => chevron in lane)
		{
			var along:Float = i * 36 + march;
			var x:Float = FlxG.width - 30 - along;
			var reveal:Float = Math.max(0, Math.min(1, b.t * 3500 / Math.max(1, along) - 1));
			chevron.visible = x > stop;
			chevron.x = Math.floor(x - 10.5 + 0.5);
			chevron.y = Math.floor(midY - 13.5 + 0.5);
			chevron.alpha = pulse * reveal * b.lane;
		}
	}

	function updateRush(b:Badnik, elapsed:Float)
	{
		var beatTime:Float = beat();
		var spr:FlxSprite = b.spr;
		b.t += elapsed;
		spr.y = FlxMath.lerp(spr.y, stage.floorY - 45, Math.min(1, elapsed * 10));

		if (!b.launched)
		{
			b.lane = Math.min(1, b.lane + elapsed / 0.15);
			updateRushLane(b);
			if (b.t >= beatTime * 2 + play.warnAhead())
			{
				b.launched = true;
				spr.velocity.x = -(spr.x + 129 - stage.sonicCenterX()) / beatTime;
				if (spr.animation.curAnim != null) spr.animation.curAnim.frameRate = 20;
				sound('badnickfast', 0.8);
			}
			return;
		}

		if (b.lane > 0)
		{
			b.lane = Math.max(0, b.lane - elapsed / 0.2);
			updateRushLane(b);
			if (b.lane <= 0) hideLane();
		}

		if (touches(spr, 7 * PIXEL, 6 * PIXEL, 36 * PIXEL, 29 * PIXEL))
		{
			if (stage.isJumping)
			{
				killBadnik(spr, spr.x + 129, spr.y + 105);
				hideLane();
				b.done = true;
				return;
			}
			else if (!stage.invulnerable) stage.hurtSonic();
		}

		if (spr.x < -1800)
		{
			kill(spr);
			b.done = true;
		}
	}

	function updateBee(b:Badnik, elapsed:Float)
	{
		var beatTime:Float = beat();
		var bee:FlxSprite = b.spr;
		var box:FlxSprite = b.box;
		b.t += elapsed;

		if (b.state == Carry)
		{
			var p:Float = Math.min(1, b.t / (beatTime * 1.5));
			var ease:Float = 1 - Math.pow(1 - p, 3);
			var x:Float = 1600 + (b.hoverX - 1600) * ease;
			var y:Float = b.hoverY - 300 * (1 - ease) + Math.sin(b.t * Math.PI) * 36;
			var f:Int = bee.animation.curAnim != null ? bee.animation.curAnim.curFrame % 5 : 0;
			bee.setPosition(x, y);
			box.setPosition(x - 57 * PIXEL, y + (BOX_AT_Y[f] - 46) * PIXEL);
			if (box.animation.curAnim != null && f < box.animation.curAnim.numFrames) box.animation.curAnim.curFrame = f;

			if (!b.warned && b.t >= b.drop - play.warnAhead())
			{
				b.warned = true;
				showWarning();
			}
			if (b.t >= b.drop)
			{
				b.state = Fall;
				b.leaveX = x;
				b.leaveY = y;
				b.leaveT = b.t;
				b.passT = Math.max(0.2, (x + 39 * PIXEL - stage.sonicCenterX()) / 1600);
				var fall:Float = Math.max(1, b.surf - (box.y + 77 * PIXEL));
				box.acceleration.y = 2 * fall / (beatTime * beatTime);
				sound('dropbox', 0.8);
			}
		}
		else if (!b.beeGone)
		{
			var tau:Float = b.t - b.leaveT;
			var x:Float = b.leaveX - 1600 * tau;
			var y:Float = b.leaveY - 700 * tau - 1600 * Math.pow(Math.max(0, tau - b.passT), 2);
			bee.setPosition(x, y);
			if (stage.isJumping && touches(bee, 15 * PIXEL, 6 * PIXEL, 63 * PIXEL, 38 * PIXEL))
			{
				killBadnik(bee, x + 39 * PIXEL, y + 22 * PIXEL);
				b.beeGone = true;
			}
			else if (x < -2000 || y < -2200)
			{
				kill(bee);
				b.beeGone = true;
			}
		}

		if (b.state == Fall)
		{
			if (box.y + 77 * PIXEL >= b.surf)
			{
				b.state = Fire;
				box.y = b.surf - 77 * PIXEL;
				box.acceleration.y = 0;
				box.velocity.y = 0;
				box.velocity.x = stage.floorVelocity();
				moveBehindFloor(box);
				box.animation.play('explosion', true);
				sound('mini-hit', 0.8);
				play.camGame.shake(0.005, 0.15);
			}
		}
		else if (b.state == Fire)
		{
			if (box.animation.name == 'explosion' && box.animation.finished) box.animation.play('burned', true);
			if (b.detect && !stage.isJumping && !stage.invulnerable && touches(box, 85 * PIXEL, 50 * PIXEL, 140 * PIXEL, 77 * PIXEL))
			{
				b.detect = false;
				stage.hurtSonic();
			}
			if (box.x < -2400)
			{
				kill(box);
				b.state = Gone;
			}
		}

		if (b.state == Gone && b.beeGone) b.done = true;
	}

	function updateBird(b:Badnik, elapsed:Float)
	{
		var beatTime:Float = beat();
		var spr:FlxSprite = b.spr;
		b.t += elapsed;
		var s:Float = Math.max(0, b.t) / (beatTime * 3);
		var f:Int = spr.animation.curAnim != null ? spr.animation.curAnim.curFrame % 5 : 0;
		var tx:Float = stage.sonicCenterX() - 47 * PIXEL;
		if (s <= 1)
		{
			var ty:Float = stage.floorY + 15 - HOOK_BOTTOM[f] * PIXEL;
			spr.x = 1600 + (tx - 1600) * s;
			spr.y = b.y0 + (ty - b.y0) * (1 - Math.pow(1 - s, 2));
		}
		else
		{
			spr.x -= (1600 - tx) / (beatTime * 3) * elapsed;
			spr.y -= 700 * elapsed;
		}

		if (touches(spr, 24 * PIXEL, 20 * PIXEL, 64 * PIXEL, 66 * PIXEL))
		{
			if (stage.isJumping)
			{
				killBadnik(spr, spr.x + 44 * PIXEL, spr.y + 42 * PIXEL);
				b.done = true;
				return;
			}
			else if (b.detect && !stage.invulnerable)
			{
				b.detect = false;
				stage.hurtSonic();
			}
		}

		if (s > 1 && (spr.x < -1500 || spr.y < -2200))
		{
			kill(spr);
			b.done = true;
		}
	}

	function updateAnimal(b:Badnik, elapsed:Float)
	{
		var spr:FlxSprite = b.spr;
		b.t += elapsed;
		if (spr.y + 44 * PIXEL >= b.floor && spr.velocity.y > 0)
		{
			spr.y = b.floor - 44 * PIXEL;
			spr.velocity.y = 0;
			spr.acceleration.y = 0;
		}
		spr.visible = b.t < 2.4 || Math.floor(b.t / 0.08) % 2 == 0;
		if (b.t >= 3 || spr.x < -1500)
		{
			kill(spr);
			b.done = true;
		}
	}

	function updateRings()
	{
		var i:Int = rings.length;
		while (i-- > 0)
		{
			var ring:FlxSprite = rings[i];
			if (overlapsBox(ring))
			{
				stage.addRings(1);
				sound('Ringer', 0.3);
				ring.animation.play('sparkle', true);
				timed.push({spr: ring, t: 0.4});
				rings.splice(i, 1);
			}
			else if (ring.x < -1200 - ring.width)
			{
				kill(ring);
				rings.splice(i, 1);
			}
		}
	}

	function updateTimed(elapsed:Float)
	{
		var i:Int = timed.length;
		while (i-- > 0)
		{
			timed[i].t -= elapsed;
			if (timed[i].t <= 0)
			{
				kill(timed[i].spr);
				timed.splice(i, 1);
			}
		}
	}

	/**
	 * Red de seguridad con botplay (no es del mod): si un pincho, un badnik o el fuego va a tocar a Sonic en las
	 * proximas 0,12 s y no esta saltando, salta. Los saltos del mod (botJump) llegan antes casi siempre.
	 */
	function dangerAhead():Bool
	{
		var box = stage.hitbox;
		var reach:Float = stage.floorSpeed() * 0.12;
		inline function near(spr:FlxSprite, x0:Float, y0:Float, x1:Float, y1:Float):Bool
			return spr != null && box.x - reach < spr.x + x1 && box.x + box.width + reach > spr.x + x0 && box.y < spr.y + y1 && box.y + box.height > spr.y + y0;

		for (group in spikeGroups)
			if (group.detect)
				for (spike in group.spikes)
					if (near(spike, 0, 0, spike.width, spike.height)) return true;
		for (b in badniks)
		{
			switch (b.kind)
			{
				case Rush: if (b.launched && near(b.spr, 7 * PIXEL, 6 * PIXEL, 36 * PIXEL, 29 * PIXEL)) return true;
				case Bird: if (b.detect && near(b.spr, 24 * PIXEL, 20 * PIXEL, 64 * PIXEL, 66 * PIXEL)) return true;
				case Bee: if (b.state == Fire && b.detect && near(b.box, 85 * PIXEL, 50 * PIXEL, 140 * PIXEL, 77 * PIXEL)) return true;
				default:
			}
		}
		return false;
	}

	/** Al empezar el game over: todo quieto (freezeHazards del mod). */
	public function freeze()
	{
		inline function stop(spr:FlxSprite)
		{
			if (spr != null)
			{
				spr.velocity.set();
				spr.acceleration.set();
				spr.angularVelocity = 0;
			}
		}
		for (group in spikeGroups) for (spike in group.spikes) stop(spike);
		for (b in brokenSpikes) stop(b.spr);
		for (ring in rings) stop(ring);
		for (b in badniks)
		{
			stop(b.spr);
			stop(b.box);
		}
		hideLane();
	}
}

typedef SpikeGroup = {spikes:Array<FlxSprite>, detect:Bool};
typedef Timed = {spr:FlxSprite, t:Float};

enum BadnikKind
{
	Rush;
	Bee;
	Bird;
	Animal;
}

enum BeeState
{
	Carry;
	Fall;
	Fire;
	Gone;
}

class Badnik
{
	public var kind:BadnikKind;
	public var spr:FlxSprite;
	public var t:Float = 0;
	public var done:Bool = false;
	public var detect:Bool = true;
	// embestida
	public var launched:Bool = false;
	public var lane:Float = 0;
	// abeja y caja de fuego
	public var box:FlxSprite;
	public var state:BeeState = Carry;
	public var beeGone:Bool = false;
	public var warned:Bool = false;
	public var surf:Float = 0;
	public var hoverX:Float = 0;
	public var hoverY:Float = 0;
	public var drop:Float = 0;
	public var leaveX:Float = 0;
	public var leaveY:Float = 0;
	public var leaveT:Float = 0;
	public var passT:Float = 0;
	// pajaro
	public var y0:Float = 0;
	// animal
	public var floor:Float = 0;

	public function new(kind:BadnikKind, spr:FlxSprite)
	{
		this.kind = kind;
		this.spr = spr;
	}
}
