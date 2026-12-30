package states.stages;

import flixel.effects.FlxFlicker;
import flixel.text.FlxText;
import objects.Character;
import objects.Note;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Ursed (Hit Single, semana ISAAC; motor propio derivado de Psych), escenario "hit-single-isaac". Port de su
 * stages/isaac.hx y substates/death.hx (tools/ports/hit_single.py):
 *  - Vida de 3 corazones: cada fallo (no las notas largas) quita medio, con 1 s de invulnerabilidad en la que BF
 *    parpadea y se duele; con el sexto, Isaac muere. La barra de vida de Psych no cuenta (ganancia y perdida a 0).
 *  - HUD de papel: nombre de la cancion arriba sobre un brochazo, puntuacion abajo sobre un papel (SCORE, RATING y
 *    ACC), marco de corazones con los iconos de Isaac y BF, y una base detras de las flechas. Sin calificaciones ni
 *    combo, sin el resto del HUD de Psych; las flechas del rival no se ven.
 *  - Sus flechas y chispazos (sin RGB), corridas 50 px a la derecha y 15 hacia dentro; notas largas opacas.
 *  - Camara: el "cameraOffset" de cada animacion (su motor) asoma la camara 30 px al cantar.
 *  - Eventos: "Hit Single Bop" (su beatsPerZoom: bote cada N pulsos; uno enorme = nunca) y "Hit Single Cut" (negro).
 *  - Muerte: suena la muerte de Isaac, la musica se calla, la cancion se congela, BF hace su animacion y 0,5 s
 *    despues sale el diario ("Dear Diary...") encima de la escena (UrsedGameOver): ACEPTAR reintenta, ATRAS sale.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class UrsedStage extends BaseStage
{
	static inline final IMG:String = 'hit-single/isaac';
	static inline final STRUM_OFFSET_X:Float = 50;
	static inline final STRUM_OFFSET_Y:Float = 15;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var hearts:Array<FlxSprite>;
	var bfIcon:FlxSprite;
	var oppIcon:FlxSprite;
	var curHealth:Int;
	var cardLife:backend.CardLife = new backend.CardLife();
	var invincTime:Float;
	var dying:Bool;
	var lockConductor:Bool;
	var lockTime:Float;
	var deathTimer:FlxTimer;
	var bopEvery:Int;
	var gameOver:UrsedGameOver;
	var itemLife:backend.ItemLife;

	override function create()
	{
		play.itemHealRate = 0; // ya aqui: la cuenta atras empieza antes de createPost y el Energy Drink se daba por usado
		hearts = [];
		curHealth = 5;
		play.heartsLeft = 3; // sin golpes, los tres corazones (mision 'hearts' del mapa; showHearts lo actualiza)
		invincTime = 1;
		dying = lockConductor = false;
		lockTime = 0;
		bopEvery = 0;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('$IMG/background'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);
		// la superposicion "use_overlay_and_50_opacity" de su script se crea pero no se anade: no se usa

		Paths.image('$IMG/ui/gameover');
		for (i in 0...3)
		{
			Paths.sound('$IMG/hurt-grunt-$i');
			Paths.sound('$IMG/isaac-dies-new-$i');
		}

		gameOver = new UrsedGameOver();
		GameOverSubstate.custom = gameOver;
		GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
	}

	override function createPost()
	{
		play.blockCounter = function(halves:Int) healHearts(halves); // bloque amarillo: medio corazon, sin pasar del maximo
		play.ownLife = true;
		cardLife.noHealing = true; // las notas no curan corazones: carta naranja, la mitad
		// el game over reutiliza el BF de la partida (no carga otro)
		GameOverSubstate.characterName = boyfriend.curCharacter;

		// sombras bajo los personajes (detras de ellos)
		var spots:Array<Array<Float>> = [
			[dad.x, dad.y + dad.height - 50],
			[boyfriend.x + 25, boyfriend.y + boyfriend.height - 180],
			[gf.x, gf.y + gf.height - 90]
		];
		for (spot in spots)
		{
			var circle:FlxSprite = new FlxSprite(spot[0], spot[1]).loadGraphic(Paths.image('$IMG/circle'));
			circle.alpha = 0.3;
			circle.antialiasing = ClientPrefs.data.antialiasing;
			play.insert(play.members.indexOf(play.gfGroup), circle);
		}

		play.healthGain = 0;
		play.healthLoss = 0;
		// objetos (docs/specs/items.md): medio corazon cada 28 s o cada 110 aciertos; el 1-Up vuelve con corazon y medio
		itemLife = new backend.ItemLife(28, 110);
		play.itemHealRate = 0;
		play.saveCounter = function():Dynamic return curHealth;
		play.loadCounter = function(v:Dynamic)
		{
			curHealth = v;
			showHearts();
		};
		play.cutCounter = function() // curHealth 0 es medio corazon: cuenta medios
		{
			curHealth = Math.ceil((curHealth + 1) / 2) - 1;
			showHearts();
		};
		play.itemRevive = function()
		{
			curHealth = 2;
			invincTime = 2;
			showHearts();
			FlxG.sound.play(Paths.sound('$IMG/hurt-grunt-' + FlxG.random.int(0, 2)));
		};
		play.showRating = play.showCombo = play.showComboNum = false;
		play.camZoomingMult = 0; // los botes van en beatHit, cada bopEvery pulsos

		for (note in play.unspawnNotes)
			if (note.isSustainNote) note.multAlpha = 1;

		var down:Bool = ClientPrefs.data.downScroll;
		for (strum in play.strumLineNotes.members)
		{
			strum.x += STRUM_OFFSET_X;
			strum.y += down ? -STRUM_OFFSET_Y : STRUM_OFFSET_Y;
		}
		for (strum in play.opponentStrums.members)
		{
			FlxTween.cancelTweensOf(strum);
			strum.alpha = 0; // modManager.setValue('alpha', 1, 1): las del rival no se ven (sus notas copian el alfa)
		}

		buildHUD(down);
	}

	function hudSprite(image:String, ?scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('$IMG/ui/$image'));
		if (scale != 1)
		{
			spr.scale.set(scale, scale);
			spr.updateHitbox();
		}
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function addHUD(obj:FlxSprite)
	{
		play.uiGroup.insert(play.uiGroup.members.indexOf(play.scoreTxt), obj);
	}

	/** initHUD() de su isaac.hx. */
	function buildHUD(down:Bool)
	{
		for (obj in [play.healthBar, play.iconP1, play.iconP2, play.timeBar, play.timeTxt, play.botplayTxt])
			if (obj != null) obj.visible = false;

		var songNameUnderlay:FlxSprite = hudSprite('brush', 0.75);
		songNameUnderlay.screenCenter(X);
		if (down) songNameUnderlay.y = FlxG.height - songNameUnderlay.height + 5;
		addHUD(songNameUnderlay);

		var songName:FlxText = new FlxText(0, 0, 0, PlayState.SONG.song, 40);
		songName.font = Paths.font('hit-single-upheaval.ttf');
		songName.y = songNameUnderlay.y + (songNameUnderlay.height - songName.height) / 2 - 5;
		songName.screenCenter(X);
		songName.antialiasing = ClientPrefs.data.antialiasing;
		addHUD(songName);

		var scoreUnderlay:FlxSprite = hudSprite('stats paper');
		scoreUnderlay.screenCenter(X);
		scoreUnderlay.y = FlxG.height - scoreUnderlay.height + 5;
		if (down)
		{
			scoreUnderlay.flipY = true;
			scoreUnderlay.y = -10;
		}
		addHUD(scoreUnderlay);

		var score:FlxText = play.scoreTxt;
		score.font = Paths.font('hit-single-sonic-advance.ttf');
		score.size = 32;
		score.color = 0xFF392E28;
		score.borderStyle = FlxTextBorderStyle.NONE;
		score.borderSize = 0;
		score.y = scoreUnderlay.y + (scoreUnderlay.height - score.height) / 2 + 15;
		if (down) score.y -= 30;
		score.visible = true;
		play.updateScoreText = function()
		{
			var text:String = 'SCORE: ' + play.songScore + ' | RATING: ' + play.ratingName;
			if (play.ratingName != '?')
				text += ' | ACC: ' + CoolUtil.floorDecimal(play.ratingPercent * 100, 2) + '%' + ' - ' + play.ratingFC;
			play.scoreTxt.text = text;
		};
		play.updateScoreText();

		var heartFrame:FlxSprite = hudSprite('hearts base', 0.75);
		heartFrame.setPosition(50, 75);
		if (down) heartFrame.y = FlxG.height - heartFrame.height - 50;
		addHUD(heartFrame);

		for (i in 0...3)
		{
			var heart:FlxSprite = new FlxSprite();
			heart.frames = Paths.getSparrowAtlas('$IMG/ui/heart');
			heart.animation.addByPrefix('half', 'halfheart anim', 24, false);
			heart.animation.addByPrefix('empty', 'emptyheart anim', 24, false);
			heart.animation.addByPrefix('full', 'heart anim', 24, false);
			heart.animation.play('full');
			heart.scale.set(0.6, 0.6);
			heart.updateHitbox();
			// sus mismas cuentas; con downscroll bajan con el marco (en el mod se quedaban arriba)
			heart.setPosition(15 + (heartFrame.width - heart.x) / 2, -6.5 + (heartFrame.width - heart.y) / 4 + (heartFrame.y - 75));
			heart.x += (heart.width * (i - 3 / 2)) + 30;
			heart.antialiasing = ClientPrefs.data.antialiasing;
			addHUD(heart);
			hearts.push(heart);
		}

		oppIcon = hudSprite('isaac icon', 0.6);
		oppIcon.y = heartFrame.y + (heartFrame.height - oppIcon.height) / 2 - 5;
		oppIcon.x = heartFrame.x - oppIcon.width / 2;
		addHUD(oppIcon);

		bfIcon = hudSprite('bf icon', 0.6);
		bfIcon.y = heartFrame.y + (heartFrame.height - bfIcon.height) / 2 - 5;
		bfIcon.x = heartFrame.x + heartFrame.width - bfIcon.width / 2;
		addHUD(bfIcon);

		var first = play.playerStrums.members[0];
		if (first != null)
		{
			var noteUnderlay:FlxSprite = hudSprite('basebase', 0.7);
			noteUnderlay.x = first.x;
			noteUnderlay.y = first.y + (first.height - noteUnderlay.height) / 2;
			if (down) noteUnderlay.y = FlxG.height - noteUnderlay.height - 15 - 25;
			addHUD(noteUnderlay);
		}
	}

	override function beatHit()
	{
		for (icon in [oppIcon, bfIcon]) icon.scale.set(0.7, 0.7);
		if (curBeat % 2 == 0)
			for (heart in hearts) heart.animation.play(heart.animation.curAnim.name);

		if (bopEvery > 0 && curBeat % bopEvery == 0 && play.camZooming && FlxG.camera.zoom < 1.35 && ClientPrefs.data.camZooms)
		{
			FlxG.camera.zoom += 0.015;
			camHUD.zoom += 0.03;
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Hit Single Bop':
				var beats:Float = Std.parseFloat(value1);
				bopEvery = (Math.isNaN(beats) || beats < 1 || beats > 1000) ? 0 : Std.int(beats);
			case 'Hit Single Cut':
				camGame._fxFadeColor = FlxColor.BLACK;
				camGame._fxFadeAlpha = 1;
		}
	}

	override function noteMiss(note:Note)
	{
		if (!note.isSustainNote && !play.missSpared) lostHP();
	}

	override function noteMissPress(direction:Int)
	{
		if (!play.missSpared) lostHP();
	}

	function lostHP()
	{
		if (invincTime > 0 || dying) return;
		// carta amarilla (20/12/2026): el golpe puede no costar nada (o costar el doble)
		var lost:Int = cardLife.lose(backend.Items.skullHits(1)); // Skull: un corazon entero, y no medio
		if (lost < 1)
		{
			invincTime = 1;
			return;
		}

		FlxFlicker.flicker(boyfriend, 1, 0.08, true, true, function(_)
		{
			boyfriend.skipDance = false;
			if (!lockConductor) boyfriend.dance();
		});
		boyfriend.playAnim('hurt', true);
		boyfriend.skipDance = true;
		invincTime = 1;

		curHealth -= lost;
		showHearts();

		if (curHealth < 0)
		{
			if (!play.practiceMode && !play.itemSavesLife()) die();
		}
		else FlxG.sound.play(Paths.sound('$IMG/hurt-grunt-' + FlxG.random.int(0, 2)));
	}

	function showHearts()
	{
		play.heartsLeft = (curHealth + 1) / 2; // 0 = medio corazon, 5 = los tres (mision 'hearts' del mapa)
		for (i in 0...hearts.length)
		{
			hearts[i].animation.play('full');
			if (i == curHealth / 2) hearts[i].animation.play('half', true);
			if (i > curHealth / 2) hearts[i].animation.play('empty');
		}
	}

	/** Medios corazones que da un objeto. */
	function healHearts(halves:Int)
	{
		if (halves < 1 || dying || curHealth >= 5) return;
		curHealth = Std.int(Math.min(5, curHealth + halves));
		showHearts();
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (!note.isSustainNote) healHearts(itemLife.hit(curHealth >= 5));
	}

	function die()
	{
		dying = true;
		play.inCutscene = true;
		play.canPause = false;
		FlxG.sound.play(Paths.sound('$IMG/isaac-dies-new-' + FlxG.random.int(0, 2)));
		FlxG.sound.music.volume = 0;
		play.vocals.volume = 0;
		play.opponentVocals.volume = 0;

		lockTime = Conductor.songPosition;
		lockConductor = true;

		FlxFlicker.stopFlickering(boyfriend);
		boyfriend.visible = true;
		boyfriend.stunned = true; // ya no canta
		boyfriend.skipDance = true;
		boyfriend.playAnim('death', true);
	}

	override function updatePost(elapsed:Float)
	{
		// Las flechas del rival no se ven nunca. La cuenta atrás de PlayState les quita el copyAlpha a las notas que ya
		// han salido (para que se vean mientras aparecen los receptores), y esas salían a alfa 1 los primeros segundos.
		for (strum in play.opponentStrums.members) strum.alpha = 0;
		play.notes.forEachAlive(function(note:Note) if (!note.mustPress) note.alpha = 0);
		invincTime -= elapsed;
		if (!dying) healHearts(itemLife.update(elapsed, curHealth >= 5));
		for (icon in [bfIcon, oppIcon])
		{
			if (icon == null) continue;
			var mult:Float = FlxMath.lerp(0.6, icon.scale.x, Math.exp(-elapsed * 9));
			icon.scale.set(mult, mult);
		}

		// sin el bote de la puntuacion de Psych (scoreAllowedToBop = false)
		if (play.scoreTxtTween != null)
		{
			play.scoreTxtTween.cancel();
			play.scoreTxtTween = null;
			play.scoreTxt.scale.set(1, 1);
		}
		if (play.botplayTxt != null) play.botplayTxt.visible = false;

		if (lockConductor) Conductor.songPosition = lockTime;

		if (dying && deathTimer == null && boyfriend.getAnimationName() == 'death' && boyfriend.isAnimationFinished())
		{
			deathTimer = new FlxTimer().start(0.5, function(_) play.health = 0); // Psych abre el game over (UrsedGameOver)
		}
		// la camara como esta ahora: el game over la deja ahi (tambien si se muere con RESET)
		if (gameOver != null) gameOver.scroll.set(camGame.scroll.x, camGame.scroll.y);

		if (!dying) updateCamera();
	}

	/** El "cameraOffset" de la animacion del personaje enfocado (su motor), sobre el punto de camara de Psych. */
	function updateCamera()
	{
		if (play.isCameraOnForcedPos || camFollow == null) return;
		var section = PlayState.SONG.notes[play.curSection];
		if (section == null) return;
		var char:Character;
		if (gf != null && section.gfSection)
		{
			char = gf;
			camFollow.setPosition(gf.getMidpoint().x + gf.cameraPosition[0] + play.girlfriendCameraOffset[0],
				gf.getMidpoint().y + gf.cameraPosition[1] + play.girlfriendCameraOffset[1]);
		}
		else if (!section.mustHitSection)
		{
			char = dad;
			camFollow.setPosition(dad.getMidpoint().x + 150 + dad.cameraPosition[0] + play.opponentCameraOffset[0],
				dad.getMidpoint().y - 100 + dad.cameraPosition[1] + play.opponentCameraOffset[1]);
		}
		else
		{
			char = boyfriend;
			camFollow.setPosition(boyfriend.getMidpoint().x - 100 - boyfriend.cameraPosition[0] + play.boyfriendCameraOffset[0],
				boyfriend.getMidpoint().y - 100 + boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1]);
		}
		var offset:Array<Float> = animCameraOffset(char);
		if (offset != null) camFollow.x += offset[0];
		if (offset != null) camFollow.y += offset[1];
	}

	function animCameraOffset(char:Character):Array<Float>
	{
		var name:String = char.getAnimationName();
		if (name == null || char.animationsArray == null) return null;
		for (anim in char.animationsArray)
		{
			if (anim.anim != name) continue;
			var off:Dynamic = Reflect.field(anim, 'cameraOffset');
			if (off == null) return null;
			return [Std.parseFloat(Std.string(off[0])), Std.parseFloat(Std.string(off[1]))];
		}
		return null;
	}
}

