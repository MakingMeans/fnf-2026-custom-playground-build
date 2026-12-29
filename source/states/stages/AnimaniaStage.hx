package states.stages;

import backend.Curses;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;

/**
 * Lo comun de Dad Battle y Winter Horrorland de ANIMANIA! v0.6 (KerSive; portadas el 27/12/2026 con tools/ports/animania.py).
 * El mod es un Funkin' de V-Slice propio: esto es lo que su AnimaniaModule pone en las dos canciones y sus eventos propios.
 *  - HUD de AmTake: barra de vida curva, iconos animados (ganando, normal, perdiendo, a punto de morir), marcador de
 *    carteles abajo a la derecha (tiembla mas cuanto mas puntos), "FC" abajo a la izquierda y las calificaciones sobre un
 *    borron de color segun el combo (en el escenario, no en el HUD). La barra del tiempo toma el color del borron.
 *  - La camara se corre un poco hacia la flecha que canta quien tiene el foco, y el rival quita vida (6 de cada 10 notas).
 *  - Eventos: CinematicBars (barras por debajo del HUD; alturas en px de pantalla y tiempos en segundos), AngleCamera (en
 *    pasos), AddCameraZoom, ScreenShake y "Blank chroma" (aberracion cromatica). "Blank dodge/attack": la de Winter.
 * Los campos, sin valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class AnimaniaStage extends VSliceStage
{
	static inline final DIR:String = 'animania/';
	static final NUMBERS:Array<String> = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
	static final BLOT_COLORS:Array<FlxColor> = [0xFF6666FF, 0xFFFF66CC, 0xFFFFCC99, 0xFF66FF99, 0xFF66FF99];
	static final BLOT_AT:Array<Int> = [50, 100, 200, 300];
	/** Animaciones de los iconos del mod, con su nombre en el atlas. */
	static final ICON_ANIMS:Array<String> = [
		'win', 'win-to-basic', 'basic-to-win', 'basic', 'basic-to-lose', 'lose', 'lose-to-predeath', 'predeath', 'predeath-to-lose', 'lose-to-basic'
	];

	var iconBf:FlxSprite;
	var iconDad:FlxSprite;
	/** El icono que ahora mismo no esta en la barra (el de la mira de Winter Horrorland): no se recoloca. */
	var heldIcon:FlxSprite;
	/** Golpe de los iconos: 1 quieto, 1.2 en el pulso. */
	var bumpBf:Float;
	var bumpDad:Float;
	var healthLerp:Float;

	var scoreLabel:FlxSprite;
	var digits:Array<FlxSprite>;
	var digitScale:Array<Float>;
	var digitBase:Array<FlxPoint>;
	var labelBase:FlxPoint;
	var shownScore:Int;

	var fc:AnimaniaFC;
	var popups:FlxTypedGroup<FlxSprite>;
	var ratingFrames:flixel.graphics.frames.FlxAtlasFrames;
	var blotOther:Bool;
	var comboCount:Int;
	/** El ultimo paso ya recorrido (`stepHit`). */
	var lastStep:Int;
	var noteCombo:Int;
	var noteScore:Float;

	/** 0 BF, 1 el rival: a quien mira la camara (FocusCamera). */
	var focusOf:Int;
	var nudge:FlxPoint;
	/** El vaiven de cada escenario, como el empujon: solo se ve (se pone antes de dibujar y se quita despues). */
	var drift:FlxPoint;
	var applied:FlxPoint;

	var camBars:FlxCamera;
	var barTop:FlxSprite;
	var barBottom:FlxSprite;
	var barUp:Float;
	var barDown:Float;
	var barTweens:Array<FlxTween>;

	var angleTween:FlxTween;

	var chroma:ErrorHandledRuntimeShader;
	var chromaStrength:Float;
	var chromaTween:FlxTween;

	var covers:Array<FlxSprite>;
	var coverUntil:Array<Float>;
	var holdsKey:String;
	var iconKeys:Array<String>;

	override function create()
	{
		super.create();
		play.skipCountdown = true; // las dos entran sin cuenta atras (sus scripts)
		bumpBf = bumpDad = 1;
		healthLerp = 1;
		shownScore = -1;
		blotOther = false;
		comboCount = 0;
		lastStep = 0;
		noteCombo = 0;
		noteScore = 0;
		focusOf = 0;
		nudge = FlxPoint.get();
		drift = FlxPoint.get();
		applied = FlxPoint.get();
		barUp = barDown = 0;
		barTweens = [null, null];
		chromaStrength = 0;
		covers = [];
		coverUntil = [0, 0, 0, 0];
		holdsKey = DIR + 'notes/amtake-holds';
		iconKeys = ['bf', 'dad'];
		ratingFrames = Paths.getSparrowAtlas(DIR + 'hud/ratings');
	}

	/** La altura (zIndex) a la que salen los carteles de calificacion en el escenario del mod. */
	function popupZ():Float
		return 20;

	/**
	 * Un simbolo de un atlas de Animate por su nombre exacto. `addBySymbol` de flxanimate busca por como empieza, y con
	 * "city far" puede coger "city far parts".
	 */
	public static function exactAnim(spr:FlxAnimate, name:String, symbol:String, loop:Bool)
	{
		var found = spr.anim.symbolDictionary.get(symbol);
		if (found == null) spr.anim.addBySymbol(name, symbol, 24, loop);
		else spr.anim.addBySymbolIndices(name, symbol, [for (i in 0...found.length) i], 24, loop);
	}

	/** La vida por nota de V-Slice (`Constants`): un acierto cura el 1,5 % de la barra, las largas el 6 % por segundo y un fallo
		quita el 4 %. Con la de Psych, lo que quitan solas las dos canciones no deja margen. */
	function modHealth()
	{
		play.sustainsHeal = true;
		for (note in play.unspawnNotes)
		{
			if (note == null || !note.mustPress || note.hitCausesMiss) continue;
			note.hitHealth = note.isSustainNote ? 0.12 * Conductor.stepCrochet / 1000 : 0.03;
			note.missHealth = 0.08;
		}
	}

	override function createPost()
	{
		popups = new FlxTypedGroup<FlxSprite>();
		add(popups);
		propZ.set(popups, popupZ());
		super.createPost();
		modHealth();
		// El mod reinicia el reposo de BF y de su padre cada pulso (danceEvery 1); cada dos, BF llega a los fotogramas
		// del reposo con la boca abierta y parece roto. El monstruo si va cada dos (danceEvery 2).
		for (group in [boyfriendGroup, dadGroup])
			for (member in group.members)
			{
				var char:objects.Character = Std.downcast(member, objects.Character);
				if (char != null && char.curCharacter != 'amtake-monster') char.danceEveryNumBeats = 1;
			}
		FlxG.signals.preDraw.add(pushOffset);
		FlxG.signals.postDraw.add(popOffset);

		camBars = new FlxCamera();
		camBars.bgColor = 0;
		insertCamera(camBars, camGame);
		barTop = makeBar();
		barBottom = makeBar();
		placeBars();

		if (ClientPrefs.data.shaders)
		{
			chroma = play.createRuntimeShader('animania-chromatic');
			if (chroma != null)
			{
				chroma.setFloat('strength', chromaStrength);
				addFilter(chroma);
			}
		}
		buildHud();
		buildSongLine();
	}

	/** La barra de tiempo del mod: una linea pegada arriba, de lado a lado y sin numeros, blanca al 40 %, que coge el color de cada borron.
	 *  No va con el resto del HUD (en su video se ve antes de que entre y despues de que se vaya). */
	var songLine:FlxSprite;
	static inline final LINE_ALPHA:Float = 0.4;

	function buildSongLine()
	{
		play.timeBar.visible = play.timeTxt.visible = false;
		if (ClientPrefs.data.timeBarType == 'Disabled') return;
		songLine = new FlxSprite().makeGraphic(1, 7, FlxColor.WHITE);
		songLine.origin.set();
		songLine.scale.x = 0;
		songLine.alpha = LINE_ALPHA;
		songLine.scrollFactor.set();
		songLine.cameras = [camOther];
		add(songLine);
	}

	function fadeSongLine(on:Bool)
	{
		if (songLine == null) return;
		FlxTween.cancelTweensOf(songLine, ['alpha']);
		FlxTween.tween(songLine, {alpha: on ? LINE_ALPHA : 0}, 1, {ease: on ? FlxEase.sineOut : FlxEase.sineIn});
	}

	function addFilter(shader:ErrorHandledRuntimeShader)
	{
		var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters : [];
		filters.push(new ShaderFilter(shader));
		camGame.filters = filters;
	}

	function makeBar():FlxSprite
	{
		var bar = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bar.setGraphicSize(FlxG.width, FlxG.height);
		bar.updateHitbox();
		bar.cameras = [camBars];
		bar.scrollFactor.set();
		add(bar);
		return bar;
	}

	function placeBars()
	{
		barTop.y = barUp - FlxG.height;
		barBottom.y = FlxG.height - barDown;
	}

	// ------------------------------------------------------------------ HUD
	inline function hudShown():Bool
		return !Curses.hudHidden() && !ClientPrefs.data.hideHud;

	function buildHud()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var seen:Bool = hudShown();

		var bar = play.healthBar;
		bar.bg.loadGraphic(Paths.image(DIR + 'hud/healthbar'));
		bar.leftBar.loadGraphic(Paths.image(DIR + 'hud/healthfill'));
		bar.rightBar.loadGraphic(Paths.image(DIR + 'hud/healthfill'));
		bar.barOffset.set(24, 0);
		bar.barWidth = 728;
		bar.barHeight = 51;
		bar.x = (FlxG.width - bar.bg.width) / 2;
		bar.y = FlxG.height * (down ? 0.05 : 0.9);
		bar.bg.flipY = bar.leftBar.flipY = bar.rightBar.flipY = down;
		bar.setColors(0xFFFF0000, 0xFF66FF33); // los rojo y verde de la base: las dos son canciones del juego base
		bar.updateBar();

		play.iconP1.visible = play.iconP2.visible = false;
		play.updateIconsPosition = function() {};
		play.updateIconsScale = function(elapsed:Float) {};
		play.iconsAnimations = false;
		play.scoreTxt.visible = false;
		play.showRating = false;
		play.showCombo = false;
		play.showComboNum = false;

		iconDad = makeIcon(iconKeys[1]);
		iconBf = makeIcon(iconKeys[0]); // su dibujo ya mira a la izquierda: sin voltear
		for (icon in [iconDad, iconBf])
		{
			icon.visible = seen;
			icon.alpha = ClientPrefs.data.healthBarAlpha;
			play.uiGroup.add(icon);
		}

		fc = new AnimaniaFC(20, 0);
		fc.frames = ratingFrames;
		fc.animation.addByPrefix('y', 'full combo', 1, false);
		fc.animation.play('y');
		fc.updateHitbox();
		fc.y = down ? 20 : FlxG.height - fc.height;
		fc.alpha = 0.0001;
		fc.visible = seen;
		fc.antialiasing = ClientPrefs.data.antialiasing;
		play.uiGroup.add(fc);

		var prefix:String = down ? 'downscroll ' : '';
		scoreLabel = new FlxSprite();
		scoreLabel.frames = ratingFrames;
		scoreLabel.animation.addByPrefix('y', prefix + 'score', 1, false);
		scoreLabel.animation.play('y');
		scoreLabel.scale.set(0.55, 0.55);
		scoreLabel.updateHitbox();
		scoreLabel.setPosition(FlxG.width - scoreLabel.width - 5, down ? 64 : FlxG.height - scoreLabel.height - 62);
		scoreLabel.angle = down ? -3.25 : 0;
		scoreLabel.antialiasing = ClientPrefs.data.antialiasing;
		scoreLabel.visible = seen;
		play.uiGroup.add(scoreLabel);
		labelBase = FlxPoint.get(scoreLabel.offset.x, scoreLabel.offset.y);

		digits = [];
		digitScale = [];
		digitBase = [];
		var scale:Float = 0.75;
		var right:Float = FlxG.width - 5;
		for (i in 0...9)
		{
			var d = new FlxSprite();
			d.frames = ratingFrames;
			for (name in NUMBERS) d.animation.addByPrefix(name, prefix + name, 1, false);
			d.animation.play('zero');
			d.scale.set(scale, scale);
			d.updateHitbox();
			d.setPosition(right - d.width, down ? 5 : FlxG.height - d.height - 5);
			d.angle = down ? -3 : 0;
			d.antialiasing = ClientPrefs.data.antialiasing;
			d.visible = seen && i == 0;
			right = d.x + 10;
			digits.push(d);
			digitScale.push(scale);
			digitBase.push(FlxPoint.get(d.offset.x, d.offset.y));
			scale *= 0.8825;
		}
		// el de las unidades, delante de los demas
		var i:Int = digits.length;
		while (i-- > 0) play.uiGroup.add(digits[i]);

		for (strum in 0...4)
		{
			var cover = new FlxSprite();
			cover.frames = Paths.getSparrowAtlas(holdsKey);
			var color:String = Note.colArray[strum];
			cover.animation.addByPrefix('loop', 'hold splash $color ', 24, true);
			cover.animation.addByPrefix('end', 'note splash $color end ', 24, false);
			cover.animation.play('loop');
			cover.scale.set(0.7, 0.7);
			cover.updateHitbox();
			cover.antialiasing = ClientPrefs.data.antialiasing;
			cover.cameras = [camHUD];
			cover.visible = false;
			add(cover);
			covers.push(cover);
		}
		moveIcons(0);
	}

	function makeIcon(key:String):FlxSprite
	{
		var icon = new FlxSprite();
		icon.frames = Paths.getSparrowAtlas(DIR + 'icons/' + key);
		for (name in ICON_ANIMS) icon.animation.addByPrefix(name, name + '0', 24, name.indexOf('-to-') < 0);
		icon.animation.play('basic');
		icon.antialiasing = ClientPrefs.data.antialiasing;
		return icon;
	}

	/** La maquina de estados de los iconos del mod (AnimaniaStuff.makeAmTakeAnimatedIcon). */
	function iconState(icon:FlxSprite, health:Float, death:Float, losing:Float)
	{
		var win:Float = 1.6;
		var now:String = icon.animation.name;
		var done:Bool = icon.animation.finished;
		var next:String = switch (now)
		{
			case 'win': health < win ? 'win-to-basic' : 'win';
			case 'basic': health > win ? 'basic-to-win' : (health < losing ? 'basic-to-lose' : 'basic');
			case 'lose': health < death ? 'lose-to-predeath' : (health > losing ? 'lose-to-basic' : 'lose');
			case 'predeath': health > losing ? 'basic' : (health > death ? 'predeath-to-lose' : 'predeath');
			case 'basic-to-win': done ? 'win' : now;
			case 'win-to-basic' | 'lose-to-basic': done ? 'basic' : now;
			case 'basic-to-lose' | 'predeath-to-lose': done ? 'lose' : now;
			case 'lose-to-predeath': done ? 'predeath' : now;
			default: 'basic';
		}
		if (next != now) icon.animation.play(next);
	}

	/** Cada cuantos pulsos da el golpe el icono del rival (0 = ninguno). */
	function dadBopEvery():Int
		return 1;

	function placeIcon(icon:FlxSprite, size:Float, offX:Float, offY:Float, player:Bool)
	{
		var side:Float = Math.max(icon.frameWidth, icon.frameHeight);
		var scale:Float = side <= 0 ? 1 : size / side;
		icon.scale.set(scale, scale);
		icon.updateHitbox();
		var bar = play.healthBar;
		var center:Float = bar.barCenter;
		var middle:Float = bar.bg.y + bar.bg.height / 2;
		var wobble:Float = Math.cos((play.health - 1) * 2) * 15;
		icon.x = (player ? center - 26 : center - (icon.width - 26)) - offX;
		icon.y = middle - icon.height / 2 + (ClientPrefs.data.downScroll ? 20 - wobble : -10 + wobble) - offY;
	}

	function moveIcons(elapsed:Float)
	{
		if (iconBf == null) return;
		healthLerp = FlxMath.lerp(play.health, healthLerp, Math.exp(-elapsed * 9));
		var keep:Float = Math.pow(0.01, elapsed / 0.512);
		bumpBf = 1 + (bumpBf - 1) * keep;
		bumpDad = 1 + (bumpDad - 1) * keep;
		iconState(iconBf, play.health, 0.25, 0.5);
		dadIconState(2 - play.health);
		if (iconBf != heldIcon)
		{
			placeIcon(iconBf, 125 * bumpBf, bfIconOffset(0), bfIconOffset(1), true);
			iconBf.angle = healthLerp < 0.25 ? 50 * (0.25 - healthLerp) : 0;
		}
		if (iconDad != heldIcon)
		{
			placeIcon(iconDad, 125 * dadIconScale() * bumpDad, dadIconOffset(0), dadIconOffset(1), false);
			iconDad.angle = healthLerp > 1.75 ? -30 * (healthLerp - 1.75) : 0;
		}
	}

	function dadIconState(health:Float)
		iconState(iconDad, health, 0.25, 0.5);

	function dadIconScale():Float
		return 1;

	/** Sin desplazamientos: el mod los declara en sus personajes, pero V-Slice los pierde al reescalar el icono (medido en el video). */
	function dadIconOffset(axis:Int):Float
		return 0;

	function bfIconOffset(axis:Int):Float
		return 0;

	function updateScore()
	{
		var score:Int = Std.int(Math.max(0, play.songScore));
		if (score != shownScore)
		{
			shownScore = score;
			var text:String = Std.string(score);
			for (i in 0...digits.length)
			{
				var has:Bool = i < text.length;
				digits[i].visible = has && hudShown();
				digits[i].animation.play(NUMBERS[has ? Std.parseInt(text.charAt(text.length - 1 - i)) : 0]);
			}
		}
		// el tembleque, a partir de 10.000 puntos
		var t:Float = Math.min(1.5, Math.max(0, score - 10000) / 90000);
		if (t <= 0) return;
		var time:Float = Conductor.songPosition / 1000;
		var tilt:Float = ClientPrefs.data.downScroll ? -3 : 0;
		for (i in 0...digits.length)
		{
			var d = digits[i];
			if (!d.visible) continue;
			var phase:Float = i * 0.55;
			d.offset.set(digitBase[i].x + Math.cos(time * 2 + phase) * (0.12 + t * 0.55), digitBase[i].y + Math.sin(time * 2.6 + phase) * (0.25 + t * 1.2));
			var s:Float = digitScale[i] + Math.sin(time * 3.2 + phase) * (0.002 + t * 0.01);
			d.scale.set(s, s);
			d.angle = tilt + Math.sin(time * 1.8 + phase) * (0.2 + t * 0.8);
		}
		scoreLabel.offset.set(labelBase.x + Math.cos(time * 1.7) * (0.08 + t * 0.35), labelBase.y - Math.sin(time * 2) * (0.15 + t * 0.65));
		scoreLabel.angle = (ClientPrefs.data.downScroll ? -3.25 : 0) + Math.sin(time * 1.4) * (0.15 + t * 0.5);
	}

	// ------------------------------------------------------------------ carteles de calificacion
	/** Donde salen: el desplazamiento de cada escenario (stage.ratingsOffset del mod). */
	function ratingsAt():Array<Float>
	{
		var off:Array<Float> = vsData == null ? null : vsData.ratingsOffset;
		return off == null ? [0.0, 0.0] : off;
	}

	/**
	 * Una pieza del cartel. `sized`: el mod la mide antes de ponerle su animacion, o sea con el primer dibujo de la hoja ("bad0000"),
	 * y de ese tamano salen su sitio, su centro y el de las demas. Es lo que cuadra con su video (28/12/2026).
	 */
	function popupSprite(anim:String, scale:Float, sized:Bool = false):AnimaniaPopup
	{
		var spr = new AnimaniaPopup();
		spr.frames = ratingFrames;
		spr.animation.addByPrefix('a', anim, 24, false);
		if (!sized) spr.animation.play('a');
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		if (sized) spr.animation.play('a');
		spr.zoomFactor = 0.5;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function showRatingPopup(rating:String, combo:Int)
	{
		if (!hudShown()) return;
		for (old in popups.members)
		{
			if (old == null) continue;
			FlxTween.cancelTweensOf(old);
			old.destroy();
		}
		popups.clear();

		var failed:Bool = rating == 'fuck up';
		var at:Array<Float> = ratingsAt();
		blotOther = !blotOther;
		var blot = popupSprite(blotOther ? 'blot0' : 'blot 2', 0.6, true);
		blot.setPosition(FlxG.width * 0.474 + at[0] + ClientPrefs.data.comboOffset[0], camGame.height * 0.45 - 60 + at[1] - ClientPrefs.data.comboOffset[1]);
		blot.offset.x += 15;
		if (!blotOther) blot.offset.y += 15;
		blot.origin.set(blot.frameWidth * 0.4, blot.frameHeight * 0.4);
		var color:FlxColor = FlxColor.GRAY;
		if (!failed)
		{
			var p:Int = 0;
			for (i in 0...BLOT_AT.length - 1)
			{
				p = i;
				if (combo < BLOT_AT[i]) break;
			}
			var from:Float = BLOT_AT[p] - (p > 0 ? BLOT_AT[p - 1] : BLOT_AT[p]);
			// sin limite, como el mod: pasado el ultimo escalon sigue de largo y acaba en verde agua (0, 255, 153)
			color = FlxColor.interpolate(BLOT_COLORS[p], BLOT_COLORS[p + 1], (combo - from) / (BLOT_AT[p] - from));
		}
		blot.color = color;
		if (songLine != null) songLine.color = color;

		var word = popupSprite(rating, 0.55, true);
		word.setPosition(blot.x - 100, blot.y + 35);
		word.offset.set(rating == 'good' ? -10 : 0, rating == 'good' ? -10 : 0);
		var all:Array<FlxSprite> = [blot, word];

		if (combo >= 25)
		{
			var label = popupSprite('combo', 0.55 * word.frames.getByIndex(0).sourceSize.x / ratingFrames.getByName('combo0000').sourceSize.x);
			label.setPosition(word.x + word.width - label.width / 1.5, word.y + word.height);
			if (failed) label.color = FlxColor.GRAY;
			all.push(label);
		}
		var numbers:Array<FlxSprite> = [];
		if (combo >= 15)
		{
			var text:String = Std.string(combo);
			while (text.length < 3) text = '0' + text;
			var previous:FlxSprite = null;
			for (i in 0...text.length)
			{
				var num = popupSprite(NUMBERS[Std.parseInt(text.charAt(i))], 0.45 + i * 0.1);
				num.setPosition(blot.x + blot.width * 0.65, blot.y + blot.height * 1.25 - num.height / 2 * num.scale.y);
				if (previous != null)
				{
					num.x = previous.x + previous.frameWidth * 0.75 * previous.scale.x;
					num.y = previous.y + previous.height / 2 * previous.scale.y - num.height / 1.725 * num.scale.y;
				}
				num.angularVelocity = FlxG.random.int(-15, 15);
				if (failed) num.color = FlxColor.GRAY;
				previous = num;
				numbers.push(num);
			}
			for (num in numbers) all.push(num);
		}
		else
		{
			word.x += 50;
			word.y += 50 - blot.offset.y / 2;
		}

		var perfect:Bool = play.songMisses == 0 && play.ratingsData[0].hits >= play.songHits;
		var beat:Float = Conductor.crochet / 1000 / play.playbackRate;
		var hold:Float = beat * (failed ? 1.25 : 1);
		for (spr in all)
		{
			spr.acceleration.y = 650;
			spr.velocity.y -= FlxG.random.int(160, 175);
			spr.velocity.x -= FlxG.random.int(0, 10);
			spr.angle = FlxG.random.int(-5, 5);
			spr.angularVelocity += FlxG.random.int(-5, 5);
			if (perfect && !failed && spr != blot)
				FlxTween.color(spr, hold, FlxColor.interpolate(color, FlxColor.WHITE, 0.75), FlxColor.interpolate(color, FlxColor.WHITE, 0.25), {ease: FlxEase.sineOut});
			popups.add(spr);
			FlxTween.tween(spr, {alpha: 0, angle: spr.angle + FlxG.random.float(-16, 16)}, beat / 1.5, {ease: FlxEase.cubeOut, startDelay: hold});
		}
	}

	// ------------------------------------------------------------------ notas
	/** Si la nota no cuenta para el combo del mod (sus BANNED_NOTEKINDS). */
	function bannedNote(note:Note):Bool
		return note.noteType == 'solotime' || note.noteType == 'No Animation';

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (bannedNote(note)) return;
		if (focusOf == 0) bumpCamera(note.noteData);
		if (note.isSustainNote)
		{
			holdCover(note);
			return;
		}
		comboCount = play.combo;
		noteCombo++;
		noteScore += 350;
		if (fc != null && fc.status != 'Break')
		{
			if (fc.alpha < 0.1)
			{
				fc.scale.set(0.55, 0.55);
				fc.angle = -45;
				FlxTween.tween(fc.scale, {x: 0.8, y: 0.8}, 0.25);
				FlxTween.tween(fc, {angle: 0, alpha: 1}, 0.25);
			}
			fc.status = play.ratingsData[0].hits >= play.songHits ? 'PFC' : 'Normal';
		}
		if (note.rating != null && note.rating != 'unknown') showRatingPopup(note.rating, play.combo);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (!bannedNote(note)) breakCombo();
	}

	override function noteMissPress(direction:Int)
	{
		super.noteMissPress(direction);
		breakCombo();
	}

	function breakCombo()
	{
		noteCombo = 0;
		noteScore = 0;
		if (fc != null && fc.status != 'Break')
		{
			fc.status = 'Break';
			FlxTween.cancelTweensOf(fc);
			FlxTween.tween(fc, {x: fc.x - 150, angle: -95, alpha: 0}, 0.2, {onComplete: function(_) fc.visible = false});
		}
		if (comboCount > 1) showRatingPopup('fuck up', comboCount);
		comboCount = 0;
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (focusOf == 1 && !note.noAnimation) bumpCamera(note.noteData);
		if (note.noAnimation || bannedNote(note) || !FlxG.random.bool(60)) return;
		if (!note.isSustainNote) opponentSplash(note.noteData);
		if (play.health > 0.4) play.drainHealth(0.017);
	}

	/** La salpicadura de las flechas del rival (donde se vea su fila). */
	function opponentSplash(direction:Int) {}

	function bumpCamera(direction:Int)
	{
		var size:Float = 50 / Math.max(0.1, camGame.zoom) * (stageZoom / 2);
		nudge.set(direction == 0 ? -size : (direction == 3 ? size : 0), direction == 1 ? size : (direction == 2 ? -size : 0));
	}

	/** El destello que dejan las notas largas mientras se aguantan (las "hold covers" de V-Slice). */
	function holdCover(note:Note)
	{
		var i:Int = note.noteData % 4;
		var cover = covers[i];
		if (cover == null || Curses.hudHidden()) return;
		var last:Bool = note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end');
		if (last)
		{
			cover.animation.play('end', true);
			coverUntil[i] = Conductor.songPosition + 250;
		}
		else
		{
			if (!cover.visible || cover.animation.name != 'loop') cover.animation.play('loop', true);
			coverUntil[i] = Conductor.songPosition + Conductor.stepCrochet * 1.5;
		}
		cover.visible = true;
		placeCover(i);
	}

	function placeCover(i:Int)
	{
		var strum = play.playerStrums.members[i];
		var cover = covers[i];
		if (strum == null) return;
		cover.setPosition(strum.x + strum.width / 2 - cover.width / 2, strum.y + strum.height / 2 - cover.height / 2 + (strum.downScroll ? -12 : 12));
		cover.alpha = strum.alpha;
	}

	// ------------------------------------------------------------------ eventos
	/** Un "FocusCamera" con `stagePoint` mira a ese punto del escenario (`cameraPoints`) y no al personaje. */
	override function focusCamera(v:Dynamic, instant:Bool)
	{
		var points:Array<Dynamic> = vsData == null ? null : vsData.cameraPoints;
		if (points != null) for (point in points)
		{
			if (point.name != v.stagePoint) continue;
			focusOn(-1, point.x + VSliceStage.num(v.x, 0), point.y + VSliceStage.num(v.y, 0), v.ease, v.easeDir, VSliceStage.num(v.duration, 4));
			return;
		}
		super.focusCamera(v, instant);
	}

	/**
	 * Coloca un atlas de Animate como el mod: su posicion es la esquina del dibujo entero, no el origen del simbolo.
	 * `left` y `top`, los bordes del dibujo (la union de todos sus fotogramas).
	 */
	static function fromCorner(spr:FlxAnimate, left:Float, top:Float):FlxAnimate
	{
		spr.x -= left;
		spr.y -= top;
		return spr;
	}

	override function focusOn(which:Int, x:Float, y:Float, ease:String, easeDir:String, duration:Float)
	{
		super.focusOn(which, x, y, ease, easeDir, duration);
		if (which < 0 || which == focusOf) return;
		if (focusOf == 0) comboBonus();
		focusOf = which;
	}

	/** El extra de puntos del mod cuando la camara deja a BF con una racha. */
	function comboBonus()
	{
		if (noteCombo > 7 && !play.cpuControlled)
			play.songScore += Math.round(noteCombo * (noteScore / 150) - noteScore / 150);
		noteCombo = 0;
		noteScore = 0;
	}

	/** El punto de camara del mod: el `stageCamera` de cada personaje es donde mira, en el mundo. */
	override function charFocus(which:Int, out:FlxPoint):Bool
	{
		var camera:Dynamic = vsData == null ? null : vsData.camera;
		// el de GF es suyo aunque no se la vea: Winter Horrorland la mira diez veces, y se iba al del rival
		var at:Array<Float> = camera == null ? null : (which == 0 ? camera.bf : (which == 2 && camera.gf != null ? camera.gf : camera.dad));
		if (at == null) return super.charFocus(which, out);
		out.set(at[0], at[1]);
		return true;
	}

	override function vsliceEvent(name:String, v:Dynamic, strumTime:Float)
	{
		switch (name)
		{
			case 'CinematicBars':
				tweenBar(0, VSliceStage.num(v.upY, 0), VSliceStage.num(v.upTime, 0), v.upEase, v.easeDirup);
				tweenBar(1, VSliceStage.num(v.downY, 0), VSliceStage.num(v.downTime, 0), v.downEase, v.easeDirdown);
			case 'AngleCamera':
				angleCamera(VSliceStage.num(v.angle, 0), VSliceStage.num(v.duration, 0), VSliceStage.num(v.delay, 0), v.ease, v.easeDir);
			case 'AddCameraZoom':
				if (ClientPrefs.data.camZooms)
				{
					bopMult += VSliceStage.num(v.gameZoom, 0);
					camHUD.zoom += VSliceStage.num(v.hudZoom, 0);
				}
			case 'ScreenShake':
				camGame.shake(VSliceStage.num(v.gameIntensity, 0), VSliceStage.num(v.gameTime, 0));
				camHUD.shake(VSliceStage.num(v.hudIntensity, 0), VSliceStage.num(v.hudTime, 0));
			case 'Blank':
				blank(v);
		}
	}

	function blank(v:Dynamic)
	{
		if (v.value1 != 'chroma') return;
		tweenChroma(VSliceStage.num(v.value2, 0), VSliceStage.num(v.value3, 0), v.value4);
	}

	function tweenChroma(target:Float, time:Float, ?ease:String)
	{
		if (chromaTween != null) chromaTween.cancel();
		if (time <= 0)
		{
			chromaStrength = target;
			return;
		}
		var f = VSliceStage.easeOf(ease == null || ease == '' ? 'linear' : ease, '');
		chromaTween = FlxTween.num(chromaStrength, target, time / play.playbackRate, {ease: f == null ? FlxEase.linear : f},
			function(s:Float) chromaStrength = s);
	}

	function tweenBar(which:Int, to:Float, time:Float, ease:String, dir:String)
	{
		if (barTop == null) return;
		if (barTweens[which] != null) barTweens[which].cancel();
		barTweens[which] = null;
		var set = function(value:Float)
		{
			if (which == 0) barUp = value;
			else barDown = value;
			placeBars();
		};
		if (time <= 0)
		{
			set(to);
			return;
		}
		var f = VSliceStage.easeOf(ease, dir);
		barTweens[which] = FlxTween.num(which == 0 ? barUp : barDown, to, time / play.playbackRate, {ease: f == null ? FlxEase.linear : f}, set);
	}

	function angleCamera(angle:Float, duration:Float, delay:Float, ease:String, dir:String)
	{
		if (angleTween != null) angleTween.cancel();
		angleTween = null;
		if (ease == 'INSTANT' || duration <= 0)
		{
			camGame.angle = angle;
			return;
		}
		var f = VSliceStage.easeOf(ease, dir);
		angleTween = FlxTween.tween(camGame, {angle: angle}, stepSeconds(duration),
			{ease: f == null ? FlxEase.linear : f, startDelay: stepSeconds(delay)});
	}

	// ------------------------------------------------------------------ bucle
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno, para no perder pulsos del guion. */
	override function stepHit()
	{
		super.stepHit();
		while (lastStep < curStep)
		{
			lastStep++;
			if (lastStep % 4 == 0) songBeat(Std.int(lastStep / 4));
		}
	}

	/** Lo que el mod hace en un pulso concreto. */
	function songBeat(beat:Int) {}

	override function beatHit()
	{
		super.beatHit();
		if (iconBf == null) return;
		bumpBf = 1.2;
		var every:Int = dadBopEvery();
		if (every > 0 && curBeat % every == 0) bumpDad = 1.2;
		if (fc != null && fc.status != 'Break' && fc.alpha == 1)
		{
			fc.scale.set(0.825, 0.825);
			FlxTween.tween(fc.scale, {x: 0.9, y: 0.9}, Conductor.crochet / 2000);
		}
	}

	/** El vaiven de la camara de cada escenario (encima del empujon de las notas). */
	function cameraDrift(elapsed:Float) {}

	function pushOffset()
	{
		if (cameraFrozen || camGame == null) return;
		applied.set(nudge.x + drift.x, nudge.y + drift.y);
		camGame.scroll.x += applied.x;
		camGame.scroll.y += applied.y;
	}

	function popOffset()
	{
		if (camGame == null) return;
		camGame.scroll.x -= applied.x;
		camGame.scroll.y -= applied.y;
		applied.set();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (songLine != null && play.songLength > 0) songLine.scale.x = FlxG.width * FlxMath.bound(Conductor.songPosition / play.songLength, 0, 1);
		if (play.paused || nudge == null) return;
		var keep:Float = Math.pow(0.01, elapsed);
		nudge.x *= keep;
		nudge.y *= keep;
		cameraDrift(elapsed);
		if (chroma != null) chroma.setFloat('strength', chromaStrength);
		if (iconBf != null)
		{
			moveIcons(elapsed);
			updateScore();
		}
		for (i in 0...covers.length)
		{
			if (!covers[i].visible) continue;
			placeCover(i);
			if (Conductor.songPosition > coverUntil[i])
			{
				// sin mas trozos que aguantar (soltada o acabada)
				covers[i].visible = false;
			}
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, substates.GameOverSubstate))
		{
			camGame.angle = 0;
			camGame.targetOffset.set();
			if (camBars != null) camBars.visible = false;
		}
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(pushOffset);
		FlxG.signals.postDraw.remove(popOffset);
		if (angleTween != null) angleTween.cancel();
		if (chromaTween != null) chromaTween.cancel();
		if (barTweens != null) for (t in barTweens) if (t != null) t.cancel();
		super.destroy();
	}
}

