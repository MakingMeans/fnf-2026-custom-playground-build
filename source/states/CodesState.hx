package states;

import backend.OverworldData;
#if VIDEOS_ALLOWED
import objects.VideoSprite;
#end
import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.tweens.misc.ColorTween;
import flixel.util.FlxAxes;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import openfl.ui.Mouse;
import openfl.ui.MouseCursor;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Un codigo de data/codes.json (ver la cabecera de CodesState).
 */
typedef CodeEntry =
{
	var code:String;
	var action:String;
	var value:Dynamic;
	var message:String;
	var play:Bool;
	var repeat:Bool;
	var warning:String;
	var note:Bool;
	var soul:String;
	var text:String;
	var says:String;
}

/**
 * Pantalla de codigos, rehecha a partir del menu de codigos de Gorefield (data/states/gorefield/StoryMenuScreen.hx
 * del mod, secciones "CODES MENU" y "CODES LIST"; alli estaba dentro del menu de historia y aqui es su propio estado,
 * que se abre desde el menu principal). Los archivos los copia tools/ports/gorefield_codes.py.
 *
 * Como en el mod:
 *  - El panel sale por la izquierda (su pestana CODES lo abre y lo cierra con un clic) y flota arriba y abajo.
 *  - Clic en el cuadro de texto = escribir (el cursor va donde se hizo clic); clic fuera = dejar de escribir.
 *    Se escribe con el teclado de verdad (texto del sistema, no teclas de flixel): solo letras, numeros, espacio y
 *    *[]^_.,'!?, todo en mayusculas, 28 como mucho. Flechas, Inicio, Fin, Retroceso y CTRL+V. Cada letra suena.
 *  - El boton ENTER comprueba el codigo. Bien: suena, se apunta en la hoja y hace lo suyo. Mal: tiembla la pantalla,
 *    el panel se pone rojo y vuelve poco a poco a blanco, y suena "locked".
 *  - La hoja de la derecha (clic en su borde de arriba) lista los codigos: los de las notas encontradas, desde que se
 *    encuentran, y los demas al usarlos. Los ya usados, mas claros.
 *  - Fondo: el mosaico de lasanas y Garfields que se mueve y cambia de verde a naranja, con brillo y curvatura
 *    (shaders gorefield-glow y gorefield-warp, si estan activados).
 * Anadido aqui: ENTER del teclado tambien comprueba el codigo, ENTER/ESPACIO sin estar escribiendo empieza a escribir
 * (y escribir cualquier letra tambien), ESC deja de escribir, SUPR borra hacia delante, el texto largo se desplaza
 * dentro del cuadro (en el mod saltaba de linea) y los avisos salen en el cuadro TEXT_BOX del mod (el de su
 * "Post Game unlocked"). BACK (sin estar escribiendo) vuelve al menu principal. Los videos de la tele del mod son memes
 * de youtubers y no estan: la tele es de decorado y solo se enciende con los codigos de accion "tv" (26/12/2026, los
 * suyos), que la agrandan en el centro con su video o sus imagenes dentro (ENTER, clic o ESC la apagan; con varias
 * imagenes, ENTER y las flechas las pasan). Esos codigos no salen en la hoja: el decidira como se descubren.
 *
 * Lo que hace cada codigo es nuestro y lo dice data/codes.json (assets/base_game/shared/data/codes.json):
 *
 *   { "codes": [
 *       { "code": "PIPIPI CRIES", "note": true, "action": "song", "value": "popipo" },
 *       ...
 *   ] }
 *
 *   code     lo que hay que escribir (da igual mayusculas o minusculas; espacios de los lados no cuentan). Solo
 *            letras inglesas, numeros, espacio y *[]^_.,'!? (lo que deja escribir el cuadro).
 *   action   "exp"      da `value` de EXP (la moneda de las tiendas de Gaster, OverworldData.addXP).
 *            "key"      da la llave `value` (OverworldData.giveKey; abre los nodos con ese `key` en los mapas).
 *            "song"     desbloquea la cancion `value` en Freeplay (hasta entonces Freeplay no la ensena: tiene
 *                       que estar en alguna semana, p. ej. weeks/fp_codes.json). Con "play": true (por defecto) se
 *                       juega en el momento con la entrada de las canciones secretas del mod (zoom y fundido).
 *            "image"    la imagen `value` (ruta dentro de images/, sin .png) aparece girando con un "vine boom" y
 *                       se va a los 3,3 s, como los codigos de broma del mod. Con una lista, salen una tras otra
 *                       cada 0,7 s (el PENKARU del mod).
 *            "video"    el video `value` (ruta dentro de videos/, sin .mp4) a pantalla completa, con la musica callada
 *                       (CodesFunctions.meme del mod). ENTER o ESC lo cortan.
 *            "tv"       `value` en la tele: un archivo o una lista, con extension: ".mp4" dentro de videos/, o una imagen
 *                       (".png") dentro de images/. Vale siempre, se repite y no se apunta en la hoja.
 *            "message"  solo ensena `message`.
 *   value    numero (exp), id de llave (key), nombre de cancion (song), imagen o lista de imagenes (image), video (video)
 *            o los archivos de la tele (tv).
 *   message  opcional: texto del aviso (ingles: lo ve el jugador; \n = salto de linea). Sin el, uno por defecto.
 *   play     solo "song": false = solo desbloquearla (y ensenar el aviso).
 *   repeat   solo "exp" y "key": true = se puede volver a cobrar. Por defecto una vez por partida.
 *   warning  opcional: aviso antes de hacer lo suyo (OK sigue, ESC lo cancela).
 *   note     true = hay que encontrar antes su nota: la da un nivel del mapa con todas sus estrellas (`note` del nodo, con el
 *            codigo). Sin ella, el codigo no hace nada y sale NO_NOTE (19/12/2026, peticion del usuario).
 *   soul     de quien es la nota (un id de backend/Souls) y `text`, lo que cuenta, en siete renglones de 41 letras (25/12/2026). `says`: lo que
 *            contesta al jugar SOUL en su nodo, una frase por renglon.
 *
 * Partida: FlxG.save.data.gottenCodes (codigos conseguidos, en mayusculas), FlxG.save.data.codeNotes (los de las notas
 * encontradas) y FlxG.save.data.codeSongs (canciones desbloqueadas, con Paths.formatToSongPath). FreeplayState pregunta a
 * lockedCodeSongs() que canciones tapar.
 */
class CodesState extends MusicBeatState
{
	/** Musica de la pantalla (music/codes.ogg). */
	static inline final MUSIC:String = 'codes';

	/** Lo que deja escribir el cuadro (en minusculas: se pasa a mayusculas al escribir), como en el mod. */
	static inline final ALPHABET:String = "abcdefghijklmnopqrstuvwxyz ";
	static inline final NUMBERS:String = "1234567890";
	static inline final SYMBOLS:String = "*[]^_.,'!?";
	static inline final MAX_LENGTH:Int = 28;
	static inline final PLACEHOLDER:String = 'TYPE CODE HERE!!!';
	/** Se escribe el codigo de una nota que aun no se ha encontrado. */
	static inline final NO_NOTE:String = 'code_unknown'; // en data/game_lines.json

