package substates;

import backend.WeekData;

import objects.Character;
import flixel.FlxObject;
import flixel.FlxSubState;
import flixel.math.FlxPoint;

import states.StoryMenuState;
import states.FreeplayState;

class GameOverSubstate extends MusicBeatSubstate
{
	public var boyfriend:Character;
	var camFollow:FlxObject;

	var stagePostfix:String = "";

	public static var characterName:String = 'bf-dead';
	public static var deathSoundName:String = 'fnf_loss_sfx';
	public static var loopSoundName:String = 'gameOver';
	public static var endSoundName:String = 'gameOverEnd';
	public static var deathDelay:Float = 0;
	/** Game over propio del escenario (ver GameOverCustom); null = el normal. */
	public static var custom:GameOverCustom = null;
	/** Con BF en el centro desde el primer momento, derecho y con este zoom, muera donde muera (Funky Murder Night; el usuario, 27/12/2026). 0 = la camara de siempre. */
	public static var centeredZoom:Float = 0;
	/** El de la calavera por defecto: siempre en el centro y del mismo tamaño, sea cual sea el escenario (el usuario, 27/12/2026: Red Terror, Su Vecindad...). */
	static inline final DEFAULT_ZOOM:Float = 0.8;

	public static var instance:GameOverSubstate;
	public function new(?playStateBoyfriend:Character = null)
	{
		if(playStateBoyfriend != null && playStateBoyfriend.curCharacter == characterName) //Avoids spawning a second boyfriend cuz animate atlas is laggy
		{
			this.boyfriend = playStateBoyfriend;
		}
		super();
	}

	/** Los personajes que llevan el dibujo del BF por defecto (los `vs-bf*` dicen su `vs-bf-dead` en el chart). */
	static final DEFAULT_BF:Array<String> = ['bf', 'entity-bf'];

	public static function resetVariables() {
		characterName = 'bf-dead';
		// el BF por defecto es el de Mario's Madness desde el 23/12/2026, con su game over (tools/ports/default_skins.py)
		if (PlayState.SONG != null && DEFAULT_BF.contains(PlayState.SONG.player1)) characterName = 'bf-mm-dead';
		deathSoundName = 'fnf_loss_sfx';
		loopSoundName = 'gameOver';
		endSoundName = 'gameOverEnd';
		deathDelay = 0;
		custom = null;
		centeredZoom = 0;

		var _song = PlayState.SONG;
		if(_song != null)
		{
			if(_song.gameOverChar != null && _song.gameOverChar.trim().length > 0) characterName = _song.gameOverChar;
			if(_song.gameOverSound != null && _song.gameOverSound.trim().length > 0) deathSoundName = _song.gameOverSound;
			if(_song.gameOverLoop != null && _song.gameOverLoop.trim().length > 0) loopSoundName = _song.gameOverLoop;
			if(_song.gameOverEnd != null && _song.gameOverEnd.trim().length > 0) endSoundName = _song.gameOverEnd;
		}
	}

	/**
	 * El game over por defecto, la calavera del cuchillo: con la musica de Mario's Madness para ese mismo dibujo (`bfexenewdeath`), sin las voces
	 * (el usuario, 24/12/2026). Si la cancion o su escenario ponen su propia musica, se queda la suya.
	 */
	static inline final MARIO_DEAD:String = 'characters/bf-mm-dead';
	/** Cada cuanto repite 'deathLoop' el mod, a 120 BPM. */
	static inline final MARIO_LOOP:Float = 3;
	var marioLoop:Float = -1;

	/** Las canciones de Vocaloid con el game over por defecto: un video meme con su sonido, sin el golpe ni la musica (el usuario, 24/12/2026). */
	function useVocaloidVideo()
	{
		if (custom != null || deathSoundName != 'fnf_loss_sfx' || loopSoundName != 'gameOver') return;
		custom = VocaloidGameOver.find();
		if (custom != null) deathSoundName = loopSoundName = endSoundName = '';
	}

	function useMarioSounds()
	{
		if (custom != null || boyfriend.imageFile != MARIO_DEAD || loopSoundName != 'gameOver' || endSoundName != 'gameOverEnd') return;
		loopSoundName = 'mario_madness/mario_gameovernew';
		endSoundName = 'mario_madness/mario_retry';
		if (boyfriend.hasAnimation('deathLoop')) boyfriend.animation.getByName('deathLoop').looped = false;
		marioLoop = 0;
	}