/** substates/death.hx: negro al 30 % y el diario de Isaac a pantalla completa, encima de la escena tal como quedo. */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class UrsedGameOver extends GameOverCustom
{
	/** Donde estaba la camara del juego al morir (el game over de Psych la recoloca en BF). */
	public var scroll:FlxPoint;

	public function new()
	{
		super();
		scroll = FlxPoint.get();
	}

	override function create()
	{
		autoLoop = false;
		endFadeDelay = 0;
		endFadeTime = 0.25;
		var play:PlayState = PlayState.instance;
		play.persistentDraw = true;
		sub.remove(sub.boyfriend, true); // es el BF de la partida: ya lo dibuja la escena
		FlxG.camera.follow(null);
		if (scroll != null) FlxG.camera.scroll.copyFrom(scroll);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.3;
		var diary:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hit-single/isaac/ui/gameover'));
		diary.setGraphicSize(FlxG.width, FlxG.height);
		diary.updateHitbox();
		for (spr in [bg, diary])
		{
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [play.camOther];
			sub.add(spr);
		}
	}

	/** Al reintentar, todo funde a negro en 0,25 s (en el mod, la ultima camara). */
	override function confirm()
	{
		PlayState.instance.camOther.fade(FlxColor.BLACK, endFadeTime, false, null, true);
	}
}
