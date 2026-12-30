package backend.platform;

/**
 * Algo que se mueve o reacciona. `kind`: 'slide' (va y viene), 'crumble' (se cae al pisarlo), 'log' (se hunde con peso). Y las de
 * ideas de Celeste (25/12/2026): 'fall' (bloque entero que tiembla al pisarlo y se cae), 'zip' (arranca de golpe hasta `dx`,`dy` al pisarlo y vuelve despacio),
 * 'crystal' (tocarlo da un salto en el aire) y 'bubble' (mete a BF y lo dispara). Los dos ultimos no se pisan: `x` e `y` son su casilla.
 * Y las del 26/12: 'cloud' (nube azul: hunde y sube; saltando al subir se llega mucho mas alto), 'puff' (la rosa: una vez y se va), 'creep' (suelo de tentaculos:
 * al dejarlo le salen, y tocarlo otra vez mata), 'feather' (volar un rato), 'key' y 'lock' (llave y puerta cerrada), 'touch' y 'gate' (interruptores y la compuerta
 * que se abre al tocar todos los de su `group`), 'mover' (bloque con flecha: se monta, avanza `dx` casillas y arriba/abajo lo dirigen).
 * Y las que matan (tambien del 26/12): 'skewer' (el pilar con puas de SMW: `w` 3, `h` su largo; cada `period` pasos baja `dy` casillas de golpe, o sube si es
 * negativo, y vuelve despacio; tocarlo mata) y 'press' (el bloque con cara de Celeste: lo mismo, con `dx` o `dy`, pero es solido: solo mata si aplasta).
 * Y 'bridge' (el puente de tablas de SMW, `w` tablas): quieto, hasta que el evento lo corta y se cae tabla a tabla desde la derecha.
 */
typedef PlatformThing =
{
	var kind:String;
	/** Esquina, en casillas, y ancho. */
	var x:Float;
	var y:Float;
	var w:Int;
	/** slide, zip, skewer y press: lo que recorre, en casillas. slide, skewer y press: cada cuanto se repite y por donde empieza, en fotogramas. */
	@:optional var dx:Float;
	@:optional var dy:Float;
	@:optional var period:Int;
	@:optional var phase:Int;
	/** fall, lock, gate, skewer y press: su alto, en casillas (1 si no se dice). */
	@:optional var h:Int;
	/** touch y gate: cuales van juntos. */
	@:optional var group:Int;
}

/** Una corriente de aire: el rectangulo en casillas y lo que empuja por paso, en 1/256 de pixel. Con `period`, a rachas: sopla los primeros `on` pasos de cada `period`. */
typedef PlatformWind =
{
	var x:Int;
	var y:Int;
	var w:Int;
	var h:Int;
	var vx:Int;
	var vy:Int;
	@:optional var period:Int;
	@:optional var on:Int;
}

typedef PlatformFile =
{
	var name:String;
	var theme:String;
	var back:String;
	/** El dibujo de sus tablas: wood, grey o mush. */
	var plank:String;
	/** Lo que se ve en el fondo de los precipicios: '', 'lava', 'water', 'swamp', 'clouds'. */
	var front:String;
	/** 'switch' (con `color`) o 'door'. */
	var goal:String;
	@:optional var color:String;
	/** Las casillas, de arriba abajo: ver PlatformWorld.at. */
	var rows:Array<String>;
	var things:Array<PlatformThing>;
	@:optional var winds:Array<PlatformWind>;
	/** Colinas atravesables, las de delante despues: se cruzan andando y saltando desde abajo, y solo para su borde de arriba al caer sobre el. */
	@:optional var hills:Array<{x:Int, y:Int, w:Int}>;
	/** El compas de sus bloques de casete ('1' y '2'), en pulsos por minuto: el de su musica. */
	@:optional var tempo:Int;
	/** El reloj en el segundo cero de la musica: asi los turnos empiezan en sus compases. */
	@:optional var beat:Int;
	/** La columna de la que no se pasa (el final de Hakurei II, hasta la carrera), y donde salta la escena. */
	@:optional var limit:Int;
	@:optional var scene:Int;
	/** La carrera de Hakurei II (26/12/2026): la casilla de la puerta que se va volando, que hasta entonces es la meta. La `D` es adonde se va a posar. Con un `event`
		(The Uprising, 27/12/2026), la de su salida: empieza al acabar esa escena y la puerta no se mueve. */
	@:optional var race:{x:Int, y:Int};
	/** Lo que hace Raymond en un castillo (26/12/2026): `kind` 'bridge' (corta su puente), 'fire' (el muro de fuego de W13 persigue a BF hasta la meta) o 'engine' (enciende
		las trampas, que hasta entonces no hacen nada: los pilares, las prensas y los pinchos de detras de `at`). Salta al pisar esa columna. `speed`: lo que corre el fuego por paso. */
	@:optional var event:{kind:String, at:Int, ?speed:Int};
	/** La pelea contra MariSAD (27/12/2026, PlatformBoss), delante del boton: `w` columnas desde `x`, con los pies en la fila `y`. Al llegar BF se cierra a los dos lados. */
	@:optional var boss:{x:Int, y:Int, w:Int};
	/** Entre que dos columnas sale la pista del salto en la pared (el primer pozo, con suelo). */
	@:optional var tip:Array<Int>;
}

/** Como esta el jugador. Todo entero: las posiciones y velocidades van en 1/256 de pixel. */
typedef PlatformState =
{
	var x:Int;
	var y:Int;
	var vx:Int;
	var vy:Int;
	var frame:Int;
	/** Fotogramas desde que piso suelo (0, en el suelo) y desde que pidio saltar. */
	var air:Int;
	var asked:Int;
	var held:Bool;
	/** La pieza que pisa, o -1. */
	var ride:Int;
	/** Por pieza: crumble, fall y zip, los fotogramas desde que se piso (0, en su sitio); log, lo hundido; crystal y bubble, desde que se gasto. */
	var memory:Array<Int>;
	/** Tiene un salto en el aire (un cristal). */
	var extra:Bool;
	/** En que burbuja esta metido (-1, en ninguna), cuanto lleva dentro y lo que le queda de disparo, sin gravedad. */
	var bubble:Int;
	var inside:Int;
	var dash:Int;
	/** Pasos sin mandar de lado (un muelle de pared lo acaba de lanzar). */
	var lock:Int;
	/** El impulso del bloque en marcha que pisa o acaba de pisar (lo ultimo que se movio, por paso) y los pasos que le quedan para saltar con el. */
	var liftX:Int;
	var liftY:Int;
	var lifted:Int;
	/** Lo que lleva corriendo seguido (METER, a tope). */
	var meter:Int;
	/** La carrera guardada: lo que llevaba corriendo y los pasos que le quedan de aguantarlo (0, nada). */
	var kept:Int;
	var keeping:Int;
	/** El reloj de los casetes: no vuelve a cero al caer, para no perder el compas. */
	var clock:Int;
	/** Pasos de vuelo que quedan (la pluma). */
	var fly:Int;
	/** El ultimo punto de control que toco, o -1. */
	var check:Int;
	/** Los que ha tocado ya (un bit cada uno): no vuelven a contar. Antes se iban solo hacia la derecha, y en una torre se sube en zigzag. */
	var flagged:Int;
	/** Por pieza: lo que se ha desviado un 'mover', en 1/256 de pixel. */
	var aux:Array<Int>;
	/** Casillas de casete que aparecieron con BF dentro: no paran hasta que salga. */
	var ghost:Array<Int>;
	/** El salto en la pared: el lado de la que toca o acaba de tocar (1 a la derecha, -1 a la izquierda, 0 ninguna), los pasos que hace que no la toca y el lado
		del ultimo salto, que no se repite sin pisar suelo o saltar en la otra. */
	var wall:Int;
	var off:Int;
	var last:Int;
	/** El evento: 0, aun no; si no, los pasos que lleva (los primeros CALM, BF se para). `fire`, por donde va el fuego; `since`, el paso en que se encendieron las trampas. */
	var event:Int;
	var fire:Int;
	var since:Int;
	/** La pelea, donde la haya. */
	var fight:PlatformBoss.BossState;
	var dead:Bool;
	var won:Bool;
}

/**
 * Las plataformas, sin nada que se vea (25/12/2026, docs/specs/platforming.md): como se mueve BF por un nivel. A 60 fotogramas fijos y con enteros, para que siempre
 * salga igual: tools/platform_check la usa para demostrar que cada nivel se puede pasar, y que Cataclysm, sin los bloques negros, no. Por eso aqui no se usa nada de
 * flixel. Las medidas son las de Super Mario World, algo mas amables (se puede saltar un poco despues de dejar el borde).
 *
 * Casillas (`rows`): `#` tierra, `=` tabla (se atraviesa por debajo), `y g r b o p n k` bloque de ese interruptor, `1 2` bloques de casete (se turnan al compas),
 * `^` muelle, `<` `>` muelle de pared (lanza hacia donde apunta), `A` `V` `L` `R` pinchos (hacia arriba, abajo, izquierda y derecha), `C` punto de control, `S` donde empieza, `B` el boton (2x2, esta es su esquina de abajo a la
 * izquierda), `D` la puerta (se entra con `enter`, arriba), `$` moneda (aqui, aire: solo se ve, objects/platform/PlatformCoins).
 */
class PlatformWorld
{
	public static inline final TILE:Int = 16;
	public static inline final ONE:Int = 256;
	public static inline final WIDTH:Int = 10;
	public static inline final HEIGHT:Int = 20;