	/** Escala del panel (el mod lo deja a 551 px de alto) y su x cerrado / abierto. */
	static inline final PANEL_HEIGHT:Float = 551;
	static inline final PANEL_CLOSED_X:Float = -415;
	/** El hueco de la pantalla dentro del fotograma de la tele (tv.png), y cuanto crece la tele al encenderse. */
	static inline final SCREEN_X:Float = 42;
	static inline final SCREEN_Y:Float = 83;
	static inline final SCREEN_W:Float = 373;
	static inline final SCREEN_H:Float = 287;
	static inline final TV_BIG:Float = 1.7;
	/** El cuadro de texto dentro del panel: hitbox de 295x45 en (24, 258); el texto empieza 12 px mas adentro. */
	static inline final BOX_X:Float = 24;
	static inline final BOX_Y:Float = 258;
	static inline final BOX_W:Float = 295;
	static inline final BOX_H:Float = 45;
	static inline final TEXT_W:Float = 295 - 24;

	// ------------------------------------------------------------------ datos (estaticos: los usa FreeplayState)

	/** Los codigos de data/codes.json (vacio si no existe o esta mal escrito). */
	public static function loadCodes():Array<CodeEntry>
	{
		var list:Array<CodeEntry> = [];
		var raw:String = null;
		try
		{
			raw = Paths.getTextFromFile('data/codes.json');
		}
		catch (e:Dynamic) {}
		if (raw == null) return list;

		var data:Dynamic = null;
		try
		{
			data = haxe.Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			trace('data/codes.json mal escrito: $e');
			return list;
		}
		if (data == null) return list;
		var codes:Array<Dynamic> = Reflect.field(data, 'codes');
		if (codes == null) return list;

		for (item in codes) // for-in: nunca se lee fuera del array (en hxcpp daria 0, no null)
		{
			if (item == null) continue;
			var code:Dynamic = Reflect.field(item, 'code');
			if (code == null) continue;
			var action:Dynamic = Reflect.field(item, 'action');
			var message:Dynamic = Reflect.field(item, 'message');
			var warning:Dynamic = Reflect.field(item, 'warning');
			var entry:CodeEntry = {
				code: normalize(Std.string(code)),
				action: action != null ? Std.string(action).toLowerCase() : 'message',
				value: Reflect.field(item, 'value'),
				message: message != null ? Std.string(message) : null,
				play: Reflect.field(item, 'play') != false,
				repeat: Reflect.field(item, 'repeat') == true,
				warning: warning != null ? Std.string(warning) : null,
				note: Reflect.field(item, 'note') == true,
				soul: Reflect.field(item, 'soul'),
				text: Reflect.field(item, 'text'),
				says: Reflect.field(item, 'says')
			};
			if (entry.code.length < 1) continue;
			#if debug
			if (!typeable(entry.code)) trace('Codigo "${entry.code}" imposible de escribir en el cuadro');
			#end
			list.push(entry);
		}
		return list;
	}

	/** Como se compara un codigo: en mayusculas y sin espacios a los lados. */
	public static inline function normalize(code:String):String
		return code.toUpperCase().trim();

	/** Si un codigo se puede escribir con lo que deja el cuadro. */
	static function typeable(code:String):Bool
	{
		var lower:String = code.toLowerCase();
		for (i in 0...lower.length)
			if (!(ALPHABET + NUMBERS + SYMBOLS).contains(lower.charAt(i))) return false;
		return code.length <= MAX_LENGTH;
	}

	/** Codigos ya conseguidos (en mayusculas), en el orden en que se consiguieron. */
	public static function gottenCodes():Array<String>
	{
		var list:Array<String> = FlxG.save.data.gottenCodes;
		return list != null ? list : [];
	}

	/** Los codigos de las notas encontradas en el mapa, en orden. La de Scarlet cambio de codigo el 30/12/2026: quien ya la tenia, tiene la nueva. */
	public static function notes():Array<String>
	{
		var list:Dynamic = FlxG.save.data.codeNotes;
		return list != null && Std.isOfType(list, Array) ? [for (code in (list : Array<String>)) code == 'CHOMASTERED' ? 'NUMBER ONE' : code] : [];
	}

	/** Se encuentra la nota con ese codigo: queda apuntado en la hoja. */
	public static function findNote(code:String)
	{
		code = normalize(code);
		if (notes().contains(code)) return;
		FlxG.save.data.codeNotes = notes().concat([code]);
		FlxG.save.flush();
	}

	/** Canciones desbloqueadas con un codigo (Paths.formatToSongPath). */
	public static function codeSongs():Array<String>
	{
		var list:Array<String> = FlxG.save.data.codeSongs;
		return list != null ? list : [];
	}

	/**
	 * Canciones que Freeplay no ensena todavia: las de los codigos "song" de data/codes.json que aun no se han
	 * escrito (Paths.formatToSongPath). Para FreeplayState.
	 */
	public static function lockedCodeSongs():Array<String>
	{
		var unlocked:Array<String> = codeSongs();
		var locked:Array<String> = [];
		for (entry in loadCodes())
		{
			if (entry.action != 'song' || entry.value == null) continue;
			var song:String = Paths.formatToSongPath(Std.string(entry.value));
			if (!unlocked.contains(song) && !locked.contains(song)) locked.push(song);
		}
		return locked;
	}

