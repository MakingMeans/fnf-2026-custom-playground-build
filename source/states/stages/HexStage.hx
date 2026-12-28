package states.stages;

import openfl.filters.ShaderFilter;
import objects.Character;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.HexHUD;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Glitcher de Hex V3 (V-Slice "Preview #4", de KadeDev): la clasica y la "2026 Ver." (tools/ports/hex.py, 18/12/2026).
 * Lo comun de V-Slice (props, camara, eventos) lo hace VSliceStage; aqui, lo de los scripts del mod:
 *  - songs/glitcher/glitcher.hxc: en los pulsos 144-208 y 272-336 Hex y BF pasan a ser "de cable" (los cambia el
 *    chart con "Change Character"); con ellos sale el fondo de cable (wireBack), se van el suelo y GF, y la camara
 *    destella en rojo al entrar y al salir. Como SwitchCharacters del mod, el nuevo sigue la animacion del de antes.
 *  - modules/CharacterRim (cppia-src/kade/hex/modules/CharacterRim.hx): el borde de luz "glitcher" de BF y GF
 *    (shaders/hex-character-rim.frag con las tablas de color de images/hex/looks y los valores del mod).
 *  - HUD de Hex y Kade Engine (HexHUD) y su game over de pantalla azul (HexGameOver).
 */
@:access(states.PlayState)
class HexStage extends VSliceStage
{
	static inline var RIM_GAIN_SCALE:Float = 0.5;

	var wireBack:FlxSprite;
	var front:FlxSprite;
	var swapped:Bool;
	var hud:HexHUD;
	var barsCam:FlxCamera;
	var rimChars:Array<Character>;
	var rimShaders:Array<ErrorHandledRuntimeShader>;
	var lastBf:Character;
	var lastDad:Character;
	var gameOver:HexGameOver;

	override function create()
	{
		super.create();
		swapped = false;
		rimChars = [];
		rimShaders = [];
		wireBack = props.get('wireBack');
		front = props.get('stageFront');
		if (wireBack != null) wireBack.visible = false;
		gameOver = new HexGameOver();
		GameOverSubstate.custom = gameOver;
	}

	override function createPost()
	{
		super.createPost();
		// la pantalla azul pone sus sonidos (la musica, gameOverLoop del chart)
		GameOverSubstate.deathSoundName = '';
		GameOverSubstate.endSoundName = '';
		if (ClientPrefs.data.shaders)
		{
			addRim(boyfriend, 'bf-old-glitcher', 6);
			// el BF que vuelve de la parte de cable es otro (lo carga "Change Character"): el mismo borde, o sale sin la luz del escenario
			for (other in play.boyfriendMap) if (other != boyfriend && other.curCharacter == boyfriend.curCharacter) addRim(other, 'bf-old-glitcher', 6);
			addRim(gf, 'gf-old-glitcher', 4);
		}
		barsCam = new FlxCamera();
		barsCam.bgColor = 0;
		insertCamera(barsCam, camGame);
		hud = new HexHUD(play, barsCam);
		lastBf = boyfriend;
		lastDad = dad;
	}

	// ------------------------------------------------------------------ borde de luz (CharacterRim)
	function addRim(char:Character, look:String, gain:Float)
	{
		if (char == null) return;
		var shader:ErrorHandledRuntimeShader = play.createRuntimeShader('hex-character-rim');
		var inner = Paths.image('hex/looks/$look-inner');
		var rim = Paths.image('hex/looks/$look-rim');
		if (shader == null || inner == null || rim == null) return;
		// sin cambios de look en Glitcher: el "de" y el "a" son el mismo
		shader.setSampler2D('lutInner', inner.bitmap);
		shader.setSampler2D('lutInnerTo', inner.bitmap);
		shader.setSampler2D('lutRim', rim.bitmap);
		shader.setSampler2D('lutRimTo', rim.bitmap);
		shader.setFloat('uRimGain', gain * RIM_GAIN_SCALE);
		shader.setFloat('uRimGainTo', gain * RIM_GAIN_SCALE);
		shader.setFloat('uBlend', 0);
		shader.setFloat('uStrength', 1);
		shader.setFloat('uRimAmount', 0.95);
		shader.setFloat('uRimSpread', 3);
		shader.setFloat('uRimCurve', 1.5);
		shader.setFloat('uGlowCurve', 0.6);
		shader.setFloat('uGlowAmount', 0.45);
		shader.setFloat('uTaps', 32);
		char.shader = shader;
		rimChars.push(char);
		rimShaders.push(shader);
		updateRim(rimChars.length - 1);
	}