	/** Donde estaban la camara y la cancion al morir, para los game over que dejan el escenario a la vista (Crossed Out). */
	public var songScroll(default, null):FlxPoint = new FlxPoint();
	public var songTime(default, null):Float = 0;

	var charX:Float = 0;
	var charY:Float = 0;

	var overlay:FlxSprite;
	var overlayConfirmOffsets:FlxPoint = FlxPoint.get();
	override function create()
	{
		instance = this;

		songScroll.copyFrom(FlxG.camera.scroll);
		songTime = Conductor.songPosition;
		Conductor.songPosition = 0;

		if(boyfriend == null)
		{
			boyfriend = new Character(PlayState.instance.boyfriend.getScreenPosition().x, PlayState.instance.boyfriend.getScreenPosition().y, characterName, true);
			boyfriend.x += boyfriend.positionArray[0] - PlayState.instance.boyfriend.positionArray[0];
			boyfriend.y += boyfriend.positionArray[1] - PlayState.instance.boyfriend.positionArray[1];
		}
		boyfriend.skipDance = true;
		add(boyfriend);
		useVocaloidVideo();
		if (custom == null && centeredZoom <= 0 && boyfriend.imageFile == MARIO_DEAD) centeredZoom = DEFAULT_ZOOM;
		useMarioSounds();

		// la calavera entra con el cuchillo clavandose, en su primer fotograma: se oye el tajo, y el golpe de siempre queda por debajo
		var knife:Bool = custom == null && boyfriend.imageFile == MARIO_DEAD && deathSoundName == 'fnf_loss_sfx';
		if(knife) FlxG.sound.play(Paths.sound('knife_death'));
		if(deathSoundName.length > 0) FlxG.sound.play(Paths.sound(deathSoundName), knife ? 0.45 : 1); // '' = sin sonido (game over propio)
		FlxG.camera.scroll.set();
		FlxG.camera.target = null;
		FlxG.camera.targetOffset.set(); // si la cancion tenia la camara desplazada, BF acababa a un lado (Yourself, su segunda mitad)

		if(boyfriend.hasAnimation('firstDeath')) boyfriend.playAnim('firstDeath');

		camFollow = new FlxObject(0, 0, 1, 1);
		camFollow.setPosition(boyfriend.getGraphicMidpoint().x + boyfriend.cameraPosition[0], boyfriend.getGraphicMidpoint().y + boyfriend.cameraPosition[1]);
		if (centeredZoom > 0) center();
		if (backend.Raymond.playing) camFollow.y += 110; // que su cuadro no tape a BF
		FlxG.camera.focusOn(new FlxPoint(FlxG.camera.scroll.x + (FlxG.camera.width / 2), FlxG.camera.scroll.y + (FlxG.camera.height / 2)));
		FlxG.camera.follow(camFollow, LOCKON, 0.01);
		if (centeredZoom > 0) FlxG.camera.snapToTarget();
		add(camFollow);
		
		PlayState.instance.setOnScripts('inGameOver', true);
		PlayState.instance.callOnScripts('onGameOverStart', []);
		if(loopSoundName.length > 0) FlxG.sound.music.loadEmbedded(Paths.music(loopSoundName), true);

		if(characterName == 'pico-dead')
		{
			overlay = new FlxSprite(boyfriend.x + 205, boyfriend.y - 80);
			overlay.frames = Paths.getSparrowAtlas('Pico_Death_Retry');
			overlay.animation.addByPrefix('deathLoop', 'Retry Text Loop', 24, true);
			overlay.animation.addByPrefix('deathConfirm', 'Retry Text Confirm', 24, false);
			overlay.antialiasing = ClientPrefs.data.antialiasing;
			overlayConfirmOffsets.set(250, 200);
			overlay.visible = false;
			add(overlay);

			boyfriend.animation.callback = function(name:String, frameNumber:Int, frameIndex:Int)
			{
				switch(name)
				{
					case 'firstDeath':
						if(frameNumber >= 36 - 1)
						{
							overlay.visible = true;
							overlay.animation.play('deathLoop');
							boyfriend.animation.callback = null;
						}
					default:
						boyfriend.animation.callback = null;
				}
			}

			if(PlayState.instance.gf != null && PlayState.instance.gf.curCharacter == 'nene')
			{
				var neneKnife:FlxSprite = new FlxSprite(boyfriend.x - 450, boyfriend.y - 250);
				neneKnife.frames = Paths.getSparrowAtlas('NeneKnifeToss');
				neneKnife.animation.addByPrefix('anim', 'knife toss', 24, false);
				neneKnife.antialiasing = ClientPrefs.data.antialiasing;
				neneKnife.animation.finishCallback = function(_)
				{
					remove(neneKnife);
					neneKnife.destroy();
				}
				insert(0, neneKnife);
				neneKnife.animation.play('anim', true);
			}
		}

		if(custom != null)
		{
			custom.sub = this;
			custom.create();
		}
		if (backend.Raymond.playing) raymondTaunts();

		super.create();
	}

