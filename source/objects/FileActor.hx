package objects;

import objects.shops.TetolingSkin;

/**
 * Una de las cinco IAs de cuerpo entero, con los pies en `floor` y centrada en `x`, para las charlas entre archivos (25/12/2026). Femme sale de chibi, con las
 * poses `close` y `melted` de su tienda (decision del usuario).
 */
class FileActor extends FlxSprite
{
	public var who:String;
	var at:Float;
	var floor:Float;

	public static final NAMES:Map<String, String> = ['raymond' => 'Raymond', 'gaster' => 'Gaster', 'femme' => 'Infemme', 'tetoling' => 'Tetoling', 'phanes' => 'Spongephanes'];
	public static final COLORS:Map<String, FlxColor> = [
		'raymond' => RaymondDialogue.NAME_COLOR, 'gaster' => 0xFFE8E8F0, 'femme' => 0xFFFF8FB8, 'tetoling' => 0xFFFF6C88, 'phanes' => 0xFFFFC428
	];
	/** Su voz en las tiendas: el sonido, cuantos hay desde que numero, y a que volumen. */
	public static final VOICES:Map<String, Array<Dynamic>> = [
		'gaster' => ['gaster_shop/wingding', 1, 7, 0.6], 'femme' => ['shops/femme/voice_a', 0, 3, 0.55], 'tetoling' => ['shops/tetoling/voice', 0, 3, 0.5], 'phanes' => ['shops/phanes/voice', 0, 3, 0.5]
	];

	public function new(who:String, x:Float, floor:Float)
	{
		super();
		this.who = who;
		at = x;
		this.floor = floor;
		antialiasing = ClientPrefs.data.antialiasing;
		scrollFactor.set();
		switch (who)
		{
			case 'gaster':
				frames = Paths.getSparrowAtlas('gaster_shop/gaster');
				for (face in ['idle', 'talk', 'goofy', 'scary', 'surprised', 'focus']) animation.addByPrefix(face, face, 12, true);
			case 'femme':
				frames = Paths.getSparrowAtlas('shops/femme/loose');
				for (face in ['close', 'melted']) animation.addByPrefix(face, face, 8, true);
			case 'phanes':
				frames = Paths.getSparrowAtlas('shops/phanes/phanes');
				for (face in ['cool', 'default_talk', 'excited', 'feelings', 'left_talk', 'sad_wave', 'triste_talk', 'up_talk', 'wave', 'worried']) animation.addByPrefix(face, face, 10, true);
		}
		face('');
	}

	/** El dibujo de esa frase: '' es el de siempre (y otro traje, en Tetoling). */
	public function face(name:String)
	{
		switch (who)
		{
			case 'raymond':
				loadGraphic(Paths.image('raymond/' + (name == '' ? 'neutral' : name)));
				setGraphicSize(0, 440);
				updateHitbox();
				setPosition(at - width / 2, floor - height);
				y += RaymondFace.drop(name == '' ? 'neutral' : name, y, scale.y, floor + 10); // el corte, detras del borde de abajo
			case 'tetoling':
				TetolingSkin.wear(this, TetolingSkin.another(), at, floor, 400);
			default:
				if (name == '' || animation.getByName(name) == null) name = who == 'gaster' ? 'idle' : who == 'femme' ? 'close' : 'default_talk';
				animation.play(name, true);
				// el centro y los pies del dibujo dentro de su lienzo
				var foot:Array<Float> = who == 'gaster' ? [196, 448] : who == 'femme' ? [640, name == 'melted' ? 515 : 511] : [1077, name == 'cool' || name == 'worried' ? 733 : 768];
				var size:Float = who == 'gaster' ? 0.86 : who == 'femme' ? 0.78 : 1;
				scale.set(size, size);
				origin.set();
				offset.set();
				setPosition(at - foot[0] * size, floor - foot[1] * size);
		}
	}
}
