package states.stages.objects;

import flixel.animation.FlxAnimation;
import flixel.math.FlxRect;
import flixel.text.FlxText.FlxTextFormat;
import flixel.util.FlxStringUtil;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * HUD de Friday Night Dustin' (mod de Codename Engine, 17/11/2026), port de sus scripts globales:
 *  - songs/ui_healthbar.hx: barra de vida con piel por escenario (`images/dustin/ui/healthbar_<piel>` y, si existe,
 *    `healthbar_fill_<piel>`; si no, un relleno blanco de ancho - 92 x 18), rellena con el color de cada personaje en
 *    color plano y recortada segun la vida (que se suaviza: 1/4 por fotograma a 60 FPS). Iconos de 150x150 a escala
 *    0.9 que siguen el corte; al perder vida el del jugador tiembla, se pone en su fotograma de perder y se tine de rojo
 *    (shader iconshader) y su color de la barra pasa por el rojo `hurtColor`. `reverseIcons` (Thermal Shock): la barra
 *    y los iconos volteados, el jugador a la izquierda.
 *  - songs/ui_timebar.hx: barra de tiempo con piel, "0:00 / 0:00" en DTM-Mono, el tiempo del color del jugador.
 *    `timeLengthOverride` miente sobre la duracion (Cornered).
 *  - songs/ui_ratings.hx: textos Score / Misses / Accuracy de Codename en DTM-Mono con el color de la cancion y las
 *    letras del mod (F, E, D, C, B, A, S, =)); calificaciones (`images/dustin/ratings`) que saltan junto a la flecha
 *    pulsada con escalas, giros y caidas al azar.
 *  - songs/ui_titlecards.hx + DialogueBoxBG.hx + FunkinTypeText.hx: el rotulo Undertale (recuadro con borde, titulo en
 *    fallen-down, raya que se abre y creditos letra a letra con sonido), en camHUD2; mientras sale, la barra de vida
 *    se desvanece.
 * Codename volteaba la camara del HUD en downscroll (solo las posiciones, no las imagenes): aqui se calcula igual.
 * Todo en camHUD salvo el rotulo (camara propia del escenario, `overlayCam`).
 */
@:access(states.PlayState)
class DustinHUD
{
	/** comboRatings del mod: [minimo, letra, color]. */
	static final LETTERS:Array<Array<Dynamic>> = [
		[0, 'F', 0xFFFF4444], [0.5, 'E', 0xFFFF8844], [0.7, 'D', 0xFFFFAA44], [0.8, 'C', 0xFFFFFF44],
		[0.85, 'B', 0xFFAAFF44], [0.9, 'A', 0xFF88FF44], [0.95, 'S', 0xFF44FFFF], [1, '=)', 0xFFFE3A3A]
	];
	static inline final RATING_SCALE:Float = 0.5;
	static inline final RATING_POOL:Int = 40;
	static inline final HEALTH_LOSS_COOLDOWN:Float = 0.2;

	var play:PlayState;
	var downscroll:Bool;
	var overlayCam:FlxCamera;

	/** Color de la cancion (mainColor del meta): textos, calificaciones, rotulo, pausa. */
	public var color:FlxColor;
	public var reverseIcons:Bool = false;
	public var noMissIconAnim:Bool = false;
	public var hurtColor:FlxColor = 0xFF7F0000;
	/** > 0: duracion que dice la barra de tiempo (ms). */
	public var timeLengthOverride:Float = -1;
	/** Desplazamiento de icono (data/<cancion>/dustin.json "iconOffsets": los XML de icono del mod). */
	public var iconOffsets:Map<String, Array<Float>> = new Map();

	// barra de vida
	public var healthBG:FlxSprite;
	public var healthFills:Array<FlxSprite>;
	public var iconP1:FlxSprite;
	public var iconP2:FlxSprite;
	var iconShader:ErrorHandledRuntimeShader;
	var healthColors:Array<FlxColor> = [FlxColor.RED, FlxColor.LIME];
	var lerpedHealth:Float;
	var healthPercent:Float;
	var lastHealth:Float;
	var lossTimer:Float = 0;
	var hurtRatio:Float = 0;
	var hurtTween:FlxTween;
	var clips:Array<FlxRect>;
	var healthSkin:String;
	var bgUpY:Float;

	// barra de tiempo
	public var timeBG:FlxSprite;
	public var timeFills:Array<FlxSprite>;
	public var timeTxt:FlxText;
	var timeClips:Array<FlxRect>;
	var lerpedTime:Float = 0;
	var timeEnabled:Bool;

	// textos
	public var scoreTxt:FlxText;
	public var missesTxt:FlxText;
	public var accuracyTxt:FlxText;
	var lastAccuracy:String = '';

	// calificaciones
	var ratings:Array<FlxSprite> = [];
	var nextRating:Int = 0;

	// rotulo
	public var titleCard:DustinTitleCard;
	var titleAlphas:Array<Float>;

	/** Grupo de iconos del rival (Cornered: Sans y Undyne juntos), o null. */
	public var iconGroup:DustinIconGroup;

	/** El hueso sobre la barra de vida de boneHealth.hx (Cornered), o null si la cancion no lo crea (`createBone`). */
	public var bone:FlxSprite;
	/** boneAppear del mod: el hueso esta puesto (el escenario baja la vida y los aciertos curan menos mientras tanto). */
	public var boneAlive:Bool = false;
	/** Alto del primer fotograma del hueso (bone.height del mod: lo que usa Codename para voltearlo en downscroll). */
	static inline final BONE_HEIGHT:Float = 199;
	/** boneHealthLimit del mod: el hueso baja la vida hasta este tanto por uno de la barra. */
	public static inline final BONE_HEALTH_LIMIT:Float = 0.55;

	/** false = la barra de vida no se desvanece mientras sale el rotulo (doHealthbarFade del mod; Broken Reality). */
	public var titleFadesHealth:Bool = true;

	/**
	 * Desplaza en vertical todo el bloque del HUD (barras de vida y de tiempo, iconos y textos): moveHUD de
	 * strumDirectionChange.hx en Broken Reality (la barra se va arriba cuando las flechas bajan). En pantalla.
	 */
	public var offsetY(default, set):Float = 0;