	/** Pone el punto de la camara en mitad del dibujo que se queda en pantalla ('deathLoop'), y la camara sin el giro ni el zoom que llevara la cancion. */
	function center()
	{
		var first:String = boyfriend.getAnimationName();
		if (boyfriend.hasAnimation('deathLoop')) boyfriend.playAnim('deathLoop', true);
		var drawn:flixel.math.FlxRect = boyfriend.getScreenBounds(null, FlxG.camera);
		camFollow.setPosition(FlxG.camera.scroll.x + drawn.x + drawn.width / 2, FlxG.camera.scroll.y + drawn.y + drawn.height / 2);
		drawn.put();
		if (boyfriend.hasAnimation(first)) boyfriend.playAnim(first, true);
		FlxG.camera.angle = 0;
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = centeredZoom;
	}

	/** Lo que lleva parada en su ultimo fotograma la animacion de BF; -1 = aun no ha llegado. */
	var lastFrameTime:Float = -1;

	/** Si ha acabado la animacion de BF (ver `GameOverCustom.wholeLastFrame`). */
	public function animationOver():Bool
	{
		if (boyfriend.isAnimationNull() || !boyfriend.isAnimationFinished()) return false;
		return custom == null || !custom.wholeLastFrame || !boyfriend.isAnimateAtlas || lastFrameTime >= 1 / 24;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (boyfriend.isAnimationNull() || !boyfriend.isAnimationFinished()) lastFrameTime = -1;
		else lastFrameTime = lastFrameTime < 0 ? 0 : lastFrameTime + elapsed;

		PlayState.instance.callOnScripts('onUpdate', [elapsed]);
		if(custom != null) custom.update(elapsed);

		var justPlayedLoop:Bool = false;
		if ((custom == null || custom.autoLoop) && boyfriend.getAnimationName() == 'firstDeath' && animationOver())
		{
			boyfriend.playAnim('deathLoop');
			if(overlay != null && overlay.animation.exists('deathLoop'))
			{
				overlay.visible = true;
				overlay.animation.play('deathLoop');
			}
			justPlayedLoop = true;
		}
		else if (marioLoop >= 0 && !isEnding && boyfriend.getAnimationName() == 'deathLoop' && (marioLoop += elapsed) >= MARIO_LOOP)
		{
			marioLoop -= MARIO_LOOP;
			boyfriend.playAnim('deathLoop', true);
		}

		if(!isEnding)
		{
			if (controls.ACCEPT)
			{
				if(custom == null || custom.canConfirm())
					endBullshit();
			}
			else if (controls.BACK && (!backend.Raymond.playing || backend.RaymondFinale.canLeave()))
			{
				exitToMenu();
			}
			else if (justPlayedLoop)
			{
				switch(PlayState.SONG.stage)
				{
					case 'tank':
						coolStartDeath(0.2);
						
						var exclude:Array<Int> = [];
						//if(!ClientPrefs.cursing) exclude = [1, 3, 8, 13, 17, 21];
	
						FlxG.sound.play(Paths.sound('jeffGameover/jeffGameover-' + FlxG.random.int(1, 25, exclude)), 1, false, null, true, function() {
							if(!isEnding)
							{
								FlxG.sound.music.fadeIn(0.2, 1, 4);
							}
						});

					default:
						coolStartDeath();
				}
			}
			
			if (FlxG.sound.music.playing)
			{
				Conductor.songPosition = FlxG.sound.music.time;
			}
		}
		PlayState.instance.callOnScripts('onUpdatePost', [elapsed]);
	}

