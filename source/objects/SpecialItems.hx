package objects;

import backend.Items;

/**
 * Los objetos especiales de W4 en adelante durante la cancion (23/12/2026, docs/specs/items.md): lo que llevan contado y lo que se ve de
 * ellos. PlayState crea uno si hay alguno en uso (`play.special`) y le pregunta en cada sitio. Los que curan o protegen la barra no hacen
 * nada donde la vida es propia (`play.itemHealRate` a 0), como los de antes.
 *  - Old Ring: los anillos guardados, en fila encima de la barra de vida.
 *  - Cold Lasagna: la reserva, en naranja, en la punta de la barra que se pierde primero.
 *  - Pet Rock, Catnip y Lemon: no hacen nada; se quedan a la izquierda, encima de la fila de carta y objetos, mirando, dando vueltas y esperando a que se
 *    les toque con el raton (el limon suena).
 * Los que hacen lo de una carta (Butcher's Knife, Ham Sandwich, Papyrus' Spaghetti, Ice Flower, Security Badge y Wind-up Key) no pasan por aqui: Items.LENDS.
 */
@:access(states.PlayState)
class SpecialItems extends FlxTypedGroup<FlxSprite>
{
	static inline final CORNER:Int = 3; // aumento de la piedra y del gato (16 px)

	var play:PlayState;
	/** Old Ring: los anillos que se tienen y las notas que lleva el siguiente. */
	var rings:Int = 0;
	var ringNotes:Int = 0;
	var ringIcons:Array<FlxSprite> = [];
	/** Dark Emerald: los que ya han dado su precision. */
	var emeralds:Int = 0;
	/** Real Like: los golpes gordos y los ataques mortales que ha parado; Cirno's 9 y Task Manager: lo gastado. */
	var likes:Int = 0;
	var kills:Int = 0;
	var badNotes:Int = 0;
	var tasks:Int = 0;
	var reserve:FlxSprite;
	var rock:FlxSprite;
	var rockY:Float;
	var cat:FlxSprite;
	var lemon:FlxSprite;
	/** Hay un Lemon que tocar: el raton no se esconde (states/stages/objects/PadCursor). */
	public static var needsMouse(default, null):Bool = false;
	var squeeze:Float = 0;

	static final IDS:Array<String> = [Items.OLD_RING, Items.TASK_MANAGER, Items.LASAGNA, Items.DARK_EMERALD, Items.GLOW_STICK, Items.REAL_LIKE, Items.CIRNO_9,
		Items.PET_ROCK, Items.LEEK, Items.CATNIP, Items.LEMON];

	/** Si hace falta uno en esta cancion. */
	public static function needed():Bool
		return Lambda.exists(IDS, id -> Items.count(id) > 0);

	public function new(play:PlayState)
	{
		super();
		this.play = play;
		if (Items.count(Items.LASAGNA) > 0)
		{
			play.healthExtra = Items.LASAGNA_EXTRA * Items.count(Items.LASAGNA);
			reserve = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			reserve.color = 0xFFFF9A2E;
			reserve.origin.set(0, 0);
			reserve.scrollFactor.set();
			reserve.visible = false;
			add(reserve);
		}
		if (Items.count(Items.OLD_RING) > 0)
			for (i in 0...Items.MAX_RINGS)
			{
				var icon:FlxSprite = UndertaleUI.item(0, 0, Items.OLD_RING, 2);
				ringIcons.push(icon);
				add(icon);
			}
		// uno encima del otro: a su derecha ya caen las flechas del rival con el scroll hacia abajo
		var y:Float = FlxG.height - 92;
		if (Items.count(Items.PET_ROCK) > 0)
		{
			rock = UndertaleUI.item(0, 0, Items.PET_ROCK, CORNER);
			rockY = y - rock.height;
			rock.setPosition(20, rockY);
			add(rock);
			y -= rock.height + 10;
		}
		if (Items.count(Items.CATNIP) > 0)
		{
			cat = UndertaleUI.picture(0, 0, 'items/catnip_cat', CORNER);
			cat.setPosition(20, y - cat.height);
			add(cat);
			y -= cat.height + 10;
		}
		if (Items.count(Items.LEMON) > 0)
		{
			lemon = UndertaleUI.item(0, 0, Items.LEMON, CORNER);
			lemon.setPosition(20, y - lemon.height);
			add(lemon);
			FlxG.mouse.visible = needsMouse = true; // para poder tocarlo
		}
	}

