package objects;

import backend.Items;

/**
 * Los objetos especiales de W4 en adelante durante la cancion (23/12/2026, docs/specs/items.md): lo que llevan contado y lo que se ve de
 * ellos. PlayState crea uno si hay alguno en uso (`play.special`) y le pregunta en cada sitio. Los que curan o protegen la barra no hacen
 * nada donde la vida es propia (`play.itemHealRate` a 0), como los de antes.
 *  - Old Ring: los anillos guardados, en fila encima de la barra de vida.
 *  - Cold Lasagna: la reserva, en naranja, en la punta de la barra que se pierde primero.
 *  - Pet Rock y Catnip: no hacen nada; se quedan a la izquierda, encima de la fila de carta y objetos, mirando y dando vueltas.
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
	/** Dark Emerald: los que ya han saltado y lo que le queda al que esta en marcha. */
	var emeralds:Int = 0;
	var emeraldTime:Float = 0;
	/** Security Badge: ya ha avisado de que empieza. */
	var badgeOn:Bool = false;
	/** Real Like, Cirno's 9 y Task Manager: lo gastado. */
	var likes:Int = 0;
	var badNotes:Int = 0;
	var tasks:Int = 0;
	/** Papyrus' Spaghetti: lo que falta para que el rival deje de cantar. */
	var rivalTime:Float = 0;
	var reserve:FlxSprite;
	var rock:FlxSprite;
	var rockY:Float;
	var cat:FlxSprite;

	static final IDS:Array<String> = [Items.SANDWICH, Items.OLD_RING, Items.TASK_MANAGER, Items.LASAGNA, Items.DARK_EMERALD, Items.BADGE,
		Items.GLOW_STICK, Items.REAL_LIKE, Items.SPAGHETTI, Items.CIRNO_9, Items.PET_ROCK, Items.LEEK, Items.CATNIP];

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
		}
	}

	inline function onBar():Bool
		return play.itemHealRate > 0;

	// ------------------------------------------------------------------ lo que pregunta PlayState
	/** Cuanto mas cura esta nota: Dark Emerald, Glow Stick y Leek. */
	public function healMultiplier(note:Note):Float
	{
		var mult:Float = emeraldTime > 0 ? 2 : 1;
		mult *= 1 + Items.GLOW_GAIN * Items.count(Items.GLOW_STICK) * Math.min(1, play.combo / Items.GLOW_COMBO);
		if (note.isSustainNote || note.sustainLength > 0) mult *= Math.pow(Items.LEEK_HEAL, Items.count(Items.LEEK));
		return mult;
	}

	/** Una nota (no un trozo de larga) bien tocada. */
	public function noteHit(note:Note)
	{
		if (Items.count(Items.OLD_RING) > 0 && onBar() && rings < Items.MAX_RINGS && ++ringNotes >= Items.RING_NOTES)
		{
			ringNotes = 0;
			rings++;
			FlxG.sound.play(Paths.sound('danmaku/item'), 0.6);
			if (play.cardHud != null) play.cardHud.pingItem(Items.OLD_RING);
		}
		if (emeralds < Items.count(Items.DARK_EMERALD) && onBar() && play.combo >= Items.EMERALD_COMBO)
		{
			emeralds++;
			emeraldTime = Items.EMERALD_SECONDS;
			FlxG.sound.play(Paths.sound('danmaku/spell'));
			if (ClientPrefs.data.flashing) play.camOther.flash(0x605030A0, 0.5);
			if (play.cardHud != null) play.cardHud.flickerItem(Items.DARK_EMERALD, Items.EMERALD_SECONDS);
		}
		// la piedra mira hacia donde cantas
		if (rock != null && (note.noteData == 0 || note.noteData == 3)) rock.flipX = note.noteData == 0;
	}

	/** Un fallo va a quitar vida: con un anillo, se lo come el. */
	public function takeMiss():Bool
	{
		if (rings < 1 || !onBar()) return false;
		rings--;
		FlxG.sound.play(Paths.sound('danmaku/damage'), 0.5);
		if (play.cardHud != null) play.cardHud.pingItem(Items.OLD_RING);
		return true;
	}

	/** La vida va a bajar de `from` a `to`: true si un objeto lo para (Dark Emerald, Security Badge, Real Like). */
	public function protects(from:Float, to:Float):Bool
	{
		if (!onBar() || to >= play.maxHealth) return false; // volver al tope de la barra no es perder vida
		if (emeraldTime > 0) return true;
		if (Items.count(Items.BADGE) > 0 && play.songLength > 0 && play.songLength - Conductor.songPosition <= Items.BADGE_SECONDS * 1000) return true;
		if (likes < Items.count(Items.REAL_LIKE) && from - to > Items.LIKE_HIT)
		{
			likes++;
			FlxG.sound.play(Paths.sound('touhou/extend'), 0.7);
			if (play.cardHud != null) play.cardHud.useItem(Items.REAL_LIKE);
			return true;
		}
		return false;
	}

	/** Cirno's 9: las primeras notas malas que se tocan no hacen nada. */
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

	/** Una nota del rival: canta mientras dura (Papyrus' Spaghetti). */
	public function rivalNote(note:Note)
		rivalTime = Math.max(rivalTime, 0.45 + (note.isSustainNote ? 0 : note.sustainLength / 1000));

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (play.itemsWorking())
		{
			if (emeraldTime > 0) emeraldTime -= elapsed;
			var heal:Float = 0;
			if (play.health < 1) heal += Items.SANDWICH_HEAL * Items.count(Items.SANDWICH);
			if (rivalTime > 0)
			{
				rivalTime -= elapsed;
				heal += Items.SPAGHETTI_HEAL * Items.count(Items.SPAGHETTI);
			}
			heal *= play.itemHealRate / Items.CEREAL_HEAL; // donde el cereal cura menos (Godspeed), estos tambien
			if (heal > 0 && onBar() && play.health < 2) play.health = Math.min(2, play.health + heal * elapsed);
			if (!badgeOn && Items.count(Items.BADGE) > 0 && onBar() && play.songLength > 0
				&& play.songLength - Conductor.songPosition <= Items.BADGE_SECONDS * 1000)
			{
				badgeOn = true;
				FlxG.sound.play(Paths.sound('danmaku/spell'), 0.8);
				if (play.cardHud != null) play.cardHud.flickerItem(Items.BADGE, Items.BADGE_SECONDS);
			}
		}
		place();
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
			icon.visible = i < rings;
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
