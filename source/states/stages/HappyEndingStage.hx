package states.stages;

import objects.Character;
import objects.Note;
import openfl.display.BlendMode;

/**
 * Happy Ending (mod vocaloid-cover, stage 'happy-ending'; tools/ports/happy_ending.py; el usuario, 27/12/2026).
 * Port de stages/Happy-ending.hx, los Lua de la cancion (MIKU, black, los tres tipos de nota) y los eventos y el
 * fundido del principio que le llegan del mod global Tyrannosaurus-Warrior.
 *
 * Canta Teto (el rival) y, a su lado, Miku ('one-miku'): sus notas son las 'MIKU' (solo ella) y las
 * 'Duo Character Sing' (las dos). Las 'GFBF Character Sing' son del jugador y las cantan BF y GF. El icono y el
 * color de la barra siguen a quien canta.
 */
class HappyEndingStage extends BaseStage
{
	static final PATH:String = 'happy-ending/';
	static final SING_ANIMS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	static final TETO_COLOR:FlxColor = 0xFFFF1515;
	static final MIKU_COLOR:FlxColor = 0xFF10FFCB;
	static final GF_COLOR:FlxColor = 0xFFA5004D;
	/** El publico: imagen, sitio, escala, cada cuantos golpes se mueve, fps y si va espejado. */
	static final BOPPERS:Array<{path:String, x:Float, y:Float, scale:Float, every:Int, fps:Int, flip:Bool}> = [
		{path: 'Cwy', x: 825, y: -625, scale: 1.0, every: 1, fps: 12, flip: true},
		{path: 'little-ty', x: 1700, y: -650, scale: 0.875, every: 1, fps: 12, flip: false},
		{path: 'StrandedCARP', x: 500, y: -675, scale: 0.875, every: 1, fps: 12, flip: true},
		{path: 'EmberScar', x: 2050, y: -550, scale: 1.25, every: 2, fps: 6, flip: false},
		{path: 'wooolf', x: 2050, y: -475, scale: 0.8, every: 2, fps: 12, flip: true}
	];
	/** El paso en que empieza el fundido a negro del final (10 s, tapa tambien el HUD). */
	static inline final END_STEP:Int = 1184;

	var miku:Character;
	var boppers:Array<FlxSprite> = [];
	var bars:Array<FlxSprite> = [];
	var intro:FlxSprite;
	var outro:FlxSprite;
	var ending:Bool = false;
	/** A quien sigue la camara en cada seccion (cameraSetTarget con 'true'); null = como siempre. */
	var focus:String = null;
	/** Lo que queda de un coro de BF y GF: mientras, el icono del jugador no cambia. */
	var together:Float = 0;
	var gfIcon:Bool = false;

	override function create()
	{
		var bg:FlxSprite = new FlxSprite(40, -800).loadGraphic(Paths.image(PATH + 'bg'));
		bg.scale.set(2.1, 2);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);

		for (info in BOPPERS)
		{
			var bopper:FlxSprite = new FlxSprite(info.x, info.y);
			bopper.frames = Paths.getSparrowAtlas(PATH + 'boppers/' + info.path);
			bopper.animation.addByPrefix('idle', 'idle', info.fps, false);
			bopper.animation.play('idle');
			bopper.scale.set(info.scale, info.scale);
			bopper.updateHitbox();
			bopper.flipX = info.flip;
			bopper.antialiasing = ClientPrefs.data.antialiasing;
			add(bopper);
			boppers.push(bopper);
		}

		// en camHUD y antes que el HUD: quedan por detras de las flechas
		var tint:FlxSprite = hudRect(0, 0, FlxG.width, FlxG.height, 0xFFAA6600);
		tint.alpha = 0.08;
		tint.blend = BlendMode.ADD;
		add(tint);

		intro = hudRect(0, 0, FlxG.width, FlxG.height, FlxColor.BLACK);
		add(intro);

