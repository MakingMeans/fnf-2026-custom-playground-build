package states.stages.objects;

import backend.InputFormatter;
import flixel.input.keyboard.FlxKey;
import objects.Note;
import objects.StrumNote;
import shaders.ColorSwap;
import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;

/**
 * Una cancion que pasa a 6 teclas a mitad (24/12/2026, PLAN_CORRECCIONES_24-12, seccion 8), como Rempalago pero con las flechas de la cancion y sin tocar
 * su chart: `data/six_keys.json` (tools/six_keys.py) dice en que momento y que notas cambian a los dos carriles nuevos, el 4 y el 5, que van en el centro.
 * Cuatro segundos antes sale el aviso con las teclas (Opciones > Controles, 6 KEYS); en el cambio las flechas se abren para dejar sitio.
 *
 * Los carriles nuevos son los de Rempalago: el 4, una flecha a la derecha amarilla; el 5, una a la izquierda azul violeta (25/12/2026). Con la carta morada estan las seis en su sitio
 * desde el principio y nada se mueve. Quien mueva las flechas (ArrowMods) sigue mandando: a lo que diga se le suma la separacion, y
 * las dos del centro van a la altura de sus vecinas. `update` tiene que ir despues de quien las mueva y antes de que PlayState coloque las notas.
 */
@:access(states.PlayState)
@:access(objects.Note)
@:access(flixel.FlxBasic)
class SixKeys
{
	/** En que columna va cada carril: izquierda, abajo, [4], [5], arriba, derecha. */
	static final COLUMNS:Array<Int> = [0, 1, 4, 5, 2, 3];
	static final COLORS:Array<Array<FlxColor>> = [[0xFFFFD21F, 0xFFFFFFFF, 0xFF7A4B00], [0xFF5C5CFF, 0xFFFFFFFF, 0xFF12125C]];
	/** El dibujo de cada una: la flecha derecha y la izquierda de la cancion. */
	static final DRAWN:Array<Int> = [3, 0];
	/** Con una piel que no admite colores, lo que se gira el tono de la roja y de la morada (de 0 a 1) para llegar a esos dos. */
	static final HUES:Array<Float> = [48 / 360, -50 / 360];
	static inline final GAP:Float = 104;
	static inline final WARNING:Float = 4000;

	static function load():Dynamic
		return haxe.Json.parse(Paths.getTextFromFile('data/six_keys.json'));

	var play:PlayState;
	var from:Float;
	var on:Bool = false;
	var purple:Bool;
	var swaps:Array<ColorSwap> = [];
	var spread:Float = 0;
	/** Lo que se le ha sumado a cada flecha y donde la dejo: si nadie la ha movido desde entonces, se parte de lo de antes. */
	var base:Array<Float> = [];
	var left:Array<Float> = [for (lane in 0...4) Math.NaN];
	var warning:FlxText;
	var labels:Array<FlxText> = [];
	var labelTime:Float = -1;

