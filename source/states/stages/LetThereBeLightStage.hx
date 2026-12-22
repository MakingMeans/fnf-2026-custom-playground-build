package states.stages;

import flixel.effects.FlxFlicker;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.RayAttacks;
import states.stages.objects.SyncedVideo;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Let There Be Light (Hit Single, semana LTBL; motor propio derivado de Psych), escenario "hit-single-ltbl". Port de
 * su stages/ltbl.hx y scripts/menus/substates/VideoGO.hx (tools/ports/hit_single.py, write_ltbl):
 *  - Fase 1: el fondo de luz; las flechas del jugador a la izquierda y las del rival a la derecha (su "opponentSwap")
 *    y la barra de vida dada la vuelta (su flipBar: la parte e icono de BF, a la izquierda).
 *  - Pasos 824-832: se desvanecen las flechas del rival; las del jugador se quedan a la vista y, del 832 al 856, van una tras
 *    otra al centro dando una vuelta (19/12/2026, peticion del usuario: en el mod iban ya invisibles); luego tambien se
 *    desvanecen. El evento "vid" funde el HUD (0,75 s) y pone la
 *    escena (videos/hit-single/ltbl/scene.mp4, 49,5 s, sin sonido: la musica es la del Inst) a pantalla completa en
 *    camHUD. Pasos 1081-1086: vuelven las flechas del jugador, ya en el centro, encima de la escena (en el mod, con
 *    abajo, 50 px mas arriba para no tapar la letra); paso 1090: las voces, a tope.
 *  - Al acabar la escena, fase 2 (su p2): destello naranja, el desguace con el fuego, Mega Man y Dust Man de la fase
 *    2 en el centro (Dust Man detras de la chatarra), la camara de 2,3 a 1,0625 de zoom en 2 s, el logo de la cancion
 *    que se va en 8 s, y del HUD solo la puntuacion. Luego el zoom es 1,0625 con el rival y 0,93 con BF.
 *  - Fallar: BF hace la animacion de la direccion y parpadea en blanco 1 s (su useMissColoring y missShit).
 *  - Camara: el "cameraOffset" de cada animacion (su motor) la asoma al cantar, como en UrsedStage.
 *  - Muerte (LTBLGameOver): la camara se acerca a BF, el HUD se funde y la musica se ralentiza y se apaga (0,625 s);
 *    golpe, BF se deshace (animacion de 2 s de la fase en que se este) y luego los videos del game over: el de
 *    entrada, el bucle y, al reintentar (ACEPTAR, cuando ya va el bucle), el del final.
 *  - Los rayos del rival (RayAttacks, 19/12/2026, peticion del usuario): no son del mod.
 * Diferencias a proposito: la escena va detras de las flechas (en el mod se anade la ultima en camHUD; las del jugador
 * vuelven a mitad de ella para tocarlas); con middlescroll las flechas no cambian de lado ni se mueven, y con la carta morada
 * empiezan igualmente a la izquierda (es su sitio en esta cancion) pero no van al centro; ATRAS en el game over sale (el mod no tiene salida); las muertes (~190 MB cada una) se cargan en segundo
 * plano, la de la fase 1 al empezar y la de la fase 2 al acabar la escena (el mod carga las dos al empezar).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
class LetThereBeLightStage extends BaseStage
{
	static inline final IMG:String = 'hit-single/ltbl';
	/** Duracion de videos/hit-single/ltbl/scene.mp4 (ms). */
	static inline final SCENE_MS:Float = 49533;
	static inline final ZOOM_DAD:Float = 1.0625;
	static inline final ZOOM_BF:Float = 0.925 + 0.005;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var phase2:Array<FlxSprite>;
	var junk:FlxSprite;
	var logo:FlxSprite;
	var scene:SyncedVideo;
	/** ms de la cancion en que empezo la escena (-1: aun no). */
	var sceneAt:Float;
	/** Ya en la fase 2 (desguace). */
	public var phaseTwo(default, null):Bool;
	/** El "post" del mod: la camara de la fase 2 ya llego (zoom por turno y muerte de la fase 2). */
	public var post(default, null):Bool;
	public var loader(default, null):BackgroundImageLoader;
	var gameOver:LTBLGameOver;
	var rays:RayAttacks;
	var strumX:Array<Float>;
	var strumY:Array<Float>;
	var hidden:Bool;
	var lifted:Bool;
	var shown:Bool;
	var vocalsBack:Bool;
	var missFlicker:FlxFlicker;
	/** Lo ultimo que se vio antes de morir (el game over de Psych para la musica y recoloca la camara). */
	public var lastSongPos(default, null):Float;
	public var lastScroll(default, null):FlxPoint;
	public var lastZoom(default, null):Float;