	function set_offsetY(value:Float):Float
	{
		var delta:Float = value - offsetY;
		offsetY = value;
		if (delta != 0)
			for (spr in blockSprites()) if (spr != null) spr.y += delta;
		return value;
	}

	/** Lo que mueve offsetY directamente (los iconos y el texto del tiempo se recolocan solos en cada fotograma). */
	function blockSprites():Array<FlxSprite>
		return [healthBG, healthFills[0], healthFills[1], timeBG, timeFills[0], timeFills[1], scoreTxt, missesTxt, accuracyTxt];

	/** Colores del relleno de la barra de tiempo [hecho, falta] (null = el del jugador y negro; timeBarColors del mod). */
	public var timeColors:Array<FlxColor> = null;
	/** Desplazamiento del icono del jugador al dibujarlo (Broken Reality, almas: va centrado en el corte). */
	public var iconP1Shift:Float = 0;

	/** Color de la barra de vida de un lado (0 = rival, 1 = jugador). */
	public function barColor(side:Int):FlxColor
		return ogColors[side];

	/** Cambia el color de un lado de la barra de vida (healthBarColors / ogHealthColors del mod; 0 = no se ve). */
	public function setBarColor(side:Int, color:FlxColor)
		ogColors[side] = healthColors[side] = color;

	/** Tinte del icono del jugador al perder vida (iconshader; Broken Reality lo pone rojo puro). */
	public function setHurtTint(r:Float, g:Float, b:Float)
	{
		if (iconShader != null) iconShader.setFloatArray('color', [r, g, b]);
	}

	public function new(play:PlayState, overlayCam:FlxCamera, color:FlxColor, healthSkin:String, timeSkin:String,
			?iconOffsets:Map<String, Array<Float>>)
	{
		this.play = play;
		if (iconOffsets != null) this.iconOffsets = iconOffsets;
		this.overlayCam = overlayCam;
		this.color = color;
		downscroll = ClientPrefs.data.downScroll;
		timeEnabled = ClientPrefs.data.timeBarType != 'Disabled';

		// la del mod va debajo de las flechas (la crea en create, antes de las strumlines)
		createTimeBar(timeSkin);
		createHealthBar(healthSkin);
		createTexts();
		for (i in 0...RATING_POOL)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.frames = Paths.getSparrowAtlas('dustin/ratings');
			for (name in ['sick', 'good', 'bad', 'shit']) spr.animation.addByPrefix(name, name, 1, true);
			spr.animation.play('good', true);
			spr.scale.set(RATING_SCALE, RATING_SCALE);
			spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [play.camHUD];
			spr.kill();
			play.add(spr);
			ratings.push(spr);
		}

		// lo de Psych que sustituye este HUD
		play.healthBar.visible = play.scoreTxt.visible = play.iconP1.visible = play.iconP2.visible = false;
		play.timeBar.visible = play.timeTxt.visible = false;
		play.showRating = play.showComboNum = play.showCombo = false;

