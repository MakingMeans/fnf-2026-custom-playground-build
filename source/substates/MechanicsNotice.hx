package substates;

import backend.GameLines;
import backend.InputFormatter;
import backend.MechanicsGuide;
import objects.UndertaleUI;

/**
 * El aviso de las mecanicas de una cancion, al entrar en ella: siempre o solo la primera vez, segun OPTIONS (el usuario, 30/12/2026; docs/specs/mechanics-notices.md). Antes de la
 * cuenta atras, con la cancion quieta detras: cada una con su dibujo, lo que hay que hacer y lo que pasa si no. Una sola, mas grande; mas de cuatro, en otra hoja.
 * Se quita con ENTER (con mando, el de aceptar). Cuando vuelve a salir, MechanicsGuide.
 */
class MechanicsNotice extends MusicBeatSubstate
{
	static inline final ROWS:Int = 4;
	static inline final WIDE:Int = 1010;
	static inline final TOP:Int = 92;
	/** Lo que no se puede quitar aun: el ENTER con el que se ha entrado en la cancion no cuenta. */
	static inline final WAIT:Float = 0.6;
	public static final COLORS:Map<String, FlxColor> = ['good' => 0xFF6EF082, 'bad' => 0xFFFF6060, 'keep' => 0xFFFFC446, 'space' => 0xFF78DCFF, 'move' => 0xFFD6B4FF];

	final list:Array<Mechanic>;
	final song:String;
	final fresh:Bool; // con «NEW» en el titulo: no se habia visto ninguna
	var view:FlxCamera;
	var shown:Array<Mechanic> = [];
	var page:FlxTypedGroup<FlxSprite>;
	var time:Float = 0;
	var at:Int = 0;

	public function new(list:Array<Mechanic>, song:String)
	{
		super();
		this.list = list;
		this.song = song;
		fresh = MechanicsGuide.fresh(list);
	}

	override function create()
	{
		super.create();
		// en una camara suya: las de la cancion pueden ir torcidas, con zoom o con un sombreador
		view = new FlxCamera();
		view.bgColor = 0;
		FlxG.cameras.add(view, false);
		cameras = [view];
		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.alpha = 0.55;
		add(shade);
		page = new FlxTypedGroup<FlxSprite>();
		add(page);
		view.alpha = 0;
		turn();
	}

	/** La hoja que toca. */
	function turn()
	{
		page.forEach(spr -> spr.destroy());
		page.clear();
		shown = list.slice(at, at + ROWS);
		at += ROWS;
		time = 0;
		FlxG.sound.play(Paths.sound('cards/message'));
		#if debug backend.SelfShots.note('aviso de mecanicas: ' + [for (one in shown) one.id].join(', ')); #end

		var alone:Bool = list.length == 1;
		var x:Int = Std.int((FlxG.width - WIDE) / 2), left:Int = alone ? 170 : 150;
		// primero los textos, que dicen lo alta que es cada fila
		var rows:Array<Array<FlxSprite>> = [];
		var heights:Array<Int> = [];
		for (one in shown)
		{
			var words:Array<String> = MechanicsGuide.words(one.id);
			var name:FlxText = UndertaleUI.text(x + left, 0, 0, words[0].toUpperCase(), FlxColor.WHITE, LEFT, alone ? 48 : 32);
			var says:FlxText = UndertaleUI.text(x + left, 0, WIDE - left - 34, words[2], 0xFFD6D6E0, LEFT, 32);
			rows.push([picture(one.id, alone), name, says].concat(verb(words[1], COLORS.get(one.tag), x + left + name.width + 14)));
			heights.push(Std.int(Math.max(alone ? 170 : 96, name.height + says.height + 14)));
		}
		var high:Int = TOP + 56;
		for (height in heights) high += height;
		var y:Int = Std.int((FlxG.height - high) / 2);
		page.add(UndertaleUI.box(x, y, WIDE, high));
		page.add(UndertaleUI.text(x + 32, y + 22, 0, GameLines.at('mechanics_notice', (list.length > 1 ? 1 : 0) + (fresh ? 0 : 3)), 0xFFFFEC50, LEFT, 48));
		var top:Int = y + TOP;
		for (i => row in rows)
		{
			var icon:FlxSprite = row[0], name:FlxSprite = row[1];
			icon.setPosition(Std.int(x + left / 2 + 4 - icon.width / 2), Std.int(top + (heights[i] - 14) / 2 - icon.height / 2));
			name.y = top;
			row[2].y = top + name.height + 2;
			row[3].y = top + Std.int((name.height - row[3].height) / 2);
			row[4].y = row[3].y + 1;
			for (spr in row) page.add(spr);
			top += heights[i];
		}
		var key:FlxText = UndertaleUI.text(x, y + high - 52, WIDE - 40, controls.controllerMode ? InputFormatter.actionName('accept').toUpperCase() : 'ENTER / SPACE', 0xFFFFEC50, RIGHT, 32);
		page.add(key);
	}

	/** Lo que hay que hacer, en negro sobre su color. */
	function verb(text:String, color:FlxColor, x:Float):Array<FlxSprite>
	{
		var says:FlxText = UndertaleUI.text(x + 10, 0, 0, text, FlxColor.BLACK, LEFT, 32);
		var back:FlxSprite = new FlxSprite(x, 0).makeGraphic(1, 1, color);
		back.scale.set(Std.int(says.width) + 18, 36);
		back.updateHitbox();
		return [back, says];
	}

	function picture(id:String, big:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mechanics/$id'));
		var zoom:Float = Math.min((big ? 130 : 88) / spr.frameWidth, (big ? 200 : 88) / spr.frameHeight);
		spr.scale.set(zoom, zoom);
		spr.updateHitbox();
		spr.antialiasing = true;
		return spr;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		view.alpha = Math.min(1, view.alpha + elapsed * 6);
		if (time < WAIT || !(FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || controls.controllerMode && controls.ACCEPT || auto())) return;
		FlxG.sound.play(Paths.sound('cards/key_press'));
		MechanicsGuide.learn(shown, song);
		if (at < list.length) turn();
		else close();
	}

	/** Las pruebas no tienen quien pulse: -notices-go <segundos> pasa las hojas solo. */
	function auto():Bool
	{
		#if debug
		var i:Int = Sys.args().indexOf('-notices-go');
		return i > -1 && i + 1 < Sys.args().length && time >= Std.parseFloat(Sys.args()[i + 1]);
		#else
		return false;
		#end
	}

	override function destroy()
	{
		super.destroy();
		if (FlxG.cameras.list.contains(view)) FlxG.cameras.remove(view);
	}
}