		// "Cinematics (With HUD)": las dos franjas, fuera de la pantalla hasta que las pide
		for (y in [-350, 720])
		{
			var bar:FlxSprite = hudRect(-110, y, 1500, 350, FlxColor.BLACK);
			add(bar);
			bars.push(bar);
		}
	}

	override function createPost()
	{
		// en (200, -600) a secas, como la crea su Lua (sin la "position" del personaje)
		miku = new Character(200, -600, 'one-miku', false);
		addBehindDad(miku);

		for (note in unspawnNotes)
			if (note.noteType == 'MIKU') note.noAnimation = true; // las canta solo Miku

		outro = hudRect(0, 0, FlxG.width, FlxG.height, FlxColor.BLACK);
		outro.alpha = 0;
		add(outro);
	}

	override function startSong()
		FlxTween.tween(intro, {alpha: 0}, 5 / PlayState.instance.playbackRate);

	override function countdownTick(count:Countdown, num:Int)
		bop(num);

	override function beatHit()
		bop(curBeat);

	function bop(beat:Int)
	{
		for (i => bopper in boppers)
			if (beat % BOPPERS[i].every == 0) bopper.animation.play('idle', true);
		if (miku != null && beat % miku.danceEveryNumBeats == 0 && !miku.getAnimationName().startsWith('sing'))
			miku.dance();
	}

	override function stepHit()
	{
		if (!ending && curStep >= END_STEP && outro != null)
		{
			ending = true;
			FlxTween.tween(outro, {alpha: 1}, 10 / PlayState.instance.playbackRate, {ease: FlxEase.quadInOut});
		}
	}

	override function sectionHit()
		if (focus != null) look(focus);

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		var play:PlayState = PlayState.instance;
		switch (eventName)
		{
			case 'Zoom Camera':
				// en el mod, su Lua pone siempre el zoom sin animarlo (el "or ''" es siempre cierto)
				if (flValue1 != null) defaultCamZoom = flValue1;

			case 'Set Cam Zoom':
				if (flValue1 == null) return;
				if (flValue2 == null) defaultCamZoom = flValue1;
				else
					FlxTween.num(FlxG.camera.zoom, flValue1, flValue2 / play.playbackRate, {ease: FlxEase.sineInOut}, function(zoom:Float)
					{
						FlxG.camera.zoom = zoom;
						defaultCamZoom = zoom;
					});

			case 'cameraSetTarget':
				focus = value2 == 'true' ? value1 : null;
				look(value1);

			case 'onInstant':
				play.cameraSpeed = 999.99;

			case 'offInstant':
				play.cameraSpeed = 2;

			case 'Cinematics (With HUD)':
				var time:Float = Std.parseFloat(value1);
				var distance:Float = Std.parseFloat(value2);
				if (Math.isNaN(time) || Math.isNaN(distance)) return;
				for (i => bar in bars)
				{
					FlxTween.cancelTweensOf(bar, ['y']);
					var to:Float = i == 0 ? -350 + distance : 720 - distance;
					FlxTween.tween(bar, {y: to}, Math.max(0.001, time / play.playbackRate), {ease: distance > 0 ? FlxEase.quadOut : FlxEase.quadIn});
				}
		}
	}

	function look(target:String)
	{
		var play:PlayState = PlayState.instance;
		if (target == 'gf' && gf != null) play.moveCameraToGirlfriend();
		else play.moveCamera(target == 'dad');
	}

	override function opponentNoteHit(note:Note)
	{
		// en una seccion de GF no se toca ni a Miku ni el icono (como su Lua)
		var sectionOfGf:Bool = PlayState.SONG.notes[curSection] != null && PlayState.SONG.notes[curSection].gfSection == true;
		switch (note.noteType)
		{
			case 'MIKU':
				if (sectionOfGf) return;
				mikuSings(note);
				opponent('ong-miku', MIKU_COLOR);
			case 'Duo Character Sing':
				if (sectionOfGf) return;
				mikuSings(note);
				opponent('ong-teto', TETO_COLOR);
			default:
				if (!sectionOfGf) opponent('ong-teto', TETO_COLOR);
		}
	}

	override function goodNoteHit(note:Note)
	{
		if (note.noteType != 'GFBF Character Sing' || gf == null) return;
		together = 60 / Conductor.bpm * 1.45;
		// el motor anima a BF, o a GF en sus secciones: aqui canta el otro
		var other:Character = note.gfNote ? boyfriend : gf;
		if (!note.isSustainNote) other.playAnim(SING_ANIMS[note.noteData % 4], true);
		other.holdTimer = 0;
	}

	function mikuSings(note:Note)
	{
		if (miku == null) return;
		if (!note.isSustainNote) miku.playAnim(SING_ANIMS[note.noteData % 4], true);
		miku.holdTimer = 0; // en las largas aguanta la pose, como el rival
	}

	function opponent(icon:String, color:FlxColor)
	{
		var play:PlayState = PlayState.instance;
		if (play.iconP2.getCharacter() != icon) play.iconP2.changeIcon(icon);
		play.healthBar.leftBar.color = color;
	}

	/** Cuando GF canta sola, el icono y el color del jugador pasan a ser los suyos. */
	override function updatePost(elapsed:Float)
	{
		if (together > 0)
		{
			together -= elapsed;
			return;
		}
		if (gf == null) return;
		var singing:Bool = gf.getAnimationName().startsWith('sing');
		if (singing == gfIcon) return;
		gfIcon = singing;
		var play:PlayState = PlayState.instance;
		play.iconP1.changeIcon(singing ? 'gf' : boyfriend.healthIcon);
		var mine:Array<Int> = boyfriend.healthColorArray;
		play.healthBar.rightBar.color = singing ? GF_COLOR : FlxColor.fromRGB(mine[0], mine[1], mine[2]);
	}

	function hudRect(x:Float, y:Float, width:Int, height:Int, color:FlxColor):FlxSprite
	{
		var rect:FlxSprite = new FlxSprite(x, y).makeGraphic(width, height, color);
		rect.cameras = [camHUD];
		rect.scrollFactor.set();
		return rect;
	}
}
