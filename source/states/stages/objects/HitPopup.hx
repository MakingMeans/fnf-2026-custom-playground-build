package states.stages.objects;

/**
 * Lo que PlayState.popUpScore acaba de sacar por una nota (la calificación y, detrás, los números del combo), para que un escenario lo coloque
 * como su mod. Se llama desde goodNoteHit, que va justo después.
 */
class HitPopup
{
	/** Marca (en ID) de lo que ya se ha colocado: con los combos apilados, en el grupo siguen los de las notas de antes. */
	static inline var PLACED:Int = 7714;

	/** La calificación es la primera; vacío si esta nota no ha sacado nada (una larga, por ejemplo). */
	public static function take(play:PlayState):Array<FlxSprite>
	{
		var fresh:Array<FlxSprite> = [];
		for (spr in play.comboGroup.members)
		{
			if (spr == null || !spr.alive || spr.ID == PLACED) continue;
			spr.ID = PLACED;
			fresh.push(spr);
		}
		return fresh;
	}
}