	public static inline function deathKey(phaseTwo:Bool):String
		return IMG + '/death/' + (phaseTwo ? 'post' : 'pre');

	override function create()
	{
		sceneAt = -1;
		phaseTwo = post = hidden = lifted = shown = vocalsBack = false;
		lastSongPos = 0;
		lastZoom = 1;
		lastScroll = FlxPoint.get();

		add(stageSprite('stage/lettherebebg'));

		var bg2:FlxSprite = stageSprite('stage/BackGround');
		add(bg2);
		var fire:FlxSprite = new FlxSprite();
		fire.frames = Paths.getSparrowAtlas('$IMG/stage/junkfire');
		fire.animation.addByPrefix('idle', 'fire', 24, true);
		fire.animation.play('idle');
		fire.screenCenter();
		fire.blend = BlendMode.ADD;
		fire.antialiasing = ClientPrefs.data.antialiasing;
		add(fire);
		junk = stageSprite('stage/Junk'); // entre el rival y BF: se mete en createPost
		phase2 = [bg2, fire, junk];
		for (spr in phase2)
			spr.visible = false;

		Paths.sound('$IMG/damage');
		Paths.sound('$IMG/death');
		loader = new BackgroundImageLoader();
		loader.request([deathKey(false)]);
	}

	function stageSprite(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('$IMG/$image'));
		spr.screenCenter();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	override function createPost()
	{
		play.comboSide = 1; // el SICK!! y el combo, justo a la derecha de las flechas del jugador
		gameOver = new LTBLGameOver(this);
		GameOverSubstate.custom = gameOver;
		GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
		GameOverSubstate.characterName = boyfriend.curCharacter; // el game over usa el BF de la partida (no carga otro)

		dad.danceEveryNumBeats = 2;
		boyfriend.danceEveryNumBeats = 2;
		play.addCharacterToList('hit-single-megaman-2', 0);
		play.addCharacterToList('hit-single-dustman-2', 1);
		play.insert(play.members.indexOf(play.boyfriendGroup), junk);

		// su flipBar: la parte de BF a la izquierda y creciendo con la vida, y los iconos cambiados de lado
		play.healthBar.leftToRight = true;
		play.healthBar.setColors(FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]),
			FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]));
		play.iconP1.flipX = !play.iconP1.flipX;
		play.iconP2.flipX = !play.iconP2.flipX;
		play.updateIconsPosition = function()
		{
			var iconOffset:Int = 26;
			var center:Float = play.healthBar.barCenter;
			play.iconP1.x = center - (150 * play.iconP1.scale.x) / 2 - iconOffset * 2;
			play.iconP2.x = center + (150 * play.iconP2.scale.x - 150) / 2 - iconOffset;
		};

		scene = new SyncedVideo('$IMG/scene', camHUD, function(v)
		{
			v.setGraphicSize(FlxG.width, FlxG.height);
			v.updateHitbox();
			v.screenCenter();
		});
		#if VIDEOS_ALLOWED
		if (scene.sprite != null)
		{
			scene.sprite.visible = false;
			play.insert(play.members.indexOf(play.comboGroup), scene.sprite); // detras de todo el HUD y las flechas
		}
		#end

		logo = new FlxSprite().loadGraphic(Paths.image('$IMG/logo'));
		logo.cameras = [camHUD];
		logo.y = ClientPrefs.data.downScroll ? 44 : FlxG.height - 88;
		logo.visible = false;
		logo.antialiasing = ClientPrefs.data.antialiasing;
		add(logo);

		setupStrums();

		rays = new RayAttacks(play);
		rays.aim = rayLine;
		rays.onHit = function() missFeedback(-1);
	}

	// ------------------------------------------------------------------ flechas

	inline function strumsMove():Bool
		return !backend.Cards.on('purple') && !ClientPrefs.data.middleScroll; // la carta morada las deja donde empiezan

	function allStrums():Array<StrumNote>
		return [for (s in play.playerStrums.members) s].concat([for (s in play.opponentStrums.members) s]);

	/** Su opponentSwap 1: cada una en el sitio de la otra (las del jugador a la izquierda). */
	function setupStrums()
	{
		var strums:Array<StrumNote> = allStrums();
		if (strums.length == 0 || strumX != null) return;
		strumX = [for (s in strums) s.x];
		strumY = [for (s in strums) s.y];
		if (ClientPrefs.data.middleScroll) return;
		var n:Int = play.playerStrums.length;
		for (i in 0...n)
			play.playerStrums.members[i].x = strumX[n + i];
		for (i in 0...play.opponentStrums.length)
			play.opponentStrums.members[i].x = strumX[i];
	}

	inline function steps(count:Float):Float
		return count * Conductor.stepCrochet / 1000 / play.playbackRate;

	override function stepHit()
	{
		if (strumX == null) setupStrums();
		if (strumX == null) return;
		var n:Int = play.playerStrums.length;
		var strums:Array<StrumNote> = allStrums();
		if (curStep >= 824 && !hidden)
		{
			hidden = true;
			for (i in 0...strums.length)
			{
				var s:StrumNote = strums[i];
				FlxTween.cancelTweensOf(s, ['alpha', 'x']);
				if (i >= n)
				{
					FlxTween.tween(s, {alpha: 0}, steps(8), {ease: FlxEase.quadInOut});
					continue;
				}
				// al centro, una detras de otra (la de la derecha, primero) y con una vuelta; luego se van con la escena
				if (strumsMove())
					FlxTween.tween(s, {x: (strumX[i] + strumX[n + i]) / 2, angle: 360}, steps(16), {
						ease: FlxEase.cubeInOut,
						startDelay: steps(8 + (n - 1 - i) * 2),
						onComplete: function(_) s.angle = 0
					});
				FlxTween.tween(s, {alpha: 0}, steps(10), {ease: FlxEase.quadInOut, startDelay: steps(36)});
			}
		}
		if (curStep >= 834 && !lifted)
		{
			lifted = true; // con abajo, 50 px mas arriba hasta la fase 2 (no tapan la letra de la escena)
			if (ClientPrefs.data.downScroll && !backend.Cards.on('purple'))
				for (s in strums)
					s.y -= 50;
		}
		if (curStep >= 1081 && !shown)
		{
			shown = true;
			for (s in play.playerStrums.members)
			{
				FlxTween.cancelTweensOf(s, ['alpha']);
				FlxTween.tween(s, {alpha: 1}, steps(5), {ease: FlxEase.quadInOut});
			}
		}
		if (curStep >= 1090 && !vocalsBack)
		{
			vocalsBack = true;
			if (play.vocals != null) play.vocals.volume = 1;
		}
	}

	// ------------------------------------------------------------------ escena y fase 2

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName != 'vid' || sceneAt >= 0) return;
		sceneAt = strumTime;
		for (obj in hudObjects(true))
			FlxTween.tween(obj, {alpha: 0}, 0.75);
		#if VIDEOS_ALLOWED
		if (scene.sprite != null) scene.sprite.visible = true;
		#end
		scene.start(strumTime);
		// la muerte de la fase 2 se va cargando durante la escena; la de la fase 1 sigue hasta que acabe
		loader.request([deathKey(true)]);
	}

	function hudObjects(withScore:Bool):Array<FlxSprite>
	{
		var list:Array<FlxSprite> = [play.healthBar, play.iconP1, play.iconP2, play.timeTxt, play.timeBar];
		if (withScore) list.push(play.scoreTxt);
		return [for (obj in list) if (obj != null) obj];
	}

	function startPhaseTwo()
	{
		phaseTwo = true;
		rays.land();
		rays.jumps = false; // ahora el rayo viene hacia la camara: BF se echa a un lado
		#if VIDEOS_ALLOWED
		if (scene.sprite != null) scene.sprite.visible = false;
		#end
		if (lifted && ClientPrefs.data.downScroll && !backend.Cards.on('purple'))
			for (s in allStrums())
				s.y += 50;
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.ORANGE, 0.5);

		for (obj in hudObjects(false))
			obj.alpha = 0;
		play.scoreTxt.alpha = 1;
		for (spr in phase2)
			spr.visible = true;

		logo.visible = true;
		FlxTween.tween(logo, {alpha: 0}, 8, {startDelay: 1, onComplete: function(_) logo.visible = false});

		stopMissFlicker();
		play.triggerEvent('Change Character', 'bf', 'hit-single-megaman-2', Conductor.songPosition);
		play.triggerEvent('Change Character', 'dad', 'hit-single-dustman-2', Conductor.songPosition);
		dad.screenCenter(X);
		dad.x -= 10;
		dad.y = -32.5;
		boyfriend.screenCenter(X);
		boyfriend.x += 17;
		GameOverSubstate.characterName = boyfriend.curCharacter;

		// la de la fase 1 ya no hace falta (ningun sprite la usa: la muerte se crea al morir)
		loader.free([deathKey(false)]);

		// la camara: de 2,3 sobre Dust Man (150 px mas arriba) a 1,0625 en 2 s
		camGame.zoom = defaultCamZoom = 2.3;
		var p:FlxPoint = dadCameraPos();
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(p.x, p.y - 150);
		camGame.snapToTarget();
		FlxTween.tween(camGame, {zoom: ZOOM_DAD}, 2 / play.playbackRate, {ease: FlxEase.expoInOut, onUpdate: function(_) defaultCamZoom = camGame.zoom});
		FlxTween.tween(camFollow, {y: p.y}, 2 / play.playbackRate, {
			ease: FlxEase.expoInOut,
			onUpdate: function(_) camGame.snapToTarget(),
			onComplete: function(_)
			{
				camGame.snapToTarget();
				play.isCameraOnForcedPos = false;
				post = true;
			}
		});
		p.put();
	}

	// ------------------------------------------------------------------ fallos

	override function noteMiss(note:Note)
		missFeedback(note != null ? note.noteData : -1);

	override function noteMissPress(direction:Int)
		missFeedback(direction);

	/** useMissColoring (color blanco: sin tinte) y missShit del mod: la animacion de la direccion y 1 s de parpadeo blanco. */
	function missFeedback(direction:Int)
	{
		var bf:Character = boyfriend;
		if (bf == null) return;
		if (!bf.hasMissAnimations && direction >= 0 && !bf.stunned)
		{
			bf.playAnim(play.singAnimations[direction % play.singAnimations.length], true);
			bf.holdTimer = 0;
		}
		if (missFlicker != null)
		{
			missFlicker.stop();
			missFlicker = null;
		}
		bf.visible = true;
		// setColorTransform tambien pone el alpha: se le pasa el que tenga. Con 1, un fallo justo antes de la fase 2 volvia a
		// enseñar al Mega Man de la fase 1 (Change Character lo deja con alpha 0,00001) para el resto de la cancion (21/12/2026)
		bf.setColorTransform(1, 1, 1, bf.alpha, 100, 100, 100, 0);
		missFlicker = FlxFlicker.flicker(bf, 1, 0.05, true, true, function(_)
		{
			bf.setColorTransform(1, 1, 1, bf.alpha, 0, 0, 0, 0);
			missFlicker = null;
		});
	}

	/** Quita el parpadeo blanco de un fallo (antes de cambiar de Mega Man). */
	function stopMissFlicker()
	{
		if (missFlicker != null)
		{
			missFlicker.stop();
			missFlicker = null;
		}
		if (boyfriend != null) boyfriend.setColorTransform(1, 1, 1, boyfriend.alpha, 0, 0, 0, 0);
	}

	// ------------------------------------------------------------------ cada fotograma

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		loader.update();
		scene.update(elapsed);
		rays.update(elapsed);
	}

	/** De la pantalla de la cabeza de Dust Man a BF: en la fase 1, de lado; en la 2, hacia abajo y pasando de largo. */
	function rayLine():Array<Float>
	{
		var bf:FlxPoint = boyfriend.getMidpoint();
		var shift:Array<Float> = rays.bfShift();
		bf.x -= shift[0];
		bf.y -= shift[1];
		var line:Array<Float> = phaseTwo
			? [dad.x + dad.width * 0.5, dad.y + dad.height * 0.16, bf.x, bf.y + 500, 380]
			: [dad.x + dad.width * 0.3, dad.y + dad.height * 0.16, bf.x - 900, bf.y + 250, 300];
		bf.put();
		return line;
	}

	override function updatePost(elapsed:Float)
	{
		if (!phaseTwo && sceneAt >= 0 && Conductor.songPosition >= sceneAt + SCENE_MS) startPhaseTwo();
		if (post)
		{
			var section = PlayState.SONG.notes[play.curSection];
			if (section != null) defaultCamZoom = section.mustHitSection ? ZOOM_BF : ZOOM_DAD; // su onMoveCamera
		}
		updateCamera();
		rays.updatePost(elapsed);
		// lo que el game over necesita del momento de morir
		lastSongPos = Conductor.songPosition;
		lastScroll.set(camGame.scroll.x, camGame.scroll.y);
		lastZoom = camGame.zoom;
		GameOverSubstate.characterName = boyfriend.curCharacter;
	}

	/** El "cameraOffset" de la animacion del personaje enfocado (su motor), sobre el punto de camara de Psych. */
	function updateCamera()
	{
		if (play.isCameraOnForcedPos || camFollow == null) return;
		var section = PlayState.SONG.notes[play.curSection];
		if (section == null) return;
		var char:Character = section.mustHitSection ? boyfriend : dad;
		var p:FlxPoint = section.mustHitSection ? bfCameraPos() : dadCameraPos();
		var offset:Array<Float> = animCameraOffset(char);
		camFollow.setPosition(p.x + (offset != null ? offset[0] : 0), p.y + (offset != null ? offset[1] : 0));
		p.put();
	}

	function dadCameraPos():FlxPoint
	{
		var p:FlxPoint = dad.getMidpoint();
		p.x += 150 + dad.cameraPosition[0] + play.opponentCameraOffset[0];
		p.y += -100 + dad.cameraPosition[1] + play.opponentCameraOffset[1];
		return p;
	}

	public function bfCameraPos():FlxPoint
	{
		var p:FlxPoint = boyfriend.getMidpoint();
		if (rays != null) p.subtract(rays.bfShift()[0], rays.bfShift()[1]); // la camara no sigue el salto
		p.x -= 100 + boyfriend.cameraPosition[0] - play.boyfriendCameraOffset[0]; // moveCamera de Psych: x -= camera_position - camera_boyfriend
		p.y += -100 + boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1];
		return p;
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

	override function openSubState(SubState:flixel.FlxSubState)
		scene.onSubState(true, SubState);

	override function closeSubState()
		scene.onSubState(false);

	override function destroy()
	{
		scene.destroy();
		loader.destroy();
		lastScroll.put();
		super.destroy();
	}
}