	/** Raymond se burla debajo, sin su dibujo; de vez en cuando se le oye la risa. No hay «volver»: solo reintentar. */
	var taunts:objects.RaymondDialogue;
	function raymondTaunts()
	{
		var finale:Bool = backend.RaymondFinale.playing != null; // You Are, en su final: otras frases y otra cuenta
		var tries:Int = finale ? PlayState.deathCounter : backend.Raymond.count('raymondTries');
		var dialogue:objects.RaymondDialogue = new objects.RaymondDialogue(90, 500, 1100, 196);
		taunts = dialogue;
		dialogue.visible = false;
		dialogue.cameras = [PlayState.instance.camOther];
		add(dialogue);
		new FlxTimer().start(1.4, function(_)
		{
			if (isEnding) return;
			if (tries % 4 == 2) FlxG.sound.play(Paths.sound('raymond/laugh_short'), 1);
			dialogue.say(finale ? backend.RaymondFinale.gameOverLine() : backend.Raymond.gameOverLine(tries));
		});
	}

	public var isEnding(default, null):Bool = false;

	/** Lo que hace BACK: sale al mapa (si se vino de él), al modo historia o a Freeplay. */
	public function exitToMenu():Void
	{
		if (isEnding) return;
		isEnding = true;
		if(custom != null) custom.leave();
		#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
		FlxG.camera.visible = false;
		FlxG.sound.music.stop();
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;
		PlayState.chartingMode = false;

		Mods.loadTopMod();
		if (backend.RaymondFinale.playing != null) backend.RaymondFinale.leave(true); // You Are espera en el nodo de Unbeatable
		else if (backend.Shops.dueling != null) backend.Shops.duelOver(false); // a la tienda: se puede repetir cuando se quiera
		else if (states.OverworldState.fromOverworld)
		{
			states.OverworldState.backToOverworld(); // el mapa pone su musica
		}
		else
		{
			if (PlayState.isStoryMode)
				MusicBeatState.switchState(new StoryMenuState());
			else
				MusicBeatState.switchState(new FreeplayState());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
		}
		PlayState.instance.callOnScripts('onGameOverConfirm', [false]);
	}

	function coolStartDeath(?volume:Float = 1):Void
	{
		if(loopSoundName.length == 0) return; // sin musica de game over
		FlxG.sound.music.play(true);
		FlxG.sound.music.volume = volume;
	}

	/** 'deathLoop' y la música del game over (lo que hace la clase base al acabar 'firstDeath'). */
	public function startDeathLoop(?volume:Float = 1):Void
	{
		if(boyfriend.hasAnimation('deathLoop')) boyfriend.playAnim('deathLoop', true);
		coolStartDeath(volume);
	}

	/** Corta la musica del game over y pone la final. Al confirmar, o cuando lo pide el game over propio (`GameOverCustom.lateEnd`). */
	public function playEnd():Void
	{
		FlxG.sound.music.stop();
		if(endSoundName.length > 0) FlxG.sound.play(Paths.music(endSoundName));
	}

	function endBullshit():Void
	{
		if (!isEnding)
		{
			isEnding = true;
			if (backend.Raymond.lostForGood()) // la tercera muerte en Killbind: no se repite, y ella se rie
			{
				FlxG.sound.music.stop();
				if (taunts != null) taunts.visible = false;
				PlayState.deathCounter = 0;
				PlayState.seenCutscene = false;
				FlxG.camera.fade(FlxColor.BLACK, 0.6, false, function()
				{
					Mods.loadTopMod();
					backend.Raymond.songOver(false);
				});
				return;
			}
			if(custom != null) custom.confirm();
			if(boyfriend.hasAnimation('deathConfirm'))
				boyfriend.playAnim('deathConfirm', true);
			else if(boyfriend.hasAnimation('deathLoop'))
				boyfriend.playAnim('deathLoop', true);

			if(overlay != null && overlay.animation.exists('deathConfirm'))
			{
				overlay.visible = true;
				overlay.animation.play('deathConfirm');
				overlay.offset.set(overlayConfirmOffsets.x, overlayConfirmOffsets.y);
			}
			if(custom == null || !custom.lateEnd) playEnd();
			new FlxTimer().start(custom != null ? custom.endFadeDelay : 0.7, function(tmr:FlxTimer)
			{
				FlxG.camera.fade(FlxColor.BLACK, custom != null ? custom.endFadeTime : marioLoop >= 0 ? 1.3 : 2, false, function()
				{
					backend.Checkpoints.retry(); // los duelos largos vuelven al principio de la parte
					MusicBeatState.resetState();
				});
			});
			PlayState.instance.callOnScripts('onGameOverConfirm', [true]);
		}
	}

	override function destroy()
	{
		instance = null;
		super.destroy();
	}
}