	/** CharacterRim.refresh: el rectangulo del fotograma en el atlas (el borde se mide dentro de el). */
	function updateRim(i:Int)
	{
		var char:Character = rimChars[i];
		if (char.frame == null || char.frame.uv == null || char.frame.parent == null) return;
		var sh = rimShaders[i];
		var uv = char.frame.uv; // flixel 5: x, y = izquierda, arriba; width, height = derecha, abajo
		sh.setFloat('uFrameLeft', uv.x);
		sh.setFloat('uFrameTop', uv.y);
		sh.setFloat('uFrameRight', uv.width);
		sh.setFloat('uFrameBottom', uv.height);
		sh.setFloat('uSheetWidth', char.frame.parent.width);
		sh.setFloat('uSheetHeight', char.frame.parent.height);
	}

	// ------------------------------------------------------------------ cambio de personajes (glitcher.hxc)
	override function beatHit()
	{
		super.beatHit();
		setSwapped((curBeat >= 144 && curBeat < 208) || (curBeat >= 272 && curBeat < 336));
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'Change Character') return;
		var isDad:Bool = value1.toLowerCase().trim() == 'dad';
		var old:Character = isDad ? lastDad : lastBf;
		var now:Character = isDad ? dad : boyfriend;
		carryAnimation(old, now);
		if (isDad) lastDad = now;
		else lastBf = now;
		if (value2.startsWith('hex-wire')) setSwapped(true);
		else if (value2 == 'hex-glitcher') setSwapped(false);
	}

	/** SwitchCharacters.carryAnimation: la misma animacion y el mismo fotograma (si no la tiene, el idle). */
	function carryAnimation(from:Character, to:Character)
	{
		if (from == null || to == null || from == to || from.animation.curAnim == null) return;
		var name:String = from.getAnimationName();
		if (!to.hasAnimation(name))
		{
			to.dance();
			return;
		}
		to.playAnim(name, true);
		if (to.animation.curAnim != null)
		{
			to.animation.curAnim.curFrame = from.animation.curAnim.curFrame;
			to.animation.curAnim.paused = from.animation.curAnim.paused;
		}
		to.holdTimer = from.holdTimer;
		to.specialAnim = from.specialAnim;
	}

	function setSwapped(to:Bool)
	{
		if (swapped == to) return;
		if (ClientPrefs.data.flashing) camGame.flash(0xFFFF0000, 1);
		swapped = to;
		if (gf != null) gf.visible = !to;
		if (wireBack != null) wireBack.visible = to;
		if (front != null) front.visible = !to;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		for (i in 0...rimChars.length) updateRim(i);
		if (hud != null) hud.update(elapsed);
		lastBf = boyfriend;
		lastDad = dad;
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		// HexGameOverMenu: "N% complete" (la posicion de la cancion al morir)
		if (Std.isOfType(SubState, GameOverSubstate) && gameOver != null)
			gameOver.percentage = play.songLength > 0 ? Conductor.songPosition / play.songLength : 0;
	}
}

/**
 * Game over de Hex V3 (cppia-src/kade/hex/substates/HexGameOverMenu.hx): pantalla azul. La pantalla parpadea de negro
 * a azul cada vez mas deprisa (sin parpadeo si los destellos estan apagados: se aclara poco a poco), sale el texto
 * con el "% complete" y, cuando acaba su sonido, la musica, "Retry" y "Quit" (izquierda y derecha para elegir; la
 * seleccion es un cuadro que tiembla e invierte los colores, shaders/hex-persona-quad.frag). Reintentar: el boton se
 * encoge, sale la pantalla de "reiniciando" y a los 2,6 s se funde a negro. Quit (o ATRAS) vuelve como siempre.
 * El personaje del game over es uno vacio (vocaloid-blank): en el mod no hay animacion de muerte.
 */
class HexGameOver extends GameOverCustom
{
	static final QUADS:Array<Array<Float>> = [
		[949, 400, 995, 345, 1047, 390, 955, 436],
		[1107, 407, 1138, 355, 1186, 384, 1147, 423]
	];
	static inline var BLUE:FlxColor = 0xFF0078D7;

	public var percentage:Float = 0;