	override function destroy()
	{
		needsMouse = false;
		if (lemon != null) FlxG.mouse.visible = false;
		super.destroy();
	}

	inline function onBar():Bool
		return play.itemHealRate > 0;

	// ------------------------------------------------------------------ lo que pregunta PlayState
	/** Cuanto mas cura esta nota: Glow Stick y Leek. */
	public function healMultiplier(note:Note):Float
	{
		var mult:Float = 1 + Items.GLOW_GAIN * Items.count(Items.GLOW_STICK) * Math.min(1, play.combo / Items.GLOW_COMBO);
		if (note.isSustainNote || note.sustainLength > 0) mult *= Math.pow(Items.LEEK_HEAL, Items.count(Items.LEEK));
		return mult;
	}

	/** Lo que suman a la precision (0 a 1): las esmeraldas que han llegado a su combo y las notas malas que ha contado Cirno. */
	public function accuracy():Float
		return Items.EMERALD_ACCURACY * emeralds + Items.CIRNO_ACCURACY * badNotes;

	/** Una nota (no un trozo de larga) bien tocada. */
	public function noteHit(note:Note)
	{
		if (Items.count(Items.OLD_RING) > 0 && onBar() && rings < Items.MAX_RINGS && ++ringNotes >= Items.RING_NOTES)
		{
			ringNotes = 0;
			rings++;
			FlxG.sound.play(Paths.sound('mech/ring'), 0.6);
			if (play.cardHud != null) play.cardHud.pingItem(Items.OLD_RING);
		}
		if (emeralds < Items.count(Items.DARK_EMERALD) && play.combo >= Items.EMERALD_COMBO)
		{
			emeralds++;
			FlxG.sound.play(Paths.sound('danmaku/spell'));
			if (ClientPrefs.data.flashing) play.camOther.flash(0x605030A0, 0.5);
			if (play.cardHud != null) play.cardHud.useItem(Items.DARK_EMERALD);
			play.RecalculateRating();
		}
		// la piedra mira hacia donde cantas
		if (rock != null && (note.noteData == 0 || note.noteData == 3)) rock.flipX = note.noteData == 0;
	}

	/** Un fallo va a quitar vida: con un anillo, se lo come el. */
	public function takeMiss():Bool
	{
		if (rings < 1 || !onBar()) return false;
		rings--;
		FlxG.sound.play(Paths.sound('s3k/ring_loss'), 0.5);
		if (play.cardHud != null) play.cardHud.pingItem(Items.OLD_RING);
		return true;
	}

	/** La vida va a bajar de `from` a `to`: true si el Real Like lo para (el primer golpe de mas del 20 % y, aparte, el primero que mata de una vez). */
	public function protects(from:Float, to:Float):Bool
	{
		if (!onBar() || to >= play.maxHealth) return false; // volver al tope de la barra no es perder vida
		if ((play.killing || from - to >= 1.999) && stopsKill()) return true;
		if (from - to <= Items.LIKE_HIT || likes >= Items.count(Items.REAL_LIKE)) return false;
		likes++;
		liked();
		return true;
	}

	/** Real Like: el primer ataque que mata de un golpe no hace nada (el usuario, 29/12/2026). Va aparte del primer golpe gordo, y vale tambien sin barra. */
	public function stopsKill():Bool
	{
		if (kills >= Items.count(Items.REAL_LIKE)) return false;
		kills++;
		liked();
		return true;
	}