		lerpedHealth = lastHealth = play.health;
		healthPercent = FlxMath.bound(play.health / 2 * 100, 0, 100);
		refreshColors();
		if (Curses.hudHidden())
			for (spr in hudElements()) spr.visible = false;
	}

	// ------------------------------------------------------------------ creacion
	static function crispy(txt:FlxText):FlxText
	{
		// textCrispy del mod: fuentes pixel sin suavizado
		txt.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
		txt.textField.sharpness = 400;
		txt.antialiasing = false;
		return txt;
	}

	/** Mismo y en downscroll (Codename voltea las posiciones de camHUD: y' = alto - y - alto del objeto). */
	inline function flipY(y:Float, height:Float):Float
		return downscroll ? FlxG.height - y - height : y;

	function hudSprite(?graphic:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		if (graphic != null) spr.loadGraphic(Paths.image(graphic));
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [play.camHUD];
		return spr;
	}

	function createHealthBar(skin:String)
	{
		healthSkin = skin;
		healthBG = hudSprite();
		healthFills = [hudSprite(), hudSprite()];
		clips = [FlxRect.get(), FlxRect.get()];
		loadHealthSkin(skin);
		for (fill in healthFills) play.add(fill);
		play.add(healthBG);
		iconP1 = makeIcon(play.boyfriend.healthIcon, true);
		iconP2 = makeIcon(play.dad.healthIcon, false);
		play.add(iconP2);
		play.add(iconP1);
		if (ClientPrefs.data.shaders)
		{
			iconShader = play.createRuntimeShader('dustin-iconshader');
			iconShader.setFloat('minBrightness', 0.2);
			iconShader.setFloatArray('color', [0.5, 0, 0]);
			iconShader.setFloat('ratio', 0);
			iconP1.shader = iconShader;
		}
	}

	/** createHealthBG / createHealthFill del mod (tambien para "Change Health Time Bar"). */
	public function loadHealthSkin(skin:String)
	{
		healthSkin = skin;
		var key:String = 'dustin/ui/healthbar_' + skin;
		if (Paths.fileExists('images/$key.png', IMAGE)) healthBG.loadGraphic(Paths.image(key));
		else healthBG.makeGraphic(600, 64, FlxColor.BLACK);
		healthBG.screenCenter(X);
		bgUpY = FlxG.height * 0.8 - 12;
		healthBG.y = flipY(bgUpY, healthBG.height) + offsetY;
		var width:Float = healthBG.width > 92 ? healthBG.width : 600;
		var fillKey:String = 'dustin/ui/healthbar_fill_' + skin;
		for (fill in healthFills)
		{
			if (Paths.fileExists('images/$fillKey.png', IMAGE)) fill.loadGraphic(Paths.image(fillKey));
			else fill.makeGraphic(Std.int(Math.max(1, width - 92)), 18, FlxColor.WHITE);
			fill.screenCenter(X);
			fill.y = healthBG.y + 32; // en downscroll el mod sumaba 25 antes de voltear: queda igual, a 32 del marco
			fill.flipX = reverseIcons;
		}
		healthBG.flipX = reverseIcons;
	}

	function makeIcon(name:String, isPlayer:Bool):FlxSprite
	{
		var icon:FlxSprite = hudSprite();
		loadIcon(icon, name, isPlayer);
		return icon;
	}

	/** createHealthIcon + updateIconXml: cuadros de 150x150, escala 0.9; el jugador volteado. */
	public function loadIcon(icon:FlxSprite, name:String, isPlayer:Bool)
	{
		var key:String = 'icons/icon-' + name;
		if (!Paths.fileExists('images/$key.png', IMAGE)) key = 'icons/' + name;
		if (!Paths.fileExists('images/$key.png', IMAGE)) key = 'icons/icon-face';
		var graphic = Paths.image(key);
		icon.loadGraphic(graphic, true, 150, 150);
		var frames:Array<Int> = [for (i in 0...icon.frames.frames.length) i];
		icon.animation.add('health', frames, 0, false, isPlayer);
		icon.animation.play('health');
		icon.scale.set(0.9, 0.9);
		icon.updateHitbox();
		var off:Array<Float> = iconOffsets.get(name);
		if (off != null) icon.offset.set(-off[0], -off[1]);
		icon.flipX = reverseIcons;
		icon.antialiasing = ClientPrefs.data.antialiasing;
	}

	function createTimeBar(skin:String)
	{
		timeBG = hudSprite();
		timeFills = [hudSprite(), hudSprite()];
		timeClips = [FlxRect.get(), FlxRect.get()];
		timeTxt = crispy(new FlxText(0, 0, 0, '0:00 / 0:00', 16));
		timeTxt.setFormat(Paths.font('DTM-Mono.ttf'), 16, color, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		timeTxt.borderSize = 2;
		timeTxt.scrollFactor.set();
		timeTxt.cameras = [play.camHUD];
		loadTimeSkin(skin);
		var index:Int = play.members.indexOf(play.noteGroup);
		var parts:Array<FlxSprite> = [timeFills[0], timeFills[1], timeBG, timeTxt];
		for (part in parts) play.insert(index++, part);
		if (!timeEnabled) for (part in parts) part.visible = false;
	}

	public function loadTimeSkin(skin:String)
	{
		timeBG.loadGraphic(Paths.image('dustin/ui/timebar_' + skin));
		timeBG.screenCenter(X);
		timeBG.y = flipY(FlxG.height * 0.9 - 10, timeBG.height) + offsetY;
		timeBG.flipY = downscroll; // el mod la voltea en downscroll
		for (fill in timeFills)
		{
			fill.loadGraphic(Paths.image('dustin/ui/timebar_fill_' + skin));
			fill.x = timeBG.x;
			fill.y = downscroll ? timeBG.y + timeBG.height - fill.height : timeBG.y;
			fill.flipY = downscroll;
		}
	}

	function createTexts()
	{
		// los de Codename: dentro de su barra por defecto (601 px, a 0.9 del alto) + 50 / + 30; el mod mueve
		// Score 50 a la izquierda y Misses / Accuracy 10 a la derecha
		var barX:Float = (FlxG.width - 601) / 2;
		var y:Float = FlxG.height * 0.9 + 30;
		scoreTxt = scoreText(barX + 50 - 50, y, RIGHT);
		missesTxt = scoreText(barX + 50 + 10, y, CENTER);
		accuracyTxt = scoreText(barX + 50 + 10, y, LEFT);
	}

	function scoreText(x:Float, y:Float, align:FlxTextAlign):FlxText
	{
		var txt:FlxText = crispy(new FlxText(x, y, 601 - 100, '', 16));
		txt.setFormat(Paths.font('DTM-Mono.ttf'), 16, color, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 2;
		txt.scrollFactor.set();
		txt.cameras = [play.camHUD];
		txt.y = flipY(y, txt.height);
		play.add(txt);
		return txt;
	}

	/** Lo que mueve "Change HUD Alpha" (hudElements del mod, sin las flechas: las pone el escenario). */
	public function hudElements():Array<FlxSprite>
	{
		var out:Array<FlxSprite> = [healthBG, healthFills[0], healthFills[1], iconP1, iconP2, timeBG, timeFills[0], timeFills[1],
			timeTxt, scoreTxt, missesTxt, accuracyTxt];
		if (iconGroup != null) out = out.concat(iconGroup.icons);
		return out;
	}

	/** Los colores de la barra (los de los personajes; al cambiar de personaje tambien). */
	public function refreshColors()
	{
		healthColors = [charColor(play.dad), charColor(play.boyfriend)];
		ogColors = healthColors.copy();
	}

	var ogColors:Array<FlxColor> = [FlxColor.RED, FlxColor.LIME];

	static function charColor(char:Character):FlxColor
	{
		if (char == null || char.healthColorArray == null) return FlxColor.WHITE;
		return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);
	}

	/** reloadHealthBar del evento "Change Character" del mod: icono y color del que cambia. */
	public function refreshCharacter(isPlayer:Bool)
	{
		var char:Character = isPlayer ? play.boyfriend : play.dad;
		var icon:FlxSprite = isPlayer ? iconP1 : iconP2;
		var shader = icon.shader;
		loadIcon(icon, char.healthIcon, isPlayer);
		icon.shader = shader;
		ogColors[isPlayer ? 1 : 0] = healthColors[isPlayer ? 1 : 0] = charColor(char);
	}

	public function setReverse(reverse:Bool)
	{
		reverseIcons = reverse;
		healthBG.flipX = reverse;
		for (fill in healthFills) fill.flipX = reverse;
		iconP1.flipX = iconP2.flipX = reverse;
	}

	// ------------------------------------------------------------------ hueso (boneHealth.hx)
	/**
	 * Crea el hueso del mod (atlas `bone_assets`: "bone idle", "bone appear", "bone dissapear"), debajo de los iconos y
	 * encima de la barra. Empieza quitado (ultimo fotograma de "dissapear", invisible). Lo pone `setBone`.
	 */
	public function createBone(atlas:String)
	{
		bone = hudSprite();
		bone.frames = Paths.getSparrowAtlas(atlas);
		bone.animation.addByPrefix('idle', 'bone idle', 24, false);
		bone.animation.addByPrefix('appear', 'bone appear', 24, false);
		bone.animation.addByPrefix('dissapear', 'bone dissapear', 24, false);
		bone.animation.play('dissapear', true);
		bone.animation.finish();
		bone.flipY = downscroll; // en downscroll cuelga desde arriba
		var index:Int = play.members.indexOf(iconP1);
		if (index >= 0) play.insert(index, bone);
		else play.add(bone);
		if (Curses.hudHidden()) bone.visible = false;
		updateBone();
	}

	/** set_boneAppear del mod: sale ("appear") o se esconde ("dissapear"; con la vida llena, siempre "appear"). */
	public function setBone(on:Bool)
	{
		if (bone == null) return;
		boneAlive = on;
		bone.animation.play(play.health >= 2 || on ? 'appear' : 'dissapear', true);
	}

	/**
	 * centerBone y update de boneHealth.hx: el hueso va sobre el corte de la barra (unos 10 px a la izquierda, como en el
	 * mod) y 15 px por encima de ella (20 en downscroll); con vida por encima del limite hace su ciclo "appear" -> "idle".
	 * Su transparencia y su visibilidad son las de la barra (los eventos de HUD Alpha le llegan por ella).
	 */
	function updateBone()
	{
		if (bone == null) return;
		var fill:FlxSprite = healthFills[0];
		var position:Float = FlxMath.remapToRange(healthPercent, 0, 100, reverseIcons ? 0 : 1, reverseIcons ? 1 : 0);
		bone.x = fill.x + fill.width * position - 10 - bone.width / 2;
		bone.y = (downscroll ? FlxG.height - (bgUpY - 20) - BONE_HEIGHT : bgUpY - 15) + offsetY;
		bone.alpha = healthBG.alpha;
		if (!Curses.hudHidden()) bone.visible = healthBG.visible;
		if (boneAlive && play.health > 2 * BONE_HEALTH_LIMIT)
		{
			var anim:FlxAnimation = bone.animation.curAnim;
			var name:String = anim != null ? anim.name : null;
			if (name == 'dissapear') bone.animation.play('appear');
			else if (name != 'appear' || anim.finished) bone.animation.play('idle', false);
		}
	}

	// ------------------------------------------------------------------ bucle
	public function update(elapsed:Float)
	{
		var maxHealth:Float = 2;
		lerpedHealth = FlxMath.lerp(lerpedHealth, FlxMath.bound(play.health, 0, maxHealth), Math.min(1, 0.25 * 60 * elapsed));
		healthPercent = FlxMath.bound(lerpedHealth / maxHealth * 100, 0, 100);

		// color del jugador: del rojo de golpe a su color segun se pasa el golpe
		healthColors[1] = FlxColor.interpolate(hurtColor, ogColors[1], Math.abs(1 - hurtRatio));
		healthColors[0] = ogColors[0];
		drawFills();
		updateIcons(elapsed);
		updateBone();
		updateTime(elapsed);
		updateTexts();
		if (titleCard != null) titleCard.update(elapsed);
		if (iconGroup != null) iconGroup.update(elapsed);
	}

	/** onDraw del relleno: dos pasadas con su recorte y su color plano. */
	function drawFills()
	{
		var w:Float = healthFills[0].frameWidth;
		var h:Float = healthFills[0].frameHeight;
		var cut:Float = FlxMath.bound(w * Math.abs(1 - healthPercent / 100), 0, w);
		clips[0].set(0, 2, cut, Math.max(0, h - 2));
		clips[1].set(cut, 2, Math.max(0, w - cut), Math.max(0, h - 2));
		for (i => fill in healthFills)
		{
			fill.visible = healthBG.visible && clips[i].width > 0 && healthColors[i] != 0;
			fill.clipRect = clips[i];
			flatColor(fill, healthColors[i]);
		}
	}

	/** colorTransform.color de Codename: el sprite entero de un color (conserva su transparencia). */
	public static function flatColor(spr:FlxSprite, c:FlxColor)
	{
		spr.setColorTransform(0, 0, 0, spr.alpha, c.red, c.green, c.blue, 0);
	}

	function updateIcons(elapsed:Float)
	{
		var fill:FlxSprite = healthFills[0];
		var position:Float = FlxMath.remapToRange(healthPercent, 0, 100, reverseIcons ? 0 : 1, reverseIcons ? 1 : 0);
		var first:FlxSprite = reverseIcons ? iconP2 : iconP1;
		var second:FlxSprite = reverseIcons ? iconP1 : iconP2;
		first.x = fill.x + fill.width * position + 2;
		second.x = fill.x + fill.width * position - second.width - 2;
		for (icon in [first, second])
		{
			if (downscroll)
			{
				// el mod la centra en su barra sin voltear (+25) y Codename la voltea
				var modBarY:Float = bgUpY + 25;
				icon.y = FlxG.height - (modBarY + fill.height / 2 - icon.height / 2) - icon.height + offsetY;
			}
			else icon.y = fill.y + fill.height / 2 - icon.height / 2 - 20;
		}
		setIconFrame(first, reverseIcons ? (healthPercent > 70 ? 1 : 0) : (healthPercent < 35 ? 1 : 0));
		setIconFrame(second, reverseIcons ? (healthPercent < 35 ? 1 : 0) : (healthPercent > 70 ? 1 : 0));
		iconP1.x += iconP1Shift;

		// postUpdate: al perder vida el icono del jugador tiembla y se tine
		var current:Float = FlxMath.bound(play.health, 0, 2);
		if (!noMissIconAnim)
		{
			if (lastHealth > current)
			{
				lossTimer = HEALTH_LOSS_COOLDOWN;
				if (hurtTween != null) hurtTween.cancel();
				hurtTween = FlxTween.num(0.75, 0, HEALTH_LOSS_COOLDOWN * 4, null, function(v:Float) hurtRatio = v);
			}
			lossTimer -= elapsed;
			if (lossTimer > 0)
			{
				var shake:Float = FlxEase.circOut(Math.min(lossTimer / HEALTH_LOSS_COOLDOWN, 1));
				iconP1.x += FlxG.random.float(-shake * 4, shake * 4);
				iconP1.y += FlxG.random.float(-shake * 4, shake * 4);
				setIconFrame(iconP1, 1);
			}
		}
		lastHealth = current;
		if (iconShader != null) iconShader.setFloat('ratio', hurtRatio);
	}

	static function setIconFrame(icon:FlxSprite, frame:Int)
	{
		if (icon == null || icon.animation.curAnim == null) return;
		var count:Int = icon.animation.curAnim.numFrames;
		if (count > 0) icon.animation.curAnim.curFrame = Std.int(FlxMath.bound(frame, 0, count - 1));
	}

	function updateTime(elapsed:Float)
	{
		if (!timeEnabled || FlxG.sound.music == null) return;
		var time:Float = Math.max(0, FlxG.sound.music.time);
		if (play.startingSong) time = 0;
		lerpedTime = FlxMath.lerp(lerpedTime, time, Math.min(1, 60 * elapsed / 20));
		var length:Float = timeLengthOverride > 0 ? timeLengthOverride : play.songLength;
		if (length <= 0) length = 1;
		var w:Float = timeFills[0].frameWidth;
		var h:Float = timeFills[0].frameHeight;
		var cut:Float = FlxMath.bound(w * (lerpedTime / length), 0, w);
		timeClips[0].set(0, 2, cut, Math.max(0, h - 2));
		timeClips[1].set(cut, 2, Math.max(0, w - cut), Math.max(0, h - 2));
		var colors:Array<FlxColor> = timeColors != null ? timeColors : [charColor(play.boyfriend), FlxColor.BLACK];
		for (i => fill in timeFills)
		{
			fill.visible = timeBG.visible && timeClips[i].width > 0;
			fill.clipRect = timeClips[i];
			flatColor(fill, colors[i]);
		}
		var text:String = FlxStringUtil.formatTime(time / 1000) + ' / ' + FlxStringUtil.formatTime(length / 1000);
		if (timeTxt.text != text) timeTxt.text = text;
		timeTxt.x = timeBG.x + timeBG.width / 2 - timeTxt.width / 2;
		timeTxt.y = downscroll ? FlxG.height - (FlxG.height * 0.9 - 10 + 2) - timeTxt.height + offsetY : timeBG.y + 2;
	}

	function updateTexts()
	{
		var score:String = 'Score:' + play.songScore;
		if (scoreTxt.text != score) scoreTxt.text = score;
		var misses:String = 'Misses:' + play.songMisses;
		if (missesTxt.text != misses) missesTxt.text = misses;

		var accuracy:String;
		var letter:String = '[N/A]';
		var letterColor:FlxColor = 0xFF888888;
		if (play.totalPlayed <= 0) accuracy = '-%';
		else
		{
			var percent:Float = play.ratingPercent;
			accuracy = (Math.round(percent * 10000) / 100) + '%';
			for (r in LETTERS)
				if (percent >= r[0])
				{
					letter = r[1];
					letterColor = r[2];
				}
		}
		var full:String = 'Accuracy:$accuracy - $letter';
		if (full == lastAccuracy) return;
		lastAccuracy = full;
		accuracyTxt.text = full;
		accuracyTxt.clearFormats();
		accuracyTxt.addFormat(new FlxTextFormat(letterColor), full.length - letter.length, full.length);
	}

	// ------------------------------------------------------------------ calificaciones (onPlayerHit del mod)
	public function popRating(note:Note, strum:StrumNote)
	{
		if (note == null || note.isSustainNote || strum == null) return;
		var rating:String = note.rating;
		if (rating == null || !['sick', 'good', 'bad', 'shit'].contains(rating)) rating = 'sick';
		var spr:FlxSprite = ratings[nextRating];
		nextRating = (nextRating + 1) % ratings.length;
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		spr.revive();
		spr.animation.play(rating, true);
		spr.scale.set(RATING_SCALE, RATING_SCALE);
		spr.updateHitbox();
		var dir:Float = downscroll ? -1 : 1; // Codename lo calcula sin voltear y luego voltea
		spr.x = strum.x + strum.width / 2 - spr.width / 2 + FlxG.random.float(4, 20) * FlxG.random.sign();
		spr.y = strum.y + strum.height / 2 - spr.height / 2 + 80 * dir + FlxG.random.float(4, 10) * FlxG.random.sign();
		spr.alpha = Curses.hudHidden() ? 0 : 1;
		var s:Float = FlxG.random.float(RATING_SCALE / 2, RATING_SCALE / 1.425);
		spr.scale.set(s, s);
		spr.angle = FlxG.random.float(0, 6) * FlxG.random.sign();
		spr.velocity.set();
		spr.acceleration.set();
		spr.velocity.x -= FlxG.random.int(0, 100) * FlxG.random.sign();
		spr.color = color;
		switch (rating)
		{
			case 'sick':
				spr.scale.x *= 0.8;
				spr.scale.y *= 0.8;
				var big:Float = spr.scale.x * FlxG.random.float(1.3, 1.6);
				FlxTween.tween(spr.scale, {x: big, y: big}, FlxG.random.float(0.075, 0.125), {ease: FlxEase.circInOut, onComplete: function(_)
				{
					var time:Float = 0.1 + FlxG.random.float(0.175, 0.255);
					FlxTween.tween(spr.scale, {x: big * 0.4, y: big * 0.4}, time, {ease: FlxEase.circInOut});
					FlxTween.tween(spr, {alpha: 0, angle: FlxG.random.float(0, 30) * FlxG.random.sign()}, time,
						{ease: FlxEase.circInOut, onComplete: function(_) spr.kill()});
				}});
				spr.velocity.y += FlxG.random.int(140, 175) * 0.3 * dir;
			case 'good':
				var big:Float = FlxG.random.float(1.1, 1.3);
				spr.scale.x *= big;
				spr.scale.y *= big;
				var time:Float = 0.1 + FlxG.random.float(0.3, 0.5);
				FlxTween.tween(spr.scale, {x: spr.scale.x / 4, y: spr.scale.x / 4}, time, {ease: FlxEase.circInOut});
				FlxTween.tween(spr, {alpha: 0}, time, {ease: FlxEase.circInOut, onComplete: function(_) spr.kill()});
				spr.acceleration.y = 100 * dir;
				spr.velocity.y += FlxG.random.int(140, 175) * 0.5 * dir;
			default: // bad, shit
				spr.acceleration.y = 550 * dir;
				spr.velocity.y += FlxG.random.int(140, 175) * (rating == 'bad' ? 1.5 : 3) * dir;
				var time:Float = FlxG.random.float(0.45, 0.55) - (rating == 'shit' ? 0.1 : 0);
				FlxTween.tween(spr.scale, {x: spr.scale.y / 2}, time, {ease: FlxEase.circInOut}); // el mod escribe scale.x dos veces
				FlxTween.tween(spr, {alpha: 0}, time, {ease: FlxEase.circInOut, onComplete: function(_) spr.kill()});
		}
	}

	// ------------------------------------------------------------------ rotulo
	public function createTitleCard(title:String, credits:String)
	{
		titleCard = new DustinTitleCard(overlayCam, title, credits, color, downscroll);
	}

	/** showTitleCard del mod: la barra de vida se desvanece mientras esta el rotulo. */
	public function showTitleCard()
	{
		if (titleCard == null || PlayState.instance.replaying) return; // empezando a mitad, el rotulo ya paso
		if (!titleFadesHealth)
		{
			titleCard.start(null);
			return;
		}
		var parts:Array<FlxSprite> = [healthBG, healthFills[0], healthFills[1], iconP1, iconP2];
		titleAlphas = [for (p in parts) p.alpha];
		for (p in parts) if (p.alpha > 0) FlxTween.tween(p, {alpha: 0}, 0.5, {ease: FlxEase.circOut});
		titleCard.start(function()
		{
			// doHealthbarFade se mira otra vez al acabar (Kinemorto lo apaga en el paso 2, con el rotulo ya fuera)
			if (titleFadesHealth) for (i => p in parts) FlxTween.tween(p, {alpha: titleAlphas[i]}, 0.3, {ease: FlxEase.circIn});
		});
	}

	public function destroy()
	{
		if (hurtTween != null) hurtTween.cancel();
		for (r in clips.concat(timeClips)) r.put();
		if (titleCard != null) titleCard.destroy();
		if (iconGroup != null) iconGroup.destroy();
	}
}