	static inline final WALK:Int = 320;
	static inline final RUN:Int = 576;
	/** La carrera de verdad de Super Mario World: solo tras un rato corriendo por el suelo (`METER`, su P-meter: con la tecla puesta sube de dos en dos y si no, baja). */
	static inline final SPRINT:Int = 768;
	public static inline final METER:Int = 112;
	static inline final METER_UP:Int = 2;
	/** Lo que gana, lo que frena al darse la vuelta (andando y con la tecla de correr) y lo que resbala al soltar: en SMW, 1,5, 2,5, 5 y 1 dieciseisavos por paso. */
	static inline final ACCEL:Int = 24;
	static inline final TURN:Int = 40;
	static inline final TURN_RUN:Int = 80;
	static inline final STOP:Int = 16;
	static inline final JUMP:Int = 1290;
	static inline final FLOAT:Int = 48;
	static inline final FALL:Int = 96;
	static inline final FASTEST:Int = 1024;
	/** Y en una caida larga sigue ganando velocidad, despacio (el, 26/12/2026: «la caida es incremental»): en SMW se queda en la de arriba. */
	static inline final HEAVY:Int = 12;
	static inline final PLUNGE:Int = 1408;
	static inline final SPRING:Int = 1860;
	/** Desde que velocidad suena un cabezazo. */
	static inline final KNOCKS:Int = 180;
	/** Lo que se perdona: saltar un poco tarde o un poco antes de tocar el suelo. */
	static inline final LATE:Int = 6;
	static inline final EARLY:Int = 7;
	/** crumble: lo que aguanta y lo que tarda en volver. */
	public static inline final HOLD:Int = 34;
	public static inline final BACK:Int = 170;
	/** fall, con los tiempos de Celeste (26/12/2026): lo que tiembla con BF encima, y si se baja antes; lo que acelera cayendo y cuando vuelve. */
	public static inline final SHAKE:Int = 36;
	static inline final SHAKE_ALONE:Int = 12;
	static inline final DROP:Int = 53;
	static inline final GONE:Int = 80;
	public static inline final FALL_BACK:Int = 220;
	/** zip, con los tiempos de Celeste (26/12/2026): lo que tiembla, lo que tarda en ir, lo que se queda, lo que tarda en volver y lo que descansa antes de otra. */
	public static inline final ZIP_WAIT:Int = 6;
	public static inline final ZIP_GO:Int = 30;
	public static inline final ZIP_STAY:Int = 30;
	static inline final ZIP_RETURN:Int = 120;
	static inline final ZIP_REST:Int = 30;
	/** El impulso, como en Celeste (26/12/2026): saltando de un bloque en marcha se suma su velocidad, y vale hasta LIFT_KEEP pasos despues de pararse. Los topes son los
		de alli en proporcion a lo que corre y salta BF: con todo, casi el triple de lejos y de alto que un salto normal. */
	static inline final LIFT_KEEP:Int = 10;
	static inline final LIFT_SIDE:Int = 1000;
	static inline final LIFT_UP:Int = 880;
	/** crystal y bubble: lo que tardan en volver.  bubble: lo que se esta dentro, lo que dura el disparo y lo rapido que sale. */
	public static inline final CRYSTAL_BACK:Int = 150;
	public static inline final BUBBLE_BACK:Int = 100;
	public static inline final BUBBLE_HOLD:Int = 26;
	static inline final DASH:Int = 15;
	static inline final DASH_SIDE:Int = 1120;
	static inline final DASH_UP:Int = 1340;
	/** En diagonal, lo mismo repartido entre los dos lados, como en Celeste (por mil). */
	static inline final DASH_SLANT:Int = 707;
	/** Muelle de pared: lo que empuja de lado y hacia arriba, y lo que se tarda en volver a mandar. */
	static inline final WALL_SIDE:Int = 760;
	static inline final WALL_UP:Int = 1180;
	static inline final WALL_LOCK:Int = 12;
	/** Salto en la pared (26/12/2026), como en Mario: pegado a ella se baja despacio, y saltando se sale hacia el otro lado. Sube menos que un salto y de lado va como
		corriendo, asi que no llega mas lejos que saltando desde arriba. KICK_LATE, lo que se perdona al haberse separado ya. */
	static inline final KICK_UP:Int = 1180;
	static inline final KICK_SIDE:Int = 576;
	static inline final KICK_LOCK:Int = 11;
	static inline final KICK_LATE:Int = 6;
	static inline final GRIP:Int = 256;
	/** La carrera guardada (el, 27/12/2026): lo que llevaba corriendo no se pierde de golpe al chocar con una pared, darse la vuelta o soltar un instante. KEEP, los
		pasos que aguanta (medio segundo); REGAIN, lo que gana por paso mientras la recupera (lo normal, ACCEL). SMW no guarda nada: esto va por encima de sus fisicas. */
	public static inline final KEEP:Int = 30;
	static inline final REGAIN:Int = 64;
	/** Lo mas que sube una corriente, y lo mas que se baja por ella pulsando abajo. */
	static inline final LIFT:Int = 620;
	/** Casetes: pulsos que dura cada turno, y las unidades de un turno (60 pasos * 60 s por los pulsos). */
	public static inline final BEATS:Int = 4;
	public static inline final TURN_UNITS:Int = 3600 * BEATS;
	/** cloud: lo que se hunde, cuando empieza y acaba de subir (saltar ahi es el salto grande), cuando vuelve a su sitio y la fuerza de ese salto. */
	public static inline final SINK:Int = 14;
	public static inline final RISE:Int = 26;
	static inline final LATE_BOOST:Int = 30;
	static inline final SETTLE:Int = 46;
	static inline final CLOUD_JUMP:Int = 1760;
	/** puff: lo que aguanta y cuando vuelve. */
	public static inline final PUFF_HOLD:Int = 30;
	public static inline final PUFF_BACK:Int = 180;
	/** feather: lo que se vuela, desde cuando avisa, lo rapido y cuando vuelve la pluma. Lo rapido, lo de Celeste en proporcion a lo que corre BF (26/12/2026): vuela a
		una vez y media lo que corre y sale a casi el triple. */
	public static inline final FLY:Int = 170;
	public static inline final FLY_WARN:Int = 50;
	/** Antes de volar, como en Celeste: se para en el aire mientras se vuelve bola, y sale hacia donde se este pulsando (o arriba). */
	public static inline final MORPH:Int = 22;
	static inline final FLY_BRAKE:Int = 70;
	static inline final FLY_LAUNCH:Int = 1600;
	static inline final FLY_SPEED:Int = 896;
	static inline final FLY_ACCEL:Int = 107;
	public static inline final FEATHER_BACK:Int = 200;
	/** lock y gate: lo que tardan en abrirse. */
	public static inline final LOCK_OPEN:Int = 40;
	public static inline final GATE_OPEN:Int = 48;
	/** mover: lo que tiembla antes de salir, lo que avanza y lo que se desvia por paso, lo mas que se desvia, y roto, cuando vuelve. */
	static inline final MOVE_WAIT:Int = 14;
	static inline final MOVE:Int = 300;
	static inline final STEER:Int = 150;
	static inline final STEER_MAX:Int = 4 * TILE * ONE;
	public static inline final BROKEN:Int = 100000;
	static inline final MOVE_BACK:Int = 150;
	/** mover, para entrar en un hueco sin tanta punteria (el, 27/12/2026): si lo que le estorba se quita cuadrandose con la casilla moviendose como mucho SNUG, se
		acomoda. Y con el hueco a LOOK por delante ya se va arrimando, a EASE por paso mas de lo que se dirige: asi tampoco se pasa de largo. */
	static inline final SNUG:Int = 6 * ONE;
	static inline final LOOK:Int = TILE * ONE;
	static inline final EASE:Int = 128;
	/** skewer y press: lo que tiembla antes de salir, lo que tarda en ir, lo que se queda y lo que tarda en volver. Lo que sobra del periodo, quieto en su sitio. */
	public static inline final STAMP_WARN:Int = 24;
	public static inline final STAMP_GO:Int = 14;
	public static inline final STAMP_STAY:Int = 26;
	static inline final STAMP_BACK:Int = 70;
	/** El evento: lo que BF sigue andando con Raymond ya delante (el, 27/12/2026: primero aparece ella y luego frena el), lo que tarda en total en pararse, lo que frena de
		mas, y que ya paso hace rato. Cada cuanto se suelta una tabla del puente. */
	public static inline final REACT:Int = 14;
	public static inline final CALM:Int = 40;
	static inline final SCARED:Int = 24;
	public static inline final OVER:Int = 100000;
	public static inline final PLANK:Int = 3;
	/** Los pinchos que saca el motor: lo que tardan en salir. */
	public static inline final RISE_SPIKES:Int = 24;
	/** El fuego: a cuantos pixeles por detras de BF empieza, lo que se lo piensa, lo que corre, y desde que distancia aprieta para no perderse de vista. */
	public static inline final FIRE_BACK:Int = 152;
	static inline final FIRE_WAIT:Int = 30;
	static inline final FIRE:Int = 420;
	/** Puente: lo que tiene que haber caido BF para volver a mandar. */
	static inline final SUNK:Int = 20;
	static inline final FIRE_FAR:Int = 128;
	static inline final NOWHERE:Int = -10000000;

	/** Lo que asoma como mucho una pieza dentro de BF para que sea un golpe: mas adentro es que ya estaba, y no se le lleva de un tiron. */
	static inline final KNOCK:Int = 5 * ONE;

	/**
	 * Lo que se puede mandar, numerado: tools/platform_check busca con estos numeros y el juego (-platform-demo) los lee igual. 0-7, andar, correr y saltar; 8-15,
	 * las ocho direcciones volando (desde arriba, como las agujas); 16 y 17, solo arriba y solo abajo (para dirigir un bloque); 18, bajar por una tabla; 19, correr a la izquierda.
	 * Cada uno: izquierda, derecha, saltar, correr, arriba, abajo.
	 */
	public static final ACTS:Array<Array<Bool>> = [
		[false, true, false, true, false, false], [false, true, true, true, false, false], [false, true, false, false, false, false], [false, true, true, false, false, false],
		[false, false, false, false, false, false], [false, false, true, false, false, false], [true, false, false, false, false, false], [true, false, true, true, false, false],
		[false, false, false, false, true, false], [false, true, false, false, true, false], [false, true, false, false, false, false], [false, true, false, false, false, true],
		[false, false, false, false, false, true], [true, false, false, false, false, true], [true, false, false, false, false, false], [true, false, false, false, true, false],
		[false, false, false, false, true, false], [false, false, false, false, false, true], [false, false, true, false, false, true], [true, false, false, true, false, false]];

	static final COLORS:Map<String, String> = ['y' => 'yellow', 'g' => 'green', 'r' => 'red', 'b' => 'blue', 'o' => 'orange', 'p' => 'purple', 'n' => 'brown', 'k' => 'black'];

	public final file:PlatformFile;
	public final columns:Int;
	public final lines:Int;
	/** Los interruptores pulsados. */
	public var solid:Array<String>;
	/** El boton ya esta hundido: ocupa menos y no hace nada. */
	public var pressed:Bool = false;
	public var state:PlatformState;

	/** Solo del ultimo paso: lo que ha pasado ('jump', 'air', 'land', 'spring', 'wall', 'crumble', 'fall', 'zip', 'bump', 'crystal', 'bubble', 'launch', 'slide',
		'launched' (saltar con el impulso de un bloque en marcha), 'thud' (un bloque que se cayo y da con el suelo),
		'kickleft', 'kickright' (saltar en la pared de ese lado)). Al morir, de que: 'spiked', 'crushed', 'grabbed' (los tentaculos) o 'burnt' (el fuego); si no, se ha caido. */
	public var heard:Array<String> = [];

	/** tools/platform_check prueba con un BF algo peor, para que sobre margen (1000, el de siempre). */
	public var skill:Int = 1000;