	public static function unlockCodeSong(song:String)
	{
		song = Paths.formatToSongPath(song);
		var list:Array<String> = FlxG.save.data.codeSongs;
		if (list == null) list = FlxG.save.data.codeSongs = [];
		if (list.contains(song)) return;
		list.push(song);
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ estado
	var codes:Map<String, CodeEntry> = new Map<String, CodeEntry>();

	var camBG:FlxCamera;
	var camMain:FlxCamera;
	var camText:FlxCamera;

	var bg:FlxBackdrop;
	var bgColorTween:ColorTween;
	var glow:ErrorHandledRuntimeShader;

	var panel:FlxSprite;
	var codesText:FlxText;
	var caret:FlxSprite;
	var enterButton:FlxSprite;
	var tv:FlxSprite;
	var paper:FlxSprite;
	var paperTexts:Array<FlxText> = [];
	var vignette:FlxSprite;

	var box:FlxSprite;
	var boxText:FlxText;
	var okText:FlxText;

	/** Color del panel (el rojo del codigo mal escrito vuelve a blanco): canales en coma flotante, como el
	 * FlxInterpolateColor de Codename (con enteros se quedaria atascado cerca del blanco). */
	var panelR:Float = 255;
	var panelG:Float = 255;
	var panelB:Float = 255;

	var totalTime:Float = 0;
	var canMove:Bool = true;
	var panelOpen:Bool = false;
	var panelTween:FlxTween;
	var tvTween:FlxTween;
	var paperOpen:Bool = false;
	var leaving:Bool = false;

	var focused:Bool = false;
	var caretPos:Int = 0;
	var caretTime:Float = 0;
	var textScroll:Float = 0;
	var textClip:FlxRect = new FlxRect();
	var typeSound:FlxSound;

	var promptOpen:Bool = false;
	var promptTime:Float = 0;
	var promptCallback:Void->Void;

	var prevSystemCursor:Bool;
	var prevTextInput:Bool;

	override function create()
	{
		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Typing Codes', null);
		#end
		if (Main.fpsVar != null) Main.fpsVar.visible = false; // taparia el titulo (vuelve en destroy)

		for (entry in loadCodes()) codes.set(entry.code, entry);

		// camaras como en el mod: fondo, la del panel y la de los textos (encima; la transicion de Psych va en la
		// ultima, asi que se crean antes de super.create())
		camBG = initPsychCamera();
		camBG.bgColor = FlxColor.fromRGB(17, 5, 33);
		camMain = new FlxCamera();
		camMain.bgColor = FlxColor.TRANSPARENT;
		camText = new FlxCamera();
		camText.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camMain, true);
		FlxG.cameras.add(camText, false);
		FlxG.cameras.setDefaultDrawTarget(camBG, false);

		var aa:Bool = ClientPrefs.data.antialiasing;

		bg = new FlxBackdrop(Paths.image('gorefield_codes/background'), FlxAxes.XY);
		bg.cameras = [camBG];
		bg.velocity.set(100, 100);
		bg.antialiasing = aa;
		add(bg);
		bgColorTween = FlxTween.color(null, 5.4, 0xFF90D141, 0xFFF09431, {ease: FlxEase.quadInOut, type: PINGPONG});
		applyBgColor(0xFF90D141);

		glow = loadShader('gorefield-glow');
		if (glow != null)
		{
			glow.setFloat('size', 18);
			glow.setFloat('dim', 1);
			bg.shader = glow;
		}
		var warp:ErrorHandledRuntimeShader = loadShader('gorefield-warp');
		if (warp != null)
		{
			warp.setFloat('distortion', 2);
			var filters:Array<BitmapFilter> = [new ShaderFilter(warp)];
			camBG.filters = filters;
		}

		// barra de arriba (la del nombre de la semana en el menu de historia del mod)
		var title:FlxText = new FlxText(32, 20, FlxG.width, 'CODES...', 54);
		title.setFormat(Paths.font('gorefield-pixelart.ttf'), 54, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.borderSize = 4;
		title.cameras = [camText];
		var flavour:FlxText = new FlxText(title.x, title.y + title.height + 10, FlxG.width, 'Extra stuff...', 18);
		flavour.setFormat(Paths.font('Harbinger_Caps.otf'), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		flavour.borderSize = 2;
		flavour.cameras = [camText];
		var textBG:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		textBG.scale.set(FlxG.width, flavour.y + flavour.height + 22);
		textBG.updateHitbox();
		textBG.alpha = 0.4;
		add(textBG);
		add(title);
		add(flavour);

		panel = new FlxSprite(PANEL_CLOSED_X).loadGraphic(Paths.image('gorefield_codes/panel'));
		var panelScale:Float = PANEL_HEIGHT / panel.height;
		panel.scale.set(panelScale, panelScale);
		panel.updateHitbox();
		panel.antialiasing = aa;
		add(panel);

		tv = new FlxSprite(-800, 200).loadGraphic(Paths.image('gorefield_codes/tv'), true, 450, 465);
		tv.animation.add('off', [0], 0, false);
		tv.animation.play('off');
		tv.antialiasing = aa;
		add(tv);
		tvWord = new FlxText(0, 0, 400, '', 48);
		tvWord.setFormat(Paths.font('gorefield-pixelart.ttf'), 48, 0xFF9CFFB0, CENTER);
		add(tvWord);
		updateTvWord();
		#if debug backend.TaskKiller.debugRoute(); updateTvWord(); #end

		codesText = new FlxText(0, 0, 0, PLACEHOLDER, 24);
		codesText.setFormat(Paths.font('gorefield-pixelart.ttf'), 24, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		codesText.borderSize = 3;
		codesText.cameras = [camText];
		codesText.alpha = 0.4;
		add(codesText);

		caret = new FlxSprite().loadGraphic(Paths.image('gorefield_codes/caret'));
		caret.cameras = [camText];
		caret.visible = false;
		add(caret);

		enterButton = new FlxSprite();
		enterButton.frames = Paths.getSparrowAtlas('gorefield_codes/enter');
		enterButton.animation.addByPrefix('idle', 'enter0000', 24, false);
		enterButton.animation.addByPrefix('press', 'enter press', 24, false);
		enterButton.animation.play('idle');
		enterButton.cameras = [camText];
		enterButton.antialiasing = aa;
		add(enterButton);

		paper = new FlxSprite(800, 870).loadGraphic(Paths.image('gorefield_codes/paper'));
		paper.antialiasing = aa;
		add(paper);

		vignette = new FlxSprite().loadGraphic(Paths.image('gorefield/stages/god/black_vignette'));
		vignette.cameras = [camText];
		vignette.alpha = 0.5;
		vignette.antialiasing = aa;
		add(vignette);

		// cuadro de avisos (el de "Post Game unlocked" del mod)
		box = new FlxSprite(0, 730).loadGraphic(Paths.image('gorefield_codes/text_box'));
		box.scale.set(1.1, 1.1);
		box.updateHitbox();
		box.screenCenter(X);
		box.cameras = [camText];
		box.antialiasing = aa;
		add(box);
		boxText = new FlxText(0, 0, 900, '', 50);
		okText = new FlxText(0, 0, 0, 'OK', 50);
		for (txt in [boxText, okText])
		{
			txt.setFormat(Paths.font('Harbinger_Caps.otf'), 50, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			txt.borderSize = 4;
			txt.cameras = [camText];
			add(txt);
		}
		boxText.screenCenter(X);
		okText.screenCenter(X);

		typeSound = FlxG.sound.load(Paths.sound('gorefield_codes/write'));

		FlxG.stage.window.onKeyDown.add(onWindowKeyDown);
		FlxG.stage.window.onTextInput.add(onWindowTextInput);
		prevTextInput = FlxG.stage.window.textInputEnabled;
		FlxG.stage.window.textInputEnabled = true;

		prevSystemCursor = FlxG.mouse.useSystemCursor;
		FlxG.mouse.useSystemCursor = true;
		FlxG.mouse.visible = true;

		// su musica (Higan Retour, de Touhou 9: tools/ports/touhou_music.py), en fundido; al salir vuelve la del menu
		FlxG.sound.playMusic(Paths.music(MUSIC), 0);
		FlxG.sound.music.fadeIn(1, 0, 0.7);

		super.create();

		updatePanel(0);
		setPanel(true);
		FlxG.sound.play(Paths.sound('gorefield_codes/panel'));
	}

	/** Un shader de shaders/<nombre>.frag (null si los shaders estan desactivados o no esta el archivo). */
	static function loadShader(name:String):ErrorHandledRuntimeShader
	{
		if (!ClientPrefs.data.shaders) return null;
		#if sys
		var path:String = Paths.getSharedPath('shaders/$name.frag');
		if (!FileSystem.exists(path)) return null;
		try
		{
			return new ErrorHandledRuntimeShader(name, File.getContent(path), null);
		}
		catch (e:Dynamic)
		{
			return null;
		}
		#else
		return null;
		#end
	}

	/** El color del fondo: como el `colorTransform.color` del mod (todo el dibujo de ese color, con su transparencia). */
	function applyBgColor(color:FlxColor)
		bg.setColorTransform(0, 0, 0, 1, color.red, color.green, color.blue, 0);

	/** fpsLerp de Codename: el mismo lerp a cualquier FPS (el ratio es el de 60 FPS). */
	static inline function fpsRatio(ratio:Float, elapsed:Float):Float
		return 1 - Math.pow(1 - ratio, elapsed * 60);

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		#if debug
		if (autoCode == '*')
		{
			autoAll = [for (entry in loadCodes()) if (entry.action == 'tv') entry.code];
			autoCode = null;
		}
		if (autoAll != null) autoNext();
		#end
		if (autoCode != null)
		{
			autoTimer += elapsed;
			if (autoTimer > 2)
			{
				if (autoCode == '-') setPaper(true); // solo abre la hoja
				else
				{
					startTyping();
					typeText(autoCode);
					new FlxTimer().start(0.6, function(_:FlxTimer) submit());
				}
				autoCode = null;
			}
		}
		super.update(elapsed);
		totalTime += elapsed;

		if (bgColorTween != null) applyBgColor(bgColorTween.color);
		if (glow != null)
		{
			glow.setFloat('dim', 0.8 + 0.3 * Math.sin(totalTime));
			glow.setFloat('size', 18 + 8 * Math.sin(totalTime));
		}

		updatePanel(elapsed);
		flickerTvWord();
		updatePaperTexts();
		updatePrompt(elapsed);

		var cursor:MouseCursor = MouseCursor.ARROW;
		if (leaving)
		{
			Mouse.cursor = cursor;
			return;
		}

		if (tvFiles != null)
		{
			updateTv(elapsed);
			Mouse.cursor = cursor;
			return;
		}

		#if VIDEOS_ALLOWED
		if (memeVideo != null)
		{
			// en el mod ACCEPT lo cortaba; aqui tambien BACK (el ENTER que envio el codigo no cuenta)
			memeTime += elapsed;
			if (memeTime > 0.3 && (controls.ACCEPT || controls.BACK)) memeVideo.videoSprite.bitmap.onEndReached.dispatch();
			Mouse.cursor = cursor;
			return;
		}
		#end

		if (promptOpen)
		{
			handlePrompt();
			Mouse.cursor = FlxG.mouse.overlaps(okText, camText) ? MouseCursor.BUTTON : cursor;
			return;
		}

		if (canMove)
		{
			cursor = handleMouse();
			handleKeys();
		}
		Mouse.cursor = cursor;
	}

	/** Panel, cuadro de texto, cursor y boton: posiciones, color y parpadeo (el bloque "updateCodeMenu" del mod). */
	function updatePanel(elapsed:Float)
	{
		panel.screenCenter(Y);
		panel.y += 65 + 8 * Math.sin(totalTime);

		var ratio:Float = fpsRatio((1 / 75) * 2.25, elapsed);
		panelR += (255 - panelR) * ratio;
		panelG += (255 - panelG) * ratio;
		panelB += (255 - panelB) * ratio;
		var color:FlxColor = FlxColor.fromRGB(Std.int(panelR), Std.int(panelG), Std.int(panelB));
		panel.color = enterButton.color = codesText.color = color;

		var baseX:Float = panel.x + BOX_X + 12;
		codesText.y = panel.y + BOX_Y + (BOX_H - codesText.height) / 2;

		enterButton.x = panel.x + 103;
		enterButton.y = panel.y + 330;
		if (enterButton.animation.name == 'press')
		{
			if (enterButton.animation.finished) enterButton.animation.play('idle', true);
			else enterButton.x -= 5;
		}

		// donde va el cursor (dentro del texto)
		var caretLocalX:Float = 0;
		var caretLocalY:Float = 0;
		var len:Int = codesText.text.length;
		if (focused && len > 0)
		{
			var rect = (caretPos >= len) ? codesText.textField.getCharBoundaries(len - 1) : codesText.textField.getCharBoundaries(caretPos);
			if (rect != null)
			{
				caretLocalX = (caretPos >= len) ? rect.x + rect.width : rect.x;
				caretLocalY = rect.y;
			}
		}

		// el texto que no cabe se desplaza para que el cursor siempre se vea (en el mod saltaba de linea)
		if (!focused) textScroll = 0;
		else
		{
			if (caretLocalX - textScroll > TEXT_W) textScroll = caretLocalX - TEXT_W;
			if (caretLocalX - textScroll < 0) textScroll = caretLocalX;
			textScroll = Math.max(0, Math.min(textScroll, Math.max(0, codesText.width - TEXT_W)));
		}
		codesText.x = baseX - textScroll;
		if (codesText.width > TEXT_W + 4 || textScroll > 0)
		{
			textClip.set(textScroll, 0, TEXT_W + 4, codesText.frameHeight);
			codesText.clipRect = textClip;
		}
		else if (codesText.clipRect != null) codesText.clipRect = null;

		caretTime += elapsed;
		caret.visible = focused;
		caret.alpha = Math.floor(((caretTime + 1.6) * 2) % 2);
		caret.x = codesText.x + caretLocalX;
		caret.y = codesText.y + caretLocalY;
	}

	/** Las lineas de la hoja siguen a la hoja: dos columnas que se alternan, como en el mod. */
	function updatePaperTexts()
	{
		for (txt in paperTexts)
			txt.setPosition(paper.x + (txt.ID % 2 == 1 ? 240 : 67), paper.y + (15 * txt.ID) + (txt.ID % 2 == 1 ? 35 : 54));
	}

	// ------------------------------------------------------------------ raton
	inline function mouseIn(x:Float, y:Float, w:Float, h:Float):Bool
		return FlxG.mouse.screenX >= x && FlxG.mouse.screenX < x + w && FlxG.mouse.screenY >= y && FlxG.mouse.screenY < y + h;

	/** Los clics del mod, en su orden: hoja, pestana CODES, cuadro de texto, boton ENTER; en otro sitio deja de
	 * escribir. Devuelve el cursor del raton. */
	function handleMouse():MouseCursor
	{
		var clicked:Bool = FlxG.mouse.justReleased;
		var tabY:Float = (FlxG.height - 124) / 2 + 50;

		if (panelOpen && mouseIn(paper.x, paper.y, 455, 50))
		{
			if (clicked) setPaper(!paperOpen);
			return MouseCursor.BUTTON;
		}
		if (mouseIn(panel.x + 415, tabY, 70, 124))
		{
			if (clicked)
			{
				setPanel(!panelOpen);
				FlxG.sound.play(Paths.sound('gorefield_codes/panel'));
			}
			return MouseCursor.BUTTON;
		}
		if (panelOpen && mouseIn(panel.x + BOX_X, panel.y + BOX_Y, BOX_W, BOX_H))
		{
			if (clicked)
			{
				startTyping();
				// el cursor donde se hizo clic
				var localX:Float = FlxG.mouse.screenX - codesText.x;
				var localY:Float = FlxG.mouse.screenY - codesText.y;
				if (localX < 0) caretPos = 0;
				else
				{
					var index:Int = codesText.textField.getCharIndexAtPoint(localX, localY);
					if (index > -1) caretPos = index;
				}
			}
			return MouseCursor.IBEAM;
		}
		if (panelOpen && FlxG.mouse.overlaps(enterButton, camText))
		{
			if (clicked) submit();
			return MouseCursor.BUTTON;
		}
		if (clicked) setFocus(false);
		return MouseCursor.ARROW;
	}

	// ------------------------------------------------------------------ teclado
	function handleKeys()
	{
		if (focused)
		{
			// BACK de Psych tambien es Retroceso y ACCEPT tambien es Espacio: escribiendo no cuentan
			if (FlxG.keys.justPressed.ESCAPE) setFocus(false);
			else if (FlxG.keys.justPressed.ENTER) submit();
			return;
		}

		if (controls.BACK)
		{
			leave();
			return;
		}
		if (controls.ACCEPT && panelOpen) startTyping();
	}

	/** Teclas de edicion (del sistema, con repeticion al mantenerlas), como el onKeyDown del mod. */
	function onWindowKeyDown(key:KeyCode, modifier:KeyModifier):Void
	{
		if (!focused || !canMove || promptOpen || leaving) return;

		var text:String = codesText.text;
		switch (key)
		{
			case KeyCode.LEFT:
				caretPos = Std.int(FlxMath.bound(caretPos - 1, 0, text.length));
				caretTime = 0;
			case KeyCode.RIGHT:
				caretPos = Std.int(FlxMath.bound(caretPos + 1, 0, text.length));
				caretTime = 0;
			case KeyCode.BACKSPACE:
				if (caretPos > 0)
				{
					codesText.text = text.substr(0, caretPos - 1) + text.substr(caretPos);
					caretPos = Std.int(FlxMath.bound(caretPos - 1, 0, codesText.text.length));
					caretTime = 0;
				}
			case KeyCode.DELETE:
				if (caretPos < text.length)
				{
					codesText.text = text.substr(0, caretPos) + text.substr(caretPos + 1);
					caretTime = 0;
				}
			case KeyCode.HOME:
				caretPos = 0;
				caretTime = 0;
			case KeyCode.END:
				caretPos = text.length;
				caretTime = 0;
			case KeyCode.V:
				// pegar (en el mod la comprobacion de CTRL no funcionaba)
				if (modifier.ctrlKey)
				{
					var pasted:String = lime.system.Clipboard.text;
					if (pasted != null) typeText(pasted);
				}
			default:
		}
	}

	/** Texto escrito (del sistema: respeta la distribucion del teclado). Sin estar escribiendo, empieza a escribir. */
	function onWindowTextInput(text:String):Void
	{
		if (!canMove || promptOpen || leaving || !panelOpen) return;
		if (!focused) startTyping();
		typeText(text);
	}

	/** onTextInput del mod: solo los caracteres permitidos, en mayusculas, hasta 28. */
	function typeText(text:String)
	{
		if (!focused || text == null || text.length < 1 || codesText.text.length >= MAX_LENGTH) return;

		text = text.toLowerCase();
		var newText:String = '';
		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);
			if (!(ALPHABET + NUMBERS + SYMBOLS).contains(char)) continue;
			newText += char.toUpperCase();
		}
		if (newText.length < 1) return;

		newText = newText.substr(0, MAX_LENGTH - codesText.text.length);
		codesText.text = codesText.text.substr(0, caretPos) + newText + codesText.text.substr(caretPos);
		caretPos += newText.length;
		caretTime = 0;
		typeSound.play(true);
	}

	function startTyping()
	{
		if (codesText.alpha != 1)
		{
			codesText.text = '';
			codesText.alpha = 1;
		}
		if (!focused) caretPos = codesText.text.length;
		setFocus(true);
	}

	function setFocus(value:Bool)
	{
		if (focused == value) return;
		focused = value;
		caretTime = 0;
		// escribiendo, 0 / + / - no tocan el volumen
		ClientPrefs.toggleVolumeKeys(!value);
	}

	// ------------------------------------------------------------------ panel y hoja
	/** codesMenu() del mod: el panel entra o sale, con la tele y la hoja. */
	function setPanel(open:Bool)
	{
		if (!open) setFocus(false);
		var changed:Bool = panelOpen != open;
		panelOpen = open;

		if (panelTween != null) panelTween.cancel();
		panelTween = FlxTween.tween(panel, {x: open ? 0 : PANEL_CLOSED_X}, 0.25, {ease: FlxEase.circInOut});
		if (tvTween != null) tvTween.cancel();
		tvTween = FlxTween.tween(tv, {x: open ? 650 : -1280}, 0.23, {ease: FlxEase.circInOut});

		setPaper(false, !open, changed);
	}

	/** openCodesList() del mod: la hoja sube (con la lista al dia) o baja a asomarse (o se esconde del todo). */
	function setPaper(open:Bool, ?hide:Bool = false, ?forced:Bool = false)
	{
		if (paperOpen == open && !forced) return;

		FlxTween.cancelTweensOf(paper);
		FlxTween.tween(paper, {y: open ? 150 : (hide ? 870 : 670)}, open ? 0.7 : 0.4, {ease: FlxEase.cubeOut});
		paperOpen = open;

		if (open)
		{
			rebuildPaperTexts();
			FlxG.sound.play(Paths.sound('gorefield_codes/show_paper'));
		}
		else FlxG.sound.play(Paths.sound('gorefield_codes/hide_paper'));
	}

	/** updateCodesList() del mod: un texto por codigo, en tres colores que se alternan. Primero los de las notas. */
	function rebuildPaperTexts()
	{
		for (txt in paperTexts)
		{
			remove(txt, true);
			txt.destroy();
		}
		paperTexts = [];

		var gotten:Array<String> = gottenCodes();
		var list:Array<String> = notes().filter(code -> codes.exists(code));
		// los que ya no existen, fuera; los de la tele tambien: no se ensenan en el juego
		for (code in gotten) if (codes.exists(code) && !codes.get(code).note && codes.get(code).action != 'tv') list.push(code);
		for (i in 0...list.length)
		{
			var color:FlxColor = (i % 3 == 0) ? 0xFF2B5325 : ((i % 3 == 2) ? 0xFF172556 : 0xFF3D2F23);
			var txt:FlxText = new FlxText(0, 2000, 0, list[i], 70);
			txt.setFormat(Paths.font('gorefield-papercuts.ttf'), 70, color, CENTER, FlxTextBorderStyle.OUTLINE, 0xFFFBF5F5);
			txt.borderSize = 7;
			txt.scale.set(0.35, 0.35);
			txt.updateHitbox();
			txt.antialiasing = ClientPrefs.data.antialiasing;
			txt.ID = i;
			if (gotten.contains(list[i])) txt.alpha = 0.5;
			// encima de la hoja y debajo de la vineta (en la camara del panel)
			insert(members.indexOf(paper) + 1 + i, txt);
			paperTexts.push(txt);
		}
		updatePaperTexts();
	}

	// ------------------------------------------------------------------ comprobar el codigo
	/**
	 * Pruebas (debug, Main -codes-try <codigo>): se escribe y se envia ese codigo solo a los 2 s, sin teclas simuladas
	 * y sin tocar la partida (no se apunta ni da EXP, llaves o canciones: solo se ve la respuesta). Con -mute, la partida es una
	 * copia (TestSave) y lo hace todo, como entrar en su cancion. Con `-` abre la hoja.
	 */
	public static var dryRun:Bool = false;
	public static var autoCode:String = null;
	var autoTimer:Float = 0;

	#if debug
	/** `-codes-try *`: todos los de la tele, escritos en el cuadro uno tras otro, desde el segundo AUTO_FIRST del juego y
	 * cada AUTO_STEP (para saber en que segundo pedir cada captura a -selfshots). */
	static inline final AUTO_FIRST:Int = 6;
	static inline final AUTO_STEP:Int = 3;
	var autoAll:Array<String>;
	var autoIndex:Int = 0;

	function autoNext()
	{
		if (autoIndex >= autoAll.length || openfl.Lib.getTimer() < (AUTO_FIRST + autoIndex * AUTO_STEP) * 1000) return;
		if (tvFiles != null) dropTv();
		codesText.text = '';
		codesText.alpha = 1;
		caretPos = 0;
		focused = false;
		canMove = true;
		startTyping();
		typeText(autoAll[autoIndex++]);
		submit();
	}
	#end

	/** El boton ENTER: anima y comprueba lo escrito. */
	function submit()
	{
		enterButton.animation.play('press', true);
		var typed:String = codesText.alpha == 1 ? normalize(codesText.text) : '';
		// los dos codigos del TASK KILLER (backend/TaskKiller) no estan en codes.json: salen de la partida
		var task:String = dryRun || typed.length < 1 ? null : backend.TaskKiller.submit(typed);
		if (task != null) taskCode(task);
		else if (typed.length > 0 && codes.exists(typed)) selectCode(codes.get(typed));
		else incorrectCode();
	}

	/** Lo que contesta un codigo del TASK KILLER. */
	function taskCode(message:String)
	{
		canMove = false;
		setFocus(false);
		FlxG.sound.play(Paths.sound('gorefield_codes/enter'));
		if (message == backend.TaskKiller.DONE_MESSAGE) FlxG.sound.play(Paths.sound('cards/equip'));
		if (paperOpen) setPaper(false);
		updateTvWord();
		showMessage(message);
	}

	/** La palabra que asoma en la tele apagada mientras se tiene el objeto glitcheado: la clave de uno de sus candados. */
	var tvWord:FlxText;

	function updateTvWord()
	{
		var word:String = backend.TaskKiller.screenWord();
		tvWord.text = word != null ? word : '';
	}

	/** Casi invisible; cada pocos segundos da un chispazo. */
	function flickerTvWord()
	{
		var beat:Float = totalTime % 5.5;
		tvWord.alpha = beat < 1.1 ? (Math.sin(totalTime * 47) > -0.6 ? 0.55 : 0.2) : 0.06;
		tvWord.setPosition(tv.x + 25, tv.y + 205 + (beat < 1.1 ? FlxG.random.float(-2, 2) : 0));
	}

	/** selectCode() del mod: suena, se esconde la hoja, se apunta el codigo y se hace lo suyo. */
	function selectCode(entry:CodeEntry)
	{
		canMove = false;
		setFocus(false);
		FlxG.sound.play(Paths.sound('gorefield_codes/enter'));
		if (paperOpen) setPaper(false);

		if (entry.note && !notes().contains(entry.code))
		{
			showMessage(backend.GameLines.at(NO_NOTE));
			return;
		}
		var list:Array<String> = FlxG.save.data.gottenCodes;
		if (list == null) list = FlxG.save.data.gottenCodes = [];
		var firstTime:Bool = !list.contains(entry.code);
		if (firstTime && !dryRun)
		{
			list.push(entry.code);
			FlxG.save.flush();
		}
		if (entry.warning != null) showMessage(entry.warning, function() runCode(entry, firstTime));
		else runCode(entry, firstTime);
	}

	/** incorrectCode() del mod: tiembla, el panel se pone rojo y suena "locked". */
	function incorrectCode()
	{
		for (cam in [camMain, camText])
		{
			cam.stopFX();
			cam.shake(0.005, 0.5);
		}
		panelR = 255;
		panelG = 0;
		panelB = 0;
		FlxG.sound.play(Paths.sound('gorefield_codes/wrong'));
	}

	/** Lo que hace cada codigo (nuestro: ver la cabecera). */
	function runCode(entry:CodeEntry, firstTime:Bool)
	{
		switch (entry.action)
		{
			case 'exp':
				if (!firstTime && !entry.repeat)
				{
					showMessage('You already used this code!');
					return;
				}
				var amount:Int = toInt(entry.value);
				if (!dryRun) OverworldData.addXP(amount);
				showMessage(entry.message != null ? entry.message : '+$amount EXP!');

			case 'key':
				var key:String = entry.value != null ? Std.string(entry.value) : '';
				if (key.length < 1 || (!firstTime && !entry.repeat) || OverworldData.hasKey(key))
				{
					showMessage('You already used this code!');
					return;
				}
				if (!dryRun) OverworldData.giveKey(key);
				showMessage(entry.message != null ? entry.message : 'You got a key!');

			case 'song':
				var song:String = entry.value != null ? Std.string(entry.value) : '';
				if (song.length < 1)
				{
					showMessage(entry.message != null ? entry.message : '...');
					return;
				}
				if (!dryRun) unlockCodeSong(song);
				if (!entry.play || dryRun) showMessage(entry.message != null ? entry.message : 'New song unlocked in Freeplay!');
				else if (entry.message != null) showMessage(entry.message, function() playSong(song));
				else playSong(song);

			case 'image':
				if (Std.isOfType(entry.value, Array))
				{
					var paths:Array<Dynamic> = entry.value;
					if (paths.length < 1) canMove = true;
					for (i => path in paths) // una tras otra cada 0,7 s; la ultima devuelve el control
					{
						var last:Bool = i == paths.length - 1;
						new FlxTimer().start(0.7 * (i + 1), function(_:FlxTimer) showImage(Std.string(path), last ? entry.message : null, last));
					}
				}
				else
				{
					var path:String = entry.value != null ? Std.string(entry.value) : '';
					showImage(path, entry.message);
				}

			case 'video':
				var path:String = entry.value != null ? Std.string(entry.value) : '';
				playVideo(path, entry.message);

			case 'tv':
				var files:Array<String> = [];
				if (Std.isOfType(entry.value, Array)) files = [for (file in (entry.value : Array<Dynamic>)) Std.string(file)];
				else if (entry.value != null) files = [Std.string(entry.value)];
				if (files.length > 0) openTv(files);
				else canMove = true;

			default:
				showMessage(entry.message != null ? entry.message : '...');
		}
	}

	static function toInt(value:Dynamic):Int
	{
		if (value == null) return 0;
		var number:Float = Std.parseFloat(Std.string(value));
		return Math.isNaN(number) ? 0 : Std.int(number);
	}

	/** CodesFunctions.image del mod: "vine boom", la imagen aparece girando en un sitio al azar y se va a los 3,3 s. */
	function showImage(path:String, message:String, last:Bool = true)
	{
		var graphic = path.length > 0 ? Paths.image(path) : null;
		if (graphic == null)
		{
			if (!last) return;
			if (message != null) showMessage(message);
			else canMove = true;
			return;
		}

		FlxG.sound.play(Paths.sound('gorefield_codes/vine_boom'));
		var spr:FlxSprite = new FlxSprite().loadGraphic(graphic);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.alpha = 0;
		spr.angle = FlxG.random.float(-900, 900);
		spr.setPosition(FlxG.random.float(0, Math.max(0, FlxG.width - spr.width)), FlxG.random.float(0, Math.max(0, FlxG.height - spr.height)));
		spr.cameras = [camText];
		insert(members.indexOf(box), spr); // debajo del cuadro de avisos
		spr.scale.set(1.2, 1.2);

		for (cam in [camBG, camMain, camText]) cam.shake(0.002, 0.3);

		FlxTween.tween(spr.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.quadInOut});
		FlxTween.tween(spr, {alpha: 1, angle: 0}, 0.3, {ease: FlxEase.quadInOut});
		FlxTween.tween(spr, {alpha: 0}, 2, {
			startDelay: 3.3,
			onComplete: function(_)
			{
				remove(spr, true);
				spr.destroy();
				if (!last) return;
				if (message != null) showMessage(message);
				else canMove = true;
			}
		});
	}