/**
 * FunkinTypeText del mod (data/scripts/FunkinTypeText.hx): escribe letra a letra con un sonido por letra (no en
 * espacios, "*" ni saltos). Admite eventos entre barras dentro del texto: /pause(0.5)/ (espera), /changeDelay(x)/,
 * /changePitchModule(x)/ y /changeSound(carpeta.sonido)/.
 */
class DustinTypeText
{
	public var text:FlxText;
	public var delay:Float = 0.04;
	public var isTyping:Bool = false;
	public var sound:FlxSound;
	public var defaultSound:FlxSound;
	public var pitchModule:Float = 0;
	public var defaultPitchModule:Float = 0;
	public var onComplete:Void->Void;
	public var finalText:String;
	public var curLength:Int = 0;
	var realDelay:Float = 0.04;
	var timer:Float = 0;

	public function new(x:Float, y:Float, width:Float, value:String, size:Int = 8)
	{
		text = new FlxText(x, y, width, '', size);
		text.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
		text.textField.sharpness = 400;
		text.antialiasing = false;
		finalText = value == null ? '' : value.replace('\\n', '\n');
	}

	/** Espaciado de letras (FlxText de flixel 5.6 no lo tiene: va en su formato). */
	@:access(flixel.text.FlxText)
	public static function setLetterSpacing(txt:FlxText, spacing:Float, ?leading:Null<Float>)
	{
		txt._defaultFormat.letterSpacing = spacing;
		if (leading != null) txt._defaultFormat.leading = Std.int(leading);
		txt.updateDefaultFormat();
	}