	var button:Array<Int> = null;
	var door:Array<Int> = null;
	/** Las piezas que paran por todos lados (fall sin haberse caido, lock sin abrir, gate, press y zip), y donde estaban las que se mueven antes de este paso. */
	var heavy:Array<Int> = [];
	var heavyAt:Array<Array<Int>> = [];
	/** A que altura estaba cada pieza de las que se mueven antes de este paso (las quietas, siempre en la suya). */
	var tall:Array<Int> = [];
	var moving:Array<Int> = [];
	/** Hay pinchos, y los pilares con puas: si no los hay, no se mira nada. */
	var spiky:Bool = false;
	var skewers:Array<Int> = [];
	/** Por pieza: los `zip` pegados con el mismo recorrido son un solo bloque (el primero manda) y arrancan juntos. Y lo que cae un `fall` hasta dar con suelo (-1, no hay). */
	var packs:Array<Int> = [];
	var falls:Array<Int> = [];
	/** Por casilla: ahi hay el borde de arriba de una colina. */
	var tops:Array<Bool> = [];
	/** Los puntos de control, de izquierda a derecha y de arriba abajo, y como estaba todo al tocar el ultimo. */
	public final checks:Array<Array<Int>> = [];
	var saved:PlatformState = null;
	/** Ya ha empezado la carrera: la meta es la puerta de verdad y no hay limite. */
	public var racing(default, null):Bool = false;
	/** La pelea de este nivel, y las veces que se ha repetido. */
	public var boss(default, null):PlatformBoss = null;
	var again_:Int = 0;

	public function new(file:PlatformFile, solid:Array<String>)
	{
		this.file = file;
		this.solid = solid;
		lines = file.rows.length;
		columns = file.rows[0].length;
		for (y in 0...lines)
		{
			var at:Int = file.rows[y].indexOf('B');
			if (at > -1) button = [at, y];
			at = file.rows[y].indexOf('D');
			if (at > -1) door = [at, y];
			for (x in 0...columns)
			{
				var char:String = file.rows[y].charAt(x);
				if (char == 'C') checks.push([x, y]);
				else if (isSpike(char)) spiky = true;
			}
		}
		checks.sort((a, b) -> a[0] != b[0] ? a[0] - b[0] : a[1] - b[1]);
		tops = [for (i in 0...lines * columns) false];
		if (file.hills != null)
			for (hill in file.hills)
				for (x in hill.x...hill.x + hill.w)
					if (x >= 0 && x < columns && hill.y >= 0 && hill.y < lines) tops[hill.y * columns + x] = true;
		for (i => thing in file.things)
		{
			if (thing.kind == 'fall' || thing.kind == 'lock' || thing.kind == 'gate' || thing.kind == 'press' || thing.kind == 'zip') heavy.push(i);
			else if (thing.kind == 'skewer') skewers.push(i);
			tall.push(Math.round(thing.y * TILE) * ONE);
			if (['slide', 'log', 'cloud', 'puff', 'mover', 'fall', 'gate', 'press', 'zip'].indexOf(thing.kind) > -1) moving.push(i);
			packs.push(i);
			falls.push(thing.kind == 'fall' ? under(thing) : -1);
		}
		pack();
		if (file.boss != null && button != null) boss = new PlatformBoss(this);
		restart();
	}

	/** Los `zip` que se tocan y van al mismo sitio, juntos. */
	function pack()
	{
		var again:Bool = true;
		while (again)
		{
			again = false;
			for (i => one in file.things)
				for (k in 0...i)
				{
					var two:PlatformThing = file.things[k];
					if (one.kind != 'zip' || two.kind != 'zip' || packs[i] == packs[k] || one.dx != two.dx || one.dy != two.dy) continue;
					var beside:Bool = one.y == two.y && (one.x == two.x + two.w || two.x == one.x + one.w);
					var above:Bool = Math.abs(one.y - two.y) == 1 && one.x < two.x + two.w && two.x < one.x + one.w;
					if (!beside && !above) continue;
					packs[i] = packs[k] = min(packs[i], packs[k]);
					again = true;
				}
		}
	}

	/** El primero de su bloque: para que lo que suena, suene una vez. */
	public inline function leads(index:Int):Bool return packs[index] == index;

	/** Lo que puede caer un bloque hasta el suelo, en 1/256 de pixel, o -1 si debajo no hay nada. */
	function under(thing:PlatformThing):Int
	{
		var low:Int = Math.ceil(thing.y) + (thing.h ?? 1);
		for (y in low...lines)
			for (x in Math.floor(thing.x)...Math.ceil(thing.x + thing.w))
			{
				var char:String = at(x, y);
				if (char == '#' || char == '^' || char == '<' || char == '>' || COLORS.exists(char) && solid.contains(COLORS.get(char))) return Std.int((y - thing.y - (thing.h ?? 1)) * TILE) * ONE;
			}
		return -1;
	}

	/** Un bloque que se cayo y ha dado con el suelo: se queda ahi, entero. */
	public function landed(index:Int, memory:Array<Int>):Bool
		return falls[index] >= 0 && memory[index] >= SHAKE && dropped(memory[index]) >= falls[index];

	/** Al principio, o al ultimo punto de control: lo que se habia cogido o abierto hasta ahi se queda; lo demas, como nuevo. El reloj de los casetes sigue. */
	public function restart()
	{
		var happened:Bool = state != null && state.event > 0;
		again();
		if (happened) arm();
	}

	/** Lo del evento ya ha pasado: el puente no esta, las trampas van solas y el fuego vuelve a salir por detras de BF. */
	public function arm()
	{
		if (file.event == null) return;
		state.event = file.event.kind == 'fire' ? CALM : OVER;
		state.since = 0;
		state.fire = NOWHERE;
		for (i => thing in file.things) if (thing.kind == 'bridge') state.memory[i] = file.event.kind == 'bridge' ? OVER : 0;
	}

	function again()
	{
		var clock:Int = state == null ? (file.beat ?? 0) : state.clock;
		if (saved != null)
		{
			state = copy(saved);
			for (i => thing in file.things)
				if (thing.kind != 'key' && thing.kind != 'lock' && thing.kind != 'touch' && thing.kind != 'gate' && thing.kind != 'bridge') state.memory[i] = state.aux[i] = 0; // el puente roto, roto se queda
			state.frame = 0;
			state.clock = clock;
			// con el fuego ya suelto, vuelve a salir de detras y con la ventaja del principio: un punto de control tocado con el encima mataba sin parar
			if (state.event > CALM && file.event != null && file.event.kind == 'fire')
			{
				state.event = CALM;
				state.fire = NOWHERE;
			}
			if (state.fight != null) state.fight = boss.fresh(PlatformBoss.closed(state.fight) ? ++again_ : 0, state.fight.act);
			return;
		}
		var x:Int = 1, y:Int = 1;
		for (row in 0...lines)
			if (file.rows[row].indexOf('S') > -1)
			{
				x = file.rows[row].indexOf('S');
				y = row;
			}
		state = {
			x: (x * TILE + 3) * ONE, y: ((y + 1) * TILE - HEIGHT) * ONE, vx: 0, vy: 0, frame: 0, air: 0, asked: 99, held: false, ride: -1,
			memory: [for (thing in file.things) 0], extra: false, bubble: -1, inside: 0, dash: 0, lock: 0, liftX: 0, liftY: 0, lifted: 0, meter: 0, kept: 0, keeping: 0, clock: clock, fly: 0, check: -1, flagged: 0,
			aux: [for (thing in file.things) 0], ghost: [], wall: 0, off: 0, last: 0, event: 0, fire: NOWHERE, since: 0,
			fight: boss == null ? null : boss.fresh(0), dead: false, won: false
		};
	}

	/** El punto de control que acaba de tocar: de ahi se vuelve. */
	function keep(s:PlatformState, index:Int)
	{
		s.check = index;
		s.flagged |= 1 << index;
		returnTo(s, checks[index]);
	}

	/** La salida de la carrera, tal cual: adonde se vuelve si se pierde, o si se cae antes de tocar un punto de control. */
	var lapStart:PlatformState = null;

	/** La carrera: desde ahora se vuelve a su salida, `ahead` casillas por delante de la puerta que se ha ido (a Marisa la mueve otro PlatformWorld, que sale de mas adelante). */
	public function startRace(ahead:Int = 0)
	{
		racing = true;
		returnTo(state, [file.race.x + ahead, file.race.y]);
		lapStart = copy(saved);
		restart();
		arm(); // en The Uprising, con el motor ya en marcha
	}

	/** En la carrera, se ha tocado un punto de control desde que se salio. */
	public inline function raceChecked():Bool
		return lapStart != null && saved.flagged != lapStart.flagged;

	/** La carrera, otra vez desde la salida, con sus puntos de control sin tocar. */
	public function raceAgain()
	{
		if (lapStart != null) saved = copy(lapStart);
		restart();
	}

	/** Desde ahora se vuelve a esa casilla. */
	public function returnTo(s:PlatformState, spot:Array<Int>)
	{
		saved = copy(s);
		saved.x = (spot[0] * TILE + 3) * ONE;
		saved.y = ((spot[1] + 1) * TILE - HEIGHT) * ONE;
		saved.vx = saved.vy = saved.air = saved.dash = saved.lock = saved.fly = saved.inside = saved.liftX = saved.liftY = saved.lifted = saved.meter = saved.kept = saved.keeping = 0;
		saved.bubble = saved.ride = -1;
		saved.asked = 99;
		saved.extra = saved.dead = saved.won = false;
		saved.ghost = [];
		saved.wall = saved.off = saved.last = 0;
	}

	public static function copy(from:PlatformState):PlatformState
		return {x: from.x, y: from.y, vx: from.vx, vy: from.vy, frame: from.frame, air: from.air, asked: from.asked, held: from.held, ride: from.ride,
			memory: from.memory.copy(), extra: from.extra, bubble: from.bubble, inside: from.inside, dash: from.dash, lock: from.lock, liftX: from.liftX, liftY: from.liftY, lifted: from.lifted, meter: from.meter, kept: from.kept, keeping: from.keeping, clock: from.clock,
			fly: from.fly, check: from.check, flagged: from.flagged, aux: from.aux.copy(), ghost: from.ghost.copy(), wall: from.wall, off: from.off, last: from.last, event: from.event, fire: from.fire, since: from.since,
			fight: PlatformBoss.copy(from.fight), dead: from.dead, won: from.won};

	/** Lo mas cerca del boton que haya sitio y suelo, para quien vuelve a uno ya pulsado (en su W4, al lado hay un muro). Sus candados, ya abiertos. */
	public function standByButton()
	{
		for (i => thing in file.things) if (thing.kind == 'lock') state.memory[i] = LOCK_OPEN;
		state.y = ((button[1] + 1) * TILE - HEIGHT) * ONE;
		for (far in 0...20)
			for (way in [-1, 1])
			{
				state.x = (button[0] * TILE + (way < 0 ? -24 - far * 8 : TILE * 2 + 14 + far * 8)) * ONE;
				if (state.x >= 0 && !hits(state.x, state.y) && hits(state.x, state.y + ONE)) return;
			}
		state.x = (button[0] * TILE + TILE) * ONE - (WIDTH * ONE >> 1); // sin sitio a los lados, encima
		state.y -= TILE * ONE;
	}