	#if VIDEOS_ALLOWED
	var memeVideo:VideoSprite;
	var memeTime:Float = 0;
	var memeVolume:Float = 1;
	#end

	/**
	 * CodesFunctions.meme del mod: el video a pantalla completa (encajado sin deformar, con negro alrededor) y la musica
	 * callada; al acabar (o con ENTER / ESC) vuelve la musica y el control.
	 */
	function playVideo(name:String, message:String)
	{
		#if VIDEOS_ALLOWED
		var file:String = name.length > 0 ? Paths.video(name) : '';
		if (file.length < 1 || !FileSystem.exists(file))
		{
			trace('Video no encontrado: $file');
			showMessage(message != null ? message : 'Video not found!');
			return;
		}
		canMove = false;
		memeTime = 0;
		if (FlxG.sound.music != null)
		{
			memeVolume = FlxG.sound.music.volume;
			FlxG.sound.music.volume = 0;
		}
		var video:VideoSprite = new VideoSprite(file, false, false, false);
		video.cameras = [camText];
		video.videoSprite.bitmap.onFormatSetup.add(function()
		{
			// VideoSprite lo ajusta al ancho; los videos verticales se saldrian por arriba y por abajo
			var spr:FlxSprite = video.videoSprite;
			var fit:Float = Math.min(FlxG.width / spr.frameWidth, FlxG.height / spr.frameHeight);
			spr.scale.set(fit, fit);
			spr.updateHitbox();
			spr.screenCenter();
		});
		video.finishCallback = function()
		{
			memeVideo = null;
			if (FlxG.sound.music != null) FlxG.sound.music.volume = memeVolume;
			if (message != null) showMessage(message);
			else canMove = true;
		};
		memeVideo = video;
		add(video);
		video.play();
		#else
		showMessage(message != null ? message : 'Videos are not supported here!');
		#end
	}