	public function start(?newDelay:Float)
	{
		pitchModule = defaultPitchModule;
		if (defaultSound != null) sound = defaultSound;
		if (newDelay != null) delay = newDelay;
		realDelay = delay;
		isTyping = true;
	}

	public function resetText(value:String)
	{
		text.text = '';
		finalText = value == null ? '' : value.replace('\\n', '\n');
		curLength = 0;
		timer = 0;
	}

	public function skip()
	{
		delay = realDelay;
		var clean:String = ~/\/[^\/]+\//g.replace(finalText, '');
		finalText = clean;
		curLength = clean.length;
		text.text = clean;
	}

	public function update(elapsed:Float)
	{
		timer += elapsed;
		if (!isTyping || timer <= delay) return;
		if (curLength < finalText.length)
		{
			delay = realDelay;
			if (finalText.charAt(curLength) == '/' && !finalText.contains('https://'))
			{
				var end:Int = finalText.indexOf('/', curLength + 1);
				if (end > curLength)
				{
					var events:String = finalText.substring(curLength + 1, end);
					for (ev in events.split(','))
					{
						var open:Int = ev.indexOf('(');
						var name:String = open != -1 ? ev.substring(0, open) : ev;
						var param:String = open != -1 ? ev.substring(open + 1, ev.length - 1) : null;
						switch (name)
						{
							case 'pause': delay = Std.parseFloat(param);
							case 'changeDelay': realDelay = Std.parseFloat(param);
							case 'changePitchModule': pitchModule = Std.parseFloat(param);
							case 'changeSound': sound = FlxG.sound.load(Paths.sound(param.replace('.', '/')));
						}
					}
					finalText = finalText.substring(0, curLength) + finalText.substring(end + 1);
					return; // el mod no reinicia el reloj: la pausa cuenta desde la ultima letra
				}
			}
			var char:String = finalText.charAt(curLength);
			text.text += char;
			if (sound != null && char != ' ' && char != '*' && char != '\n')
			{
				sound.pitch = FlxG.random.float(1 - pitchModule, 1 + pitchModule);
				sound.play(true);
			}
			curLength++;
			timer = 0;
		}
		else
		{
			isTyping = false;
			timer = 0;
			var done:Void->Void = onComplete;
			onComplete = null;
			if (done != null) done();
		}
	}
}