	public function new(play:PlayState, song:String)
	{
		this.play = play;
		var data:Dynamic = Reflect.field(load(), song);
		from = data.from;
		purple = backend.Cards.on('purple');
		play.singAnimations = play.singAnimations.slice(0, 4).concat(['singDOWN', 'singUP']);

		var palettes:Array<RGBPalette> = [for (color in COLORS)
		{
			var palette:RGBPalette = new RGBPalette();
			palette.r = color[0];
			palette.g = color[1];
			palette.b = color[2];
			palette;
		}];
		for (hue in HUES)
		{
			var swap:ColorSwap = new ColorSwap();
			swap.hue = hue;
			swaps.push(swap);
		}
		for (i in 0...2)
		{
			var like:StrumNote = play.playerStrums.members[i == 0 ? 1 : 2];
			var rgb:Bool = like.useRGBShader;
			var strum:StrumNote = new StrumNote(like.x, like.y, DRAWN[i], 1);
			strum.downScroll = like.downScroll;
			strum.ID = 4 + i;
			strum.scale.copyFrom(like.scale);
			strum.updateHitbox();
			// sin camara propia la da el grupo (el HUD); `like.cameras` devolveria la del escenario
			if (like._cameras != null) strum.cameras = like._cameras;
			strum.scrollFactor.copyFrom(like.scrollFactor);
			if (rgb && strum.rgbShader != null) strum.rgbShader = new RGBShaderReference(strum, palettes[i]);
			strum.playAnim('static', true);
			strum.alpha = 0;
			play.playerStrums.add(strum);
			play.strumLineNotes.add(strum);
		}

		var moves:Array<Array<Float>> = data.notes;
		var next:Map<Int, Array<Array<Float>>> = new Map();
		for (move in moves)
		{
			var key:Int = Math.round(move[0]);
			if (!next.exists(key)) next.set(key, []);
			next.get(key).push(move);
		}
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.isSustainNote || note.blockColor.length > 0) continue;
			var key:Int = Math.round(note.strumTime);
			for (k in [key, key - 1, key + 1])
				for (move in next.get(k) ?? [])
					if (note.noteData == Std.int(move[1]) && Math.abs(move[0] - note.strumTime) < 1.5)
					{
						var lane:Int = Std.int(move[2]);
						for (piece in note.tail.concat([note])) change(piece, lane, palettes[lane - 4], swaps[lane - 4]);
						move[1] = -1;
					}
		}
		if (purple) spread = 1;
	}

	/** Esa nota (o ese trozo de larga) pasa al carril nuevo: el dibujo de la derecha o el de la izquierda, con su color. */
	static function change(note:Note, lane:Int, palette:RGBPalette, swap:ColorSwap)
	{
		var end:Bool = note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end');
		var height:Int = note.frameHeight;
		var rgb:Bool = note.rgbShader != null && note.rgbShader.enabled;
		note.noteData = DRAWN[lane - 4];
		if (PlayState.isPixelStage) note.loadPixelNoteAnims();
		else
		{
			var scale:FlxPoint = FlxPoint.get().copyFrom(note.scale);
			note.loadNoteAnims();
			note.scale.copyFrom(scale);
			scale.put();
		}
		note.animation.play(Note.colArray[note.noteData] + (note.isSustainNote ? (end ? 'holdend' : 'hold') : 'Scroll'), true);
		if (note.isSustainNote && !end && note.frameHeight > 0 && note.frameHeight != height) note.scale.y *= height / note.frameHeight;
		note.updateHitbox();
		if (rgb) note.rgbShader = new RGBShaderReference(note, palette);
		else note.shader = swap.shader;
		note.noteData = lane;
		note.noteSplashData.disabled = true; // los chispazos solo tienen los cuatro colores de siempre
	}

	public function update(elapsed:Float)
	{
		if (play.isDead) return;
		var ms:Float = Conductor.songPosition;
		if (!on && ms >= from)
		{
			on = true;
			play.sawMechanic('6k');
			play.keysArray = RempalagoStage.KEYS_6K.copy();
			for (lane in 0...4) play.playerStrums.members[lane].playAnim('static'); // una tecla mantenida en el cambio ya no es de ese carril
		}
		if (warning == null && ms >= from - WARNING && ms < from + 3000) warn();
		if (!purple) spread = FlxEase.quadInOut(FlxMath.bound((ms - from + 500) / 500, 0, 1));
		place();
		if (labelTime < 0) return;
		labelTime += elapsed;
		var shown:Float = FlxMath.bound(Math.min(labelTime * 3, (WARNING + 3500) / 1000 - labelTime), 0, 1);
		warning.alpha = FlxMath.bound(Math.min(labelTime * 3, WARNING / 1000 + 0.6 - labelTime), 0, 1) * (ClientPrefs.data.flashing && ms > from - 1500 && Std.int(labelTime * 8) % 2 == 0 ? 0.55 : 1);
		if (ms < from) warning.text = '6 KEYS IN ${Math.ceil((from - ms) / 1000)}...';
		else warning.text = '6 KEYS!';
		// lejos de las flechas, que con Curse of the Wicked estan al otro lado
		var bottom:Bool = ClientPrefs.data.downScroll != (play.curses != null && play.curses.turnShare >= 0.5);
		warning.y = bottom ? 150 : FlxG.height - 230;
		var tall:Float = play.playerStrums.members[0].height; // el mismo para todas
		for (lane => label in labels)
		{
			var strum:StrumNote = play.playerStrums.members[lane];
			label.alpha = shown;
			// antes del cambio, donde va a estar cada una
			var x:Float = strum.x + (1 - spread) * offset(lane);
			label.setPosition(x + strum.width / 2 - label.width / 2, ClientPrefs.data.downScroll ? strum.y - label.height - 6 : strum.y + tall + 6);
			if (play.curses != null && play.curses.turnShare >= 0.5) label.y = FlxG.height - label.y - label.height; // Curse of the Wicked: las flechas estan al otro lado
		}
		if (labelTime < (WARNING + 3500) / 1000) return;
		labelTime = -1;
		for (label in labels.concat([warning]))
		{
			play.remove(label, true);
			label.destroy();
		}
		labels = [];
	}

	/** Lo que hay que correr esa flecha para pasar de su sitio de 4 al de 6. */
	function offset(lane:Int):Float
	{
		var column:Float = (COLUMNS.indexOf(lane) - 2.5) * GAP;
		return column - (lane == 4 ? -0.5 : lane == 5 ? 0.5 : lane - 1.5) * Note.swagWidth;
	}

	function place()
	{
		var strums:Array<StrumNote> = play.playerStrums.members;
		// el centro de las cuatro, sin que las de fuera se salgan de la pantalla
		var middle:Float = 0;
		for (lane in 0...4)
		{
			if (strums[lane].x != left[lane]) base[lane] = strums[lane].x; // la primera vez, NaN: siempre distinto
			middle += base[lane] / 4;
		}
		var half:Float = 2.5 * GAP;
		var keep:Float = FlxMath.bound(middle, half + 6, FlxG.width - strums[0].width - half - 6) - middle;
		for (lane in 0...4)
		{
			strums[lane].x = base[lane] + (offset(lane) + keep) * spread;
			left[lane] = strums[lane].x;
		}
		for (lane in 4...6)
		{
			var near:StrumNote = strums[lane == 4 ? 1 : 2];
			var strum:StrumNote = strums[lane];
			// en reposo es gris: el tono solo se gira al pulsarla
			if (!strum.useRGBShader) strum.shader = strum.animation.curAnim == null || strum.animation.curAnim.name == 'static' ? null : swaps[lane - 4].shader;
			strum.x = FlxMath.lerp(base[1], base[2], 0.5) + (lane == 4 ? -0.5 : 0.5) * Note.swagWidth + (offset(lane) + keep) * spread;
			strum.y = near.y;
			strum.visible = near.visible;
			strum.direction = near.direction;
			strum.downScroll = near.downScroll;
			strum.alpha = near.alpha * spread * (purple && !on ? 0.4 : 1);
		}
	}

	function warn()
	{
		warning = label('6 KEYS IN 4...', 44, FlxG.width);
		warning.color = 0xFFFFE34A;
		for (lane in 0...6)
		{
			var pad:Bool = Controls.instance.controllerMode; // con mando, el boton
			labels.push(label(InputFormatter.actionName(RempalagoStage.KEYS_6K[lane]), pad ? 22 : 34, pad ? 112 : 100));
		}
		labelTime = 0;
		FlxG.sound.play(Paths.sound('cards/equip'), 0.7);
	}

	function label(text:String, size:Int, width:Float):FlxText
	{
		var out:FlxText = new FlxText(0, 0, width, text, size);
		out.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		out.borderSize = 3;
		out.scrollFactor.set();
		out.cameras = [play.camOther];
		out.alpha = 0;
		play.add(out);
		return out;
	}
}
