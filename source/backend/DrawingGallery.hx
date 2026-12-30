package backend;

import haxe.Json;

/**
 * Los dibujos de MariSAD en la tienda de Raymond (el usuario, 30/12/2026; docs/specs/offering-box.md): los treinta y ocho del teatro de W14, ya terminados, con su
 * titulo. La pagina solo existe despues de ganar el teatro, y hasta entonces no lleva nada de ellos dentro. Las imagenes, en data/raymond/drawings.json (las hace
 * tools/offering_box/dibujos.py con las hojas del teatro); los textos, en game_lines.json (`gallery_words` y `gallery_titles`).
 */
class DrawingGallery
{
	public static function on():Bool
		return ItemGuide.ready() && MapEvents.has(DrawingShow.EVENT);

	/** Los datos de la pagina, o `null`. */
	public static function json():String
	{
		if (!on()) return 'null';
		var pictures:Array<Array<String>> = Json.parse(Paths.getTextFromFile('data/raymond/drawings.json'));
		var words:Array<String> = GameLines.list('gallery_words');
		var titles:Array<String> = GameLines.list('gallery_titles');
		return ItemGuide.safe({
			title: words[0],
			intro: words[1],
			hello: words[2],
			list: [for (i => picture in pictures) [picture[1], i < titles.length ? titles[i] : picture[0]]]
		});
	}
}