/**
 * Rotulo Undertale (newBasicCard de ui_titlecards.hx): recuadro de 642x168 con borde de 5 del color de la cancion,
 * titulo en fallen-down, raya que se abre desde el centro y creditos letra a letra. Sube desde abajo (o baja desde
 * arriba en downscroll) a 1/1.6 del alto, escribe y a los 3 s vuelve a salir.
 */
class DustinTitleCard
{
	var cam:FlxCamera;
	var outer:FlxSprite;
	var inner:FlxSprite;
	var title:FlxText;
	var line:FlxSprite;
	var credits:DustinTypeText;
	var cardY:Float;
	var startingPos:Float;
	var downscroll:Bool;
	var tween:FlxTween;
	public var speedy:Bool = false;

	static inline final BORDER:Int = 5;

	public function new(cam:FlxCamera, titleText:String, creditText:String, color:FlxColor, downscroll:Bool)
	{
		this.cam = cam;
		this.downscroll = downscroll;
		var w:Int = Math.ceil(cam.width / 1.994);
		var h:Int = Math.ceil(cam.height / 4.3);
		outer = part(new FlxSprite().makeGraphic(w, h, FlxColor.WHITE));
		outer.color = color;
		inner = part(new FlxSprite().makeGraphic(w - BORDER * 2, h - BORDER * 2, FlxColor.BLACK));
		outer.x = (cam.width - w) / 2;
		startingPos = downscroll ? -30 - h : cam.height + 30;
		cardY = startingPos;

		title = new FlxText(0, 0, 0, titleText);
		title.setFormat(Paths.font('dustin-fallen-down.ttf'), Math.floor(w / 20) + 2, color);
		title.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
		title.textField.sharpness = 400;
		title.antialiasing = false;
		part(title);

		line = part(new FlxSprite().makeGraphic(w - 100, Math.round(h / 33.6), FlxColor.WHITE));
		line.color = color;
		line.scale.x = 0;

		credits = new DustinTypeText(outer.x, 0, w, creditText);
		credits.text.setFormat(Paths.font('8bit-jve.ttf'), Math.floor(w / 20), color, CENTER);
		DustinTypeText.setLetterSpacing(credits.text, 1);
		credits.defaultSound = FlxG.sound.load(Paths.sound('dustin/default_text'));
		credits.text.visible = false;
		part(credits.text);
		update(0);
	}