	// ------------------------------------------------------------------ la tele (accion "tv")
	/** Los archivos que ensena la tele; null = apagada, de decorado. */
	var tvFiles:Array<String>;
	var tvPage:Int = 0;
	var tvTime:Float = 0;
	/** 0 = donde esta el decorado, 1 = grande en el centro. */
	var tvGrow:Float = 0;
	var tvClosing:Bool = false;
	var tvGrowTween:flixel.tweens.FlxTween;
	var tvDim:FlxSprite;
	var tvScreen:FlxSprite;
	var tvMedia:FlxSprite;
	var tvFront:FlxSprite;
	var tvCount:FlxText;
	#if VIDEOS_ALLOWED
	var tvVideo:VideoSprite;
	#end

	/** La tele del decorado se hace grande en el centro, encima de todo, con los archivos dentro. */
	function openTv(files:Array<String>)
	{
		canMove = false;
		tvFiles = files;
		tvPage = 0;
		tvTime = 0;
		tvClosing = false;
		tvGrow = 0;

		tvDim = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		tvDim.scale.set(FlxG.width, FlxG.height);
		tvDim.updateHitbox();
		tvScreen = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		// el segundo fotograma tiene la pantalla transparente: lo que va detras queda recortado por el marco
		tvFront = new FlxSprite().loadGraphic(Paths.image('gorefield_codes/tv'), true, 450, 465);
		tvFront.animation.add('on', [1], 0, false);
		tvFront.animation.play('on');
		tvFront.antialiasing = ClientPrefs.data.antialiasing;
		tvCount = new FlxText(1025, 342, 240, '', 32);
		tvCount.setFormat(Paths.font('gorefield-pixelart.ttf'), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		tvCount.borderSize = 3;
		for (spr in [tvDim, tvScreen, tvFront, (tvCount : FlxSprite)])
		{
			spr.cameras = [camText];
			insert(members.indexOf(box), spr);
		}

		#if debug
		for (file in files)
		{
			var found:Bool = #if VIDEOS_ALLOWED file.endsWith('.mp4') ? FileSystem.exists(Paths.video(file.substr(0, file.length - 4))) : #end
				FileSystem.exists(Paths.getPath('images/$file', IMAGE)); // en el disco, como lo carga Paths.image
			backend.SelfShots.note('tv ${codesText.text} $file ${found ? 'ok' : 'NO ESTA'}');
		}
		#end

		tv.visible = false;
		tvWord.visible = false;
		tvGrowTween = FlxTween.num(0, 1, 0.35, {ease: FlxEase.cubeOut}, function(value:Float) tvGrow = value);
		showTvPage();
	}

	/** El archivo de la pagina actual, detras del marco. */
	function showTvPage()
	{
		dropTvMedia();
		tvCount.text = tvFiles.length > 1 ? '${tvPage + 1} OF ${tvFiles.length}' : ''; // su letra no tiene <, > ni /

		var file:String = tvFiles[tvPage];
		var key:String = file.substr(0, file.lastIndexOf('.'));
		if (file.endsWith('.mp4'))
		{
			#if VIDEOS_ALLOWED
			var path:String = Paths.video(key);
			if (!FileSystem.exists(path)) return;
			if (FlxG.sound.music != null)
			{
				memeVolume = FlxG.sound.music.volume;
				FlxG.sound.music.volume = 0;
			}
			var video:VideoSprite = new VideoSprite(path, true, false, false); // true: sin el fondo negro a pantalla completa
			video.cameras = [camText];
			video.videoSprite.visible = false;
			video.videoSprite.bitmap.onFormatSetup.add(function()
			{
				if (tvVideo != video) return;
				video.videoSprite.visible = true;
				layoutTv();
			});
			video.finishCallback = function()
			{
				if (tvVideo != video) return;
				tvVideo = null;
				tvMedia = null;
				if (FlxG.sound.music != null) FlxG.sound.music.volume = memeVolume; // dropTvMedia ya no ve el video
				closeTv(false);
			};
			tvVideo = video;
			tvMedia = video.videoSprite;
			insert(members.indexOf(tvFront), video);
			video.play();
			#end
		}
		else
		{
			var graphic = Paths.image(key);
			if (graphic == null) return;
			tvMedia = new FlxSprite().loadGraphic(graphic);
			tvMedia.antialiasing = ClientPrefs.data.antialiasing;
			tvMedia.cameras = [camText];
			insert(members.indexOf(tvFront), tvMedia);
		}
		layoutTv();
	}

	/** Marco, fondo negro y archivo, segun lo crecida que este la tele. El archivo, encajado sin deformar. */
	function layoutTv()
	{
		if (tvFront == null) return;
		var size:Float = 1 + (TV_BIG - 1) * tvGrow;
		var bigX:Float = FlxG.width / 2 - (SCREEN_X + SCREEN_W / 2) * TV_BIG;
		var bigY:Float = FlxG.height / 2 - (SCREEN_Y + SCREEN_H / 2) * TV_BIG;
		tvFront.scale.set(size, size);
		tvFront.updateHitbox();
		tvFront.setPosition(tv.x + (bigX - tv.x) * tvGrow, tv.y + (bigY - tv.y) * tvGrow);

		var x:Float = tvFront.x + SCREEN_X * size;
		var y:Float = tvFront.y + SCREEN_Y * size;
		var w:Float = SCREEN_W * size;
		var h:Float = SCREEN_H * size;
		tvScreen.scale.set(w + 6, h + 6);
		tvScreen.updateHitbox();
		tvScreen.setPosition(x - 3, y - 3);
		if (tvMedia != null && tvMedia.frameWidth > 0 && tvMedia.frameHeight > 0)
		{
			var fit:Float = Math.min(w / tvMedia.frameWidth, h / tvMedia.frameHeight);
			tvMedia.scale.set(fit, fit);
			tvMedia.updateHitbox();
			tvMedia.setPosition(x + (w - tvMedia.width) / 2, y + (h - tvMedia.height) / 2);
		}
		tvDim.alpha = 0.7 * tvGrow;
		tvCount.alpha = tvGrow;
	}

	function updateTv(elapsed:Float)
	{
		tvTime += elapsed;
		layoutTv();
		if (tvClosing || tvTime < 0.3) return; // el ENTER que envio el codigo no cuenta

		if (tvFiles.length > 1 && controls.UI_LEFT_P) turnTvPage(-1);
		else if (tvFiles.length > 1 && controls.UI_RIGHT_P) turnTvPage(1);
		else if (controls.BACK) closeTv(true);
		else if (controls.ACCEPT || FlxG.mouse.justReleased)
		{
			if (tvPage < tvFiles.length - 1) turnTvPage(1);
			else closeTv(true);
		}
	}

	function turnTvPage(by:Int)
	{
		var page:Int = Std.int(FlxMath.bound(tvPage + by, 0, tvFiles.length - 1));
		if (page == tvPage) return;
		tvPage = page;
		FlxG.sound.play(Paths.sound('gorefield_codes/show_paper'));
		showTvPage();
	}

	/** Se apaga: la tele vuelve a su sitio. */
	function closeTv(sound:Bool)
	{
		if (tvFiles == null || tvClosing) return;
		tvClosing = true;
		if (sound) FlxG.sound.play(Paths.sound('gorefield_codes/cancel'));
		dropTvMedia();
		if (tvGrowTween != null) tvGrowTween.cancel();
		tvGrowTween = FlxTween.num(tvGrow, 0, 0.25, {ease: FlxEase.cubeIn, onComplete: function(_) dropTv()}, function(value:Float) tvGrow = value);
	}

	/** Quita el archivo que haya (el video, parado) y devuelve la musica. */
	function dropTvMedia()
	{
		#if VIDEOS_ALLOWED
		if (tvVideo != null)
		{
			var video:VideoSprite = tvVideo;
			tvVideo = null; // su finishCallback ya no hace nada
			tvMedia = null;
			remove(video, true);
			video.destroy();
			if (FlxG.sound.music != null) FlxG.sound.music.volume = memeVolume;
			return;
		}
		#end
		if (tvMedia == null) return;
		remove(tvMedia, true);
		tvMedia.destroy();
		tvMedia = null;
	}

	/** Fuera todo lo de la tele encendida, sin animacion. */
	function dropTv()
	{
		if (tvFiles == null) return;
		if (tvGrowTween != null) tvGrowTween.cancel();
		tvGrowTween = null;
		dropTvMedia();
		for (spr in [tvDim, tvScreen, tvFront, (tvCount : FlxSprite)])
		{
			remove(spr, true);
			spr.destroy();
		}
		tvDim = tvScreen = tvFront = null;
		tvCount = null;
		tvFiles = null;
		tvClosing = false;
		tv.visible = true;
		tvWord.visible = true;
		canMove = true;
		#if debug backend.SelfShots.note('tv apagada, musica a ${FlxG.sound.music != null ? FlxG.sound.music.volume : -1}'); #end
	}

	/** CodesFunctions.selectSong del mod: la entrada de las canciones secretas (vineta, zoom y fundido) y a jugar. */
	function playSong(song:String)
	{
		canMove = false;
		leaving = true;
		OverworldState.fromOverworld = false; // como en Freeplay: no es un nivel del mapa

		FlxTween.tween(vignette, {alpha: 1}, 1.2);
		FlxG.sound.play(Paths.sound('gorefield_codes/secret_song'));
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.4, 0);
		FlxTween.tween(camText, {zoom: 1.6}, 3.1, {ease: FlxEase.circInOut});
		FlxTween.tween(camMain, {zoom: 1.6}, 3.1, {
			ease: FlxEase.circInOut,
			onComplete: function(_)
			{
				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new QuickSongState(song));
			}
		});
		for (cam in [camMain, camText, camBG])
		{
			FlxTween.tween(cam.scroll, {x: -50, y: 50}, 2, {ease: FlxEase.quadInOut});
			FlxTween.tween(cam, {alpha: 0}, 2);
		}
	}

	// ------------------------------------------------------------------ cuadro de avisos
	/** openProgressPrompt() del mod con su boton OK: el cuadro sube con el texto. */
	function showMessage(text:String, ?onClose:Void->Void)
	{
		canMove = false;
		promptOpen = true;
		promptTime = 0;
		promptCallback = onClose;

		boxText.size = 50;
		boxText.text = text;
		while (boxText.height > 170 && boxText.size > 24) boxText.size -= 4;
		boxText.screenCenter(X);

		FlxTween.cancelTweensOf(box);
		FlxTween.tween(box, {y: 150}, 0.7, {ease: FlxEase.cubeOut});
	}

	function updatePrompt(elapsed:Float)
	{
		promptTime += elapsed;
		boxText.y = box.y + 215 - boxText.height / 2;
		okText.y = box.y + 340;
		var shown:Bool = box.y < FlxG.height;
		boxText.visible = okText.visible = shown;
	}

	function handlePrompt()
	{
		if (promptTime < 0.25) return; // que el ENTER que comprobo el codigo no lo cierre en el mismo momento
		var accept:Bool = controls.ACCEPT || (FlxG.mouse.justReleased && FlxG.mouse.overlaps(okText, camText));
		if (accept || controls.BACK)
		{
			FlxG.sound.play(Paths.sound(accept ? 'gorefield_codes/confirm' : 'gorefield_codes/cancel'));
			promptOpen = false;
			FlxTween.cancelTweensOf(box);
			FlxTween.tween(box, {y: 730}, 0.4, {ease: FlxEase.cubeOut});

			var callback:Void->Void = promptCallback;
			promptCallback = null;
			if (accept && callback != null) callback();
			else canMove = true;
		}
	}

	// ------------------------------------------------------------------ salir
	function leave()
	{
		if (leaving) return;
		leaving = true;
		canMove = false;
		setPanel(false);
		FlxG.sound.play(Paths.sound('gorefield_codes/cancel'));
		FlxG.mouse.visible = false;
		// la del menu principal empieza callada y MainMenuState la sube sola
		FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
		MusicBeatState.switchState(new MainMenuState());
	}

	override function destroy()
	{
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		FlxG.stage.window.onKeyDown.remove(onWindowKeyDown);
		FlxG.stage.window.onTextInput.remove(onWindowTextInput);
		FlxG.stage.window.textInputEnabled = prevTextInput;
		if (focused) ClientPrefs.toggleVolumeKeys(true);
		Mouse.cursor = MouseCursor.ARROW;
		FlxG.mouse.useSystemCursor = prevSystemCursor;
		super.destroy();
	}
}