/** El "FC" del mod: se dibuja dos veces, la primera como un borde de color (dorado si todo va perfecto, rosa si no). */
class AnimaniaFC extends FlxSprite
{
	public var status:String = 'PFC';

	override function draw()
	{
		if (status != 'Break' && alpha > 0.01)
		{
			var old:Float = alpha;
			offset.add(5, 5);
			origin.add(5, 5);
			if (status == 'PFC') setColorTransform(1, 1, 0, old * 0.9, 255, 255, 0, 0);
			else setColorTransform(1, 0, 1, old * 0.9, 255, 0, 255, 0);
			super.draw();
			setColorTransform(1, 1, 1, old, 0, 0, 0, 0);
			offset.subtract(5, 5);
			origin.subtract(5, 5);
		}
		super.draw();
	}
}

/**
 * Una pieza del letrero de acierto. Encoge la mitad que la camara (`zoomFactor` 0,5) y ese encogido se hace antes de restar el scroll: el letrero se mueve como el
 * fondo. El 0,85 de scroll que le pone el guion del mod no cuenta, porque su grupo le pone el suyo (1). Medido en su video a los 60, 62, 64 y 75 s de Winter Horrorland (29/12/2026).
 */
class AnimaniaPopup extends DustinZoomSprite
{
	override function drawComplex(camera:FlxCamera):Void
	{
		_frame.prepareMatrix(_matrix, flixel.graphics.frames.FlxFrame.FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);
		updateTrig();
		if (angle != 0) _matrix.rotateWithTrig(_cosAngle, _sinAngle);
		var z:Float = camera.scaleX == 0 ? 1 : camera.scaleX;
		var s:Float = Math.max(0, (1 - zoomFactor) / z + zoomFactor);
		var cx:Float = camera.width * 0.5;
		var cy:Float = camera.height * 0.5;
		_matrix.scale(s, s);
		_matrix.translate((x - offset.x + origin.x - cx) * s + cx - camera.scroll.x, (y - offset.y + origin.y - cy) * s + cy - camera.scroll.y);
		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
	}
}