	public inline function buttonAt():Array<Int> return button;
	public function doorAt():Array<Int> return file.race != null && file.event == null && !racing ? [file.race.x, file.race.y] : door;

	/** BF esta delante de la puerta, a punto para entrar. */
	public function atDoor():Bool
	{
		var door:Array<Int> = doorAt();
		if (door == null || state.air != 0) return false;
		var middle:Int = Std.int(state.x / ONE) + (WIDTH >> 1);
		var feet:Int = Std.int(state.y / ONE) + HEIGHT;
		return abs(middle - (door[0] * TILE + 8)) <= 9 && abs(feet - (door[1] + 1) * TILE) <= 2;
	}

	public static inline function colorOf(char:String):String return COLORS.get(char);
	public static inline function isSpike(char:String):Bool return char == 'A' || char == 'V' || char == 'L' || char == 'R';

	public function at(x:Int, y:Int):String
		return x < 0 || x >= columns || y < 0 || y >= lines ? '.' : file.rows[y].charAt(x);

	/** El borde de arriba de una colina: solo cuenta al caer sobre el. */
	public inline function hillTop(x:Int, y:Int):Bool
		return x >= 0 && x < columns && y >= 0 && y < lines && tops[y * columns + x];

	/** Esa casilla para por todos lados. Fuera del nivel, a los lados y por arriba, es tierra (el usuario, 26/12/2026); por abajo se cae. */
	function blocks(x:Int, y:Int):Bool
	{
		if (x < 0 || x >= columns || beyond(x)) return true;
		if (y >= lines) return false;
		if (y < 0) return true;
		var char:String = file.rows[y].charAt(x);
		if (char == '#' || char == '^' || char == '<' || char == '>') return true;
		if (char == '1' || char == '2') return cassetteOn(char, state.clock) && state.ghost.indexOf(y * columns + x) < 0;
		if (boss != null && PlatformBoss.closed(state.fight))
		{
			if ((x == file.boss.x - 1 || x == file.boss.x + file.boss.w) && y <= file.boss.y) return true; // los dos pilares; el boton, mientras, no esta
		}
		else if (button != null && x >= button[0] && x < button[0] + 2 && y <= button[1] && y > button[1] - (pressed ? 1 : 2)) return true;
		var color:String = COLORS.get(char);
		return color != null && solid.contains(color);
	}

	/** La pared en la que se puede saltar: suelo y bloques quietos que paran, y la tierra de los bordes del nivel. Ni las colinas, ni las piezas que se mueven. */
	function grippable(x:Int, y:Int):Bool
		return y < lines && !beyond(x) && blocks(x, y);

	inline function beyond(x:Int):Bool
		return file.limit != null && x >= file.limit && !racing;

	/** BF toca pared por ese lado (con dos pixeles de margen) a la altura del cuerpo, no solo con la punta de los pies o la cabeza. */
	function grips(s:PlatformState, way:Int):Bool
	{
		var x:Int = way > 0 ? cell(s.x + (WIDTH + 2) * ONE - 1) : cell(s.x - 2 * ONE);
		for (cy in cell(s.y + 4 * ONE)...cell(s.y + (HEIGHT - 4) * ONE) + 1)
			if (grippable(x, cy)) return true;
		return false;
	}

	// ------------------------------------------------------------------ los casetes
	/** El turno de casete en el que esta ese reloj: los pares son del color '1'. */
	public function turnOf(clock:Int):Int
		return file.tempo == null ? 0 : Std.int(clock * file.tempo / TURN_UNITS);

	public function cassetteOn(char:String, clock:Int):Bool
		return (turnOf(clock) % 2 == 0) == (char == '1');

	/** Las casillas de casete que toca BF. */
	function inside(s:PlatformState, char:String):Array<Int>
	{
		var found:Array<Int> = [];
		for (cy in cell(s.y)...cell(s.y + HEIGHT * ONE - 1) + 1)
			for (cx in cell(s.x)...cell(s.x + WIDTH * ONE - 1) + 1)
				if (at(cx, cy) == char) found.push(cy * columns + cx);
		return found;
	}

	/** Cambia el turno: si BF esta dentro de un bloque que aparece y tiene los pies casi encima, sube; si no, ese bloque espera a que salga. */
	function swapped(s:PlatformState)
	{
		heard.push('switch');
		var char:String = cassetteOn('1', s.clock) ? '1' : '2';
		s.ghost = [];
		var caught:Array<Int> = inside(s, char);
		if (caught.length < 1) return;
		var top:Int = Std.int(caught[0] / columns) * TILE * ONE;
		if (s.y + HEIGHT * ONE - top <= 8 * ONE && !hits(s.x, top - HEIGHT * ONE))
		{
			s.y = top - HEIGHT * ONE;
			return;
		}
		s.ghost = caught;
	}

	// ------------------------------------------------------------------ las piezas
	/** Donde esta una pieza en ese fotograma, en 1/256 de pixel. */
	public function placeOf(index:Int, frame:Int, memory:Array<Int>):Array<Int>
	{
		var at:Array<Float> = exactOf(index, frame, memory);
		return [Math.round(at[0]) * ONE, Math.round(at[1]) * ONE];
	}

	/** Lo mismo sin redondear, en pixeles: solo para dibujar y para la camara, que asi no tiemblan. */
	public function exactOf(index:Int, frame:Int, memory:Array<Int>):Array<Float>
	{
		var thing:PlatformThing = file.things[index];
		var x:Float = thing.x * TILE;
		var y:Float = thing.y * TILE;
		switch (thing.kind)
		{
			case 'slide':
				var k:Float = (1 - Math.cos((frame + thing.phase) % thing.period / thing.period * Math.PI * 2)) / 2;
				x += thing.dx * TILE * k;
				y += thing.dy * TILE * k;
			case 'log':
				y += memory[index] / 4;
			case 'fall':
				var down:Int = dropped(memory[index]);
				y += (falls[index] < 0 ? down : min(down, falls[index])) / ONE;
			case 'zip':
				var k:Float = zipped(memory[index]);
				x += thing.dx * TILE * k;
				y += thing.dy * TILE * k;
			case 'cloud' | 'puff':
				y += bob(memory[index]);
			case 'skewer' | 'press':
				var k:Float = stamped(trapClock(thing, state, frame));
				x += (thing.dx ?? 0) * TILE * k;
				y += (thing.dy ?? 0) * TILE * k;
			case 'gate':
				var k:Float = Math.min(1, memory[index] / GATE_OPEN);
				x += thing.dx * TILE * k;
				y += thing.dy * TILE * k;
			case 'mover':
				x += (thing.dx < 0 ? -1 : 1) * travelled(index, memory[index]) / ONE;
				y += state.aux[index] / ONE;
			default:
		}
		return [x, y];
	}

	/** Lo que ha caido un bloque que se piso hace `since` pasos, en 1/256 de pixel: acelera hasta lo mas rapido que se cae. */
	static function dropped(since:Int):Int
	{
		var t:Int = since - SHAKE;
		if (t <= 0) return 0;
		var speeding:Int = min(t, Std.int(FASTEST / DROP));
		return (DROP * speeding * (speeding + 1) >> 1) + (t - speeding) * FASTEST;
	}

	/** Lo que se hunde (+) o sube (-) una nube pisada hace `since` pasos, en pixeles. */
	public static function bob(since:Int):Float
	{
		if (since <= 0 || since >= SETTLE) return 0;
		if (since < SINK) return 7 * since / SINK;
		if (since < RISE) return 7 - 19 * (since - SINK) / (RISE - SINK);
		return -12 + 12 * (since - RISE) / (SETTLE - RISE);
	}

	/** Lo que lleva avanzado un bloque con flecha, en 1/256 de pixel. Roto, donde estaba al romperse no importa: vuelve a su sitio. */
	function travelled(index:Int, since:Int):Int
	{
		if (since >= BROKEN || since <= MOVE_WAIT) return 0;
		return min((since - MOVE_WAIT) * MOVE, Std.int(Math.abs(file.things[index].dx)) * TILE * ONE);
	}

	/** Por donde va un bloque que arranco hace `since` pasos: 0, en su sitio; 1, al otro lado. */
	public static function zipped(since:Int):Float
	{
		var t:Int = since - ZIP_WAIT;
		if (t <= 0) return 0;
		if (t < ZIP_GO) return 1 - Math.cos(t / ZIP_GO * Math.PI / 2); // arranca despacio y llega a toda velocidad
		if (t < ZIP_GO + ZIP_STAY) return 1;
		t -= ZIP_GO + ZIP_STAY;
		return t >= ZIP_RETURN ? 0 : Math.cos(t / ZIP_RETURN * Math.PI / 2);
	}

	/** Por que paso va un pilar o una prensa, contado desde que empieza a temblar; negativo, los que le faltan. */
	public static function stampClock(thing:PlatformThing, frame:Int):Int
	{
		var whole:Int = STAMP_WARN + STAMP_GO + STAMP_STAY + STAMP_BACK;
		var period:Int = max(whole, thing.period ?? 0);
		return (frame + (thing.phase ?? 0)) % period - (period - whole);
	}

	/** Las trampas van: siempre, menos en el nivel del motor antes de encenderlo. */
	public inline function live(s:PlatformState):Bool
		return file.event == null || file.event.kind != 'engine' || s.event > CALM;

	/** Lo mismo contando con el motor: apagado, quietas en su sitio; al encenderlo, cada una empieza por el principio de su vuelta. */
	public function trapClock(thing:PlatformThing, s:PlatformState, frame:Int):Int
	{
		if (file.event == null || file.event.kind != 'engine' || thing.x < file.event.at) return stampClock(thing, frame); // las de antes de el, siempre van
		var t:Int = frame - s.since, whole:Int = STAMP_WARN + STAMP_GO + STAMP_STAY + STAMP_BACK, period:Int = max(whole, thing.period ?? 0), phase:Int = (thing.phase ?? 0) % period;
		if (!live(s) || t < 0 || phase > period - whole && t + phase < period) return -1;
		return stampClock(thing, t);
	}

	/** Las tablas que le quedan a un puente. */
	public static inline function planksLeft(thing:PlatformThing, since:Int):Int
		return max(0, thing.w - Std.int(since / PLANK));

	/** Un pincho de los que saca el motor. */
	public inline function sprung(x:Int):Bool
		return file.event != null && file.event.kind == 'engine' && x >= file.event.at;

	/** Lo que lleva recorrido: 0, en su sitio; 1, abajo del todo. */
	static function stamped(clock:Int):Float
	{
		var t:Int = clock - STAMP_WARN;
		if (t <= 0) return 0;
		if (t < STAMP_GO) return t * t / (STAMP_GO * STAMP_GO);
		t -= STAMP_GO + STAMP_STAY;
		return t <= 0 ? 1 : max(0, STAMP_BACK - t) / STAMP_BACK;
	}