	function part<T:FlxSprite>(spr:T):T
	{
		spr.scrollFactor.set();
		spr.cameras = [cam];
		FlxG.state.add(spr);
		return spr;
	}

	public function start(onDone:Void->Void)
	{
		var target:Float = cam.height / 1.6;
		if (downscroll) target = cam.height - target - outer.height;
		if (tween != null) tween.cancel();
		tween = FlxTween.num(cardY, target, Conductor.crochet / 1000 * 3, {ease: FlxEase.quartOut}, function(v:Float) cardY = v);
		new FlxTimer().start(Conductor.crochet / 1000 * (speedy ? 1.5 : 3), function(_)
		{
			credits.text.visible = true;
			credits.start(Conductor.stepCrochet / 1000 / 2);
			FlxTween.tween(line.scale, {x: 1}, Conductor.crochet / 1000 * 4, {ease: FlxEase.circOut});
			credits.onComplete = function()
			{
				if (tween != null) tween.cancel();
				tween = FlxTween.num(cardY, startingPos, 1, {ease: FlxEase.quadIn, startDelay: 3 * (speedy ? 0.5 : 1), onComplete: function(_)
				{
					if (onDone != null) onDone();
				}}, function(v:Float) cardY = v);
			};
		});
	}

	var hidden:Bool = false;

	/** Lo quita de la pantalla para siempre (Broken Reality: al acabar o saltarse el video de entrada). */
	public function hide()
	{
		hidden = true;
		update(0);
	}

	public function update(elapsed:Float)
	{
		if (hidden)
		{
			for (spr in [outer, inner, line]) spr.visible = false;
			title.visible = credits.text.visible = false;
			return;
		}
		credits.update(elapsed);
		outer.y = cardY;
		inner.setPosition(outer.x + BORDER, outer.y + BORDER);
		title.setPosition(outer.x + 5 + outer.width / 2 - title.width / 2, outer.y + 4);
		line.setPosition(outer.x + 50, title.y + title.height);
		credits.text.setPosition(outer.x, title.y + title.height + 5);
	}

	public function destroy()
	{
		if (tween != null) tween.cancel();
	}
}

/**
 * Lyrics.hx del mod (evento "Lyrics", de bctix): frases centradas en camHUD2 a y 500, con fuente, tamano, color y borde
 * configurables; con historial, las anteriores suben (bajan en downscroll) y se desvanecen. "Center" = 200 px mas
 * arriba; "Cutscene" = 90 mas abajo.
 */
class DustinLyrics
{
	var cam:FlxCamera;
	var texts:Array<FlxText> = [];
	/** Hay alguna linea en pantalla. */
	public var showing(get, never):Bool;

	inline function get_showing():Bool
		return texts.length > 0;
	public var xOffset:Float = 0;
	public var yOffset:Float = 0;
	public var color:FlxColor = FlxColor.WHITE;
	public var borderColor:FlxColor = FlxColor.BLACK;
	public var font:String = '8bit-jve';
	public var size:Int = 32;
	public var borderSize:Float = 2;
	public var showHistory:Bool = true;
	/** Las letras van justo debajo de esto (null: encima de todo). Bikini Horrors: la vineta o la barra de vida. */
	public var under:flixel.FlxBasic = null;

	public function new(cam:FlxCamera)
	{
		this.cam = cam;
	}

	/** Fuente por nombre del mod: las nuevas van como dustin-<nombre>.ttf (las de Gaster con su nombre). */
	public static function fontPath(name:String):String
	{
		if (name.endsWith('.ttf') || name.endsWith('.otf')) name = name.substr(0, name.length - 4);
		for (file in ['dustin-$name.ttf', '$name.ttf', '$name.otf'])
		{
			var path:String = Paths.font(file);
			#if sys
			if (sys.FileSystem.exists(path)) return path;
			#end
			if (openfl.utils.Assets.exists(path)) return path;
		}
		return Paths.font('vcr.ttf');
	}

	public function event(params:Array<Dynamic>)
	{
		var action:String = Std.string(params[0]);
		switch (action)
		{
			case 'Add Text': addText(params[1] == null ? '' : Std.string(params[1]));
			case 'Force remove all text': killText();
			case 'Set Color': color = parseColor(params[2], color);
			case 'Set Border Color': borderColor = parseColor(params[2], borderColor);
			case 'Set Font': font = Std.string(params[1]);
			case 'Set Size':
				var s:Null<Int> = Std.parseInt(Std.string(params[1]));
				if (s != null) size = s;
			case 'Enable text history (On, Off)': showHistory = params[3] == true;
			case 'Center': yOffset = -200;
			case 'Cutscene': yOffset = 90;
			case 'Ultra remove': killTextUltra();
		}
	}

