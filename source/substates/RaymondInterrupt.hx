package substates;

import backend.Raymond.RaymondLine;
import objects.RaymondDialogue;
import objects.RaymondFace;

/**
 * Raymond se mete en una pantalla que no es suya (25/12/2026): oscurece lo que haya, asoma por la derecha y dice unas frases, con ENTER como siempre. Sirve
 * para lo que contesta en Opciones, por Steam o por sus archivos. Al acabar se desvanece ella y, despues, su cuadro. `done`: al irse.
 */
class RaymondInterrupt extends MusicBeatSubstate
{
	/** Del mismo tamano que en sus escenas. */
	static inline final HER_Y:Float = 8;
	static inline final BOX_Y:Int = 500;
	/** Donde queda su cara: ningun dibujo se sale del cuadro por la derecha, que ensenaria el corte. */
	static inline final FACE_AT:Float = 890;

	var lines:Array<RaymondLine>;
	var done:Void->Void;
	var shade:FlxSprite;
	var her:FlxSprite;
	var talk:RaymondDialogue;
	var faceX:Float = 0;
	var time:Float = 0;
	var leaving:Bool = false;

	public function new(lines:Array<RaymondLine>, ?camera:FlxCamera, ?done:Void->Void)
	{
		super();
		if (camera != null) cameras = [camera];
		this.lines = lines.copy();
		this.done = done;
	}

	override function create()
	{
		super.create();
		shade = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.scrollFactor.set();
		shade.alpha = 0;
		add(shade);
		add(her = new FlxSprite());
		her.antialiasing = ClientPrefs.data.antialiasing;
		her.scrollFactor.set();
		add(talk = new RaymondDialogue(90, BOX_Y, 1100, 196));
		talk.visible = false;
		face(lines[0].face);
		her.x = FlxG.width;
		FlxTween.tween(shade, {alpha: 0.72}, 0.25);
		FlxG.sound.play(Paths.sound('raymond/snd_impact'), 0.6);
	}

	function face(name:String)
	{
		if (name == null || name == '') return;
		her.loadGraphic(Paths.image('raymond/$name'));
		var old:Float = faceX;
		faceX = RaymondFace.faceX(name);
		her.x += old - faceX;
		var low:Array<Float> = RaymondFace.LOW.get(name);
		var size:Float = low != null ? low[0] : 1;
		her.origin.set(faceX, 0);
		her.scale.set(size, size);
		her.y = HER_Y + (low != null ? low[1] : 0);
		her.y += RaymondFace.drop(name, her.y, size, BOX_Y);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		her.x = FlxMath.lerp(FACE_AT - faceX, her.x, Math.exp(-elapsed * 12));
		if (leaving || time < 0.35) return;
		if (!talk.visible) next();
		else if (controls.ACCEPT || controls.justPressed('ow_accept'))
		{
			if (!talk.finished) talk.finish();
			else next();
		}
	}

	function next()
	{
		if (lines.length > 0)
		{
			var line:RaymondLine = lines.shift();
			face(line.face);
			if (line.act == 'steam') backend.Mischief.closeSteam();
			talk.say(backend.Raymond.fill(line.text), line.tone);
			return;
		}
		leaving = true;
		talk.arrow = false;
		FlxTween.tween(her, {alpha: 0}, 0.25);
		new FlxTimer().start(0.35, function(_)
		{
			talk.visible = false;
			FlxTween.tween(shade, {alpha: 0}, 0.25, {onComplete: function(_)
			{
				close();
				if (done != null) done();
			}});
		});
	}
}