	/** BF no cabe ahi. */
	public function blocked(x:Int, y:Int):Bool
		return hits(x, y);

	/** Se puede pisar ahora. */
	public function standable(index:Int, frame:Int, memory:Array<Int>):Bool
	{
		var thing:PlatformThing = file.things[index];
		return switch (thing.kind)
		{
			case 'crumble': memory[index] < HOLD;
			case 'fall': memory[index] < SHAKE + GONE || landed(index, memory);
			case 'puff': memory[index] < PUFF_HOLD;
			case 'mover': memory[index] < BROKEN;
			case 'lock': memory[index] < LOCK_OPEN;
			case 'bridge': planksLeft(thing, memory[index]) > 0;
			case 'crystal' | 'bubble' | 'creep' | 'feather' | 'key' | 'touch' | 'skewer' | 'board': false;
			default: true;
		}
	}

	/** Las piezas que se atraviesan saltando desde abajo: agachado y saltando, se baja por ellas. El bloque con flecha no, que con abajo se dirige; el puente de Raymond, tampoco. */
	static final LOOSE:Array<String> = ['slide', 'crumble', 'log', 'cloud', 'puff'];
	/** Lo que cae por paso al soltarse de una. */
	static inline final LET_GO:Int = 384;
	/** La pieza de la que se esta soltando en este paso, o -1. */
	var letGo:Int = -1;

	/** BF esta encima de algo que tambien se sube desde abajo, sin nada macizo bajo los pies (el usuario, 27/12/2026). */
	public function loose(s:PlatformState):Bool
		return s.air == 0 && s.fly == 0 && s.bubble < 0 && (s.ride < 0 || LOOSE.indexOf(file.things[s.ride].kind) > -1) && !hits(s.x, s.y + 2 * ONE);

	// ------------------------------------------------------------------ un fotograma
	public function step(left:Bool, right:Bool, jump:Bool, run:Bool, enter:Bool = false, up:Bool = false, down:Bool = false)
	{
		heard = [];
		letGo = -1;
		var s:PlatformState = state;
		if (s.dead || s.won) return;
		if (file.event != null && happen(s))
		{
			left = jump = run = enter = up = down = false;
			right = s.event > 0 && s.event <= REACT && s.vx > 0;
			if (s.event > REACT && s.air == 0) s.vx = toward(s.vx, 0, SCARED);
		}
		if (boss != null && !pressed && boss.hold(s))
		{
			left = boss.aside(s);
			right = jump = run = enter = up = down = false;
		}
		var pressedJump:Bool = jump && !s.held;
		heavyAt = [for (i in heavy) placeOf(i, s.frame, s.memory)];
		for (i in moving) tall[i] = placeOf(i, s.frame, s.memory)[1];
		if (s.ghost.length > 0)
		{
			var still:Array<Int> = inside(s, '1').concat(inside(s, '2'));
			s.ghost = s.ghost.filter(one -> still.indexOf(one) > -1);
		}

		if (s.keeping > 0) s.keeping--; // la carrera guardada se gasta tambien volando y en una burbuja
		if (s.fly > 0)
		{
			soar(s, left, right, up, down, jump);
			if (!s.dead) flag(s); // volando tambien se encienden las banderas
			return;
		}

		// dentro de una burbuja: quieto hasta que se dispara, hacia donde se este pulsando
		if (s.bubble > -1)
		{
			tick(s);
			prick(s);
			s.lifted = 0;
			s.held = jump;
			s.asked = 99;
			if (++s.inside >= BUBBLE_HOLD || (pressedJump && s.inside >= 4)) launch(s, (right ? 1 : 0) - (left ? 1 : 0), (down ? 1 : 0) - (up ? 1 : 0));
			return;
		}

		if (s.lifted > 0) s.lifted--;
		var carried:Int = 0; // lo que ha bajado la pieza que pisa
		// la pieza que pisa lo lleva
		if (s.ride > -1)
		{
			var was:Array<Int> = placeOf(s.ride, s.frame, s.memory);
			var mover:Bool = file.things[s.ride].kind == 'mover';
			var aimed:Int = mover ? s.aux[s.ride] : 0;
			tick(s);
			var snapped:Int = mover ? s.aux[s.ride] - aimed : 0; // lo que se ha acomodado solo para entrar en un hueco
			// arriba y abajo dirigen el bloque con flecha
			if (file.things[s.ride].kind == 'mover' && s.memory[s.ride] > MOVE_WAIT && up != down && !(up && hits(s.x, s.y - STEER))) // ni mete a BF en el techo
				s.aux[s.ride] = max(-STEER_MAX, min(STEER_MAX, s.aux[s.ride] + (up ? -STEER : STEER)));
			if (standable(s.ride, s.frame, s.memory))
			{
				var now:Array<Int> = placeOf(s.ride, s.frame, s.memory);
				// primero la altura: si no, un bloque que sube de lado le quedaria metido en los pies y no lo llevaria
				var up:Int = now[1] - HEIGHT * ONE;
				if (up >= s.y || !hits(s.x, up)) s.y = up;
				carried = max(0, now[1] - was[1]);
				moveX(s, now[0] - was[0]);
				if (gives(file.things[s.ride].kind) && (now[0] != was[0] || now[1] != was[1]))
				{
					s.liftX = now[0] - was[0];
					// acomodarse no es impulso: saltar justo entonces daba un brinco de mas
					var own:Int = now[1] - was[1] - snapped;
					s.liftY = abs(own) < abs(now[1] - was[1]) ? own : now[1] - was[1];
					s.lifted = LIFT_KEEP;
				}
			}
			else
			{
				s.ride = -1;
				s.air = 1;
			}
		}
		else tick(s);
		squeeze(s);
		if (s.dead) return;

		// de lado
		var wish:Int = (right ? 1 : 0) - (left ? 1 : 0);
		var pace:Int = Std.int(RUN * skill / 1000);
		// la carrera guardada: corriendo por el suelo se apunta lo que se lleva y, al perderlo de golpe, aguanta un rato. En el aire no se gana (ni con burbujas ni con
		// muelles): solo dura mientras no se pierda
		if (run && s.dash == 0 && s.vx * wish >= pace)
		{
			if (s.air == 0 && (s.keeping == 0 || abs(s.vx) >= s.kept))
			{
				s.kept = min(abs(s.vx), Std.int(SPRINT * skill / 1000));
				s.keeping = KEEP;
			}
			else if (s.air != 0 && s.keeping > 0 && s.vx * wish >= s.kept) s.keeping = KEEP;
		}
		var holding:Bool = s.keeping > 0 && s.vx * wish < pace; // mientras no vaya corriendo hacia ningun lado, el medidor no baja
		if (s.air == 0)
		{
			if (run && wish != 0 && s.vx * wish >= pace) s.meter = min(METER, s.meter + METER_UP);
			else if (!holding) s.meter = max(0, s.meter - 1);
		}
		else if (!holding && (s.meter < METER || !run || s.vx * wish < pace)) s.meter = max(0, s.meter - 1); // saltando a tope no la pierde
		var top:Int = Std.int((!run ? WALK : s.meter >= METER ? SPRINT : RUN) * skill / 1000);
		if (s.lock > 0) s.lock--;
		else if (s.dash == 0)
		{
			if (wish != 0)
			{
				if (s.vx * wish < 0) s.vx += wish * (run ? TURN_RUN : TURN);
				else if (s.vx * wish < top) s.vx = wish * min(top, s.vx * wish + (run && s.keeping > 0 && s.vx * wish < s.kept ? REGAIN : ACCEL));
				else if (s.air == 0) s.vx = wish * max(top, s.vx * wish - STOP);
			}
			else if (s.air == 0) s.vx = s.vx > 0 ? max(0, s.vx - STOP) : min(0, s.vx + STOP);
		}

		// la pared: cual toca
		var side:Int = s.air == 0 ? 0 : wish != 0 && grips(s, wish) ? wish : grips(s, 1) ? 1 : grips(s, -1) ? -1 : 0;
		if (side != 0)
		{
			s.wall = side;
			s.off = 0;
		}
		else if (s.wall != 0 && ++s.off > KICK_LATE) s.wall = 0;
		if (s.air == 0) s.wall = s.last = 0;

		// saltar
		s.asked = pressedJump ? 0 : s.asked + 1;
		s.held = jump;
		if (s.asked <= EARLY && down && loose(s))
		{
			// agachado y saltando: se baja por ella
			s.y += ONE;
			s.vy = LET_GO + carried;
			s.air = LATE + 1;
			s.asked = 99;
			letGo = s.ride;
			s.ride = -1;
			heard.push('drop');
		}
		else if (s.asked <= EARLY && s.air <= LATE)
		{
			s.vy = -Std.int((JUMP + min(SPRINT, abs(s.vx)) / 4) * skill / 1000); // cuanto mas corre, mas alto; aterrizar lanzado, no
			boosted(s, wish, top);
			springboard(s);
			s.air = LATE + 1;
			s.asked = 99;
			s.ride = -1;
			s.dash = 0;
			heard.push('jump');
		}
		else if (s.asked <= EARLY && s.wall != 0 && s.wall != s.last && s.air > 0)
		{
			s.vy = -Std.int(KICK_UP * skill / 1000);
			var side:Int = Std.int(KICK_SIDE * skill / 1000);
			s.vx = -s.wall * (s.keeping > 0 ? max(side, s.kept) : side); // sale con la carrera con la que llego a la pared
			s.lock = KICK_LOCK;
			s.last = s.wall;
			s.wall = 0;
			s.air = LATE + 1;
			s.asked = 99;
			s.dash = 0;
			s.ride = -1;
			heard.push(s.last > 0 ? 'kickright' : 'kickleft');
		}
		else if (s.asked == 0 && s.extra)
		{
			s.vy = -Std.int(JUMP * skill / 1000);
			s.extra = false;
			s.asked = 99;
			s.dash = 0;
			heard.push('air');
		}
		else if (s.dash > 0) s.dash--;
		else if (s.air > 0) s.vy = s.vy < FASTEST ? min(FASTEST, s.vy + (jump ? FLOAT : FALL)) : max(s.vy, min(PLUNGE, s.vy + HEAVY));
		// empujando contra ella se resbala despacio
		if (s.air > 0 && s.wall != 0 && s.off == 0 && wish == s.wall && s.vy > GRIP)
		{
			s.vy = GRIP;
			heard.push('slide');
		}

		var push:Array<Int> = windAt(s);
		if (push[1] < 0)
		{
			// con abajo no lo sube: cae como siempre, pero el aire lo frena
			if (down)
			{
				if (s.vy > LIFT) s.vy = max(LIFT, s.vy + push[1]);
			}
			else if (s.air > 0) s.vy = max(s.vy + push[1], min(s.vy, -LIFT));
			else if (push[1] < -FALL)
			{
				s.air = 1;
				s.vy = push[1];
				s.ride = -1;
			}
		}
		if (moveX(s, s.vx)) hitWall(s);
		if (push[0] != 0) moveX(s, push[0]);
		moveY(s);
		touch(s);
		creep(s);
		prick(s);
		if (s.dead) return;
		flag(s);
		if (boss != null && !pressed) boss.step(s, jump);

		if (s.y > (lines * TILE + 24) * ONE) s.dead = true;
		if (enter && atDoor()) s.won = true;
	}

