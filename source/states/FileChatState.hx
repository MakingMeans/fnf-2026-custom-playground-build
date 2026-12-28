package states;

import backend.CharacterFiles;
import flixel.addons.transition.FlxTransitionableState;
import objects.FileActor;
import objects.RaymondDialogue;
import objects.UndertaleUI;

/**
 * Lo que sale en vez de la intro cuando se han movido los archivos de personaje (25/12/2026; backend/CharacterFiles, docs/specs/character-files.md): la visita
 * y quien la recibe charlan dentro de la carpeta de este, con ENTER como siempre. Si lo que se borro fue Raymond, sale ella sola. Al acabar, cada una a su casa
 * y la portada ya montada. Cerrar a medias no la gasta: la siguiente vez se repite.
 */
class FileChatState extends MusicBeatState
{
	static inline final FLOOR:Int = 470;

	/** Lo que ha dicho CharacterFiles.arrival. */
	var what:String;
	var lines:Array<Array<String>>;
	var actors:Array<FileActor> = [];
	var talk:RaymondDialogue;
	var index:Int = -1;
	var over:Bool = false;

	public function new(what:String)
	{
		super();
		this.what = what;
	}

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		super.create();
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.mouse.visible = false;
		var alone:Bool = what.indexOf('>') < 0;
		var guest:String = what.split('>')[0], host:String = alone ? 'raymond' : what.split('>')[1];

		// la ventana de la carpeta
		add(UndertaleUI.box(60, 24, 1160, 456));
		var bar:FlxSprite = new FlxSprite(66, 30).makeGraphic(1, 1, 0xFF23232E);
		bar.scale.set(1148, 40);
		bar.updateHitbox();
		add(bar);
		add(UndertaleUI.text(84, 34, 0, 'VERY_IMPORTANT_STUFF \\ ' + CharacterFiles.folder(host), 0xFFB8B8C8, LEFT, 32));
		add(UndertaleUI.text(1174, 34, 0, 'x', 0xFFB8B8C8, LEFT, 32));

		if (alone)
		{
			actors.push(new FileActor('raymond', 640, FLOOR));
			lines = CharacterFiles.alone(what);
		}
		else
		{
			actors.push(new FileActor(guest, 360, FLOOR));
			actors.push(new FileActor(host, 920, FLOOR));
			lines = backend.PlayerActs.chatAgain(host).concat(CharacterFiles.chat(guest, host));
		}
		for (actor in actors) add(actor);
		// los pies, detras del borde de abajo
		var floor:FlxSprite = new FlxSprite(0, 480).makeGraphic(1, 1, FlxColor.BLACK);
		floor.scale.set(FlxG.width, 240);
		floor.updateHitbox();
		add(floor);
		var edge:FlxSprite = new FlxSprite(60, 474).makeGraphic(1160, 6, FlxColor.WHITE);
		add(edge);

		add(talk = new RaymondDialogue(90, 530, 1100, 172));
		talk.visible = false;
		FlxG.sound.playMusic(Paths.music('gaster_shop'), 0);
		FlxG.sound.music.pitch = alone ? 0.8 : 1;
		FlxG.sound.music.fadeIn(1.2, 0, 0.45);
		FlxG.camera.fade(FlxColor.BLACK, 0.6, true, next);
	}

	function next()
	{
		index++;
		if (index >= lines.length)
		{
			finish();
			return;
		}
		var line:Array<String> = lines[index];
		for (actor in actors)
		{
			var speaking:Bool = actor.who == line[0];
			actor.color = speaking ? FlxColor.WHITE : 0xFF6E6E80;
			if (speaking) actor.face(line[1]);
		}
		talk.setName(FileActor.NAMES[line[0]], FileActor.COLORS[line[0]]);
		talk.samples = FileActor.VOICES[line[0]];
		talk.say(backend.Raymond.fill(line[2]), line.length > 3 ? line[3] : '');
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (over || index < 0) return;
		if (!controls.ACCEPT) return;
		if (!talk.finished) talk.finish();
		else next();
	}

	function finish()
	{
		over = true;
		CharacterFiles.everyoneHome();
		FlxG.sound.music.fadeOut(1.2);
		talk.arrow = false;
		for (actor in actors) FlxTween.tween(actor, {alpha: 0}, 0.25); // primero ellos y luego el cuadro
		new FlxTimer().start(0.35, _ -> talk.visible = false);
		new FlxTimer().start(0.6, _ -> FlxG.camera.fade(FlxColor.BLACK, 0.8, false, function()
		{
			FlxG.sound.music.stop();
			FlxG.sound.music = null; // la del menu empieza de cero, a su velocidad
			TitleState.initialized = true; // sin intro: la portada
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new TitleState());
		}));
	}
}