	var cam:FlxCamera;
	var voidBg:FlxSprite;
	var screen:FlxSprite;
	var retryScreen:FlxSprite;
	var percentText:FlxText;
	var retryButton:FlxSprite;
	var quitText:FlxText;
	var loss:FlxSound;

	var quad:ErrorHandledRuntimeShader;
	var quadOn:Bool = false;
	var mix:Float = 0;
	var time:Float = 0;
	var lerpStart:Float = 0;
	var quadFrom:Array<Float>;
	var quadTo:Array<Float>;
	var quadNow:Array<Float>;

	var doFlash:Bool = true;
	var timer:Float = 0;
	var speed:Float = 0.75;
	var selected:Int = 0;
	var played:Bool = false;
	var fadeOut:Bool = false;
	var chosen:Bool = false;
	var retryTimer:Float = 0;
	var fading:Bool = false;

	public function new()
	{
		super();
		autoLoop = false;
		// reintentar: 0,5 s el boton, 1 s la pantalla de reinicio y 2,6 s quieta; luego el fundido (la camara del juego
		// queda debajo de la pantalla azul: el fundido que se ve es el de `cam`)
		endFadeDelay = 4.1;
		endFadeTime = 0.5;
	}

	override function create()
	{
		cam = new FlxCamera();
		cam.bgColor = 0;
		FlxG.cameras.add(cam, false);
		doFlash = ClientPrefs.data.flashing;

		voidBg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		voidBg.color = FlxColor.BLACK;
		screen = new FlxSprite().loadGraphic(Paths.image('hex/gameover/screen'));
		screen.visible = false;
		retryScreen = new FlxSprite().loadGraphic(Paths.image('hex/gameover/screenRetry'));
		retryScreen.visible = false;
		retryScreen.alpha = 0;
		var font:String = Paths.font('hex-segoeui.ttf');
		percentText = new FlxText(135, FlxG.height - 325, 0, Math.floor(percentage * 100) + '% complete');
		percentText.setFormat(font, 24, FlxColor.WHITE, LEFT);
		percentText.visible = false;
		retryButton = new FlxSprite(FlxG.width / 2 + 315, FlxG.height - 345);
		retryButton.frames = Paths.getSparrowAtlas('hex/gameover/retry');
		retryButton.animation.addByPrefix('idle', 'retryStatic', 24, false);
		retryButton.animation.addByPrefix('press', 'retrySelected', 24, false);
		retryButton.animation.play('idle');
		retryButton.alpha = 0;
		quitText = new FlxText(retryButton.x + 145, retryButton.y - 10, 0, 'Quit');
		quitText.setFormat(font, 36, FlxColor.WHITE, LEFT);
		quitText.alpha = 0;
		if (!doFlash)
		{
			screen.alpha = 0;
			percentText.alpha = 0;
		}
		for (obj in [voidBg, screen, retryScreen, percentText, retryButton, quitText])
		{
			obj.scrollFactor.set();
			obj.antialiasing = ClientPrefs.data.antialiasing;
			obj.cameras = [cam];
			sub.add(obj);
		}

		quadNow = QUADS[0].copy();
		quadFrom = QUADS[0].copy();
		quadTo = QUADS[0].copy();
		if (ClientPrefs.data.shaders && PlayState.instance != null)
		{
			quad = PlayState.instance.createRuntimeShader('hex-persona-quad');
			if (quad != null)
			{
				quad.setFloat('uMix', 0);
				quad.setFloat('uTime', 0);
				quad.setBool('uEnabled', false);
				quad.setFloat('jitterAmount', 0.009);
				quad.setFloatArray('uColor1', [0, 120 / 255, 215 / 255]);
				quad.setFloatArray('uColor2', [185 / 255, 1, 251 / 255]);
				quad.setFloatArray('uColor3', [1, 1, 1]);
				quad.setFloatArray('uGameSize', [FlxG.width, FlxG.height]);
				cam.filters = [new ShaderFilter(quad)];
			}
		}
		updateQuad(0);

		loss = FlxG.sound.play(Paths.sound('hex/hex_gameover_loss'), 1, false, null, true, onLossDone);
	}

	function onLossDone()
	{
		loss = null;
		if (sub == null || sub.isEnding) return;
		sub.startDeathLoop();
		played = true;
		mix = 0;
		quadOn = true;
	}

	function select(index:Int)
	{
		selected = index;
		quadFrom = quadNow.copy();
		quadTo = QUADS[selected].copy();
		lerpStart = time;
	}