	/** Lo que puede pasarse por el aire de la columna del fuego, en bloques; mas alla se queda en seco. */
	static inline final LEAP:Int = 6;

	/** El evento: salta al pisar su columna. Devuelve si BF no manda: mientras se para, y encima del puente hasta que se le acaban las tablas. */
	function happen(s:PlatformState):Bool
	{
		var event = file.event;
		if (s.event == 0)
		{
			if (s.fly > 0 || s.bubble > -1 || Std.int(s.x / ONE) + (WIDTH >> 1) < event.at * TILE) return false;
			if (s.air != 0)
			{
				if (event.kind == 'fire' && Std.int(s.x / ONE) > (event.at + LEAP) * TILE)
				{
					s.vx = 0; // un salto a toda carrera: caia junto al borde, resbalaba y se iba al foso con la escena puesta
					return true;
				}
				if (event.kind != 'bridge' || overBridge(s) < 0) return false;
				s.vx = 0; // saltando por encima del puente: se queda en seco y cae en el, que si no se lo salta
				return true;
			}
			s.event = 1;
			heard.push('event');
			// de aqui se vuelve; al puente no se puede volver
			if (event.kind != 'bridge') returnTo(s, [Std.int(s.x / ONE + (WIDTH >> 1)) >> 4, cell(s.y + HEIGHT * ONE) - 1]);
			return true;
		}
		if (s.event < OVER) s.event++;
		if (s.event == CALM + 1) s.since = s.frame;
		if (s.event <= CALM) return true;
		if (event.kind != 'bridge' || s.event >= OVER) return false;
		// encima de las tablas que quedan, y hasta que se ve que cae: sin esto se salvaba saltando justo al quedarse sin suelo
		var on:Int = overBridge(s);
		if (on < 0 || s.aux[on] > 0) return false;
		if (Std.int(s.y / ONE) + HEIGHT > file.things[on].y * TILE + SUNK) s.aux[on] = 1;
		return s.aux[on] == 0;
	}

	/** El puente sobre el que esta BF (de lado a lado, a la altura que sea), o -1. */
	function overBridge(s:PlatformState):Int
	{
		var x:Int = Std.int(s.x / ONE) + (WIDTH >> 1);
		for (i => thing in file.things) if (thing.kind == 'bridge' && x >= thing.x * TILE && x < (thing.x + thing.w) * TILE) return i;
		return -1;
	}

	/** El fuego: avanza siempre igual, y aprieta si BF se le escapa de la vista. */
	function burn(s:PlatformState)
	{
		if (s.event <= CALM) return;
		if (s.fire == NOWHERE) s.fire = s.x - FIRE_BACK * ONE;
		if (s.event <= CALM + FIRE_WAIT) return;
		s.fire += (file.event.speed ?? FIRE) + (max(0, s.x - s.fire - FIRE_FAR * ONE) >> 4);
	}

	/** Saltar de una nube mientras sube: mucho mas alto. La rosa se va al saltar. */
	function springboard(s:PlatformState)
	{
		if (s.ride < 0) return;
		var kind:String = file.things[s.ride].kind;
		if (kind != 'cloud' && kind != 'puff') return;
		if (s.memory[s.ride] >= SINK && s.memory[s.ride] <= LATE_BOOST)
		{
			s.vy = -Std.int(CLOUD_JUMP * skill / 1000);
			heard.push(kind == 'cloud' ? 'boost' : 'boostpink');
		}
		if (kind == 'puff') s.memory[s.ride] = PUFF_HOLD;
	}

	/** El vuelo de la pluma: sin gravedad, hacia donde se pulse; contra algo solido rebota. */
	function soar(s:PlatformState, left:Bool, right:Bool, up:Bool, down:Bool, jump:Bool)
	{
		tick(s);
		squeeze(s);
		if (s.dead) return;
		s.lifted = 0;
		s.held = jump;
		s.asked = 99;
		var dx:Int = (right ? 1 : 0) - (left ? 1 : 0), dy:Int = (down ? 1 : 0) - (up ? 1 : 0);
		var morphing:Bool = s.fly > FLY;
		if (morphing)
		{
			s.vx = toward(s.vx, 0, FLY_BRAKE);
			s.vy = toward(s.vy, 0, FLY_BRAKE);
			if (s.fly == FLY + 1)
			{
				if (dx == 0 && dy == 0) dy = -1;
				var out:Int = Std.int((dx != 0 && dy != 0 ? Std.int(FLY_LAUNCH * 181 / 256) : FLY_LAUNCH) * skill / 1000);
				s.vx = dx * out;
				s.vy = dy * out;
				heard.push('fly_go');
			}
		}
		else if (dx != 0 || dy != 0)
		{
			var speed:Int = Std.int((dx != 0 && dy != 0 ? Std.int(FLY_SPEED * 181 / 256) : FLY_SPEED) * skill / 1000);
			s.vx = toward(s.vx, dx * speed, FLY_ACCEL);
			s.vy = toward(s.vy, dy * speed, FLY_ACCEL);
		}
		var push:Array<Int> = morphing ? [0, 0] : windAt(s);
		if (moveX(s, s.vx + push[0])) s.vx = -(s.vx >> 1);
		var to:Int = s.y + s.vy + push[1];
		if (!hits(s.x, to)) s.y = to;
		else
		{
			if (!hits(s.x, s.y)) s.y = s.vy + push[1] > 0 ? cell(to + HEIGHT * ONE - 1) * TILE * ONE - HEIGHT * ONE : (cell(to) + 1) * TILE * ONE;
			s.vy = -(s.vy >> 1);
		}
		touch(s);
		creep(s);
		prick(s);
		if (s.dead) return;
		if (--s.fly == 0)
		{
			s.vy = s.vy >> 1;
			s.air = LATE + 1;
			heard.push('landed_fly');
		}
		if (s.y > (lines * TILE + 24) * ONE) s.dead = true;
	}

	static inline function toward(from:Int, to:Int, by:Int):Int
		return from < to ? min(to, from + by) : max(to, from - by);

	/**
	 * Lo solido que se mueve (una compuerta, una prensa, un bloque que se cae encima) empuja a BF; si no tiene adonde ir, lo aplasta. Solo cuenta lo que acaba de
	 * entrar en el por el lado hacia el que se mueve.
	 */
	function squeeze(s:PlatformState)
	{
		for (k => i in heavy)
		{
			var thing:PlatformThing = file.things[i];
			if (!standable(i, s.frame, s.memory)) continue;
			var was:Array<Int> = heavyAt[k], now:Array<Int> = placeOf(i, s.frame, s.memory);
			var dx:Int = now[0] - was[0], dy:Int = now[1] - was[1];
			if (dx == 0 && dy == 0 || abs(dx) > 2 * TILE * ONE || abs(dy) > 2 * TILE * ONE) continue; // quieta, o de vuelta a su sitio
			var right:Int = now[0] + thing.w * TILE * ONE, low:Int = now[1] + (thing.h ?? 1) * TILE * ONE;
			if (s.x >= right || s.x + WIDTH * ONE <= now[0] || s.y >= low || s.y + HEIGHT * ONE <= now[1]) continue;
			var toX:Int = s.x, toY:Int = s.y;
			if (dy > 0 && low - s.y <= dy + KNOCK) toY = low;
			else if (dy < 0 && s.y + HEIGHT * ONE - now[1] <= -dy + KNOCK) toY = now[1] - HEIGHT * ONE;
			else if (dx > 0 && right - s.x <= dx + KNOCK) toX = right;
			else if (dx < 0 && s.x + WIDTH * ONE - now[0] <= -dx + KNOCK) toX = now[0] - WIDTH * ONE;
			else continue;
			if (hits(toX, toY))
			{
				// si solo le pilla el borde, se escurre hacia ese lado
				var slip:Int = 0;
				for (k in 1...6)
				{
					if (slip == 0 && !hits(s.x - (dy != 0 ? k * ONE : 0), s.y - (dy != 0 ? 0 : k * ONE))) slip = -k;
					if (slip == 0 && !hits(s.x + (dy != 0 ? k * ONE : 0), s.y + (dy != 0 ? 0 : k * ONE))) slip = k;
				}
				if (slip != 0)
				{
					if (dy != 0) s.x += slip * ONE;
					else s.y += slip * ONE;
					continue;
				}
				s.dead = true;
				heard.push('crushed');
				return;
			}
			s.x = toX;
			s.y = toY;
			if (dy > 0 && s.vy < dy) s.vy = dy;
		}
	}

	/** Los pinchos y los pilares con puas: tocarlos mata. Por dentro del dibujo, no por la punta. */
	function prick(s:PlatformState)
	{
		if (s.fire > s.x + 3 * ONE)
		{
			s.dead = true;
			heard.push('burnt');
			return;
		}
		if (!spiky && skewers.length < 1) return;
		var x:Int = Std.int(s.x / ONE), y:Int = Std.int(s.y / ONE);
		inline function inside(left:Int, up:Int, right:Int, low:Int):Bool
			return x < right && x + WIDTH > left && y < low && y + HEIGHT > up;
		var armed:Bool = live(s) && (s.since == 0 || s.frame - s.since > RISE_SPIKES >> 1); // los del motor, a medio salir ya pinchan
		if (spiky)
			for (cy in cell(s.y)...cell(s.y + HEIGHT * ONE - 1) + 1)
				for (cx in cell(s.x)...cell(s.x + WIDTH * ONE - 1) + 1)
				{
					if (!armed && sprung(cx)) continue;
					var left:Int = cx * TILE, up:Int = cy * TILE;
					if (switch (at(cx, cy))
						{
							case 'A': inside(left + 4, up + 7, left + 12, up + TILE);
							case 'V': inside(left + 4, up, left + 12, up + 9);
							case 'L': inside(left + 7, up + 4, left + TILE, up + 12);
							case 'R': inside(left, up + 4, left + 9, up + 12);
							default: false;
						}) s.dead = true;
				}
		for (i in skewers)
		{
			var thing:PlatformThing = file.things[i];
			var place:Array<Int> = placeOf(i, s.frame, s.memory);
			var left:Int = Std.int(place[0] / ONE), up:Int = Std.int(place[1] / ONE), low:Int = up + (thing.h ?? 1) * TILE;
			// el cuerpo, entero desde donde sale, y la punta: hacia donde va
			if ((thing.dy ?? 0) < 0) low = max(low, Std.int((thing.y + (thing.h ?? 1)) * TILE));
			else up = min(up, Std.int(thing.y * TILE));
			if ((thing.dy ?? 0) < 0)
			{
				if (inside(left + 6, up + TILE, left + 42, low) || inside(left + 15, up + 4, left + 33, up + TILE)) s.dead = true;
			}
			else if (inside(left + 6, up, left + 42, low - TILE) || inside(left + 15, low - TILE, left + 33, low - 4)) s.dead = true;
		}
		if (s.dead) heard.push('spiked');
	}

