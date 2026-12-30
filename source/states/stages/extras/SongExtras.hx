package states.stages.extras;

import states.stages.extras.W10Extras;
import states.stages.extras.W11Extras;
import states.stages.extras.W12Extras;
import states.stages.extras.W13Extras;
import states.stages.extras.W14Extras;
import states.stages.extras.StarRoadExtras;
import states.stages.extras.WXExtras;

/** Que mecanica propia lleva cada cancion (24/12/2026) y sus datos medidos en el chart (`data/song_extras.json`). */
class SongExtras
{
	static var all:Dynamic = null;

	/** La lista `name` de esa cancion (ms, o [ms, carril], o [desde, hasta]); vacia si no tiene. */
	public static function list(song:String, name:String):Array<Dynamic>
	{
		if (all == null) all = haxe.Json.parse(Paths.getTextFromFile('data/song_extras.json'));
		var data:Dynamic = Reflect.field(all, song);
		var out:Dynamic = data != null ? Reflect.field(data, name) : null;
		return out != null ? (cast out : Array<Dynamic>).copy() : [];
	}

	public static function times(song:String, name:String):Array<Float>
		return [for (v in list(song, name)) (v : Float)];

	public static function zones(song:String, name:String):Array<Array<Float>>
		return [for (v in list(song, name)) [(v[0] : Float), (v[1] : Float)]];

	public static function notes(song:String, name:String):Array<Array<Int>>
		return [for (v in list(song, name)) [Std.int(v[0]), Std.int(v[1])]];

	/** Las flechas dando vueltas en esos tramos (ms): una vuelta cada `lap` ms, con el circulo a `size`. */
	public static function circles(mods:backend.ArrowMods, zones:Array<Array<Float>>, lap:Float, size:Float)
	{
		var step:Float = Conductor.stepCrochet;
		for (zone in zones)
		{
			var from:Float = zone[0] / step;
			var to:Float = zone[1] / step;
			mods.set(from, 'circleTurn', 0);
			mods.ease(from, to, 'circleTurn', Math.max(1, Math.round((zone[1] - zone[0]) / lap)), 'linear');
			mods.ease(from, from + 16, 'circle', size, 'sineInOut');
			mods.ease(to - 16, to, 'circle', 0, 'sineInOut');
		}
	}

	public static function make(song:String):SongExtra
	{
		return switch (song)
		{
			// W10
			case 'golden-land': new GoldenLandExtra();
			case 'hito-mania': new HitoManiaExtra();
			// W11
			case 'parasite': new ParasiteExtra();
			case 'baumkuchen-end-credits': new BaumkuchenExtra();
			case 'its-complicated-(sayori-mix)': new ComplicatedExtra();
			case 'young-girl-a': new TrapExtra('Crossed Note', 'w11/scribble', 'mech/bad_note', 0.9); // el triple, un 45 % (el usuario, 30/12/2026)
			// W12
			case 'override' | 'override-sekai': new TrapExtra('Error Note', 'w12/error', 'mech/bad_note', 0.5); // un 25 % (el usuario, 29/12/2026)
			case 'monitoring' | 'monitoring-best-friend-remix': new MonitoringExtra();
			// W13
			case 'yararara': new YararaExtra();
			case 'lore': new LoreExtra();
			case 'medicine': new MedicineExtra();
			case 'laughing-fit': new LaughingFitExtra();
			case 'thermal-shock': new ThermalShockExtra();
			case 'blackened': new BlackenedExtra();
			case 'shotgun-shell': new ShotgunShellExtra();
			case 'hellbent': new HellbentExtra();
			// W14
			case 'toxic-gossip-train': new GossipExtra();
			case 'markov': new MarkovExtra();
			case 'ballistic': new WhittyBombsExtra(true);
			case 'mesmerizer': new MesmerizerExtra();
			case 'demise': new DemiseExtra();
			case 'unbeatable': new UnbeatableExtra();
			// W1X
			case 'retry-now': new RetryNowExtra();
			case 'the-uprising': new UprisingExtra();
			case 'overhead' | 'overhead-erect': new WhittyBombsExtra(false);
			// W2X
			case 'ego-renegade-boy': new EgoExtra();
			case 'ievan-polkka' | 'ievan-polkka-bf-mix': new IevanExtra();
			case 'cataclysm': new CataclysmExtra();
			// Star Road (28/12/2026)
			case 'yourself': new MirrorExtra();
			case 'happy-ending': new DuetExtra();
			// Lost World
			case 'rabbit-hole' | 'rabbit-hole-metal': new RabbitHoleExtra();
			// W3X
			case 'so-sorry': new SoSorryExtra();
			case 'world-of-chaos': new WorldOfChaosExtra();
			case 'future-sound': new FutureSoundExtra();
			// las que solo llevan una seccion de alma (24/12/2026): W3, W5, W6, W10 y W11
			case 'birdbrain' | 'cornered' | 'mondaylovania' | 'perseverance' | 'kinemorto': new SoulExtra(song);
			// y las que solo llevan una de dibujo: W1, W4, W6 y W9
			case 'weathergirl' | 'teto-the-31st' | 'bake-no-hana' | 'terminated': new SketchExtra(song);
			// y las que pasan a 6 teclas a mitad: W3, W2, W6, W8 y la del codigo (la de Scarlet paso a Butcher Vanity el 29/12/2026)
			case 'butcher-vanity' | 'paracetamol' | 'casanova' | 'pop-a-corn' | 'miku': backend.FourKeys.on ? null : new SixKeysExtra(song);
			default: null;
		}
	}
}