/**
 * Su game over: lo de die()/actualDeath() de ltbl.hx (la escena congelada detras) y luego VideoGO.hx (videos en camOther).
 */
@:access(states.PlayState)
@:access(substates.GameOverSubstate)
class LTBLGameOver extends GameOverCustom
{
	/** gameoverEND.mp4 (1,04 s) y un poco: al acabar, se reintenta. */
	static inline final END_TIME:Float = 1.2;
	/** VideoGO: el bucle empieza a los 4,05 s del de entrada (que dura 4,25). */
	static inline final LOOP_AT:Float = 4.05;
	/** La muerte de antes de la escena va reducida a 0,775 (el zoom del game over). */
	static inline final PRE_DEATH_FACTOR:Float = 0.775;

	var stage:LetThereBeLightStage;
	var death:FlxSprite;
	var loopStarted:Bool = false;
	var sounds:Array<FlxSound> = [];
	#if VIDEOS_ALLOWED
	var intro:FlxVideoSprite;
	var loop:FlxVideoSprite;
	var end:FlxVideoSprite;
	#end

	public function new(stage:LetThereBeLightStage)
	{
		super();
		this.stage = stage;
	}

	override function create()
	{
		autoLoop = false;
		endFadeDelay = END_TIME;
		endFadeTime = 0.05;
		var play:PlayState = PlayState.instance;
		play.persistentDraw = true; // la escena, quieta, detras
		sub.remove(sub.boyfriend, true); // es el BF de la partida: ya lo dibuja la escena
		var postDeath:Bool = stage.phaseTwo;

		var cam:FlxCamera = FlxG.camera;
		cam.follow(null);
		cam.scroll.set(stage.lastScroll.x, stage.lastScroll.y);
		cam.zoom = stage.lastZoom;
		FlxTween.tween(play.camHUD, {alpha: 0}, 0.625);
		FlxTween.tween(cam, {zoom: stage.post ? 1.125 : 0.775}, 0.625, {ease: FlxEase.quadOut, onComplete: function(_) actualDeath(postDeath)});
		// la camara va hacia BF (como la de la partida: sigue acercandose despues)
		var p:FlxPoint = stage.bfCameraPos();
		p.x += stage.post ? 0 : -150;
		p.y += stage.post ? 75 : 0;
		FlxTween.tween(cam.scroll, {x: p.x - cam.width / 2, y: p.y - cam.height / 2}, 1.2, {ease: FlxEase.quadOut});
		p.put();

		// la musica sigue un momento, cada vez mas lenta y bajando (Psych ya la habia parado)
		for (snd in [FlxG.sound.music, play.vocals, play.opponentVocals])
		{
			if (snd == null || snd.length <= 0) continue;
			snd.play(true, Math.max(0, stage.lastSongPos));
			#if FLX_PITCH
			FlxTween.tween(snd, {pitch: 0.125 * play.playbackRate, volume: 0}, 0.625);
			#else
			FlxTween.tween(snd, {volume: 0}, 0.625);
			#end
			sounds.push(snd);
		}

		#if VIDEOS_ALLOWED
		intro = addVideo('gameoverINTROFADE', false);
		loop = addVideo('gameoverLoop', true);
		end = addVideo('gameoverEND', false);
		#end
	}