	/** El suelo de tentaculos: pisarlo lo despierta, dejarlo le saca los tentaculos y volver a tocarlo mata. */
	function creep(s:PlatformState)
	{
		var left:Int = s.x, right:Int = s.x + WIDTH * ONE, feet:Int = s.y + HEIGHT * ONE;
		for (i => thing in file.things)
		{
			if (thing.kind != 'creep') continue;
			var from:Int = Std.int(thing.x) * TILE * ONE, to:Int = from + thing.w * TILE * ONE, floor:Int = Std.int(thing.y) * TILE * ONE;
			var over:Bool = right > from && left < to;
			if (s.memory[i] == 2)
			{
				if (over && feet > floor - 5 * ONE && s.y < floor)
				{
					s.dead = true;
					heard.push('grabbed');
				}
			}
			else if (over && feet == floor && s.air == 0) s.memory[i] = 1;
			else if (s.memory[i] == 1)
			{
				s.memory[i] = 2;
				heard.push('sprout');
			}
		}
	}

	/** Pasar por un punto de control lo enciende, tambien saltando o volando por encima (hasta diez casillas sobre su suelo): no se puede dejar atras sin el. */
	function flag(s:PlatformState)
	{
		if (checks.length < 1) return;
		var middle:Int = Std.int(s.x / ONE) + (WIDTH >> 1), feet:Int = Std.int(s.y / ONE) + HEIGHT;
		for (i => at in checks)
			if (s.flagged & (1 << i) == 0 && abs(middle - (at[0] * TILE + 8)) <= 12 && feet <= (at[1] + 1) * TILE + 2 && feet >= (at[1] - 9) * TILE)
			{
				keep(s, i);
				heard.push('check');
			}
	}

	/** La burbuja lo suelta hacia donde se este pulsando, en las ocho direcciones de Celeste (el usuario, 26/12/2026); sin pulsar nada, hacia arriba. */
	function launch(s:PlatformState, way:Int, high:Int)
	{
		s.memory[s.bubble] = 2;
		s.bubble = -1;
		free(s);
		s.wall = s.last = 0;
		s.inside = 0;
		s.dash = DASH;
		s.air = LATE + 1;
		if (way == 0 && high == 0) high = -1;
		var share:Int = way != 0 && high != 0 ? DASH_SLANT : 1000;
		s.vx = way * Std.int(DASH_SIDE * skill / 1000 * share / 1000);
		s.vy = high == 0 ? -Std.int(DASH_UP / 5) : high * Std.int(DASH_UP * skill / 1000 * share / 1000); // de lado, un pelin hacia arriba
		heard.push('launch');
	}

	/** Una burbuja pegada al suelo, al techo o a una pared deja a BF, que es mas alto que ella, un poco metido dentro: se le saca lo justo, o el disparo se cortaria. */
	function free(s:PlatformState)
	{
		if (!hits(s.x, s.y)) return;
		for (far in 1...(HEIGHT >> 1) + 1)
			for (way in [[0, -1], [0, 1], [-1, 0], [1, 0], [-1, -1], [1, -1], [-1, 1], [1, 1]])
				if (!hits(s.x + way[0] * far * ONE, s.y + way[1] * far * ONE))
				{
					s.x += way[0] * far * ONE;
					s.y += way[1] * far * ONE;
					return;
				}
	}

	/** Las piezas de Celeste que, en marcha, dan su velocidad al saltar. Las de Mario (slide) no; las nubes y las burbujas tienen la suya. */
	static inline function gives(kind:String):Bool
		return kind == 'zip' || kind == 'mover' || kind == 'press' || kind == 'gate';

	/** Al saltar de un bloque en marcha, o que se acaba de parar, sale con su velocidad (lo de Celeste). */
	function boosted(s:PlatformState, wish:Int, top:Int)
	{
		if (s.lifted < 1) return;
		s.lifted = 0;
		// Madeline llega a su velocidad en cinco pasos y BF en veintidos, y en un bloque de tres casillas no le da tiempo: hacia donde va el bloque, sale ya corriendo
		if (wish != 0 && s.liftX * wish > 0) s.vx = wish * max(top, s.vx * wish);
		s.vx += Std.int(max(-LIFT_SIDE, min(LIFT_SIDE, s.liftX)) * skill / 1000);
		s.vy += Std.int(max(-LIFT_UP, min(0, s.liftY)) * skill / 1000);
		if (abs(s.liftX) >= RUN || s.liftY <= -RUN) heard.push('launched');
	}

	/** Lo que empuja el aire donde esta BF. */
	public function windAt(s:PlatformState):Array<Int>
	{
		var push:Array<Int> = [0, 0];
		if (file.winds == null) return push;
		var x:Int = Std.int(s.x / ONE) + (WIDTH >> 1), y:Int = Std.int(s.y / ONE) + (HEIGHT >> 1);
		for (wind in file.winds)
			if (blowing(wind, s.frame) && x >= wind.x * TILE && x < (wind.x + wind.w) * TILE && y >= wind.y * TILE && y < (wind.y + wind.h) * TILE)
			{
				push[0] += wind.vx;
				push[1] += wind.vy;
			}
		return push;
	}

	public static function blowing(wind:PlatformWind, frame:Int):Bool
		return wind.period == null || wind.period <= 0 || frame % wind.period < wind.on;

	/** Toco una pared corriendo: si es un muelle que mira hacia el, sale despedido. */
	function hitWall(s:PlatformState)
	{
		var way:Int = s.vx > 0 ? 1 : -1;
		var side:Int = way > 0 ? cell(s.x + WIDTH * ONE) : cell(s.x - 1);
		for (cy in cell(s.y)...cell(s.y + HEIGHT * ONE - 1) + 1)
			if (at(side, cy) == (way > 0 ? '<' : '>'))
			{
				s.vx = -way * Std.int(WALL_SIDE * skill / 1000);
				s.vy = -Std.int(WALL_UP * skill / 1000);
				s.air = LATE + 1;
				s.lock = WALL_LOCK;
				s.dash = s.last = 0;
				s.ride = -1;
				heard.push('wall');
				return;
			}
		s.vx = 0;
		s.dash = 0;
	}

	/** Las llaves que lleva: las cogidas menos las gastadas. */
	public function keysHeld(s:PlatformState):Int
	{
		var held:Int = 0;
		for (i => thing in file.things)
		{
			if (s.memory[i] < 1) continue;
			if (thing.kind == 'key') held++;
			else if (thing.kind == 'lock' && s.aux[i] == 0) held--;
		}
		return held;
	}

	/** Esa puerta la ha abierto el otro de la carrera, con su llave (el, 28/12/2026): `much`, lo que lleva abriendose. La de este no se gasta. */
	public function openFor(index:Int, much:Int)
	{
		state.memory[index] = much;
		state.aux[index] = 1;
	}

	/** Lo que se coge o se toca al pasar. */
	function touch(s:PlatformState)
	{
		var x:Int = Std.int(s.x / ONE), y:Int = Std.int(s.y / ONE);
		inline function near(column:Float, row:Float, reach:Int):Bool
		{
			var cx:Int = Std.int((column + 0.5) * TILE), cy:Int = Std.int((row + 0.5) * TILE);
			return x < cx + reach && x + WIDTH > cx - reach && y < cy + reach && y + HEIGHT > cy - reach;
		}
		for (i => thing in file.things)
		{
			if (s.memory[i] != 0) continue;
			if (thing.kind == 'crystal' && !s.extra && near(thing.x, thing.y, 7))
			{
				s.extra = true;
				s.memory[i] = 1;
				heard.push('crystal');
			}
			else if (thing.kind == 'feather' && s.fly > 0 && s.fly <= FLY && near(thing.x, thing.y, 8))
			{
				s.memory[i] = 1; // otra, ya volando: mas tiempo, sin pararse
				s.fly = FLY;
				heard.push('feather_more');
			}
			else if (thing.kind == 'feather' && s.fly == 0 && near(thing.x, thing.y, 8))
			{
				s.memory[i] = 1;
				s.fly = FLY + MORPH;
				s.ride = -1;
				s.wall = s.last = 0;
				s.air = LATE + 1;
				s.dash = s.lock = 0;
				s.extra = false;
				heard.push('feather');
			}
			else if (thing.kind == 'key' && near(thing.x, thing.y, 8))
			{
				s.memory[i] = 1;
				heard.push('key');
			}
			else if (thing.kind == 'touch' && near(thing.x, thing.y, 8))
			{
				s.memory[i] = 1;
				heard.push('touch');
				opened(s, thing.group);
			}
			else if (thing.kind == 'lock' && keysHeld(s) > 0)
			{
				var lx:Int = Std.int(thing.x) * TILE, ly:Int = Std.int(thing.y) * TILE;
				if (x + WIDTH >= lx - 3 && x <= lx + thing.w * TILE + 3 && y + HEIGHT >= ly - 3 && y <= ly + (thing.h ?? 1) * TILE + 3)
				{
					s.memory[i] = 1;
					heard.push('unlock');
				}
			}
			else if (thing.kind == 'bubble' && near(thing.x, thing.y, 7))
			{
				s.bubble = i;
				s.inside = 0;
				s.memory[i] = 1;
				s.x = (Std.int((thing.x + 0.5) * TILE) - (WIDTH >> 1)) * ONE;
				s.y = (Std.int((thing.y + 0.5) * TILE) - (HEIGHT >> 1)) * ONE;
				s.vx = s.vy = 0;
				s.dash = s.lock = 0;
				s.ride = -1;
				s.air = LATE + 1;
				heard.push('bubble');
				return;
			}
		}

	}

	/** Si ya estan tocados todos los interruptores de ese grupo, sus compuertas empiezan a abrirse. */
	function opened(s:PlatformState, group:Null<Int>)
	{
		for (i => thing in file.things)
			if (thing.kind == 'touch' && thing.group == group && s.memory[i] == 0) return;
		var any:Bool = false;
		for (i => thing in file.things)
			if (thing.kind == 'gate' && thing.group == group && s.memory[i] == 0)
			{
				s.memory[i] = 1;
				any = true;
			}
		if (any) heard.push('open');
	}