	/** PersonaSelection.updateShader: las esquinas van al cuadro elegido en 0,09 s. */
	function updateQuad(elapsed:Float)
	{
		time += elapsed;
		var t:Float = Math.min(1, (time - lerpStart) / 0.09);
		for (i in 0...8) quadNow[i] = FlxMath.lerp(quadFrom[i], quadTo[i], t);
		if (quad == null)
		{
			// sin shaders: la opcion que no esta elegida, en gris
			retryButton.color = selected == 0 || !quadOn ? FlxColor.WHITE : FlxColor.GRAY;
			quitText.color = selected == 1 || !quadOn ? FlxColor.WHITE : FlxColor.GRAY;
			return;
		}
		quad.setFloat('uTime', time);
		quad.setFloat('uMix', FlxMath.bound(mix, 0, 1));
		quad.setBool('uEnabled', quadOn);
		for (i in 0...4) quad.setFloatArray('uPos' + (i + 1), [quadNow[i * 2], quadNow[i * 2 + 1]]);
	}

	override function update(elapsed:Float)
	{
		updateQuad(elapsed);
		var controls:Controls = Controls.instance;
		if (played && retryButton.alpha < 1 && !fadeOut)
		{
			retryButton.alpha += elapsed;
			quitText.alpha += elapsed;
			mix += elapsed;
		}
		else if (played && !fadeOut && !chosen && !sub.isEnding)
		{
			if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
			{
				select(1 - selected);
				FlxG.sound.play(Paths.sound('hex/title_select'));
			}
			else if (controls.ACCEPT && selected == 1)
			{
				chosen = true;
				quadOn = false;
				FlxG.sound.play(Paths.sound('hex/title_click'));
				sub.exitToMenu();
				return;
			}
		}
		else if (fadeOut)
		{
			retryButton.alpha -= elapsed * 1.5;
			if (retryButton.alpha < 0.25)
			{
				retryScreen.visible = true;
				retryScreen.alpha += elapsed;
				if (retryScreen.alpha >= 1)
				{
					retryTimer += elapsed;
					if (retryTimer > 2.6 && !fading)
					{
						fading = true;
						cam.fade(FlxColor.BLACK, endFadeTime);
					}
				}
			}
			quitText.alpha -= elapsed * 4;
			mix -= elapsed * 4;
			screen.alpha -= elapsed * 4;
			percentText.alpha -= elapsed * 4;
			var c:FlxColor = voidBg.color;
			if (c.blue > 0 || c.green > 0)
				voidBg.color = FlxColor.fromRGB(0, Std.int(FlxMath.lerp(c.green, 0, elapsed * 4)), Std.int(FlxMath.lerp(c.blue, 0, elapsed * 4)));
			else
				voidBg.color = FlxColor.BLACK;
		}
		if (fadeOut) return;

		if (speed > 0)
		{
			if (doFlash)
			{
				timer += elapsed;
				speed -= elapsed * 0.5;
				var tSpeed:Float = 0.4 - (0.4 * (1 - (speed / 0.85)));
				if (timer >= Math.max(tSpeed, 0.06))
				{
					voidBg.color = voidBg.color == BLUE ? FlxColor.BLACK : BLUE;
					timer = 0;
				}
			}
			else
			{
				speed -= elapsed * 0.5;
				var t:Float = Math.min(1, 1 - (speed / 0.75));
				voidBg.color = FlxColor.fromRGB(0, Std.int(FlxMath.lerp(0, 120, t)), Std.int(FlxMath.lerp(0, 215, t)));
			}
		}
		else if (!screen.visible)
		{
			percentText.visible = true;
			screen.visible = true;
		}
		else
		{
			voidBg.color = BLUE;
			if (screen.alpha < 1)
			{
				screen.alpha += elapsed * 0.5;
				percentText.alpha += elapsed * 0.5;
			}
		}
	}

	override function canConfirm():Bool
		return played && !fadeOut && !chosen && selected == 0 && retryButton.alpha >= 1;

	override function confirm()
	{
		fadeOut = true;
		quadOn = false;
		retryButton.animation.play('press');
		retryButton.offset.set(320, 345);
		FlxG.sound.play(Paths.sound('hex/hex_gameover_pressed'));
	}

	override function leave()
	{
		if (loss != null) loss.stop();
		loss = null;
	}
}
