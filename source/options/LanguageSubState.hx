package options;

import backend.MenuSfx;
import backend.Raymond;
import backend.Raymond.RaymondLine;

/**
 * El idioma (el usuario, 28/12/2026): el ingles arriba y un monton mas, con el aspecto de siempre de Psych. No se puede cambiar: al elegir otro, Raymond no
 * deja, como con la pantalla completa (backend/ScreenGrip), y el juego sigue en ingles. Los nombres, solo con letras que tiene images/alphabet en negrita.
 */
class LanguageSubState extends MusicBeatSubstate
{
	#if TRANSLATIONS_ALLOWED
	/** Lo que pone en la lista y como lo llama ella. */
	static final LANGUAGES:Array<Array<String>> = [
		['English (US)', 'English'], ['Español', 'Spanish'], ['Português', 'Portuguese'], ['Français', 'French'], ['Deutsch', 'German'], ['Italiano', 'Italian'],
		['Japanese', 'Japanese'], ['Korean', 'Korean'], ['Chinese', 'Chinese'], ['Russian', 'Russian'], ['Arabic', 'Arabic'], ['Hindi', 'Hindi'],
		['Polski', 'Polish'], ['Nederlands', 'Dutch'], ['Svenska', 'Swedish'], ['Norsk', 'Norwegian'], ['Suomi', 'Finnish'], ['Íslenska', 'Icelandic'],
		['Magyar', 'Hungarian'], ['Türkçe', 'Turkish'], ['Greek', 'Greek'], ['Català', 'Catalan'], ['Euskara', 'Basque'], ['Galego', 'Galician'],
		['Gaeilge', 'Irish'], ['Kiswahili', 'Swahili'], ['Quechua', 'Quechua'], ['Guaraní', 'Guarani'], ['Tagalog', 'Tagalog'], ['Hawaiian', 'Hawaiian'],
		['Latin', 'Latin'], ['Esperanto', 'Esperanto'], ['Toki Pona', 'Toki Pona'], ['Pig Latin', 'Pig Latin'], ['Morse Code', 'Morse code'], ['Binary', 'binary'],
		['English (Upside Down)', 'English, but upside down']
	];
	/** El que se acaba de pedir, para sus frases ({LANGUAGE}). */
	public static var asked:String = 'Spanish';
	/** Veces que se ha intentado en esta sesion: ella contesta a cada una. */
	static var tries:Int = 0;

	var grpLanguages:FlxTypedGroup<Alphabet> = new FlxTypedGroup<Alphabet>();
	var curSelected:Int = 0;

	public function new()
	{
		super();

		var bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFFea71fd;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		add(bg);
		add(grpLanguages);

		for (num => lang in LANGUAGES)
		{
			var text:Alphabet = new Alphabet(0, 300, lang[0], true);
			text.isMenuItem = true;
			text.targetY = num;
			text.changeX = false;
			text.distancePerItem.y = 100;
			text.screenCenter(X);
			grpLanguages.add(text);
		}
		changeSelected();
		for (text in grpLanguages) text.snapToPosition();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var mult:Int = (FlxG.keys.pressed.SHIFT) ? 4 : 1;
		if(controls.UI_UP_P)
			changeSelected(-1 * mult);
		if(controls.UI_DOWN_P)
			changeSelected(1 * mult);
		if(FlxG.mouse.wheel != 0)
			changeSelected(FlxG.mouse.wheel * mult);

		if(controls.BACK)
		{
			close();
			MenuSfx.back();
			return;
		}

		if(controls.ACCEPT) choose();
	}

	function choose()
	{
		MenuSfx.ok();
		if (curSelected == 0) return; // ya esta en ingles
		var lines = refusal();
		// antes de que ella aparezca no hay quien lo diga: vuelve al ingles sin mas
		if (Raymond.phase <= Raymond.NONE || lines.length < 1)
		{
			changeSelected(-curSelected);
			return;
		}
		openSubState(new substates.RaymondInterrupt(lines, null, () -> changeSelected(-curSelected)));
	}

	/** Lo que dice: la primera vez, una escena; despues, otras frases, y al final, amenazas. */
	static function refusal():Array<RaymondLine>
	{
		asked = LANGUAGES[current][1];
		tries++;
		if (tries == 1) return Raymond.lines('lang_first');
		var again:Array<RaymondLine> = Raymond.lines('lang_again');
		if (tries - 2 < again.length) return [again[tries - 2]];
		var list:Array<RaymondLine> = Raymond.lines('threats');
		return list.length < 1 ? again : [list[(tries - 2 - again.length) % list.length]];
	}

	static var current:Int = 0;

	function changeSelected(change:Int = 0)
	{
		curSelected = current = FlxMath.wrap(curSelected + change, 0, LANGUAGES.length-1);
		for (num => lang in grpLanguages)
		{
			lang.targetY = num - curSelected;
			lang.alpha = 0.6;
			if(num == curSelected) lang.alpha = 1;
		}
		MenuSfx.move();
	}
	#end
}