	/** Un fotograma mas para las piezas. */
	function tick(s:PlatformState)
	{
		s.frame++;
		s.clock++;
		if (file.tempo != null && turnOf(s.clock) != turnOf(s.clock - 1)) swapped(s);
		if (file.event != null && file.event.kind == 'fire') burn(s);
		for (i => thing in file.things)
		{
			if (thing.kind == 'crumble')
			{
				if (s.memory[i] > 0 && ++s.memory[i] > HOLD + BACK) s.memory[i] = 0;
				if (s.memory[i] == 0 && s.ride == i)
				{
					s.memory[i] = 1;
					heard.push('crumble');
				}
			}
			else if (thing.kind == 'bridge')
			{
				if (file.event != null && file.event.kind == 'bridge' && s.event > CALM && s.memory[i] < OVER) s.memory[i]++;
			}
			else if (thing.kind == 'log') s.memory[i] = s.ride == i ? s.memory[i] + 3 : max(0, s.memory[i] - 2);
			else if (thing.kind == 'fall' || thing.kind == 'zip')
			{
				var whole:Int = thing.kind == 'fall' ? FALL_BACK : ZIP_WAIT + ZIP_GO + ZIP_STAY + ZIP_RETURN + ZIP_REST;
				var rests:Bool = thing.kind == 'fall' && landed(i, s.memory); // en el suelo, se queda
				if (s.memory[i] > 0 && !rests && ++s.memory[i] > whole) s.memory[i] = 0;
				if (thing.kind == 'fall')
				{
					if (s.ride != i && s.memory[i] >= SHAKE_ALONE && s.memory[i] < SHAKE) s.memory[i] = SHAKE;
					if (!rests && landed(i, s.memory)) heard.push('thud');
				}
				if (s.memory[i] == 0 && s.ride > -1 && packs[s.ride] == packs[i])
				{
					s.memory[i] = 1;
					if (s.ride == i) heard.push(thing.kind);
				}
			}
			else if (thing.kind == 'crystal' || (thing.kind == 'bubble' && s.bubble != i))
			{
				if (s.memory[i] > 0 && ++s.memory[i] > (thing.kind == 'crystal' ? CRYSTAL_BACK : BUBBLE_BACK)) s.memory[i] = 0;
			}
			else if (thing.kind == 'feather')
			{
				if (s.memory[i] > 0 && ++s.memory[i] > FEATHER_BACK) s.memory[i] = 0;
			}
			else if (thing.kind == 'cloud')
			{
				// no vuelve a empezar hasta que BF se baje
				if (s.memory[i] > 0 && s.memory[i] < SETTLE) s.memory[i]++;
				else if (s.memory[i] >= SETTLE && s.ride != i) s.memory[i] = 0;
				if (s.memory[i] == 0 && s.ride == i)
				{
					s.memory[i] = 1;
					heard.push('cloud');
				}
			}
			else if (thing.kind == 'puff')
			{
				if (s.memory[i] > 0 && ++s.memory[i] > PUFF_HOLD + PUFF_BACK) s.memory[i] = 0;
				if (s.memory[i] == 0 && s.ride == i)
				{
					s.memory[i] = 1;
					heard.push('cloud');
				}
				else if (s.memory[i] == PUFF_HOLD) heard.push('gone');
			}
			else if (thing.kind == 'lock')
			{
				if (s.memory[i] > 0 && s.memory[i] < LOCK_OPEN) s.memory[i]++;
			}
			else if (thing.kind == 'gate')
			{
				if (s.memory[i] > 0 && s.memory[i] < GATE_OPEN) s.memory[i]++;
			}
			else if (thing.kind == 'mover')
			{
				if (s.memory[i] >= BROKEN)
				{
					if (++s.memory[i] > BROKEN + MOVE_BACK) s.memory[i] = s.aux[i] = 0;
				}
				else if (s.memory[i] > 0)
				{
					s.memory[i]++;
					if (jammed(s, i)) { s.memory[i] = BROKEN; heard.push('broke'); }
				}
				else if (s.ride == i)
				{
					s.memory[i] = 1;
					heard.push('move');
				}
			}
		}
	}

	/** Un bloque con flecha se rompe al llegar al final o contra una pared. Si lo que le estorba es el borde de un hueco, y por poco, se acomoda; y empujado contra
		un suelo o un techo, se desliza por el. */
	function jammed(s:PlatformState, index:Int):Bool
	{
		var thing:PlatformThing = file.things[index];
		var gone:Int = travelled(index, s.memory[index]);
		if (gone >= Std.int(Math.abs(thing.dx)) * TILE * ONE && s.memory[index] > MOVE_WAIT + 1 && travelled(index, s.memory[index] - 1) >= gone) return true;
		var way:Int = thing.dx < 0 ? -1 : 1;
		var x:Int = Std.int(thing.x) * TILE * ONE + way * gone, y:Int = Std.int(thing.y) * TILE * ONE + s.aux[index];
		var off:Int = Math.round(y / (TILE * ONE)) * TILE * ONE - y; // lo que le falta para cuadrar con la casilla mas cercana
		if (off != 0 && abs(off) <= SNUG)
		{
			var ahead:Int = x + way * LOOK;
			if (!fits(thing.w, ahead, y) && fits(thing.w, ahead, y + off) && fits(thing.w, x, y + off))
			{
				var nudge:Int = max(-STEER - EASE, min(STEER + EASE, off));
				s.aux[index] += nudge;
				y += nudge;
				off -= nudge;
			}
		}
		if (fits(thing.w, x, y)) return false;
		if (abs(off) > SNUG || !fits(thing.w, x, y + off)) return true; // una pared de verdad
		s.aux[index] += off;
		return false;
	}

	/** Un bloque de una casilla de alto y `wide` de ancho cabe ahi. */
	function fits(wide:Int, x:Int, y:Int):Bool
	{
		for (cy in cell(y)...cell(y + TILE * ONE - 1) + 1)
			for (cx in cell(x)...cell(x + wide * TILE * ONE - 1) + 1)
				if (blocks(cx, cy)) return false;
		return true;
	}

	static inline function abs(a:Int):Int return a < 0 ? -a : a;
	static inline function min(a:Int, b:Int):Int return a < b ? a : b;
	static inline function max(a:Int, b:Int):Int return a > b ? a : b;
	static inline function cell(at:Int):Int return Math.floor(at / (TILE * ONE));

	/** En esa posicion toca algo solido. */
	function hits(x:Int, y:Int):Bool
	{
		for (cy in cell(y)...cell(y + HEIGHT * ONE - 1) + 1)
			for (cx in cell(x)...cell(x + WIDTH * ONE - 1) + 1)
				if (blocks(cx, cy)) return true;
		for (i in heavy)
		{
			var thing:PlatformThing = file.things[i];
			if (thing.kind == 'fall' && state.memory[i] >= SHAKE && !landed(i, state.memory)) continue; // cayendose, solo se pisa
			if (thing.kind == 'lock' && state.memory[i] >= LOCK_OPEN) continue;
			var at:Array<Int> = placeOf(i, state.frame, state.memory);
			var left:Int = at[0], up:Int = at[1];
			if (x < left + thing.w * TILE * ONE && x + WIDTH * ONE > left && y < up + (thing.h ?? 1) * TILE * ONE && y + HEIGHT * ONE > up) return true;
		}
		return false;
	}

	/** Devuelve si ha topado. */
	function moveX(s:PlatformState, by:Int):Bool
	{
		if (by == 0) return false;
		var to:Int = s.x + by;
		if (!hits(to, s.y))
		{
			s.x = to;
			return false;
		}
		if (hits(s.x, s.y)) return true; // dentro de algo (un bloque que se acaba de llenar): no se mueve
		s.x = by > 0 ? cell(to + WIDTH * ONE - 1) * TILE * ONE - WIDTH * ONE : (cell(to) + 1) * TILE * ONE;
		return true;
	}

	function moveY(s:PlatformState)
	{
		if (s.vy < 0)
		{
			s.ride = -1;
			var to:Int = s.y + s.vy;
			if (hits(s.x, to))
			{
				// por poco: se le deja pasar por el lado, como en los juegos de la epoca
				for (nudge in [2, -2, 4, -4])
					if (!hits(s.x + nudge * ONE, to) && !hits(s.x + nudge * ONE, s.y))
					{
						s.x += nudge * ONE;
						s.y = to;
						return;
					}
				s.y = (cell(to) + 1) * TILE * ONE;
				if (s.vy < -KNOCKS) heard.push('bump'); // una corriente que lo deja pegado al techo no suena a cada paso
				s.vy = 0;
			}
			else s.y = to;
			return;
		}

		var feet:Int = s.y + HEIGHT * ONE;
		var drop:Int = s.air == 0 ? 2 * ONE : s.vy; // en el suelo, pegado a el
		var floor:Int = feet + drop + 1;
		var found:Int = -2;
		var spring:Bool = false;
		for (cx in cell(s.x)...cell(s.x + WIDTH * ONE - 1) + 1)
		{
			var cy:Int = cell(feet + drop);
			var edge:Int = cy * TILE * ONE;
			if (feet > edge) continue;
			if (!blocks(cx, cy) && at(cx, cy) != '=' && !hillTop(cx, cy)) continue;
			if (edge < floor)
			{
				floor = edge;
				found = -1;
			}
			if (at(cx, cy) == '^') spring = true;
		}
		for (i => thing in file.things)
		{
			if (i == letGo || !standable(i, s.frame, s.memory)) continue;
			var place:Array<Int> = placeOf(i, s.frame, s.memory);
			if (s.x + WIDTH * ONE <= place[0] || s.x >= place[0] + (thing.kind == 'bridge' ? planksLeft(thing, s.memory[i]) : thing.w) * TILE * ONE) continue;
			// las que suben lo recogen: se mira tambien donde estaban (de verdad, antes de este paso: un tronco subiendo se le escapaba por un pixel). Si ha vuelto de golpe
			// a su sitio, no
			var before:Int = abs(tall[i] - place[1]) > TILE * ONE ? place[1] : tall[i];
			if (feet > max(place[1], before) || feet + drop < place[1] || place[1] >= floor) continue;
			floor = place[1];
			found = i;
			spring = false;
		}
		if (found == -2)
		{
			s.y += s.air == 0 ? 0 : s.vy;
			if (s.air == 0) s.vy = 0;
			s.air++;
			s.ride = -1;
			return;
		}
		s.y = floor - HEIGHT * ONE;
		if (spring)
		{
			s.vy = -SPRING;
			s.air = LATE + 1;
			s.ride = -1;
			s.dash = s.last = 0;
			heard.push('spring');
			return;
		}
		if (s.air > 0)
		{
			heard.push('land');
			s.extra = false;
		}
		s.air = 0;
		s.vy = 0;
		s.dash = 0;
		s.ride = found;
		if (button != null && !pressed && found == -1 && (boss == null || s.fight.act == PlatformBoss.GONE))
		{
			var middle:Int = cell(s.x + (WIDTH * ONE >> 1));
			if (middle >= button[0] && middle < button[0] + 2 && cell(floor) == button[1] - 1) s.won = true;
		}
	}
}