	static function parseColor(value:Dynamic, fallback:FlxColor):FlxColor
	{
		if (value == null) return fallback;
		if (Std.isOfType(value, Int) || Std.isOfType(value, Float)) return FlxColor.fromInt(Std.int(value));
		var c:Null<FlxColor> = FlxColor.fromString(Std.string(value));
		return c != null ? c : fallback;
	}

	public function addText(value:String)
	{
		for (txt in texts.copy())
		{
			if (showHistory)
			{
				var move:Float = (ClientPrefs.data.downScroll ? -1 : 1) * size;
				FlxTween.tween(txt, {alpha: txt.alpha - 0.7, y: txt.y - move}, 0.3, {ease: FlxEase.cubeOut, onComplete: function(_)
				{
					if (txt.alpha <= 0) removeText(txt);
				}});
			}
			else removeText(txt);
		}
		var txt:FlxText = new FlxText(0, 500, 0, value);
		txt.setFormat(fontPath(font), size, color, CENTER, FlxTextBorderStyle.OUTLINE, borderColor);
		txt.borderSize = borderSize;
		txt.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
		txt.textField.sharpness = 400;
		txt.antialiasing = false;
		txt.screenCenter(X);
		txt.x += xOffset;
		txt.y += yOffset;
		txt.scrollFactor.set();
		txt.cameras = [cam];
		var at:Int = under != null ? FlxG.state.members.indexOf(under) : -1;
		if (at >= 0) FlxG.state.insert(at, txt);
		else FlxG.state.add(txt);
		texts.push(txt);
	}

	function removeText(txt:FlxText)
	{
		FlxTween.cancelTweensOf(txt);
		texts.remove(txt);
		FlxG.state.remove(txt, true);
		txt.destroy();
	}

	public function killText()
	{
		for (txt in texts.copy())
			FlxTween.tween(txt, {alpha: 0}, 0.3, {ease: FlxEase.cubeOut, onComplete: function(_) removeText(txt)});
	}

	public function killTextUltra()
	{
		for (txt in texts.copy()) removeText(txt);
	}
}

/**
 * IconGroup.hx del mod: varios iconos del rival juntos donde iba el suyo (Cornered: Sans y Undyne). El de la linea
 * que enfoca la camara va delante, blanco y a 0.9; el otro detras, oscuro, a 0.7 y desplazado. Copian el fotograma
 * (ganando/perdiendo) y la transparencia del icono del rival, que se oculta.
 */
class DustinIconGroup
{
	public var icons:Array<FlxSprite> = [];
	public var lines:Array<Int> = [];
	public var visible(default, set):Bool = true;
	var tracker:FlxSprite;
	var front:Int = 1;
	var progress:Float = 1;
	var waiting:Float = 0;
	var lastTarget:Int = -2;
	static inline final SHADE:FlxColor = 0xFF5E5E5E;

	public function new(tracker:FlxSprite, names:Array<String>, lines:Array<Int>, hud:DustinHUD)
	{
		this.tracker = tracker;
		this.lines = lines;
		tracker.visible = false;
		var index:Int = FlxG.state.members.indexOf(tracker);
		for (name in names)
		{
			var icon:FlxSprite = new FlxSprite();
			hud.loadIcon(icon, name, false);
			icon.cameras = tracker.cameras;
			icon.scrollFactor.set();
			FlxG.state.insert(index++, icon);
			icons.push(icon);
		}
		order(1);
		apply(1);
	}

	function set_visible(v:Bool):Bool
	{
		for (icon in icons) icon.visible = v;
		return visible = v;
	}

	/** Cambia el icono de una posicion (paso 1543 de Cornered: Undyne pasa a "undying"). */
	public function setIcon(i:Int, name:String, hud:DustinHUD)
	{
		hud.loadIcon(icons[i], name, false);
		apply(1);
	}

	/** Camara en `target`: el icono de esa linea (o el ultimo si no es de ninguna) pasa delante. */
	public function focus(target:Int, waitTime:Float)
	{
		if (target == lastTarget) return;
		lastTarget = target;
		var i:Int = lines.indexOf(target);
		var wanted:Int = i == -1 ? icons.length - 1 : i;
		if (wanted == front) return;
		front = wanted;
		waiting = waitTime;
		progress = 0;
	}

	function order(frontIndex:Int)
	{
		// el de delante, el ultimo en dibujarse
		var state = FlxG.state;
		var base:Int = Std.int(Math.min(state.members.indexOf(icons[0]), state.members.indexOf(icons[1])));
		var back:FlxSprite = icons[frontIndex == 0 ? 1 : 0];
		var top:FlxSprite = icons[frontIndex];
		state.members[base] = back;
		state.members[base + 1] = top;
	}

	function apply(t:Float)
	{
		var amount:Float = FlxMath.bound(t * 2, 0, 1);
		for (i => icon in icons)
		{
			var isFront:Bool = i == front;
			var s:Float = FlxMath.lerp(icon.scale.x, isFront ? 0.9 : 0.7, amount);
			icon.scale.set(s, s);
			icon.offset.x = FlxMath.lerp(icon.offset.x, isFront ? 0 : 50, amount);
			icon.offset.y = FlxMath.lerp(icon.offset.y, (isFront ? -5 : 20) + 10, amount);
			icon.color = FlxColor.interpolate(icon.color, isFront ? FlxColor.WHITE : SHADE, t);
		}
	}

	public function update(elapsed:Float)
	{
		if (!visible || icons.length < 2) return;
		for (icon in icons)
		{
			icon.setPosition(tracker.x, tracker.y);
			icon.alpha = tracker.alpha;
			if (icon.animation.curAnim != null && tracker.animation.curAnim != null)
				icon.animation.curAnim.curFrame = Std.int(Math.min(tracker.animation.curAnim.curFrame, icon.animation.curAnim.numFrames - 1));
		}
		if (progress >= 1) return;
		if (waiting > 0)
		{
			waiting -= elapsed;
			return;
		}
		if (progress == 0) order(front);
		progress = Math.min(1, progress + elapsed / 0.6);
		apply(FlxEase.circOut(progress));
	}

	public function destroy() {}
}