	function liked()
	{
		FlxG.sound.play(Paths.sound('touhou/extend'), 0.7);
		play.hitStopped();
		if (play.cardHud == null) return;
		var all:Int = Items.count(Items.REAL_LIKE);
		if (likes >= all && kills >= all) play.cardHud.useItem(Items.REAL_LIKE);
		else play.cardHud.pingItem(Items.REAL_LIKE);
	}

	/** Cirno's 9: las primeras notas malas que se tocan no hacen nada, y cada una sube un poco la precision. */
	public function badNote():Bool
	{
		var all:Int = Items.CIRNO_NOTES * Items.count(Items.CIRNO_9);
		if (badNotes >= all) return false;
		badNotes++;
		if (play.cardHud != null)
		{
			if (badNotes >= all) play.cardHud.useItem(Items.CIRNO_9);
			else play.cardHud.pingItem(Items.CIRNO_9);
		}
		play.RecalculateRating();
		return true;
	}

	/** Task Manager: los primeros ataques de ESPACIO se esquivan solos. */
	public function endTask():Bool
	{
		var all:Int = Items.TASKS * Items.count(Items.TASK_MANAGER);
		if (tasks >= all) return false;
		tasks++;
		FlxG.sound.play(Paths.sound('cards/equip'), 0.7);
		if (play.cardHud != null)
		{
			if (tasks >= all) play.cardHud.useItem(Items.TASK_MANAGER);
			else play.cardHud.pingItem(Items.TASK_MANAGER);
		}
		return true;
	}


	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (lemon != null) updateLemon(elapsed);
		place();
	}

	/** Lemon: al tocarlo con el raton se aplasta y suena como la nariz de Freddy. */
	function updateLemon(elapsed:Float)
	{
		var touched:Bool = FlxG.mouse.justPressed && FlxG.mouse.overlaps(lemon, camera);
		#if debug if (Sys.args().contains('-lemon-boop') && FlxG.game.ticks % 1500 < elapsed * 1000) touched = true; #end // para las capturas
		if (touched)
		{
			squeeze = 1;
			FlxG.sound.play(Paths.sound('ourple/bBoop'));
		}
		squeeze = Math.max(0, squeeze - elapsed * 5);
		lemon.scale.set(CORNER * (1 + squeeze * 0.3), CORNER * (1 - squeeze * 0.35));
	}

	/** Lo que se ve: la reserva y los anillos siguen a la barra; la piedra parpadea y el gato gira con el pulso. */
	function place()
	{
		var bar = play.healthBar;
		if (reserve != null)
		{
			var over:Float = Math.max(0, play.health - 2);
			reserve.visible = bar.visible && bar.alpha > 0 && over > 0.004;
			reserve.alpha = bar.alpha;
			reserve.setPosition(bar.leftToRight ? bar.x + bar.barOffset.x + bar.barWidth - bar.barWidth * over / 2 : bar.x + bar.barOffset.x, bar.y + bar.barOffset.y);
			reserve.scale.set(Math.max(1, bar.barWidth * over / 2), bar.barHeight);
		}
		for (i => icon in ringIcons)
		{
			// se funde al ganarlo y al gastarlo
			icon.alpha = SoftShow.step(icon.alpha, i < rings, FlxG.elapsed, 0.15);
			icon.visible = icon.alpha > 0;
			icon.setPosition(bar.x + bar.width - (i + 1) * (icon.width + 4), bar.y + (ClientPrefs.data.downScroll ? bar.height + 34 : -icon.height - 34));
		}
		var beat:Float = Conductor.songPosition / Conductor.crochet;
		if (rock != null)
		{
			// cada ocho pulsos, un parpadeo: se aplasta un momento
			var phase:Float = beat - Math.floor(beat / 8) * 8;
			var squash:Float = play.itemsWorking() && phase < 0.25 ? 0.88 : 1;
			rock.scale.y = CORNER * squash;
			rock.y = rockY + rock.height * (1 - squash) / 2;
		}
		if (cat != null) cat.angle = play.itemsWorking() ? (beat * 90) % 360 : 0;
	}
}