	#if VIDEOS_ALLOWED
	function addVideo(name:String, looping:Bool):FlxVideoSprite
	{
		var v:FlxVideoSprite = new FlxVideoSprite();
		v.antialiasing = ClientPrefs.data.antialiasing;
		v.cameras = [PlayState.instance.camOther];
		v.scrollFactor.set();
		sub.add(v);
		if (!v.load(Paths.video('hit-single/ltbl/$name'), looping ? ['input-repeat=65535'] : null))
		{
			sub.remove(v, true);
			v.destroy();
			return null;
		}
		return v;
	}
	#end

	function stopSounds()
	{
		for (snd in sounds)
		{
			FlxTween.cancelTweensOf(snd);
			snd.stop();
			#if FLX_PITCH snd.pitch = 1; #end
		}
		sounds = [];
	}

	function actualDeath(postDeath:Bool)
	{
		stopSounds();
		FlxG.sound.play(Paths.sound('hit-single/ltbl/damage'));
		new FlxTimer().start(0.425, function(_) FlxG.sound.play(Paths.sound('hit-single/ltbl/death')));

		var play:PlayState = PlayState.instance;
		play.boyfriend.visible = false;
		var key:String = LetThereBeLightStage.deathKey(postDeath);
		stage.loader.ensure([key]); // si no habia acabado de cargarse en segundo plano
		death = new FlxSprite();
		death.frames = Paths.getSparrowAtlas(key);
		death.animation.addByPrefix('die', 'Death', 24, false);
		death.antialiasing = ClientPrefs.data.antialiasing;
		death.cameras = [play.camGame];
		if (postDeath)
		{
			death.screenCenter();
			death.x -= 50;
			death.y += 315;
		}
		else
		{
			// atlas reducido a 0,775 (tools/ports/hit_single.py, LTBL_PRE_DEATH): mismo tamaño y misma esquina
			death.scale.set(1 / PRE_DEATH_FACTOR, 1 / PRE_DEATH_FACTOR);
			death.updateHitbox();
			death.setPosition(-750, -350);
		}
		sub.insert(0, death); // debajo de los videos (camOther)
		death.animation.finishCallback = function(_) startVideos();
		death.animation.play('die');
	}

	/** loadDeathState: fundido a negro de la escena y, a la vez, los videos (el mod abre VideoGO en el acto). */
	function startVideos()
	{
		death.animation.finishCallback = null;
		FlxG.camera.fade(FlxColor.BLACK, 0.625);
		#if VIDEOS_ALLOWED
		if (intro != null) intro.play();
		#end
		new FlxTimer().start(LOOP_AT, function(_)
		{
			#if VIDEOS_ALLOWED
			if (sub.isEnding) return;
			if (loop != null) loop.play();
			#end
			loopStarted = true;
		});
	}

	override function canConfirm():Bool
		return loopStarted;

	override function confirm()
	{
		#if VIDEOS_ALLOWED
		if (loop != null) loop.stop();
		if (end != null) end.play();
		#end
	}

	override function leave()
	{
		stopSounds();
		#if VIDEOS_ALLOWED
		for (v in [intro, loop, end])
			if (v != null) v.stop();
		#end
	}
}
