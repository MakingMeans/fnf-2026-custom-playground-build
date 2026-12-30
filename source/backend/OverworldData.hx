package backend;

import states.editors.content.PsychJsonPrinter;

/** Una estrella de un nivel ademas de la primera (que es superar la cancion normal). Ver OverworldData.stars. */
typedef OverworldMission =
{
	// 'remix' (superarlo) | 'accuracy' (mas de `value` %) | 'misses' (menos de `value` fallos) | 'key' (encontrar `key`) |
	// 'dodge' (que le den `value` ataques del rival o menos, PlayState.attackHits; sin `value`, ninguno) |
	// 'space' (fallar `value` notas de ESPACIO o menos, PlayState.spaceMisses; sin `value`, ninguna. VS VAMP, 21/12/2026)
	// 'fc' (combo completo: ningun fallo) | 'hearts' (acabar con `value` corazones o menos, PlayState.heartsLeft; Ursed: 0,5 = medio) |
	// 'sloppy' (bad + shit + fallos: `value` o menos) | 'nogear' (sin objetos ni cartas en uso) | 'health' (acabar con mas de `value` % de vida) |
	// 'nohit' (ni un fallo ni un golpe del alma; Cat Patella)
	// Del 23/12/2026: 'combo' (llegar a un combo de `value`) | 'bad' (tocar `value` notas malas o menos, PlayState.badHits) |
	// 'steady' (no bajar nunca del `value` % de vida) | 'gauge' (que el contador de la cancion no pase de `value`, PlayState.gaugePeak) |
	// 'own' (acabar con una marca de `value` o mas, PlayState.ownScore) | 'secret' (el secreto de la cancion, OverworldState.songSecret) |
	// 'with' (ganar llevando `key`: el id de un objeto o de una carta) | 'holds' (soltar `value` notas largas o menos) |
	// 'ghost' (`value` teclas sin nota o menos) | 'revive' (ganar despues de que un 1-Up te salve, PlayState.livesSpent; Zavodila) |
	// 'raymond' (24/12/2026: sobrevivir a la batalla secreta de despues de la cancion; Broken Reality. El nodo no abre sus `unlocks` sin ella)
	var type:String;
	@:optional var value:Float;
	@:optional var key:String;
	/** Lo que lee el jugador, en ingles, cuando el texto de su tipo no vale (los rayos son de una cancion; los huesos, de otra). */
	@:optional var text:String;
	/** En un nodo con dos canciones, lo que lee mientras no sabe que hay una segunda (backend/SecondSong). */
	@:optional var before:String;
	/** Para tener dos misiones del mismo tipo en un nodo (21/12/2026): su clave de progreso es `#star-tipo#id`. Sin id, `#star-tipo` como siempre. */
	@:optional var id:String;
}

/**
 * Lo que se sabe de la partida acabada, para las misiones nuevas (21/12/2026). PlayState lo rellena al superar un nivel del mapa
 * (`PlayState.songStats`); lo que una cancion no tiene va a -1.
 */
typedef SongStats =
{
	var misses:Int;
	var accuracy:Float;      // 0-1
	var hits:Int;            // ataques del rival que han dado (-1: la cancion no tiene)
	var space:Int;           // notas de ESPACIO falladas (-1: no tiene)
	var sloppy:Int;          // bad + shit + fallos
	var health:Float;        // vida al acabar, 0-1 (la barra va de 0 a 2)
	var hearts:Float;        // corazones que quedan (-1: la cancion no los tiene)
	var gearUsed:Bool;       // habia algun objeto o carta en uso
	var combo:Int;           // el mejor combo
	var bad:Int;             // notas malas tocadas
	var lowest:Float;        // la vida mas baja, 0-1
	var gauge:Float;         // lo mas alto que llego el contador de la cancion (-1: no tiene)
	var own:Float;           // la marca propia de la cancion (-1: no tiene)
	var secret:Bool;         // el secreto de la cancion
	var gear:Array<String>;  // las cartas y los objetos con los que se empezo
	var holds:Int;           // notas largas soltadas antes de tiempo
	var ghost:Int;           // teclas pulsadas sin nota
	var revived:Bool;        // un 1-Up le ha salvado en esta partida
}

/**
 * Un nodo del mapa: un nivel (cancion), una entrada a otro mundo, o un punto de paso.
 */
typedef OverworldNodeFile =
{
	var id:String;          // identificador unico dentro del mundo
	var x:Float;            // posicion en pixeles del mundo
	var y:Float;
	var type:String;        // 'level' | 'world' | 'empty' | 'exit' (al pisarlo) | 'warp' (con ENTER, en pareja)
	                        // | 'door' (paso cerrado: se abre solo al tener su llave) | 'shop' (tienda, con ENTER)
	var image:String;       // clave de imagen, ej: 'overworld/dot'
	var anim:String;        // prefijo de animacion (vacio = imagen estatica)
	var animDone:String;    // animacion al estar completado (vacio = la misma)
	var fps:Int;
	var name:String;        // nombre visible
	var song:String;        // type 'level': cancion a cargar
	var week:String;        // type 'level': semana de la que hereda dificultades
	var difficulty:String;  // sin uso: esta build tiene una sola dificultad (Hard)
	var world:String;       // type 'world': mundo al que lleva
	var unlocked:Bool;      // desbloqueado desde el principio
	var unlocks:Array<String>; // ids que se desbloquean al completarlo
	var needLevels:Int;     // ademas, se abre al tener N nodos superados en este mundo (0 = no)
	var secretUnlocks:Array<String>; // 'level': ids que abre su salida secreta
	var secretMode:String;  // salida secreta: 'fc' (pocos fallos) | 'accuracy' (precision minima) | 'song' (la decide la cancion)
	var secretMisses:Int;   // con 'fc': fallos maximos permitidos (0 = sin fallos)
	var secretAccuracy:Float; // con 'accuracy': % minimo (0-100)
	@:optional var key:String;  // la llave que lo abre (se gana en una cancion: OverworldData.giveKey). Una 'door' se
	                            // abre con ella; cualquier otro nodo sigue cerrado hasta tenerla (isKeyed)
	@:optional var danmaku:String; // castillo: nivel danmaku (data/danmaku/<id>.json) que se juega antes de
	                               // su cancion la primera vez (states/DanmakuSelectState.hx)
	@:optional var remix:String;  // 'level': la otra version de su cancion; se abre al superar la normal (menu previo)
	@:optional var nextSong:String; // 'level': otra cancion que va detras de la suya, sin pasar por el mapa (Fate y Gotta Go, en el Star Road: 27/12/2026)
	@:optional var together:Int; // la dificultad del nodo, si no es la de su cancion: con `nextSong`, la de las dos seguidas, cuando ya se sabe que son dos (backend/SecondSong)
	@:optional var mechanics:Array<String>; // lo que su cancion lleva solo en el mapa (Choma, 29/12/2026): el menu previo lo suma a lo de `freeplay.json`
	@:optional var missions:Array<OverworldMission>; // 'level': sus estrellas, ademas de la de superar la cancion. Con alguna,
	                               // la salida secreta la sacan todas las estrellas y no `secretMode`
	@:optional var item:String;   // 'level': el objeto que da con todas las estrellas, una sola vez (backend/Items.hx)
	@:optional var keyItem:String; // 'level': el KEY ITEM que da con todas las estrellas (Items.KEY_ITEMS); no ocupa bolsa
	@:optional var note:String;   // 'level': o la nota: el codigo de data/codes.json que trae escrito (CodesState.findNote)
	@:optional var needStars:Int; // ademas, cerrado hasta tener ese star power (20/12/2026); una vez abierto ya no se cierra
	                              // (se apunta "mundo::nodo#stars"). De momento no lo lleva ningun nodo
	@:optional var shop:String; // type 'shop': la tienda que abre (p. ej. 'gaster_w1': data/gaster_shop/gaster_w1.json)
	@:optional var needs:String; // no existe (ni se ve) hasta que pase esto en la historia: 'gaster_moved', la tienda de W0 (backend/TaskKiller)
	@:optional var pair:String; // 'warp' y 'exit': el id de su pareja en `world`, si entre los dos mundos hay mas de una
	                            // puerta (W5 y W2X) o si la de alli es del otro tipo (una tuberia que alli es una salida).
	                            // Sin el, la primera de alli del mismo tipo que vuelva aqui. Ver OverworldData.partnerOf
}

/**
 * Sprite decorativo (caminos, castillos de adorno, overlays animados...).
 */
typedef OverworldSpriteFile =
{
	var image:String;
	var anim:String;
	var fps:Int;
	var x:Float;
	var y:Float;
	var flipX:Bool;
	var flipY:Bool;
	var scale:Float;
	var alpha:Float;
	var front:Bool;         // true = se dibuja por encima de nodos y jugador
	/** Pieza: los decorados con el mismo nombre (una montana hecha de tiles...) se eligen, mueven, copian y
	 * borran juntos en el editor. Sin campo (o '') = suelto. En el juego una pieza se ordena entera por su base. */
	@:optional var piece:String;
	/** Orden con BF si no va delante (`front`): 'ground' = suelo, siempre detras; 'ysort' = por altura (lo de mas
	 * abajo en el mapa tapa a lo de mas arriba, BF y los caminos incluidos); '' = automatico (los tiles sueltos
	 * del terreno, suelo; lo demas, por altura). Ver OverworldData.depthOf. */
	@:optional var depth:String;
	/** No se ve hasta que se abre ese nodo (su id): entonces sale del mar con un terremoto (13/12/2026, la isla de Bowser
	 * de W2X; OverworldState.updateQuake). Sin campo = siempre se ve. En el editor se ve siempre. Con `depth: 'ground'` es
	 * ademas suelo por el que se anda (el islote de W3X). */
	@:optional var opensWith:String;
	/** Al reves: se quita cuando se abre ese nodo, que puede ser de otro mundo ('world3x::x3-3'). Es la costa de W1 que tapa el
	 * hueco donde va el islote de W3X (14/12/2026). */
	@:optional var closesWith:String;
}

/**
 * Conexion entre dos nodos. Los puntos intermedios permiten curvas.
 */
typedef OverworldPathFile =
{
	var a:String;
	var b:String;
	var points:Array<Array<Float>>; // waypoints en pixeles del mundo
	var dots:String;                // imagen de los puntitos ('' = sin puntitos)
	var dotAnim:String;
	var dotSpacing:Float;
	var unlockedBy:String;          // id del nodo que lo abre al completarse ('' = abierto con sus extremos; '*' =
	                                // completar cualquiera de los dos, para un camino al que se llega por ambos lados)
	var secret:Bool;                // lo abre la salida secreta de `unlockedBy`, no superarlo sin mas
	@:optional var secretFrom:String; // con '*': desde esa punta hace falta su salida secreta; desde la otra, basta con superarla (29/12/2026)
	var road:Bool;                  // se dibuja como carretera de SMW (ancha, con plataforma en sus nodos) en vez de puntitos
	var move:String;                // como lo recorre BF: 'walk' | 'swim' (nada donde no hay suelo) | 'climb' (trepa)
	var style:String;               // dibujo de la carretera: '' = la de SMW (franja, escalera, puntitos) | 'rainbow' = arcoiris (Star Road)
}

/** Un aviso de checkWorldProblems(): el texto y el nodo al que se refiere (null = todo el mundo). */
typedef OverworldProblem =
{
	var node:Null<String>;
	var text:String;
	/** No es un fallo: un warp o una salida hacia un mundo que todavia no se ha hecho (en el juego
	 * dicen "este mundo todavia no existe"). No marca el nodo ni pone en rojo el guardado. */
	@:optional var pending:Bool;
}

typedef OverworldImageInfo =
{
	var width:Int;
	var height:Int;
	var frameWidth:Int;
	var frameHeight:Int;
	var frameCount:Int;
	var anims:Array<String>;
}

/** Una zona del mapa con caminos de otro color (p. ej. la parte azul de W4). */
typedef OverworldRoadZone =
{
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var color:String; // 'RRGGBB'
}

/** El aspecto de los caminos de un mundo (13/12/2026). Lo que falte, como siempre (OverworldState.ROAD_COLOR...). */
typedef OverworldRoadStyle =
{
	@:optional var color:String;  // color de la franja, 'RRGGBB'
	@:optional var bridge:String; // imagen del puente horizontal (como overworld/smw_bridge_h)
	@:optional var holds:String;  // imagen de los agarres de la piedra (como overworld/smw_holds)
	/** Imagen de la enredadera de las zonas 'vine' del terreno (8 filas que se repiten): sale con su camino. Sin ella, la que
	 * ya este dibujada en el terreno. */
	@:optional var vine:String;
	@:optional var zones:Array<OverworldRoadZone>;
	/** Rectangulos [x, y, ancho, alto] donde un camino horizontal es puente aunque haya suelo debajo (el de W7, entre
	 * dos mesetas): los caminos en vertical pasan por debajo, y BF tambien. */
	@:optional var bridges:Array<Array<Float>>;
	/** Rectangulos [x, y, ancho, alto] donde se trepa por agarres, aunque el mundo lleve escaleras (W1, al islote de W3X). */
	@:optional var stone:Array<Array<Float>>;
}

/** Una zona del terreno por la que se pasa sin camino encima: 'vine' (BF trepa) o 'planks' (anda). */
typedef OverworldTerrainZone =
{
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var kind:String;
}

/**
 * El terreno de un mundo con paleta propia. Con `cliffs` ('RRGGBB'), lo transparente es aire o agua, `edges` son
 * contornos, `cliffs` son paredes y todo lo demas es suelo; sin ello, la regla general de OverworldTerrain.
 */
typedef OverworldTerrainColors =
{
	@:optional var cliffs:Array<String>;
	@:optional var edges:Array<String>;
	@:optional var zones:Array<OverworldTerrainZone>;
}

/**
 * Lo que tapa los caminos cerrados de un mundo y sus nodos (13/12/2026): las rocas de W2 y W4, los arboles de W7. Cuando un
 * camino se abre, las suyas se deshacen. Son animaciones de `image`; de cada lista se van alternando.
 */
typedef OverworldRocks =
{
	var image:String;
	var land:Array<String>;              // sobre el suelo
	@:optional var water:Array<String>;  // donde se va nadando o por un puente (sin ellas, ahi no hay rocas)
	@:optional var spacing:Float;        // cada cuantos pixeles de camino (por defecto, OverworldState.ROCK_SPACING)
	@:optional var skip:Array<Array<Float>>; // zonas [x, y, ancho, alto] donde no va ninguna
}

typedef OverworldFile =
{
	var displayName:String;
	var bg:String;
	var bgAnim:String;
	var bgFps:Int;
	var bgTile:Bool;   // repetir el fondo hasta cubrir todo el mapa
	var music:String;
	var zoom:Float;
	var gridSize:Int;
	var startNode:String;
	var player:String;
	var walkSpeed:Float;
	var nodes:Array<OverworldNodeFile>;
	var sprites:Array<OverworldSpriteFile>;
	var paths:Array<OverworldPathFile>;
	/** Lo que puede ensenar la camara: [x, y, ancho, alto]. Con 222x166 el mundo es una pantalla fija. */
	@:optional var camera:Array<Float>;
	@:optional var roads:OverworldRoadStyle;
	@:optional var terrain:OverworldTerrainColors;
	@:optional var rocks:OverworldRocks;
}

class OverworldData
{
	// El mundo que abre el "Story Mode" del menu principal y con el que arranca el editor si no le
	// pasas otro. Es el primer mundo real (los mundos test_* siguen para las pruebas).
	public static final DEFAULT_WORLD:String = 'world1';
	/** El mundo principal (W0): el de las tuberias grises de todos los mundos (07/12/2026). */
	public static final HUB_WORLD:String = 'world0';
	public static final DEFAULT_BG:String = 'overworld/backgrounds/sea';
	public static final DEFAULT_SONG:String = 'tutorial';
	public static final DEFAULT_WEEK:String = 'tutorial';
	public static final FOLDER:String = 'overworlds';
	/** OverworldPathFile.unlockedBy: lo abre completar cualquiera de sus dos extremos. */
	public static final EITHER_END:String = '*';

	// ------------------------------------------------------------------ archivos

	public static function load(name:String):OverworldFile
	{
		var raw:String = Paths.getTextFromFile('$FOLDER/$name.json');
		if (raw == null || raw.trim().length < 1) return null;

		try
		{
			var file:OverworldFile = cast tjson.TJSON.parse(raw);
			applyDefaults(file);
			return file;
		}
		catch (e:Dynamic)
		{
			trace('OverworldData: error cargando "$name" -> $e');
			return null;
		}
	}

	public static function exists(name:String):Bool
	{
		if (name == null || name.length < 1) return false;

		// FileSystem primero: los mundos guardados desde el editor no estan en el manifest de OpenFL
		#if sys
		if (FileSystem.exists(Paths.getPath('$FOLDER/$name.json', TEXT))) return true;
		#end
		return Paths.fileExists('$FOLDER/$name.json', TEXT);
	}

	public static function stringify(file:OverworldFile):String
		return PsychJsonPrinter.print(file, ['nodes', 'sprites', 'paths', 'points', 'unlocks', 'missions', 'camera', 'zones', 'bridges', 'stone', 'cliffs', 'edges']);

	/**
	 * Guarda un mundo en la build (lo que lee el juego) y, si el juego corre desde
	 * export/.../bin, tambien en el repo (lo que se commitea). Devuelve las rutas escritas.
	 */
	public static function saveWorldFiles(name:String, file:OverworldFile):Array<String>
	{
		var saved:Array<String> = [];
		#if sys
		var data:String = stringify(file);
		var folders:Array<String> = [Paths.getSharedPath('$FOLDER/')];
		if (FileSystem.exists('../../../../Project.xml')) folders.push('../../../../assets/shared/$FOLDER/');

		for (folder in folders)
		{
			try
			{
				if (!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
				File.saveContent('$folder$name.json', data);
				saved.push('$folder$name.json');
			}
			catch (e:Dynamic)
			{
				trace('OverworldData: no se pudo guardar en $folder -> $e');
			}
		}
		#end
		clearWorldCache(); // las parejas de warp se leen de disco: que vean lo recien guardado
		return saved;
	}

	/** Borra un mundo de la build y del repo, y su progreso. */
	public static function deleteWorldFiles(name:String)
	{
		#if sys
		var folders:Array<String> = [Paths.getSharedPath('$FOLDER/')];
		if (FileSystem.exists('../../../../Project.xml')) folders.push('../../../../assets/shared/$FOLDER/');
		for (folder in folders)
		{
			try
			{
				if (FileSystem.exists('$folder$name.json')) FileSystem.deleteFile('$folder$name.json');
			}
			catch (e:Dynamic)
			{
				trace('OverworldData: no se pudo borrar $folder$name.json -> $e');
			}
		}
		#end
		resetProgress(name);
		clearWorldCache();
	}

	/** Nombre de archivo valido para un mundo: minusculas, cifras y guiones bajos. */
	public static function toWorldFileName(text:String):String
	{
		var clean:String = ~/[^a-z0-9_]+/g.replace(text.toLowerCase(), '_');
		clean = ~/_+/g.replace(clean, '_');
		while (clean.startsWith('_')) clean = clean.substr(1);
		while (clean.endsWith('_')) clean = clean.substr(0, clean.length - 1);
		return clean.length > 0 ? clean : 'mundo';
	}

	public static function createEmpty():OverworldFile
	{
		var file:OverworldFile = {
			displayName: 'Nuevo mundo',
			bg: DEFAULT_BG,
			bgAnim: 'idle',
			bgFps: 6,
			bgTile: true,
			music: 'freakyMenu',
			zoom: 3,
			gridSize: 16,
			startNode: 'node0',
			player: 'overworld/overworld_bf',
			walkSpeed: 48, // algo mas rapido que Mario's Madness (~35-40 px de mapa por segundo)
			nodes: [],
			sprites: [],
			paths: []
		};
		var first:OverworldNodeFile = createNode('node0', 128, 124);
		first.unlocked = true;
		file.nodes.push(first);
		return file;
	}

	public static function createNode(id:String, x:Float, y:Float):OverworldNodeFile
	{
		return {
			id: id,
			x: x,
			y: y,
			type: 'level',
			image: 'overworld/dot',
			anim: 'idle',
			animDone: '',
			fps: 6,
			name: 'Tutorial',
			song: DEFAULT_SONG,
			week: DEFAULT_WEEK,
			difficulty: '',
			world: '',
			unlocked: true, // los nodos nuevos nacen accesibles; bloquear es algo que se elige
			unlocks: [],
			needLevels: 0,
			secretUnlocks: [],
			secretMode: 'fc',
			secretMisses: 0,
			secretAccuracy: 95,
			key: '',
			shop: ''
		};
	}

	public static function createSprite(image:String, x:Float, y:Float):OverworldSpriteFile
	{
		return {
			image: image,
			anim: '',
			fps: 8,
			x: x,
			y: y,
			flipX: false,
			flipY: false,
			scale: 1,
			alpha: 1,
			front: false
		};
	}

	public static function createPath(a:String, b:String):OverworldPathFile
	{
		return {
			a: a,
			b: b,
			points: [],
			dots: 'overworld/dot',
			dotAnim: 'idle',
			dotSpacing: 16,
			unlockedBy: '',
			secret: false,
			road: false,
			move: 'walk',
			style: ''
		};
	}

	/**
	 * Rellena los campos que falten con sus valores por defecto. `includeSprites` a false se salta
	 * los decorados: con miles de tiles pintados es lo caro, y no cambian al editar el grafo.
	 */
	public static function applyDefaults(file:OverworldFile, ?includeSprites:Bool = true)
	{
		if (file == null) return;

		var base:OverworldFile = createEmpty();
		base.nodes = [];
		for (field in Reflect.fields(base))
			if (Reflect.field(file, field) == null)
				Reflect.setField(file, field, Reflect.field(base, field));

		// un JSON editado a mano puede traer cualquier cosa: listas que no son listas o huecos null
		// fallarian luego en juego, fuera del try/catch de load()
		if (!isArray(file.nodes)) file.nodes = [];
		if (!isArray(file.sprites)) file.sprites = [];
		if (!isArray(file.paths)) file.paths = [];
		if (file.nodes.contains(null)) file.nodes = [for (node in file.nodes) if (node != null) node];
		if (file.sprites.contains(null)) file.sprites = [for (spr in file.sprites) if (spr != null) spr];
		if (file.paths.contains(null)) file.paths = [for (pth in file.paths) if (pth != null) pth];

		// los campos que faltan salen de una plantilla, pero las listas se crean nuevas para cada uno:
		// compartidas, editar los `unlocks` o `points` de uno cambiaba los de todos
		var nodeBase:OverworldNodeFile = createNode('', 0, 0);
		var nodeFields:Array<String> = Reflect.fields(nodeBase);
		for (node in file.nodes)
		{
			for (field in nodeFields)
			{
				if (Reflect.field(node, field) != null) continue;
				var value:Dynamic = Reflect.field(nodeBase, field);
				Reflect.setField(node, field, isArray(value) ? [] : value);
			}
			if (!isArray(node.unlocks)) node.unlocks = [];
			if (!isArray(node.secretUnlocks)) node.secretUnlocks = [];
			if (!Std.isOfType(node.id, String)) node.id = Std.string(node.id);
		}

		if (includeSprites)
		{
			var spriteBase:OverworldSpriteFile = createSprite('', 0, 0);
			for (spr in file.sprites)
				for (field in Reflect.fields(spriteBase))
					if (Reflect.field(spr, field) == null)
						Reflect.setField(spr, field, Reflect.field(spriteBase, field));
		}

		var pathBase:OverworldPathFile = createPath('', '');
		var pathFields:Array<String> = Reflect.fields(pathBase);
		for (pth in file.paths)
		{
			for (field in pathFields)
			{
				if (Reflect.field(pth, field) != null) continue;
				var value:Dynamic = Reflect.field(pathBase, field);
				Reflect.setField(pth, field, isArray(value) ? [] : value);
			}
			if (!isArray(pth.points)) pth.points = [];
		}

		if (file.gridSize < 1) file.gridSize = 16;
		if (file.zoom <= 0) file.zoom = 3;
		if (file.walkSpeed <= 0) file.walkSpeed = 48;
	}

	static inline function isArray(value:Dynamic):Bool
		return value != null && Std.isOfType(value, Array);

	public static function findNode(file:OverworldFile, id:String):OverworldNodeFile
	{
		if (file == null || id == null) return null;
		for (node in file.nodes)
			if (node.id == id) return node;
		return null;
	}

	public static function uniqueNodeId(file:OverworldFile, ?prefix:String = 'node'):String
	{
		var i:Int = 0;
		while (findNode(file, '$prefix$i') != null) i++;
		return '$prefix$i';
	}

	// ------------------------------------------------------------------ partidas de antes del cambio de numeros

	/**
	 * El 13/12/2026 el usuario dio a cada mundo su numero definitivo, y los archivos, niveles y tiendas lo llevan en el
	 * nombre. Una partida de antes tiene los viejos: aqui esta cada uno con el suyo de ahora (los que faltan no cambian).
	 */
	static final RENAMED_WORLDS:Map<String, String> = [
		'world4' => 'world6', 'world5' => 'world7', 'world6' => 'world12', 'world7' => 'world11', 'world8' => 'world4',
		'world9' => 'world5', 'world10' => 'world14', 'worlda' => 'world10', 'worldb' => 'world13', 'worldc' => 'world9',
		'worldd' => 'world8', 'worldx' => 'world1x', 'worldm1' => 'world2x'
	];
	/** El principio de los ids de los niveles de cada uno de esos mundos (`w4-3` de world4 es ahora `w6-3` de world6). */
	static final RENAMED_LEVELS:Map<String, Array<String>> = [
		'world4' => ['w4-', 'w6-'], 'world5' => ['w5-', 'w7-'], 'world6' => ['w6-', 'w12-'], 'world7' => ['w7-', 'w11-'],
		'world8' => ['w8-', 'w4-'], 'world9' => ['w9-', 'w5-'], 'world10' => ['w10-', 'w14-'], 'worlda' => ['wa-', 'w10-'],
		'worldb' => ['wb-', 'w13-'], 'worldc' => ['wc-', 'w9-'], 'worldd' => ['wd-', 'w8-'], 'worldx' => ['wx-', 'x1-'],
		'worldm1' => ['m1-', 'x2-']
	];
	static final RENAMED_SHOPS:Map<String, String> = ['gaster_w4' => 'gaster_w6', 'gaster_w8' => 'gaster_w4', 'gaster_w9' => 'gaster_w5', 'gaster_wd' => 'gaster_w8'];
	/** Las tuberias del mundo principal llevan el numero de su mundo. */
	static final RENAMED_PIPES:Map<String, String> = [
		'4' => '6', '5' => '7', '6' => '12', '7' => '11', '8' => '4', '9' => '5', '10' => '14', 'a' => '10', 'b' => '13', 'c' => '9', 'd' => '8'
	];
	/** Lo que se apunta en la partida (`overworldNumbering`) para no volver a convertirla. */
	static inline final NUMBERING:Int = 2;

	static inline function renamedWorld(world:String):String
		return RENAMED_WORLDS.exists(world) ? RENAMED_WORLDS.get(world) : world;

	/** El id de ahora de un nodo de antes. `world`: su mundo, con el nombre viejo. */
	static function renamedNode(world:String, id:String):String
	{
		var prefix:Array<String> = RENAMED_LEVELS.get(world);
		if (prefix != null && id.startsWith(prefix[0])) return prefix[1] + id.substr(prefix[0].length);
		if (world == 'world10' && id.startsWith('castillo-10')) return 'castillo-14' + id.substr('castillo-10'.length);
		if (world == 'world0' && id.startsWith('tuberia-'))
		{
			var number:String = id.substr('tuberia-'.length);
			if (RENAMED_PIPES.exists(number)) return 'tuberia-' + RENAMED_PIPES.get(number);
		}
		return id;
	}

	/** "mundo::nodo" (con su #secret o #key) con los nombres de ahora. */
	static function renamedKey(key:String):String
	{
		var at:Int = key.indexOf('::');
		if (at < 0) return key;
		var world:String = key.substr(0, at);
		return renamedWorld(world) + '::' + renamedNode(world, key.substr(at + 2));
	}

	/**
	 * Pasa una partida (`FlxG.save.data` o una copia) a los numeros de ahora, una sola vez: niveles superados, mundos visitados,
	 * EXP ya dada, sitio de BF y tiendas visitadas. Todo se renombra a la vez (W8 es W4 y W4 es W6: de uno en uno se
	 * pisarian). Devuelve si habia algo que cambiar.
	 */
	public static function updateNumbering(data:Dynamic):Bool
	{
		if (data == null) return false;
		var done:Null<Int> = data.overworldNumbering;
		if (done != null && done >= NUMBERING) return false;
		data.overworldNumbering = NUMBERING;
		var changed:Bool = false;

		var progress:Dynamic = data.overworldProgress;
		if (progress != null && Std.isOfType(progress, haxe.ds.StringMap))
		{
			var old:Map<String, Bool> = progress;
			var renamed:Map<String, Bool> = new Map<String, Bool>();
			for (key => value in old)
			{
				renamed.set(renamedKey(key), value);
				if (renamedKey(key) != key) changed = true;
			}
			data.overworldProgress = renamed;
		}

		for (field in ['overworldVisited', 'overworldXPGiven'])
		{
			var list:Dynamic = Reflect.field(data, field);
			if (list == null || !Std.isOfType(list, Array)) continue;
			var old:Array<String> = list;
			var renamed:Array<String> = [];
			for (entry in old)
			{
				var now:String = field == 'overworldVisited' ? renamedWorld(entry) : renamedKey(entry);
				if (now != entry) changed = true;
				if (!renamed.contains(now)) renamed.push(now);
			}
			Reflect.setField(data, field, renamed);
		}

		var pos:Dynamic = data.overworldPosition;
		if (pos != null && pos.world != null)
		{
			var stack:Array<Dynamic> = pos.stack;
			if (pos.node != null) pos.node = renamedNode(pos.world, pos.node);
			if (renamedWorld(pos.world) != pos.world) changed = true;
			pos.world = renamedWorld(pos.world);
			if (stack != null)
				for (entry in stack)
				{
					var pair:Array<String> = entry;
					if (pair == null || pair.length < 2) continue;
					pair[1] = renamedNode(pair[0], pair[1]);
					pair[0] = renamedWorld(pair[0]);
				}
		}

		var shops:Dynamic = data.gasterShops;
		if (shops != null)
		{
			var renamed:Dynamic = {};
			for (shop in Reflect.fields(shops))
			{
				if (RENAMED_SHOPS.exists(shop)) changed = true;
				Reflect.setField(renamed, RENAMED_SHOPS.exists(shop) ? RENAMED_SHOPS.get(shop) : shop, Reflect.field(shops, shop));
			}
			data.gasterShops = renamed;
		}
		return changed;
	}

	// ------------------------------------------------------------------ progreso

	public static function getProgress():Map<String, Bool>
	{
		// una partida rota (otro tipo guardado ahi) haria crashear el juego en el primer .exists()
		var data:Dynamic = FlxG.save.data.overworldProgress;
		if (data == null || !Std.isOfType(data, haxe.ds.StringMap))
			FlxG.save.data.overworldProgress = new Map<String, Bool>();
		return FlxG.save.data.overworldProgress;
	}

	/** Borra el progreso de un ID que se reutiliza (un nodo nuevo no hereda el de uno borrado). */
	public static function clearStaleProgress(world:String, id:String)
	{
		if (isCompleted(world, id)) setCompleted(world, id, false);
		if (isSecretCompleted(world, id)) setCompleted(world, id + SECRET, false);
		if (isCompleted(world, id + KEYED)) setCompleted(world, id + KEYED, false);
		if (isCompleted(world, id + SKIPPED)) setCompleted(world, id + SKIPPED, false);
		if (isCompleted(world, id + STARS_OPEN)) setCompleted(world, id + STARS_OPEN, false);
		if (isCompleted(world, id + OPENED)) setCompleted(world, id + OPENED, false);
		// todas las estrellas del nodo, con y sin id de mision (las claves "id#star-tipo" y "id#star-tipo#n")
		var progress:Map<String, Bool> = getProgress();
		for (key in [for (k in progress.keys()) k])
			if (key.startsWith('$world::$id$STAR')) progress.remove(key);
	}

	/**
	 * Sufijo de un nivel saltado con el Skip Ticket (20/12/2026): "mundo::nodo#skip". Abre su camino normal (lo que abre al
	 * superarlo) pero sigue sin superar: ni EXP, ni estrellas, ni cuenta para "N superados" ni abre su salida secreta.
	 */
	public static inline final SKIPPED:String = '#skip';

	public static inline function isSkipped(world:String, id:String):Bool
		return id != null && isCompleted(world, id + SKIPPED);

	/** Un castillo (su dibujo lo es): el Skip Ticket no vale en ellos. */
	public static inline function isCastle(node:OverworldNodeFile):Bool
		return node != null && node.image != null && node.image.indexOf('castle') > -1;

	/** Si un nodo abre ya lo suyo (sus `unlocks` y sus caminos normales): superado o saltado. `ignore` "id#skip": como antes de saltarlo. */
	static function opensNormal(world:String, node:OverworldNodeFile, ?ignore:Array<String>):Bool
		return raymondStar(node) != null ? hasStar(world, node, raymondStar(node)) : isNodeCompleted(world, node) || (isSkipped(world, node.id) && (ignore == null || !ignore.contains(node.id + SKIPPED)));

	/**
	 * Sufijo de la clave de progreso de un nodo con llave ya abierto ("mundo::nodo#key"). Lo apunta el mapa
	 * (OverworldState.syncKeyNodes) la primera vez que se vuelve a el con la llave, para animarlo una sola vez.
	 */
	public static inline final KEYED:String = '#key';

	/**
	 * Un nodo con llave que no es una puerta (p. ej. la tienda de Gaster del mundo 1): cerrado, y con sus
	 * caminos ocultos, hasta tener la llave; da igual lo que diga "Desbloqueado al empezar" o quien lo desbloquee.
	 */
	public static inline function isKeyed(node:OverworldNodeFile):Bool
		return node != null && node.type != 'door' && node.key != null && node.key.length > 0;

	/** Sufijo de la clave de progreso de la salida secreta de un nivel ("mundo::nodo#secret"). */
	public static inline final SECRET:String = '#secret';

	public static inline function isSecretCompleted(world:String, id:String):Bool
		return id != null && isCompleted(world, id + SECRET);

	/** Un nivel con salida secreta: abre algo con ella (un nodo o un camino). */
	public static function hasSecret(file:OverworldFile, node:OverworldNodeFile):Bool
	{
		if (node == null || node.type != 'level') return false;
		if (node.secretUnlocks != null && node.secretUnlocks.length > 0) return true;
		return Lambda.exists(file.paths, p -> p.secret && p.unlockedBy == node.id || p.secretFrom == node.id);
	}

	/**
	 * Lo que abre su salida secreta ya esta abierto sin ella: se ha abierto desde la otra orilla (el rio de W3 a W6, 25/12/2026). Lo dicen el menu previo, la
	 * lista de niveles y el mapa; sus estrellas siguen contando para el star power.
	 */
	public static function secretOpenAlready(world:String, node:OverworldNodeFile):Bool
	{
		if (node == null || node.secretUnlocks == null || node.secretUnlocks.length < 1 || isSecretCompleted(world, node.id)) return false;
		var file:OverworldFile = loadCached(world);
		return Lambda.foreach(node.secretUnlocks, function(id:String)
		{
			var to:OverworldNodeFile = findNode(file, id);
			return to != null && isUnlocked(world, file, to);
		});
	}

	// ------------------------------------------------------------------ estrellas (19/12/2026, peticion del usuario)
	/** Sufijo de la clave de progreso de cada estrella que no es la primera ("mundo::nodo#star-remix"). */
	public static inline final STAR:String = '#star-';
	public static final MISSION_TYPES:Array<String> = ['remix', 'accuracy', 'misses', 'key', 'dodge', 'space', 'fc', 'hearts', 'sloppy', 'nogear', 'health', 'nohit', 'danmaku',
		'combo', 'bad', 'steady', 'gauge', 'own', 'secret', 'with', 'holds', 'ghost', 'revive', 'raymond', 'platform'];

	/** Si una mision lleva id (dos del mismo tipo en un nodo). */
	public static inline function hasId(star:OverworldMission):Bool
		return star.id != null && Std.string(star.id).length > 0;

	/** El nombre de una mision para guardarla y buscarla: su tipo, y con id, "tipo#id". */
	public static function starName(star:OverworldMission):String
		return star.type + (hasId(star) ? '#' + Std.string(star.id) : '');

	/** La clave de progreso de una estrella dentro de su mundo: el nodo (la primera) o "nodo#star-tipo" / "nodo#star-tipo#id". */
	public static function starKey(node:OverworldNodeFile, star:OverworldMission):String
		return star.type == 'normal' ? node.id : node.id + STAR + starName(star);
	/** La primera estrella de todos los niveles: superar su cancion normal (es `isCompleted`). */
	static final NORMAL_STAR:OverworldMission = {type: 'normal'};

	/**
	 * Las estrellas de un nivel, en orden: la de superarlo y las de sus `missions`. Lo que no lleva cancion no tiene, menos
	 * los interruptores: pulsarlo es su estrella (20/12/2026, cuenta para el star power).
	 */
	public static function stars(node:OverworldNodeFile):Array<OverworldMission>
	{
		if (node == null || node.type != 'level') return [];
		if (switchCard(node) != null) return [NORMAL_STAR];
		if (node.song == null || node.song.length < 1) return [];
		if (node.missions == null) return node.song == DEFAULT_SONG ? [] : [NORMAL_STAR]; // con el tutorial de relleno (los del Star Road, hasta que tengan cancion) no hay estrella
		// «Beat the danmaku» (22/12/2026) y «Beat the platform level» (27/12/2026) van en la primera fila, encima de la cancion. Es solo el orden en que
		// se ven: los caminos y todo lo que depende de «superar el nivel» miran la clave del nodo (`isCompleted(world, node.id)`), no esta lista.
		var before:Array<OverworldMission> = node.missions.filter(isGate);
		return before.concat([NORMAL_STAR]).concat(node.missions.filter(m -> !isGate(m)));
	}

	/** Las canciones que se tocan al jugar un nivel, en orden: la suya y, si la lleva, la que va detras (`nextSong`). */
	public static function songsOf(node:OverworldNodeFile):Array<String>
		return node.nextSong == null || node.nextSong.length < 1 ? [node.song] : [node.song, node.nextSong];

	/** Las estrellas que se ganan antes de la cancion: el danmaku o el nivel de plataformas de un castillo. */
	static inline function isGate(star:OverworldMission):Bool
		return star.type == 'danmaku' || star.type == 'platform';

	/** Pasar el nivel de plataformas de un castillo desde el mapa (`PlatformState.enterDoor`): apunta su estrella y devuelve su nombre si es nueva. */
	public static function takePlatformStar(world:String, node:OverworldNodeFile):String
	{
		var star:OverworldMission = node == null || node.type != 'level' || node.missions == null ? null : Lambda.find(node.missions, m -> m.type == 'platform');
		if (star == null || hasStar(world, node, star)) return null;
		setCompleted(world, starKey(node, star), true, false);
		if (allStars(world, node)) setCompleted(world, node.id + SECRET, true, false);
		FlxG.save.flush();
		return starName(star);
	}

	/**
	 * Al abrir la partida (Main), lo que cambio el 27/12/2026: el nivel de plataformas ya pasado (o su castillo, ganado antes de que lo hubiera) da la estrella
	 * nueva, y la de Cat Patella «ni fallos ni golpes» vale por la de ahora, «ni un fallo». No hace falta marca: si ya la tiene, no hace nada.
	 */
	public static function migrateStars()
	{
		for (world => node in ['world1x' => 'x1-4', 'world2x' => 'castillo', 'world3x' => 'castillo', 'worldl' => 'castillo'])
			if (isCompleted(world, node) || backend.platform.PlatformLevels.passed(world, node)) takePlatformStar(world, findNode(loadCached(world), node));
		var old:String = 'w3-3' + STAR + 'nohit';
		if (!isCompleted('world3', old)) return;
		setCompleted('world3', old, false, false);
		setCompleted('world3', 'w3-3' + STAR + 'fc');
	}

	/**
	 * Al abrir la partida (Main), lo que cambio el 29/12/2026. Una vez: Hellbent y Fate - Gotta Go cambian de mundo, y lo ganado va con la cancion; y Choma ocupa
	 * el sitio de Crossed Out, que hay que ganar de nuevo. Los caminos que ya estuvieran abiertos no se cierran: el nodo queda como saltado, y su salida
	 * secreta, sacada. Siempre: un nivel con todas sus estrellas tiene su salida secreta (la partida de antes de que la tuviera).
	 */
	public static function migrateSwaps()
	{
		var data:Dynamic = FlxG.save.data;
		if (data == null) return;
		if (Reflect.field(data, 'songsMoved') != true)
		{
			var fate:Array<String> = takeOut('worlds', 'ws-5');
			var hellbent:Array<String> = takeOut('world13', 'castillo-isla');
			putIn('worlds', 'ws-5', hellbent, fate);
			putIn('world13', 'castillo-isla', fate, hellbent);
			putIn('world2x', 'x2-3', [], takeOut('world2x', 'x2-3'));
			Reflect.setField(data, 'songsMoved', true);
		}
		if (Reflect.field(data, 'pathsForward') != true)
		{
			keepOpen();
			// Choma y Scarlet se cambian el sitio (30/12/2026): lo ganado va con la cancion, y la piedra, con Choma
			var choma:Array<String> = takeOut('world2x', 'x2-3');
			var scarlet:Array<String> = takeOut('world2x', 'x2-4');
			putIn('world2x', 'x2-3', scarlet, choma);
			putIn('world2x', 'x2-4', choma, scarlet);
			var given:Dynamic = data.itemsGiven;
			if (given != null && Std.isOfType(given, Array))
				data.itemsGiven = [for (node in (given : Array<String>)) node == 'world2x::x2-3' ? 'world2x::x2-4' : node];
			// World Is Mine sale del mapa y se abre con un codigo: quien ya la hubiera ganado en su nodo la conserva en Freeplay
			if (isCompleted('world1', 'w1-6')) states.CodesState.unlockCodeSong('world-is-mine');
			Reflect.setField(data, 'pathsForward', true);
		}
		if (Reflect.field(data, 'itemsMoved') != true) // 30/12/2026: la Diplopia y el Plan C cambian de nodo; quien ya los tuviera no los gana otra vez
		{
			var given:Dynamic = data.itemsGiven;
			if (given != null && Std.isOfType(given, Array))
				data.itemsGiven = [for (node in (given : Array<String>)) node == 'world5::w5-2' ? 'world5::w5-6' : node == 'world13::w13-7' ? 'world13::castillo' : node];
			Reflect.setField(data, 'itemsMoved', true);
		}
		for (world in listWorlds())
		{
			var file:OverworldFile = loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
				if (hasSecret(file, node) && node.missions != null && node.missions.length > 0 && !isSecretCompleted(world, node.id) && allStars(world, node))
					setCompleted(world, node.id + SECRET, true, false);
		}
		FlxG.save.flush();
	}

	/** Sufijo de lo que ya estaba abierto cuando cambio quien lo abre (30/12/2026): "mundo::nodo#open" y, en un camino, "mundo::a>b#open". */
	public static inline final OPENED:String = '#open';

	/**
	 * Los caminos que hasta el 30/12/2026 abria cualquiera de sus dos puntas: mundo, la punta de atras y la de delante. Desde entonces, ganar una cancion
	 * abre solo el camino hacia delante (regla del usuario). Con un cuarto valor, ganar la de delante tambien abria el nodo de atras.
	 */
	static final BOTH_WAYS:Array<Array<String>> = [
		['world3', 'w3-1', 'w3-2'], ['world3', 'w3-2', 'w3-3', 'nodo'],
		['world6', 'w6-1', 'w6-2'], ['world6', 'w6-2', 'w6-3', 'nodo'], ['world6', 'w6-3', 'w6-5', 'nodo'],
		['world7', 'w7-1', 'w7-2'], ['world7', 'w7-2', 'w7-3', 'nodo'], ['world7', 'w7-3', 'w7-4', 'nodo'],
		['world8', 'w8-1', 'w8-2'], ['world8', 'w8-2', 'w8-3', 'nodo'],
		['world11', 'w11-1', 'w11-2'], ['world11', 'w11-2', 'w11-3', 'nodo'],
		['world1x', 'x1-1', 'x1-3'], ['world1x', 'x1-3', 'x1-4', 'nodo']
	];

	/** Lo que ya se habia abierto hacia atras se queda abierto. */
	static function keepOpen()
	{
		for (way in BOTH_WAYS)
		{
			var file:OverworldFile = loadCached(way[0]);
			var ahead:OverworldNodeFile = file == null ? null : findNode(file, way[2]);
			if (ahead == null || !opensNormal(way[0], ahead)) continue;
			setCompleted(way[0], way[1] + '>' + way[2] + OPENED, true, false);
			if (way.length > 3) setCompleted(way[0], way[1] + OPENED, true, false);
		}
	}

	/** Quita del progreso lo que haya de ese nodo y lo devuelve: '' (superado), '#secret', '#star-...'. */
	static function takeOut(world:String, id:String):Array<String>
	{
		var progress:Map<String, Bool> = getProgress();
		var root:String = '$world::$id';
		var out:Array<String> = [for (key => value in progress) if (value && (key == root || key.startsWith('$root#'))) key.substr(root.length)];
		for (end in out) progress.remove(root + end);
		return out;
	}

	/** Le pone lo de la cancion que llega (`mine`) sin cerrar los caminos que abrio la que se va (`before`). */
	static function putIn(world:String, id:String, mine:Array<String>, before:Array<String>)
	{
		var progress:Map<String, Bool> = getProgress();
		for (end in mine) if (end != SECRET) progress.set('$world::$id$end', true);
		if (before.contains(SECRET)) progress.set('$world::$id$SECRET', true);
		if (!mine.contains('') && (before.contains('') || before.contains(SKIPPED))) progress.set('$world::$id$SKIPPED', true);
	}

	/** La mision «Beat the danmaku» del nodo (solo la de un castillo con `danmaku`), o null. */
	public static function danmakuStar(node:OverworldNodeFile):OverworldMission
	{
		if (node == null || node.type != 'level' || node.danmaku == null || node.danmaku.length < 1 || node.missions == null) return null;
		return Lambda.find(node.missions, m -> m.type == 'danmaku');
	}

	/** La mision «Survive Raymond» del nodo (Broken Reality), o null. Mientras falte, superar la cancion no abre su camino. */
	public static function raymondStar(node:OverworldNodeFile):OverworldMission
	{
		if (node == null || node.type != 'level' || node.missions == null) return null;
		return Lambda.find(node.missions, m -> m.type == 'raymond');
	}

	/** Sobrevivir a Raymond: apunta la estrella y devuelve su nombre si es nueva. */
	public static function takeRaymondStar(world:String, node:OverworldNodeFile):String
	{
		var star:OverworldMission = raymondStar(node);
		if (star == null || hasStar(world, node, star)) return null;
		setCompleted(world, starKey(node, star), true, false);
		if (allStars(world, node)) setCompleted(world, node.id + SECRET, true, false);
		FlxG.save.flush();
		return starName(star);
	}

	/**
	 * Vencer el danmaku de un castillo desde el mapa (`DanmakuState.win`, `fromMap`): apunta su estrella y devuelve su nombre
	 * (`starName`) si es nueva, o null (no tiene esa mision o ya la tenia). Desde EXTRAS no se llama.
	 */
	public static function takeDanmakuStar(world:String, node:OverworldNodeFile):String
	{
		var star:OverworldMission = danmakuStar(node);
		if (star == null || hasStar(world, node, star)) return null;
		setCompleted(world, starKey(node, star), true, false);
		FlxG.save.flush();
		return starName(star);
	}

	/**
	 * Migracion de una sola vez (22/12/2026): una partida que ya ganó el danmaku de un castillo desde el mapa (`danmakuDone`)
	 * recibe la estrella de «Beat the danmaku» de ese castillo. La marca `danmakuStarsMigrated` evita repetir el recorrido de
	 * los mundos. Devuelve cuántas estrellas dio. Se llama al abrir la partida (Main).
	 */
	public static function migrateDanmakuStars():Int
	{
		var data:Dynamic = FlxG.save.data;
		if (data == null || Reflect.field(data, 'danmakuStarsMigrated') == true) return 0;
		var given:Int = 0;
		var done:Dynamic = Reflect.field(data, 'danmakuDone');
		if (Std.isOfType(done, Array) && (cast done : Array<String>).length > 0)
			for (world in listWorlds())
			{
				var file:OverworldFile = loadCached(world);
				if (file == null) continue;
				for (node in file.nodes)
					if (danmakuStar(node) != null && DanmakuData.isDone(node.danmaku) && takeDanmakuStar(world, node) != null) given++;
			}
		Reflect.setField(data, 'danmakuStarsMigrated', true);
		FlxG.save.flush();
		return given;
	}

	/**
	 * Como se escriben en el editor: la palabra de cada mision (`esquivar` va sola). Con `remix` va su cancion y con `objeto` o
	 * `nota`, lo que dan todas.
	 */
	static final STAR_WORDS:Map<String, String> = [
		'remix' => 'remix',
		'accuracy' => 'precision',
		'misses' => 'fallos',
		'key' => 'llave',
		'dodge' => 'esquivar',
		'space' => 'espacio',
		'fc' => 'combo',
		'hearts' => 'corazones',
		'sloppy' => 'sucias',
		'nogear' => 'sinobjetos',
		'health' => 'vida',
		'nohit' => 'sinhits',
		'danmaku' => 'danmaku',
		'combo' => 'racha',
		'bad' => 'malas',
		'steady' => 'firme',
		'gauge' => 'medidor',
		'own' => 'marca',
		'secret' => 'secreto',
		'with' => 'llevando',
		'holds' => 'largas',
		'ghost' => 'aire',
		'revive' => 'salvado',
		'raymond' => 'raymond',
		'platform' => 'plataformas'
	];

	/** Las estrellas de un nodo en una linea, para el editor: "remix vanilla-milk, precision 80, fallos 30, objeto sunky_cereal". */
	public static function starsText(node:OverworldNodeFile):String
	{
		var parts:Array<String> = [];
		if (node.missions != null)
			for (star in node.missions)
				parts.push(STAR_WORDS.get(star.type) + (hasId(star) ? '#' + star.id : '') + switch (star.type)
				{
					case 'remix': ' ' + (node.remix != null ? node.remix : '');
					case 'key' | 'with': ' ' + (star.key != null ? star.key : '');
					case 'dodge' | 'space': dodgeLimit(star) > 0 ? ' ' + dodgeLimit(star) : '';
					case 'fc' | 'nogear' | 'nohit' | 'danmaku' | 'secret' | 'revive' | 'raymond' | 'platform': '';
					default: ' ' + star.value;
				});
		if (node.item != null && node.item.length > 0) parts.push('objeto ' + node.item);
		if (node.note != null && node.note.length > 0) parts.push('nota ' + node.note);
		return parts.join(', ');
	}

	/** Al reves que `starsText`: cambia `missions`, `remix`, `item` y `note`. Devuelve lo que no ha entendido. */
	public static function setStarsText(node:OverworldNodeFile, text:String):Array<String>
	{
		var wrong:Array<String> = [];
		var missions:Array<OverworldMission> = [];
		// el texto propio de una mision no se escribe en esta linea: se conserva en la que sigue siendo la misma
		var texts:Map<String, String> = [];
		if (node.missions != null) for (star in node.missions) if (star.text != null) texts.set(starName(star), star.text);
		// un remix sin su estrella (los mundos sin disenar) no sale en esta linea: se conserva
		var plainRemix:String = Lambda.exists(node.missions != null ? node.missions : [], m -> m.type == 'remix') ? null : node.remix;
		for (field in ['missions', 'remix', 'item', 'note']) Reflect.deleteField(node, field);
		for (raw in text.split(','))
		{
			var part:String = raw.trim();
			if (part.length < 1) continue;
			var space:Int = part.indexOf(' ');
			var first:String = space < 0 ? part : part.substr(0, space);
			var value:String = space < 0 ? '' : part.substr(space + 1).trim();
			// "precision#2 85": la palabra puede llevar el id de la mision (dos del mismo tipo en un nodo)
			var hash:Int = first.indexOf('#');
			var word:String = hash < 0 ? first : first.substr(0, hash);
			var id:String = hash < 0 ? '' : first.substr(hash + 1);
			var type:String = Lambda.find(MISSION_TYPES, t -> STAR_WORDS.get(t) == word);
			var make:Dynamic->OverworldMission = function(fields:Dynamic):OverworldMission
			{
				if (id.length > 0) Reflect.setField(fields, 'id', id);
				return fields;
			};
			var same:OverworldMission->Bool = m -> m.type == type && (m.id == null ? '' : m.id) == id;
			if (word == 'objeto' && value.length > 0) node.item = value;
			else if (word == 'nota' && value.length > 0) node.note = states.CodesState.normalize(value);
			else if ((type == 'dodge' || type == 'space') && !Lambda.exists(missions, same) && (value.length < 1 || !Math.isNaN(Std.parseFloat(value))))
				missions.push(make(value.length < 1 ? {type: type} : {type: type, value: Std.parseFloat(value)}));
			else if ((type == 'fc' || type == 'nogear' || type == 'nohit' || type == 'danmaku' || type == 'secret' || type == 'revive' || type == 'raymond' || type == 'platform') && !Lambda.exists(missions, same) && value.length < 1)
				missions.push(make({type: type}));
			else if (type == null || value.length < 1 || Lambda.exists(missions, same)) wrong.push(part);
			else if (type == 'remix')
			{
				node.remix = value;
				missions.push(make({type: type}));
			}
			else if (type == 'key' || type == 'with') missions.push(make({type: type, key: value}));
			else if (Math.isNaN(Std.parseFloat(value))) wrong.push(part);
			else missions.push(make({type: type, value: Std.parseFloat(value)}));
		}
		for (star in missions) if (texts.exists(starName(star))) star.text = texts.get(starName(star));
		if (missions.length > 0) node.missions = missions;
		if (node.remix == null && plainRemix != null) node.remix = plainRemix;
		return wrong;
	}

	// ------------------------------------------------------------------ star power (20/12/2026, peticion del usuario)
	/**
	 * El star power: todas las estrellas sacadas en todos los mundos (un interruptor pulsado es una), mas las Star Shards
	 * compradas. Sale de la partida, asi que una ya empezada tiene las suyas, y baja si se borran las de un mundo con R.
	 */
	public static function starPower():Int
	{
		var total:Int = starShards();
		for (key in getProgress().keys())
		{
			var at:Int = key.indexOf('::');
			if (at < 0) continue;
			var world:String = key.substr(0, at);
			var id:String = key.substr(at + 2);
			var star:Int = id.indexOf(STAR);
			var which:String = star > -1 ? id.substr(star + STAR.length) : null;
			if (star > -1) id = id.substr(0, star);
			else if (id.indexOf('#') > -1) continue; // salida secreta, llave...
			var node:OverworldNodeFile = findNode(loadCached(world), id);
			if (node == null) continue;
			// una mision que ya no esta en el nodo no cuenta (27/12/2026: se quitaron tres de llevar una carta)
			if (which != null ? node.missions != null && Lambda.exists(node.missions, m -> starName(m) == which) : stars(node).length > 0) total++;
		}
		return total;
	}

	/** Las estrellas de un mundo: [las que se tienen, las que hay]. */
	public static function worldStars(world:String, file:OverworldFile):Array<Int>
	{
		var have:Int = 0, all:Int = 0;
		if (file != null)
			for (node in file.nodes)
				for (star in stars(node))
				{
					all++;
					if (hasStar(world, node, star)) have++;
				}
		return [have, all];
	}

	/** Las Star Shards de Gaster: no ocupan sitio, cada una suma 1 de star power. */
	public static function starShards():Int
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'starShards');
		return saved == null ? 0 : Std.int(saved);
	}

	public static function addStarShard()
	{
		Reflect.setField(FlxG.save.data, 'starShards', starShards() + 1);
		FlxG.save.flush();
	}

	/** Los golpes que permite la estrella 'dodge' (0 si no dice); tambien los fallos de ESPACIO de la 'space'. */
	public static function dodgeLimit(star:OverworldMission):Int
	{
		var value:Dynamic = Reflect.field(star, 'value');
		return value == null ? 0 : Std.int(value);
	}

	public static function hasStar(world:String, node:OverworldNodeFile, star:OverworldMission):Bool
		return isCompleted(world, starKey(node, star));

	public static function allStars(world:String, node:OverworldNodeFile):Bool
	{
		var list:Array<OverworldMission> = stars(node);
		return list.length > 0 && !Lambda.exists(list, star -> !hasStar(world, node, star));
	}

	/** El objeto que un nivel tiene ganado y aun no ha dado (el inventario estaba lleno), o null. */
	public static function waitingItem(world:String, node:OverworldNodeFile):String
	{
		if (node == null || node.item == null || node.item.length < 1 || Items.info(node.item) == null) return null;
		return allStars(world, node) && !Items.nodeGave(world, node.id) ? node.item : null;
	}

	/** El KEY ITEM que ese nodo aun tiene que dar: con todas sus estrellas y sin tenerlo ya (se da una vez por partida). */
	public static function waitingKeyItem(world:String, node:OverworldNodeFile):String
	{
		if (node == null || node.keyItem == null || Items.keyInfo(node.keyItem) == null) return null;
		return allStars(world, node) && !Items.hasKey(node.keyItem) ? node.keyItem : null;
	}

	/** Si un nivel tiene ganada su nota y aun no la ha dado. Basta con superar la cancion (25/12/2026, el usuario; antes pedia todas las estrellas). */
	public static function waitingNote(world:String, node:OverworldNodeFile):Bool
		return node != null && node.note != null && node.note.length > 0 && isCompleted(world, node.id) && !states.CodesState.notes().contains(node.note);

	/**
	 * Las estrellas que se sacan al superar un nivel, sin contar las que ya se tenian: se apuntan y se devuelven (los `type`).
	 * `remix`: se ha jugado esa version. La normal y el remix dan cada una su estrella; las misiones (precision, fallos, llave, golpes,
	 * ESPACIO) valen jugando cualquiera de las dos (21/12/2026, el usuario; antes solo la normal). `hits`: los
	 * ataques que le han dado (-1 si la cancion no tiene). `space`: las notas de ESPACIO falladas (-1 si no tiene).
	 * `stats` (21/12/2026): el resto de la partida, para fc, hearts, sloppy, nogear y health (sin ello, esas no se sacan). Devuelve
	 * el nombre de cada estrella nueva (`starName`: el tipo, o "tipo#id").
	 */
	public static function takeStars(world:String, node:OverworldNodeFile, remix:Bool, misses:Int, accuracy:Float, hits:Int = -1, space:Int = -1, ?stats:SongStats):Array<String>
	{
		var taken:Array<String> = [];
		for (star in stars(node))
		{
			if (hasStar(world, node, star)) continue;
			var done:Bool = switch (star.type)
			{
				case 'normal': !remix;
				case 'remix': remix;
				case 'accuracy': accuracy * 100 > star.value;
				case 'misses': misses >= 0 && misses < star.value;
				case 'key': hasKey(star.key); // PlayState las da justo antes
				case 'dodge': hits >= 0 && hits <= dodgeLimit(star);
				case 'space': space >= 0 && space <= dodgeLimit(star);
				case 'fc': misses == 0; // combo completo: ni un fallo (los bad y shit no lo rompen, como en FNF)
				case 'hearts': stats != null && stats.hearts >= 0 && stats.hearts <= star.value + 0.001;
				case 'sloppy': stats != null && stats.sloppy >= 0 && stats.sloppy <= star.value;
				case 'nogear': stats != null && !stats.gearUsed && misses >= 0;
				case 'health': stats != null && stats.health * 100 > star.value;
				case 'nohit': misses == 0 && hits <= 0; // ni un fallo ni un golpe del alma (hits -1: la cancion no tiene)
				case 'combo': stats != null && stats.combo >= star.value;
				case 'bad': stats != null && stats.bad <= star.value;
				case 'steady': stats != null && stats.lowest * 100 + 0.001 >= star.value;
				case 'gauge': stats != null && stats.gauge >= 0 && stats.gauge <= star.value + 0.001;
				case 'own': stats != null && stats.own >= 0 && stats.own + 0.001 >= star.value;
				case 'secret': stats != null && stats.secret;
				case 'with': stats != null && stats.gear.contains(star.key);
				case 'holds': stats != null && stats.holds <= star.value;
				case 'ghost': stats != null && stats.ghost <= star.value;
				case 'revive': stats != null && stats.revived;
				case 'raymond': false; // se da al sobrevivir (`takeRaymondStar`)
				case 'danmaku' | 'platform': false; // se ganan antes de la cancion (`takeDanmakuStar` y `takePlatformStar`)
				default: false;
			};
			if (TestKeys.plainWin) done = star.type == 'normal' ? !remix : star.type == 'remix' && remix; // las teclas de prueba, provisionales
			else if (TestKeys.fullWin)
			{
				done = true;
				if (star.type == 'key') giveKey(star.key);
			}
			if (!done) continue;
			setCompleted(world, starKey(node, star), true, false);
			taken.push(starName(star));
		}
		if (taken.length > 0) FlxG.save.flush();
		return taken;
	}

	/** Si el resultado de una cancion saca la salida secreta del nivel: sin fallos, o con la precision minima. */
	/**
	 * Si la partida saca la salida secreta del nivel. Con el modo 'song' la decide la propia cancion
	 * (`songSecret`: p. ej. chaos, al reunir las 7 esmeraldas).
	 */
	public static function secretAchieved(node:OverworldNodeFile, misses:Int, accuracy:Float, ?songSecret:Bool = false):Bool
	{
		if (node == null) return false;
		if (node.secretMode == 'song') return songSecret;
		if (node.secretMode == 'accuracy') return accuracy * 100 + 0.0001 >= node.secretAccuracy;
		return misses <= node.secretMisses;
	}

	public static function isCompleted(world:String, id:String):Bool
	{
		if (world == null || id == null) return false;
		if (testCompleted.contains('$world::$id')) return true;
		return getProgress().exists('$world::$id');
	}

	public static function setCompleted(world:String, id:String, ?value:Bool = true, ?flush:Bool = true)
	{
		if (world == null || id == null) return;

		var progress:Map<String, Bool> = getProgress();
		if (value) progress.set('$world::$id', true);
		else progress.remove('$world::$id');

		FlxG.save.data.overworldProgress = progress;
		if (flush) FlxG.save.flush();
	}

	/** Las escenas de entrada (docs/PLAN_W4_EN_ADELANTE.md, 12): true solo la primera vez que se pregunta por esa cancion, y lo apunta. */
	public static function firstScene(song:String):Bool
	{
		var seen:Array<String> = FlxG.save.data.scenesSeen;
		if (seen == null) seen = [];
		if (seen.contains(song)) return false;
		seen.push(song);
		FlxG.save.data.scenesSeen = seen;
		FlxG.save.flush();
		return true;
	}

	public static function resetProgress(?world:String = null)
	{
		var progress:Map<String, Bool> = getProgress();
		if (world == null) progress.clear();
		else
		{
			for (key in progress.keys())
				if (key.startsWith('$world::')) progress.remove(key);
		}

		// los castillos vuelven a pedir su minijuego danmaku (vistos, vencidos y records se quedan para Extras)
		if (world == null)
		{
			FlxG.save.data.danmakuDone = [];
			FlxG.save.data.danmakuPaid = []; // los que se pagaron por saltarselos (30/12/2026)
			FlxG.save.data.danmakuLosses = null;
		}
		else
		{
			var file:OverworldFile = loadCached(world);
			if (file != null)
				for (node in file.nodes)
					if (node.danmaku != null && node.danmaku.length > 0) DanmakuData.forgetDone(node.danmaku, false);
		}

		FlxG.save.data.overworldProgress = progress;
		FlxG.save.flush();
	}

	/**
	 * Un nodo esta accesible si empieza desbloqueado o si algo ya completado lo desbloquea.
	 * `ignoreCompleted` hace como si ese nodo aun no se hubiera completado: sirve para saber
	 * que estaba abierto justo antes de ganarlo (y asi animar solo los caminos nuevos).
	 */
	public static function isUnlocked(world:String, file:OverworldFile, node:OverworldNodeFile, ?ignoreCompleted:Array<String>):Bool
	{
		if (node == null) return false;
		// el star power: hasta abrirse por el (apuntado por el mapa, OverworldState.syncStarNodes), cerrado. `ignore` "id#stars": como antes
		if (node.needStars != null && node.needStars > 0
			&& !(isCompleted(world, node.id + STARS_OPEN) && (ignoreCompleted == null || !ignoreCompleted.contains(node.id + STARS_OPEN))))
			return false;
		return openedNormally(world, file, node, ignoreCompleted);
	}

	/** Sufijo de un nodo con `needStars` ya abierto por el star power ("mundo::nodo#stars"): no se vuelve a cerrar. */
	public static inline final STARS_OPEN:String = '#stars';

	/** isUnlocked sin mirar el star power: lo que lo abriria si no lo pidiera. */
	public static function openedNormally(world:String, file:OverworldFile, node:OverworldNodeFile, ?ignoreCompleted:Array<String>):Bool
	{
		if (node == null) return false;
		if (openedInWorld(world, file, node, ignoreCompleted)) return true;

		// un warp tambien se abre si su pareja del otro mundo esta abierta (p. ej. el del mundo
		// central hacia un mundo, en cuanto el castillo de ese mundo abre su warp de vuelta), y una salida que aqui
		// no abre nadie, igual: es la puerta por la que se llega
		if (opensFromPartner(file, world, node) && partnerOpen(world, node)) return true;

		return false;
	}

	/** El nodo que quita un decorado (`closesWith`, "nodo" o "mundo::nodo") y su mundo; null si no existe. */
	public static function closerOf(world:String, data:OverworldSpriteFile):{world:String, node:OverworldNodeFile}
	{
		var parts:Array<String> = data.closesWith.split('::');
		if (parts.length > 1) world = parts.shift();
		var file:OverworldFile = loadCached(world);
		var node:OverworldNodeFile = file != null ? findNode(file, parts[0]) : null;
		return node != null ? {world: world, node: node} : null;
	}

	/** Si ya se puede jugar algun remix del mapa: el nivel que lo lleva, superado (para el tutorial de los remixes). */
	public static function remixOpen():Bool
	{
		for (world in listWorlds())
		{
			if (world.startsWith('zz_') || !isWorldVisited(world)) continue;
			var file:OverworldFile = loadCached(world);
			if (file != null && Lambda.exists(file.nodes, node -> node.remix != null && node.remix.length > 0 && isCompleted(world, node.id))) return true;
		}
		return false;
	}

	/**
	 * Canciones que Freeplay aun no ensena: las de los niveles de los mapas de la partida (los mundos
	 * a los que se llega jugando desde el principio, segun simulateGame) mientras ninguno de sus nodos
	 * este abierto en un mundo al que ya se haya llegado, ni superado. Las que no son de ningun nivel de esos mapas (el tutorial, las de los mundos de
	 * prueba...) salen siempre. Claves: el nombre de la cancion con Paths.formatToSongPath.
	 */
	public static function lockedSongs():Map<String, Bool>
	{
		var worlds:Array<String> = exists(DEFAULT_WORLD) ? [DEFAULT_WORLD] : [];
		for (key in simulateGame().keys())
		{
			var world:String = key.split('::')[0];
			if (!worlds.contains(world)) worlds.push(world);
		}

		var locked:Map<String, Bool> = new Map<String, Bool>();
		var open:Map<String, Bool> = new Map<String, Bool>();
		for (world in worlds)
		{
			var file:OverworldFile = loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
			{
				if (node.type != 'level' || node.song == null || node.song.length < 1) continue;
				// un nodo abierto desde el principio no basta: hay que haber llegado a su mundo (23/12/2026), o haberlo superado
				var reached:Bool = isCompleted(world, node.id) || (isWorldVisited(world) && isUnlocked(world, file, node));
				for (name in songsOf(node))
				{
					var song:String = Paths.formatToSongPath(name);
					if (reached && (name == node.song || SecondSong.known(node))) open.set(song, true); // la segunda, al descubrirla (backend/SecondSong)
					else locked.set(song, true);
				}
				// el remix, al superar la normal: lo mismo que en el menu previo
				if (node.remix == null || node.remix.length < 1) continue;
				var remix:String = Paths.formatToSongPath(node.remix);
				if (isCompleted(world, node.id)) open.set(remix, true);
				else locked.set(remix, true);
			}
		}
		for (song in open.keys()) locked.remove(song);
		return locked;
	}

	/**
	 * Abierto por lo de su propio mundo: desde el principio, por un nodo completado que lo
	 * desbloquea (o por su salida secreta), o por tener ya N nodos superados en este mundo.
	 * `ignore` admite "id" (como si ese nodo no estuviera completado) o "id#secret" (solo su
	 * salida secreta).
	 */
	static function openedInWorld(world:String, file:OverworldFile, node:OverworldNodeFile, ?ignore:Array<String>):Bool
	{
		// con llave: abierto en cuanto el mapa lo apunta (ignore "id#key" = como justo antes de tenerla)
		if (isKeyed(node)) return isCompleted(world, node.id + KEYED) && (ignore == null || !ignore.contains(node.id + KEYED));
		if (node.unlocked || isCompleted(world, node.id + OPENED)) return true;

		for (other in file.nodes)
		{
			if (ignore != null && ignore.contains(other.id)) continue;
			if (other.unlocks != null && other.unlocks.contains(node.id) && opensNormal(world, other, ignore))
				return true;
			if (other.secretUnlocks != null && other.secretUnlocks.contains(node.id)
				&& (ignore == null || !ignore.contains(other.id + SECRET)) && isSecretCompleted(world, other.id))
				return true;
		}

		return node.needLevels > 0 && completedCount(world, file, ignore) >= node.needLevels;
	}

	/**
	 * Un nodo 'world' que lleva a un mapa que a su vez tiene un castillo hacia este: es una vuelta a
	 * un mapa de fuera, no algo que superar (no cuenta para "N superados").
	 */
	public static function isBackLink(world:String, node:OverworldNodeFile):Bool
	{
		if (node.type != 'world' || node.world == null || node.world.length < 1) return false;
		if (node.world == world) return true;
		var target:OverworldFile = loadCached(node.world);
		return target != null && Lambda.exists(target.nodes, n -> n.type == 'world' && n.world == world);
	}

	/** Cuantos nodos completables de este mundo estan superados (para los nodos de "N superados"). */
	public static function completedCount(world:String, file:OverworldFile, ?ignore:Array<String>):Int
	{
		var count:Int = 0;
		for (node in file.nodes)
		{
			if (!canBeCompleted(node) || node.type == 'door' || isBackLink(world, node)) continue; // una puerta no es un nivel
			if (ignore != null && ignore.contains(node.id)) continue;
			if (isNodeCompleted(world, node)) count++;
		}
		return count;
	}

	/**
	 * La condicion propia de un camino: sin `unlockedBy` se abre con sus dos extremos; con el, ademas
	 * hace falta que ese nodo este completado (o que se haya sacado su salida secreta, con `secret`).
	 * Sirve para atajos entre nodos ya abiertos y para los caminos de las salidas secretas.
	 */
	public static function isPathUnlocked(world:String, file:OverworldFile, pth:OverworldPathFile, ?ignore:Array<String>):Bool
	{
		if (pth.unlockedBy == null || pth.unlockedBy.length < 1) return true;
		if (isCompleted(world, pth.a + '>' + pth.b + OPENED)) return true;
		if (pth.unlockedBy == EITHER_END)
		{
			for (id in [pth.a, pth.b])
			{
				var end:OverworldNodeFile = findNode(file, id);
				if (end == null || (ignore != null && ignore.contains(id))) continue;
				if (pth.secretFrom == id)
				{
					if ((ignore == null || !ignore.contains(id + SECRET)) && isSecretCompleted(world, id)) return true;
				}
				else if (opensNormal(world, end, ignore)) return true;
			}
			return false;
		}
		var by:OverworldNodeFile = findNode(file, pth.unlockedBy);
		if (by == null || (ignore != null && ignore.contains(by.id))) return false;
		if (pth.secret) return (ignore == null || !ignore.contains(by.id + SECRET)) && isSecretCompleted(world, by.id);
		return opensNormal(world, by, ignore);
	}

	/**
	 * Completado guardado o, para un nodo 'world', que su mundo ya este superado aunque BF no haya
	 * vuelto todavia al mapa de fuera (quien lo guarda en la partida es syncWorldNodes al volver).
	 * Asi, salir de un castillo superado por un warp ya abre la tuberia del mundo central.
	 */
	public static function isNodeCompleted(world:String, node:OverworldNodeFile):Bool
	{
		if (isCompleted(world, node.id)) return true;
		return node.type == 'world' && node.world != null && node.world.length > 0 && node.world != world
			&& isWorldCleared(node.world, [world]);
	}

	// ------------------------------------------------------------- mundos leidos de disco
	static var worldCache:Map<String, OverworldFile> = new Map<String, OverworldFile>();
	static var worldListCache:Array<String> = null;
	static var clearableCache:Map<String, Bool> = new Map<String, Bool>();

	/**
	 * Olvida los mundos leidos de disco (parejas, castillos, padres, el propio mapa del juego) y la
	 * lista de mundos. Se llama al guardar desde el editor, al abrirlo y al empezar partida: entre
	 * medias los archivos no cambian, y un mundo pintado son cientos de KB que no hay que releer
	 * cada vez que BF vuelve de una cancion.
	 */
	public static function clearWorldCache()
	{
		worldCache.clear();
		worldListCache = null;
		clearableCache.clear();
		songsCache.clear();
		OverworldRegions.clearCache();
	}

	/** Lo que tiene que verse a la izquierda de un nodo que aparece con la historia. */
	static inline final NEW_NODE_ROOM:Float = 42;

	/** Quita los nodos que aun no existen en esta partida (`needs`) y sus caminos. El editor lee el archivo entero (load). */
	static function dropHidden(file:OverworldFile):OverworldFile
	{
		if (file == null) return null;
		var hidden:Array<String> = [for (node in file.nodes) if (node.needs == 'gaster_moved' && !TaskKiller.moved()) node.id];
		for (node in file.nodes)
			if (node.needs != null && !hidden.contains(node.id) && file.camera != null && file.camera.length > 3 && node.x - NEW_NODE_ROOM < file.camera[0])
			{
				// ya existe: lo que ensena la camara crece hasta el
				var more:Float = file.camera[0] - (node.x - NEW_NODE_ROOM);
				file.camera = [file.camera[0] - more, file.camera[1], file.camera[2] + more, file.camera[3]];
			}
		if (hidden.length < 1) return file;
		file.nodes = file.nodes.filter(node -> !hidden.contains(node.id));
		file.paths = file.paths.filter(pth -> !hidden.contains(pth.a) && !hidden.contains(pth.b));
		return file;
	}

	/** Un mundo de disco, leido una sola vez hasta el siguiente clearWorldCache(). No modificarlo. */
	public static function loadCached(name:String):OverworldFile
	{
		if (name == null) return null;
		if (!worldCache.exists(name)) worldCache.set(name, dropHidden(load(name)));
		return worldCache.get(name);
	}

	/**
	 * La pareja de un warp o de una salida con destino: la puerta del otro mundo que vuelve a `world`, como los dos
	 * extremos de una tuberia (por donde se entra se sale). Con `pair`, la que diga, aunque sea del otro tipo (una tuberia
	 * que sale a pie por una escalera); si no, la primera del mismo tipo que no sea de otra. null si no hay. `dest`: el otro mundo, si no es el que hay en disco (lo abierto en el editor).
	 */
	public static function partnerOf(world:String, node:OverworldNodeFile, ?dest:OverworldFile):OverworldNodeFile
	{
		if (node == null || (node.type != 'warp' && node.type != 'exit') || world == null || node.world == null || node.world.length < 1)
			return null;

		if (dest == null) dest = loadCached(node.world);
		if (dest == null) return null;

		if (node.pair != null && node.pair.length > 0)
		{
			var named:OverworldNodeFile = findNode(dest, node.pair);
			return (named != null && (named.type == 'warp' || named.type == 'exit') && named.world == world) ? named : null;
		}
		for (other in dest.nodes)
			if (other.type == node.type && other.world == world && (other.pair == null || other.pair.length < 1 || other.pair == node.id)) return other;
		return null;
	}

	/**
	 * Lo que se puede abrir desde el otro mundo: un warp, siempre; una salida, solo si aqui no la abre nadie (la puerta por
	 * la que se llega, como la ciudad de W1X o el hueco de W2X). Las que abre un nivel de aqui esperan a ese nivel, salvo que la
	 * de alla la abra tambien un nivel: es un paso con un nivel en cada orilla (el rio entre W3 y W6) y lo abre el primero
	 * de los dos que se supere. `dest`: el otro mundo, si no es el que hay en disco.
	 */
	static function opensFromPartner(file:OverworldFile, world:String, node:OverworldNodeFile, ?dest:OverworldFile):Bool
	{
		if (node.type == 'warp') return true;
		if (node.type != 'exit' || node.unlocked || node.needLevels > 0 || file == null) return false;
		if (!anyoneUnlocks(file, node.id)) return true;

		var partner:OverworldNodeFile = partnerOf(world, node, dest);
		return partner != null && !partner.unlocked && anyoneUnlocks(dest != null ? dest : loadCached(node.world), partner.id);
	}

	/** Una puerta con pareja que puede abrirse desde el otro mundo aunque aqui nadie la desbloquee. */
	public static function opensByPartner(file:OverworldFile, world:String, node:OverworldNodeFile):Bool
		return world != null && opensFromPartner(file, world, node) && partnerOf(world, node) != null;

	/**
	 * Si la pareja de una puerta esta abierta en su mundo (sin seguir la cadena: evita el bucle) y BF ya ha
	 * estado en ese mundo: las tuberias del mundo principal (world0) se abren al llegar a su mundo por el
	 * camino normal, y no antes (07/12/2026, regla del usuario). Desde el 13/12/2026, la gris de alli la abre el castillo de ese mundo.
	 */
	static function partnerOpen(world:String, node:OverworldNodeFile):Bool
	{
		var partner:OverworldNodeFile = partnerOf(world, node);
		if (partner == null || !isWorldVisited(node.world)) return false;
		var file:OverworldFile = loadCached(node.world);
		return openedInWorld(node.world, file, partner) && (node.type == 'warp' || doorReached(node.world, file, partner));
	}

	/**
	 * Si en su mundo hay un camino abierto hasta una salida. Sin el, cruzar desde el otro lado dejaria a BF en un sitio cerrado
	 * (13/12/2026: la isla de la estrella de W1X, a la que se puede ir a nado desde W8 antes de haberla abierto por W12).
	 */
	static function doorReached(world:String, file:OverworldFile, door:OverworldNodeFile):Bool
	{
		for (pth in file.paths)
		{
			if ((pth.a != door.id && pth.b != door.id) || !isPathUnlocked(world, file, pth)) continue;
			var other:OverworldNodeFile = findNode(file, pth.a == door.id ? pth.b : pth.a);
			if (other != null && (openedInWorld(world, file, other) || (other.type == 'warp' && partnerOpen(world, other)))) return true;
		}
		return false;
	}

	/**
	 * Si BF ha estado ya en un mundo: lo apunta OverworldState.savePosition (`overworldVisited`). Las partidas
	 * de antes de esa lista cuentan tambien los mundos con algo superado.
	 */
	public static function isWorldVisited(world:String):Bool
	{
		if (world == null || world.length < 1) return false;
		if (testVisited.contains(world)) return true;
		var list:Dynamic = FlxG.save.data.overworldVisited;
		if (list != null && Std.isOfType(list, Array) && (list : Array<String>).contains(world)) return true;
		for (key in getProgress().keys())
			if (key.startsWith('$world::')) return true;
		return false;
	}

	public static function setWorldVisited(world:String)
	{
		if (world == null || world.length < 1) return;
		var list:Dynamic = FlxG.save.data.overworldVisited;
		var visited:Array<String> = (list != null && Std.isOfType(list, Array)) ? list : [];
		if (visited.contains(world)) return;
		visited.push(world);
		FlxG.save.data.overworldVisited = visited;
	}

	/**
	 * Un mundo esta superado cuando todo lo completable que tiene lo esta: sus niveles y sus
	 * nodos 'world' (estos, guardados o porque su propio mundo ya este superado).
	 * Un nodo que lleva a un mundo de mas arriba en la cadena (una "salida" de vuelta) no cuenta,
	 * o padre e hijo se esperarian el uno al otro y ninguno se superaria nunca.
	 */
	public static function isWorldCleared(name:String, ?visiting:Array<String>):Bool
	{
		if (visiting == null) visiting = [];
		if (visiting.contains(name)) return false;

		var file:OverworldFile = loadCached(name);
		if (file == null) return false;

		visiting = visiting.concat([name]);
		var required:Int = 0;
		for (node in file.nodes)
		{
			if (!canBeCompleted(node) || node.type == 'door') continue; // las llaves son un extra

			if (node.type == 'world')
			{
				if (visiting.contains(node.world)) continue; // salida hacia un mundo padre
				required++;
				if (!isCompleted(name, node.id) && !isWorldCleared(node.world, visiting)) return false;
			}
			else
			{
				required++;
				if (!isCompleted(name, node.id)) return false;
			}
		}
		return required > 0;
	}

	/**
	 * El mundo desde el que se entra a `name` por un nodo 'world': [mundo, id del nodo].
	 * Sirve para saber a donde lleva una salida cuando no hay pila (p. ej. si el submundo
	 * se abrio directamente con play.bat -overworld). null si nadie lleva a el.
	 */
	public static function findParentWorld(name:String):Array<String>
	{
		var parents:Array<Array<String>> = parentsOf(name);
		return parents.length > 0 ? parents[0] : null;
	}

	/** Todas las entradas a `name` desde otros mundos por nodos 'world': [mundo, id del nodo]. */
	public static function parentsOf(name:String):Array<Array<String>>
		return nodesInto(name, 'world');

	/** Los nodos de otros mundos de tipo `type` cuyo destino es `name`: [mundo, id del nodo]. */
	public static function nodesInto(name:String, type:String):Array<Array<String>>
	{
		var result:Array<Array<String>> = [];
		if (name == null) return result;
		for (world in listWorlds())
		{
			if (world == name) continue;
			var file:OverworldFile = loadCached(world);
			if (file == null) continue;

			for (node in file.nodes)
				if (node.type == type && node.world == name) result.push([world, node.id]);
		}
		return result;
	}

	/**
	 * Los mapas de fuera de `name` siguiendo sus padres, del de mas arriba al mas cercano: la pila
	 * de submundos que tendria BF si hubiera entrado por sus castillos. Sin padres, vacia.
	 */
	public static function parentChain(name:String):Array<Array<String>>
	{
		var chain:Array<Array<String>> = [];
		var visited:Array<String> = [name];
		var parent:Array<String> = findParentWorld(name);
		while (parent != null && !visited.contains(parent[0]))
		{
			chain.unshift(parent);
			visited.push(parent[0]);
			parent = findParentWorld(parent[0]);
		}
		return chain;
	}

	/** Al renombrar un nodo, su progreso pasa al ID nuevo (y un nodo futuro con el viejo no lo hereda). */
	public static function renameProgress(world:String, oldId:String, newId:String)
	{
		if (world == null) return;
		if (isCompleted(world, oldId + KEYED)) // la marca de "abierto con su llave" va aparte
		{
			setCompleted(world, oldId + KEYED, false);
			setCompleted(world, newId + KEYED);
		}
		// se renombra tecla a tecla: pasar por un ID con progreso viejo no debe quedarselo
		if (!isCompleted(world, oldId))
		{
			clearStaleProgress(world, newId);
			return;
		}
		var progress:Map<String, Bool> = getProgress();
		progress.remove('$world::$oldId');
		progress.set('$world::$newId', true);
		if (progress.exists('$world::$oldId$SECRET'))
		{
			progress.remove('$world::$oldId$SECRET');
			progress.set('$world::$newId$SECRET', true);
		}
		// todas las estrellas del nodo, con o sin id de mision ("#star-tipo" y "#star-tipo#id")
		for (key in [for (k in progress.keys()) k])
		{
			var prefix:String = '$world::$oldId$STAR';
			if (!key.startsWith(prefix)) continue;
			progress.remove(key);
			progress.set('$world::$newId$STAR' + key.substr(prefix.length), true);
		}
		FlxG.save.data.overworldProgress = progress;
		FlxG.save.flush();
	}

	/**
	 * Este mundo y todos los que cuelgan de el por nodos 'world' (sin repetir). No entra en
	 * `exclude`: asi, reiniciar un submundo no reinicia tambien el mapa del que se vino.
	 */
	public static function worldTree(name:String, ?exclude:Array<String>):Array<String>
	{
		var result:Array<String> = [];
		var pending:Array<String> = [name];
		while (pending.length > 0)
		{
			var current:String = pending.shift();
			if (result.contains(current) || (exclude != null && exclude.contains(current))) continue;
			result.push(current);

			var file:OverworldFile = loadCached(current);
			if (file == null) continue;
			for (node in file.nodes)
				if (node.type == 'world' && node.world != null && node.world.length > 0 && !result.contains(node.world))
					pending.push(node.world);
		}
		return result;
	}

	/**
	 * Cuantos nodos completables tiene el mundo y cuantos estan completados: [completados, total].
	 * Los nodos que llevan a `parentWorlds` son salidas de vuelta y no cuentan.
	 */
	public static function levelCount(world:String, file:OverworldFile, ?parentWorlds:Array<String>):Array<Int>
	{
		var done:Int = 0;
		var total:Int = 0;
		for (node in file.nodes)
		{
			if (!canBeCompleted(node) || node.type == 'door') continue;
			if (node.type == 'world' && (node.world == world || (parentWorlds != null && parentWorlds.contains(node.world)))) continue;
			total++;
			if (isCompleted(world, node.id)) done++;
		}
		return [done, total];
	}

	/** La dificultad media de un mundo: la de las canciones de sus nodos, sin remixes ni interruptores (28/12/2026, el usuario); 0 si no tiene ninguna. */
	public static function worldDifficulty(file:OverworldFile):Float
	{
		var sum:Int = 0;
		var count:Int = 0;
		if (file != null) for (node in file.nodes)
		{
			if (node.type != 'level' || switchCard(node) != null || node.song == null || node.song.length < 1 || node.song == DEFAULT_SONG) continue;
			var level:Int = SecondSong.difficulty(node);
			if (level < 1) continue;
			sum += level;
			count++;
		}
		return count > 0 ? sum / count : 0;
	}

	// ------------------------------------------------------------- revision del grafo

	/** Algun nodo lista este id en sus `unlocks` (o en los de su salida secreta). */
	public static function anyoneUnlocks(file:OverworldFile, id:String):Bool
	{
		for (other in file.nodes)
		{
			if (other.unlocks != null && other.unlocks.contains(id)) return true;
			if (other.type == 'level' && other.secretUnlocks != null && other.secretUnlocks.contains(id)) return true;
		}
		return false;
	}

	/** Algo puede abrir este nodo: un desbloqueo, la regla de "N superados" o su pareja de warp. */
	public static function hasOpener(file:OverworldFile, node:OverworldNodeFile, ?name:String):Bool
		return node.unlocked || anyoneUnlocks(file, node.id) || node.needLevels > 0 || opensByPartner(file, name, node) || isKeyed(node);

	/** Cuantos niveles con salida secreta tiene el mundo y cuantas se han sacado: [sacadas, total]. */
	public static function secretCount(world:String, file:OverworldFile):Array<Int>
	{
		var done:Int = 0;
		var total:Int = 0;
		for (node in file.nodes)
		{
			if (!hasSecret(file, node)) continue;
			total++;
			if (isSecretCompleted(world, node.id)) done++;
		}
		return [done, total];
	}

	/**
	 * Un warp es una estrella si su sprite lo es (una imagen con "star" en el nombre, como
	 * overworld/star): BF gira y sale volando. Cualquier otro warp es una tuberia: BF se mete dentro.
	 */
	public static function isStarWarp(node:OverworldNodeFile):Bool
	{
		return node != null && node.image != null && node.image.toLowerCase().indexOf('star') > -1;
	}

	static function isPipeImage(image:String):Bool
		return image != null && image.toLowerCase().indexOf('pipe') > -1;

	static function isGrayPipe(image:String):Bool
		return isPipeImage(image) && (image.toLowerCase().indexOf('gray') > -1 || image.toLowerCase().indexOf('grey') > -1);

	/**
	 * Un 'level' se completa al acabar su cancion; un 'world', cuando su mundo queda superado
	 * (ver isWorldCleared). Un 'empty' es solo un punto de paso y nunca se completa.
	 */
	public static function canBeCompleted(node:OverworldNodeFile):Bool
	{
		return switch (node.type)
		{
			case 'level': node.song != null && node.song.length > 0;
			case 'world': node.world != null && node.world.length > 0;
			// una puerta se "completa" (se abre y abre lo suyo) al tener su llave
			case 'door': node.key != null && node.key.length > 0;
			default: false;
		}
	}

	/**
	 * Un ID valido para un nodo: no vacio, sin comas (separan la lista de unlocks), sin '::' (clave
	 * del progreso) y sin '#' (marca la salida secreta en el progreso).
	 */
	public static function isValidNodeId(id:String):Bool
		return id != null && id.length > 0 && id.indexOf(',') < 0 && id.indexOf('::') < 0 && id.indexOf('#') < 0;

	/**
	 * Abierto "en principio": desbloqueado al empezar, o una puerta que puede abrirse por su pareja
	 * (en un mundo central todos los warps son asi y ninguno empieza abierto). Si de verdad se
	 * abre depende del otro mundo: eso lo comprueba simulateGame().
	 */
	static function openAtStart(file:OverworldFile, name:String, node:OverworldNodeFile):Bool
		return node.unlocked || opensByPartner(file, name, node);

	/**
	 * El nodo donde aparece BF con el progreso a cero (misma regla que OverworldState): el inicial
	 * si esta abierto y si no, el primero abierto, mejor si no es una salida (suelen estar fuera
	 * de la pantalla).
	 */
	public static function firstStartNode(file:OverworldFile, ?name:String):OverworldNodeFile
	{
		var start:OverworldNodeFile = findNode(file, file.startNode);
		if (start != null && openAtStart(file, name, start)) return start;

		for (node in file.nodes)
			if (node.type != 'exit' && openAtStart(file, name, node)) return node;
		for (node in file.nodes)
			if (openAtStart(file, name, node)) return node;
		return null;
	}

	/**
	 * Por donde puede aparecer BF en este mundo: el nodo inicial, los warps con pareja (se sale
	 * encima de ellos) y las salidas por las que se llega de lado (el otro mundo tiene una que
	 * apunta aqui). Las que de verdad se usan en una partida las mira simulateGame().
	 */
	public static function entryNodes(file:OverworldFile, ?name:String):Array<OverworldNodeFile>
	{
		var result:Array<OverworldNodeFile> = [];
		var start:OverworldNodeFile = firstStartNode(file, name);
		if (start != null) result.push(start);
		if (name == null) return result;

		for (node in file.nodes)
		{
			if (result.contains(node) || node.world == name || !openAtStart(file, name, node)) continue;
			if (partnerOf(name, node) != null) result.push(node);
		}
		return result;
	}

	/**
	 * Si un nodo cuenta como completado en la simulacion de un solo mundo: un nivel con cancion,
	 * o un 'world' cuyo mundo se puede superar entero (y que no vuelva a un mapa de la cadena).
	 */
	static function simCompletable(node:OverworldNodeFile, chain:Array<String>):Bool
	{
		if (!canBeCompleted(node)) return false;
		if (node.type != 'world') return true;
		return !chain.contains(node.world) && worldClearable(node.world, chain);
	}

	/**
	 * Simula una partida desde cero dentro de este mundo: BF sale de sus entradas (entryNodes),
	 * recorre todo lo que tiene accesible, completa lo que se puede completar (tambien su salida
	 * secreta: se supone que el jugador la saca) y aplica sus desbloqueos, los de "N superados" y
	 * los de los caminos con condicion propia, hasta que ya no se abre nada nuevo. Devuelve los ids
	 * de los nodos a los que se acaba pudiendo llegar. `visiting` son los mapas de fuera (para los
	 * castillos de dentro).
	 */
	public static function simulateReachable(file:OverworldFile, ?name:String, ?visiting:Array<String>):Map<String, Bool>
	{
		var reached:Map<String, Bool> = new Map<String, Bool>();
		var seeds:Array<OverworldNodeFile> = entryNodes(file, name);
		if (seeds.length < 1) return reached;

		var chain:Array<String> = visiting == null ? [] : visiting.copy();
		if (name != null) chain.push(name);

		var open:Map<String, Bool> = new Map<String, Bool>();
		for (node in file.nodes) // los nodos con llave: se supone que el jugador la consigue
			if (openAtStart(file, name, node) || isKeyed(node)) open.set(node.id, true);

		var completed:Map<String, Bool> = new Map<String, Bool>();
		var completedCount:Int = 0;
		var checked:Map<String, Bool> = new Map<String, Bool>();

		inline function pathOpen(pth:OverworldPathFile):Bool
		{
			if (pth.unlockedBy == null || pth.unlockedBy.length < 1) return true;
			if (pth.unlockedBy == EITHER_END) return completed.exists(pth.a) || completed.exists(pth.b);
			if (!completed.exists(pth.unlockedBy)) return false;
			if (!pth.secret) return true;
			var by:OverworldNodeFile = findNode(file, pth.unlockedBy);
			return by != null && by.type == 'level';
		}

		var changed:Bool = true;
		while (changed)
		{
			changed = false;

			// recorrido por caminos abiertos pisando solo nodos accesibles; en cada vuelta se sigue
			// desde todo lo ya alcanzado, que es donde pueden haber aparecido caminos nuevos
			for (seed in seeds) reached.set(seed.id, true);
			var pending:Array<String> = [for (id in reached.keys()) id];
			while (pending.length > 0)
			{
				var id:String = pending.pop();

				// pisar una salida saca del mapa: solo se anda desde las puertas por las que se llega
				var here:OverworldNodeFile = findNode(file, id);
				if (here != null && here.type == 'exit' && !seeds.contains(here)) continue;

				for (pth in file.paths)
				{
					var other:String = (pth.a == id) ? pth.b : ((pth.b == id) ? pth.a : null);
					if (other == null || reached.exists(other) || !open.exists(other) || !pathOpen(pth)) continue;
					if (findNode(file, other) == null) continue;

					reached.set(other, true);
					pending.push(other);
				}
			}

			// se completa todo lo alcanzado que se pueda completar
			for (node in file.nodes)
			{
				if (!reached.exists(node.id) || checked.exists(node.id)) continue;
				checked.set(node.id, true);
				if (!simCompletable(node, chain)) continue;

				completed.set(node.id, true);
				completedCount++;
				changed = true;
			}

			// y abre lo suyo: desbloqueos, salida secreta (solo niveles) y nodos de "N superados"
			for (node in file.nodes)
			{
				if (!completed.exists(node.id)) continue;
				var targets:Array<String> = node.unlocks == null ? [] : node.unlocks;
				if (node.type == 'level' && node.secretUnlocks != null) targets = targets.concat(node.secretUnlocks);
				for (target in targets)
				{
					if (open.exists(target)) continue;
					open.set(target, true);
					changed = true;
				}
			}
			for (node in file.nodes)
			{
				if (node.needLevels > 0 && completedCount >= node.needLevels && !open.exists(node.id))
				{
					open.set(node.id, true);
					changed = true;
				}
			}
		}
		return reached;
	}

	/**
	 * Si un mundo se puede superar entero empezando de cero: se llega a todo lo completable que
	 * tiene y sus castillos de dentro tambien se pueden superar. Los nodos que vuelven a un mapa
	 * de `visiting` son salidas y no cuentan (como en isWorldCleared).
	 */
	public static function worldClearable(name:String, ?visiting:Array<String>):Bool
	{
		if (visiting == null) visiting = [];
		if (visiting.contains(name)) return false;

		var key:String = '$name<${visiting.join(',')}';
		if (clearableCache.exists(key)) return clearableCache.get(key);
		clearableCache.set(key, false); // un ciclo raro (A dentro de B dentro de A) cuenta como no superable

		var file:OverworldFile = loadCached(name);
		var result:Bool = false;
		if (file != null)
		{
			var chain:Array<String> = visiting.concat([name]);
			var reached:Map<String, Bool> = simulateReachable(file, name, visiting);
			var required:Int = 0;
			result = true;
			for (node in file.nodes)
			{
				if (!canBeCompleted(node) || node.type == 'door') continue;
				if (node.type == 'world' && chain.contains(node.world)) continue;

				required++;
				if (!reached.exists(node.id) || (node.type == 'world' && !worldClearable(node.world, chain)))
				{
					result = false;
					break;
				}
			}
			if (required < 1) result = false;
		}
		clearableCache.set(key, result);
		return result;
	}

	/** Mundo donde empieza la partida para simulateGame(). Las pruebas automaticas lo cambian por el suyo. */
	public static var simStartWorld:String = null;

	public static inline function gameStartWorld():String
		return simStartWorld != null ? simStartWorld : DEFAULT_WORLD;

	/**
	 * Simula la partida entera desde el mundo por defecto, pasando de un mundo a otro igual que el
	 * juego (castillos, salidas de lado, salidas de vuelta y warps con su pareja), hasta que ya no se
	 * abre nada nuevo. Devuelve "mundo::nodo" de todo lo que BF llega a pisar.
	 * Encuentra los bloqueos entre mundos que la revision de un solo mundo da por resueltos, como
	 * un warp que solo abre un nivel al que solo se llega por ese mismo warp. `editedName` y
	 * `editedFile` sustituyen a la version de disco de ese mundo (lo que hay abierto en el editor).
	 * `closedDoors` recibe las salidas que se pueden pisar antes de que se abra su puerta de vuelta.
	 */
	public static function simulateGame(?editedName:String, ?editedFile:OverworldFile, ?closedDoors:Array<String>):Map<String, Bool>
	{
		var reached:Map<String, Bool> = new Map<String, Bool>();
		var seenExits:Map<String, Bool> = new Map<String, Bool>();
		var done:Map<String, Bool> = new Map<String, Bool>();
		var reachedList:Array<Array<String>> = [];

		// a que castillo vuelve la salida sin destino de cada mundo, segun por donde se haya entrado
		// (la pila del juego): [mapa de fuera, nodo]
		var returnTo:Map<String, Array<Array<String>>> = new Map<String, Array<Array<String>>>();

		function fileOf(world:String):OverworldFile
		{
			if (world == null || world.length < 1) return null;
			return (editedName != null && world == editedName) ? editedFile : loadCached(world);
		}

		// completado en la simulacion: un nivel pisado, o un 'world' con su mundo superado
		function clearedSim(world:String, visiting:Array<String>):Bool
		{
			if (visiting.contains(world)) return false;
			var file:OverworldFile = fileOf(world);
			if (file == null) return false;

			var chain:Array<String> = visiting.concat([world]);
			var required:Int = 0;
			for (node in file.nodes)
			{
				if (!canBeCompleted(node) || node.type == 'door') continue;
				if (node.type == 'world' && chain.contains(node.world)) continue;
				required++;
				if (done.exists('$world::${node.id}')) continue;
				if (node.type != 'world' || !clearedSim(node.world, chain)) return false;
			}
			return required > 0;
		}

		function isDone(world:String, node:OverworldNodeFile):Bool
		{
			if (done.exists('$world::${node.id}')) return true;
			return node.type == 'world' && node.world != null && node.world.length > 0 && node.world != world && clearedSim(node.world, [world]);
		}

		// la salida secreta se da por sacada en cuanto se supera el nivel (el jugador puede)
		inline function isSecretDone(world:String, node:OverworldNodeFile):Bool
			return node.type == 'level' && done.exists('$world::${node.id}');

		function countDone(world:String, file:OverworldFile):Int
		{
			var count:Int = 0;
			for (node in file.nodes)
				if (canBeCompleted(node) && node.type != 'door' && !isBackLink(world, node) && isDone(world, node)) count++;
			return count;
		}

		function pathOpened(world:String, file:OverworldFile, pth:OverworldPathFile):Bool
		{
			if (pth.unlockedBy == null || pth.unlockedBy.length < 1) return true;
			if (pth.unlockedBy == EITHER_END)
				return Lambda.exists([findNode(file, pth.a), findNode(file, pth.b)], n -> n != null && isDone(world, n));
			var by:OverworldNodeFile = findNode(file, pth.unlockedBy);
			if (by == null) return false;
			return pth.secret ? isSecretDone(world, by) : isDone(world, by);
		}

		// misma regla que isUnlocked(), pero con lo completado en la simulacion
		function opened(world:String, file:OverworldFile, node:OverworldNodeFile, ?viaPartner:Bool = true):Bool
		{
			if (node == null) return false;
			if (node.unlocked || isKeyed(node)) return true; // la llave: se supone que el jugador la consigue
			for (other in file.nodes)
			{
				if (other.unlocks != null && other.unlocks.contains(node.id) && isDone(world, other)) return true;
				if (other.secretUnlocks != null && other.secretUnlocks.contains(node.id) && isSecretDone(world, other)) return true;
			}
			if (node.needLevels > 0 && countDone(world, file) >= node.needLevels) return true;

			// por su pareja, como partnerOpen: solo si BF ya ha llegado a ese mundo
			var dest:OverworldFile = (viaPartner && (node.type == 'warp' || node.type == 'exit')) ? fileOf(node.world) : null;
			if (dest != null && opensFromPartner(file, world, node, dest) && Lambda.exists(reachedList, e -> e[0] == node.world))
			{
				var partner:OverworldNodeFile = partnerOf(world, node, dest);
				// una salida, ademas, con un camino abierto hasta ella al otro lado (doorReached)
				if (partner != null && opened(node.world, dest, partner, false) && (node.type == 'warp' || Lambda.exists(dest.paths, function(pth)
				{
					if ((pth.a != partner.id && pth.b != partner.id) || !pathOpened(node.world, dest, pth)) return false;
					var end:OverworldNodeFile = findNode(dest, pth.a == partner.id ? pth.b : pth.a);
					return end != null && opened(node.world, dest, end, end.type == 'warp');
				}))) return true;
			}
			return false;
		}

		function reach(world:String, id:String):Bool
		{
			var key:String = '$world::$id';
			if (reached.exists(key)) return false;
			reached.set(key, true);
			reachedList.push([world, id]);
			return true;
		}

		function addReturn(world:String, entry:Array<String>):Bool
		{
			if (entry == null) return false;
			var list:Array<Array<String>> = returnTo.exists(world) ? returnTo.get(world) : [];
			if (Lambda.exists(list, e -> e[0] == entry[0] && e[1] == entry[1])) return false;
			list.push(entry);
			returnTo.set(world, list);
			return true;
		}

		// entrar a un mundo "desde cero" (castillo, o warp/salida sin pareja): getCurrentNode()
		function enterFresh(world:String):Bool
		{
			var file:OverworldFile = fileOf(world);
			if (file == null) return false;

			var start:OverworldNodeFile = findNode(file, file.startNode);
			if (start == null || !opened(world, file, start))
			{
				start = Lambda.find(file.nodes, n -> n.type != 'exit' && opened(world, file, n));
				if (start == null) start = Lambda.find(file.nodes, n -> opened(world, file, n));
			}
			return start != null && reach(world, start.id);
		}

		// los mapas con un castillo que lleva a `world` (con la version del editor si es uno de ellos)
		var allWorlds:Array<String> = listWorlds().copy();
		if (editedName != null && !allWorlds.contains(editedName)) allWorlds.push(editedName);
		function parentsSim(world:String):Array<Array<String>>
		{
			var result:Array<Array<String>> = [];
			for (name in allWorlds)
			{
				var file:OverworldFile = name == world ? null : fileOf(name);
				if (file == null) continue;
				for (node in file.nodes)
					if (node.type == 'world' && node.world == world) result.push([name, node.id]);
			}
			return result;
		}

		// los mapas de fuera de `world` segun por donde se ha entrado (la pila del juego, de todas las formas)
		function ancestorsOf(world:String):Array<String>
		{
			var result:Array<String> = [];
			var pending:Array<String> = [world];
			while (pending.length > 0)
			{
				var current:String = pending.pop();
				if (!returnTo.exists(current)) continue;
				for (entry in returnTo.get(current))
				{
					if (result.contains(entry[0])) continue;
					result.push(entry[0]);
					pending.push(entry[0]);
				}
			}
			return result;
		}

		// sin pila (tras un warp), la salida vuelve al primer mapa con castillo hacia el (findParentWorld)
		function firstParent(world:String):Array<String>
		{
			var parents:Array<Array<String>> = parentsSim(world);
			return parents.length > 0 ? parents[0] : null;
		}

		var first:String = gameStartWorld();
		if (fileOf(first) == null) return reached;
		enterFresh(first);

		var changed:Bool = true;
		while (changed)
		{
			changed = false;

			// andar por cada mundo desde todo lo alcanzado (sin atravesar salidas)
			var index:Int = 0;
			while (index < reachedList.length)
			{
				var world:String = reachedList[index][0];
				var id:String = reachedList[index][1];
				index++;

				var file:OverworldFile = fileOf(world);
				var here:OverworldNodeFile = findNode(file, id);
				if (here == null) continue;

				// de una salida solo se sale andando si es la puerta por la que se ha llegado
				if (here.type == 'exit' && !reached.exists('$world::${id}::door')) continue;

				for (pth in file.paths)
				{
					var otherId:String = (pth.a == id) ? pth.b : ((pth.b == id) ? pth.a : null);
					if (otherId == null || reached.exists('$world::$otherId')) continue;
					var other:OverworldNodeFile = findNode(file, otherId);
					if (other != null && opened(world, file, other) && pathOpened(world, file, pth) && reach(world, otherId)) changed = true;
				}
			}

			// lo pisado se completa (todo antes de cruzar ninguna puerta: un jugador puede hacerlo)
			for (entry in reachedList)
			{
				var node:OverworldNodeFile = findNode(fileOf(entry[0]), entry[1]);
				// niveles y puertas con llave (se da por hecho que la llave se puede ganar)
				if (node != null && (node.type == 'level' || node.type == 'door') && canBeCompleted(node) && !done.exists('${entry[0]}::${node.id}'))
				{
					done.set('${entry[0]}::${node.id}', true);
					changed = true;
				}
			}

			// y cada puerta lleva a otro mundo
			for (entry in reachedList.copy())
			{
				var world:String = entry[0];
				var file:OverworldFile = fileOf(world);
				var node:OverworldNodeFile = findNode(file, entry[1]);
				if (node == null) continue;

				var target:String = node.world;
				var hasTarget:Bool = target != null && target.length > 0 && target != world && fileOf(target) != null;
				if (node.type == 'world' && hasTarget)
				{
					if (enterFresh(target)) changed = true;
					if (!ancestorsOf(world).contains(target) && addReturn(target, [world, node.id])) changed = true;
				}
				else if (node.type == 'warp' && hasTarget)
				{
					// como una tuberia: se sale encima de su pareja si esta abierta, y sin pila
					var dest:OverworldFile = fileOf(target);
					var partner:OverworldNodeFile = partnerOf(world, node, dest);
					if (partner != null && opened(target, dest, partner))
					{
						if (reach(target, partner.id)) changed = true;
						if (partner.type == 'exit') reached.set('$target::${partner.id}::door', true); // sale a pie por ella
					}
					else if (enterFresh(target)) changed = true;
					if (addReturn(target, firstParent(target))) changed = true;
				}
				else if (node.type == 'exit' && hasTarget)
				{
					// de lado: se entra andando por la salida de alli que apunta de vuelta
					var dest:OverworldFile = fileOf(target);
					var back:OverworldNodeFile = partnerOf(world, node, dest);
					var door:OverworldNodeFile = (back != null && opened(target, dest, back)) ? back : null;

					// la primera vez que se puede pisar esta salida, aunque se haya completado todo lo
					// alcanzable, su puerta de vuelta sigue cerrada: BF llegaria alli a su nodo inicial
					var exitKey:String = '$world::${node.id}';
					if (!seenExits.exists(exitKey))
					{
						seenExits.set(exitKey, true);
						if (door == null && closedDoors != null && back != null)
							closedDoors.push(exitKey);
					}
					if (door != null)
					{
						if (reach(target, door.id)) changed = true;
						reached.set('$target::${door.id}::door', true);
					}
					else if (enterFresh(target)) changed = true;

					// la pila al pasar de lado (como leaveWorld): si el destino es submundo de un mapa
					// de la pila, se vuelve a ese mapa; si es submundo de otro, a su primer padre; si no
					// es submundo de nadie, la pila sigue igual
					var parents:Array<Array<String>> = parentsSim(target);
					var mine:Array<Array<String>> = returnTo.exists(world) ? returnTo.get(world) : [];
					if (parents.length < 1)
					{
						for (back in mine.copy()) if (addReturn(target, back)) changed = true;
					}
					else
					{
						var viaStack:Bool = false;
						for (back in mine.copy())
						{
							for (parent in parents)
							{
								if (parent[0] != back[0]) continue;
								viaStack = true;
								if (addReturn(target, parent)) changed = true;
							}
						}
						if (!viaStack && addReturn(target, parents[0])) changed = true;
					}
				}
				else if (node.type == 'exit')
				{
					// sin destino: de vuelta al castillo por el que se entro (si no esta abierto, BF
					// aparece en el nodo inicial de alli, como en getCurrentNode). Sin pila, al primero.
					var backs:Array<Array<String>> = returnTo.exists(world) ? returnTo.get(world).copy() : [];
					if (backs.length < 1)
					{
						var parent:Array<String> = firstParent(world);
						if (parent != null) backs.push(parent);
					}
					for (back in backs)
					{
						var parentFile:OverworldFile = fileOf(back[0]);
						var castle:OverworldNodeFile = findNode(parentFile, back[1]);
						if (parentFile == null) continue;
						if (castle != null && opened(back[0], parentFile, castle)) { if (reach(back[0], back[1])) changed = true; }
						else if (enterFresh(back[0])) changed = true;
					}
				}
			}
		}

		// fuera las marcas auxiliares de puertas
		for (key in [for (key in reached.keys()) key])
			if (key.endsWith('::door')) reached.remove(key);
		return reached;
	}

	// ------------------------------------------------------------- llaves
	/**
	 * Las llaves que tiene el jugador: un inventario de toda la partida (no de un mundo), guardado en
	 * FlxG.save.data.overworldKeys. Se ganan en las canciones (p. ej. la de Bad Day) y abren las puertas
	 * ('door') que las piden; mas adelante las venderan las tiendas de Gaster y decidiran el final.
	 */
	public static function hasKey(id:String):Bool
	{
		if (id == null || id.length < 1) return false;
		if (testKeys.contains(id)) return true;
		var keys:Dynamic = FlxG.save.data.overworldKeys;
		return keys != null && Reflect.field(keys, id) == true;
	}

	/**
	 * EXP: la moneda de las tiendas de Gaster (como el "EXP" de Friday Night Dustin'). Se guarda en la partida
	 * (FlxG.save.data.overworldXP) y se escribe al momento, para no perderla si se cierra el juego.
	 */
	public static function getXP():Int
	{
		var xp:Dynamic = FlxG.save.data.overworldXP;
		return xp == null ? 0 : Std.int(xp);
	}

	public static function addXP(amount:Int)
	{
		FlxG.save.data.overworldXP = Std.int(Math.max(0, getXP() + amount));
		FlxG.save.flush();
	}

	/**
	 * Da la EXP de superar un nivel (14/12/2026, peticion del usuario): la de su cancion (SongRewards) la primera vez y solo
	 * una parte las demas; con la carta naranja, un 20% mas. La lista de las que ya la dieron entera
	 * (FlxG.save.data.overworldXPGiven, "song::cancion"; hasta el 19/12/2026 iba por nodo) no se borra al reiniciar un mundo
	 * con R. El remix es otra cancion: da la suya. Devuelve la EXP dada.
	 */
	public static function awardLevelXP(song:String, ?multiplier:Float = 1, ?bonus:Int = 0):Int
	{
		var first:Bool = !gaveXP(song);
		if (first) xpGiven().push(xpKey(song));
		var amount:Float = first ? SongRewards.firstXP(song) : SongRewards.repeatXP(song);
		amount *= multiplier; // los objetos en uso: monedas, calavera y la de dos caras (Items.expMultiplier)
		var total:Int = Math.round(amount) + bonus; // y la EXP fija de los objetos (Items.bonusXP), aparte
		addXP(total); // tambien guarda la lista
		return total;
	}

	static inline function xpKey(song:String):String
		return 'song::' + Paths.formatToSongPath(song);

	static function xpGiven():Array<String>
	{
		var data:Dynamic = FlxG.save.data;
		if (data.overworldXPGiven == null || !Std.isOfType(data.overworldXPGiven, Array)) data.overworldXPGiven = [];
		return data.overworldXPGiven;
	}

	/** Si una cancion ya dio su EXP entera: desde entonces da solo una parte. */
	public static function gaveXP(song:String):Bool
		return xpGiven().contains(xpKey(song));

	/** La imagen de los palacios de los interruptores: un color por animacion. */
	public static inline final SWITCH_IMAGE:String = 'overworld/nodes/smw_switch';

	/** La carta que da un nodo (el color de su interruptor), o null si no es un interruptor. */
	public static function switchCard(node:OverworldNodeFile):String
	{
		if (node == null || node.type != 'level' || node.image != SWITCH_IMAGE) return null;
		return Cards.info(node.anim) != null ? node.anim : null;
	}

	/** Llaves de prueba (debug, `-test-key <llave>`): cuentan como tenidas pero no se guardan. */
	public static var testKeys:Array<String> = [];
	/** Nodos superados de prueba (debug, `-reveal <nodo>`): "mundo::nodo"; tampoco se guardan. */
	public static var testCompleted:Array<String> = [];
	/** Los mundos pisados con `-shot`, que no guarda la partida: solo en memoria. */
	public static var testVisited:Array<String> = [];

	public static function giveKey(id:String)
	{
		if (id == null || id.length < 1 || hasKey(id)) return;
		if (FlxG.save.data.overworldKeys == null) FlxG.save.data.overworldKeys = {};
		Reflect.setField(FlxG.save.data.overworldKeys, id, true);
		FlxG.save.flush();
	}

	/** Quita una llave (las pruebas automaticas la devuelven a como estaba). */
	public static function takeKey(id:String)
	{
		var keys:Dynamic = FlxG.save.data.overworldKeys;
		if (keys == null || !Reflect.hasField(keys, id)) return;
		Reflect.deleteField(keys, id);
		FlxG.save.flush();
	}

	/** Un tile pintado desde la paleta: un fotograma concreto ("tile0042", "w1_0007") y 0 FPS. */
	public static function isPaintedTile(data:OverworldSpriteFile):Bool
		return data.fps == 0 && data.anim != null && ~/[0-9]$/.match(data.anim);

	/**
	 * Donde se dibuja un decorado respecto a BF: 'front' (encima de todo), 'ground' (debajo de todo: el suelo) o
	 * 'ysort' (ordenado por su base con BF, los caminos, los nodos y los demas decorados 'ysort'). Por defecto los
	 * tiles sueltos son suelo y los objetos enteros, las piezas y lo animado, por altura.
	 */
	public static function depthOf(data:OverworldSpriteFile):String
	{
		if (data.front) return 'front';
		if (data.depth == 'ground' || data.depth == 'ysort') return data.depth;
		return isLooseTile(data) ? 'ground' : 'ysort';
	}

	/** Nodos que van siempre encima de los decorados (no se ordenan por altura): el vacio de la tienda de Gaster. */
	public static function isOverlayNodeImage(image:String):Bool
		return image != null && image.indexOf('gb_void') > -1;

	/** Un tile suelto (de ninguna pieza): el terreno, la capa TILES del editor. */
	public static function isLooseTile(data:OverworldSpriteFile):Bool
		return (data.piece == null || data.piece.length < 1) && isPaintedTile(data);

	/** Los avisos en texto legible (lista vacia = todo correcto), sin los pendientes. Ver checkWorldProblems(). */
	public static function checkWorld(file:OverworldFile, ?name:String):Array<String>
		return [for (problem in checkWorldProblems(file, name)) if (problem.pending != true) problem.text];

	/** Los pendientes: warps y salidas hacia mundos que todavia no existen (no son fallos). */
	public static function pendingWorlds(file:OverworldFile, ?name:String):Array<String>
		return [for (problem in checkWorldProblems(file, name)) if (problem.pending == true) problem.text];

	/**
	 * Revisa el mundo y devuelve sus avisos, cada uno con el nodo al que se refiere (null si es
	 * del mundo entero), para que el editor pueda marcarlos en el mapa.
	 * Mira referencias rotas e IDs repetidos, y con simulateReachable() detecta nodos a los
	 * que nunca se puede llegar aunque tengan a alguien que los desbloquee. Con `name`, ademas
	 * avisa si es un submundo sin ninguna salida.
	 */
	public static function checkWorldProblems(file:OverworldFile, ?name:String):Array<OverworldProblem>
	{
		var problems:Array<OverworldProblem> = [];
		if (file == null || file.nodes.length < 1)
		{
			problems.push({node: null, text: 'El mundo no tiene ningun nodo.'});
			return problems;
		}

		// nodos que ya tienen un aviso concreto: no se repiten como "inalcanzable"
		var flagged:Map<String, Bool> = new Map<String, Bool>();
		inline function warn(id:String, text:String)
		{
			problems.push({node: id, text: text});
			if (id != null) flagged.set(id, true);
		}

		// aviso que se marca en un nodo pero no le quita el de "inalcanzable" (es de un camino suyo)
		inline function note(id:String, text:String)
			problems.push({node: id, text: text});

		// destino por hacer: se apunta aparte (ver OverworldProblem.pending). Tampoco se avisa de que no se
		// llega a el: un warp hacia un mundo por hacer esta cerrado hasta que ese mundo tenga su pareja
		inline function pending(id:String, text:String)
		{
			problems.push({node: id, text: text, pending: true});
			if (id != null) flagged.set(id, true);
		}

		var counts:Map<String, Int> = new Map<String, Int>();
		for (node in file.nodes)
		{
			if (!isValidNodeId(node.id))
			{
				warn(node.id, 'Hay un nodo con un ID no valido ("${node.id}").');
				continue;
			}
			counts.set(node.id, counts.exists(node.id) ? counts.get(node.id) + 1 : 1);
		}
		for (id => count in counts)
			if (count > 1) warn(id, '"$id": ID repetido en $count nodos.');

		var linked:Map<String, Bool> = new Map<String, Bool>();
		var pairs:Map<String, Bool> = new Map<String, Bool>();
		var hidden:Map<String, Bool> = new Map<String, Bool>();
		for (spr in file.sprites)
			if (spr.opensWith != null && spr.opensWith.length > 0) hidden.set(spr.opensWith, true);
		for (spr in file.sprites)
			if (spr.closesWith != null && spr.closesWith.length > 0 && closerOf(name, spr) == null)
				note(null, 'Hay un decorado que se quita al abrirse "${spr.closesWith}", que no existe, asi que esta siempre.');
		for (id in hidden.keys())
			if (!counts.exists(id)) note(null, 'Hay decorados que salen al abrirse "$id", que no existe, asi que no se ven nunca.');

		for (pth in file.paths)
		{
			if (!counts.exists(pth.a) || !counts.exists(pth.b))
			{
				note(counts.exists(pth.a) ? pth.a : (counts.exists(pth.b) ? pth.b : null), 'Camino ${pth.a} <-> ${pth.b}: apunta a un nodo que no existe.');
				continue;
			}
			if (pth.a == pth.b)
			{
				warn(pth.a, 'Camino de "${pth.a}" a si mismo.');
				continue;
			}

			var key:String = pth.a < pth.b ? '${pth.a}|${pth.b}' : '${pth.b}|${pth.a}';
			if (pairs.exists(key)) note(pth.a, 'Camino ${pth.a} <-> ${pth.b} repetido.');

			// camino con condicion propia: quien lo abre tiene que existir y poder completarse
			if (pth.unlockedBy == EITHER_END)
			{
				if (!Lambda.exists(file.nodes, n -> (n.id == pth.a || n.id == pth.b) && canBeCompleted(n)))
					note(pth.a, 'Camino ${pth.a} <-> ${pth.b}: lo abre completar uno de sus dos nodos, pero ninguno se completa.');
				if (pth.secretFrom != null && pth.secretFrom != pth.a && pth.secretFrom != pth.b)
					note(pth.a, 'Camino ${pth.a} <-> ${pth.b}: es secreto desde "${pth.secretFrom}", que no es ninguna de sus puntas.');
			}
			else if (pth.unlockedBy != null && pth.unlockedBy.length > 0)
			{
				var by:OverworldNodeFile = findNode(file, pth.unlockedBy);
				if (by == null) note(pth.a, 'Camino ${pth.a} <-> ${pth.b}: lo abre "${pth.unlockedBy}", que no existe, asi que no se abre nunca.');
				else if (!canBeCompleted(by)) note(by.id, 'Camino ${pth.a} <-> ${pth.b}: lo abre "${by.id}", que es "${by.type}" y nunca se completa.');
				else if (pth.secret && by.type != 'level') note(by.id, 'Camino ${pth.a} <-> ${pth.b}: lo abre la salida secreta de "${by.id}", pero solo un nivel tiene salida secreta.');
			}
			pairs.set(key, true);
			linked.set(pth.a, true);
			linked.set(pth.b, true);
		}

		for (node in file.nodes)
		{
			if (!linked.exists(node.id) && file.nodes.length > 1)
				warn(node.id, '"${node.id}": sin caminos, BF no puede llegar ni salir.');

			// un warp hacia un mundo por hacer se abrira cuando ese mundo tenga su pareja: es un pendiente
			var waitsForWorld:Bool = node.type == 'warp' && node.world != null && node.world.length > 0 && loadCached(node.world) == null;
			if (!waitsForWorld && !hasOpener(file, node, name))
				warn(node.id, '"${node.id}": bloqueado y nadie lo desbloquea.');

			// "se abre con N superados": tiene que haber al menos N cosas que superar (sin contarse el)
			if (node.needLevels > 0 && node.unlocked && node.id != file.startNode)
				note(node.id, '"${node.id}": se abre con ${node.needLevels} superados, pero ya empieza abierto, asi que la regla no hace nada.');
			if (node.needLevels > 0)
			{
				var available:Int = 0;
				for (other in file.nodes)
					if (other != node && canBeCompleted(other) && other.type != 'door' && !(name != null && isBackLink(name, other))) available++;
				if (available < node.needLevels)
					warn(node.id, '"${node.id}": se abre con ${node.needLevels} superados, pero en este mundo solo hay $available que superar.');
			}

			// salida secreta: solo la tiene un nivel, y lo que abre tiene que existir
			if (node.secretUnlocks != null && node.secretUnlocks.length > 0)
			{
				if (node.type != 'level' || !canBeCompleted(node))
					warn(node.id, '"${node.id}": solo un nivel con cancion tiene salida secreta, asi que sus desbloqueos secretos no abren nada.');
				for (target in node.secretUnlocks)
				{
					if (target == node.id) warn(node.id, '"${node.id}": su salida secreta lo desbloquea a el mismo.');
					else if (!counts.exists(target)) warn(node.id, '"${node.id}": su salida secreta desbloquea "$target", que no existe.');
				}
			}

			// estrellas: solo las tiene un nivel con cancion; cada tipo, una vez (su clave de progreso es el tipo, o tipo#id)
			if (node.missions != null && node.missions.length > 0)
			{
				if (stars(node).length < 1) warn(node.id, '"${node.id}": solo un nivel con cancion tiene estrellas, asi que sus misiones no hacen nada.');
				var types:Array<String> = [];
				for (star in node.missions)
				{
					if (!MISSION_TYPES.contains(star.type)) warn(node.id, '"${node.id}": mision "${star.type}" desconocida (${MISSION_TYPES.join(', ')}).');
					else if (types.contains(starName(star)))
						warn(node.id, '"${node.id}": tiene dos misiones "${starName(star)}" y solo cuenta una (ponles un id distinto: "id").');
					types.push(starName(star));
					if (star.type == 'remix' && (node.remix == null || node.remix.length < 1)) warn(node.id, '"${node.id}": pide superar el remix, pero no tiene remix.');
					if (star.type == 'key' && (star.key == null || star.key.length < 1)) warn(node.id, '"${node.id}": pide una llave sin decir cual.');
					if (star.type == 'with' && (star.key == null || (Items.info(star.key) == null && Cards.info(star.key) == null)))
						warn(node.id, '"${node.id}": pide ganar llevando "${star.key}", que no es un objeto ni una carta.');
					if (['combo', 'bad', 'steady', 'gauge', 'own', 'holds', 'ghost'].contains(star.type) && (star.value == null || star.value < 0))
						warn(node.id, '"${node.id}": la mision "${star.type}" necesita un numero (0 o mas).');
					if (star.type == 'danmaku' && (node.danmaku == null || node.danmaku.length < 1 || !DanmakuData.exists(node.danmaku)))
						warn(node.id, '"${node.id}": pide vencer el danmaku, pero no tiene un nivel danmaku que exista (campo "danmaku").');
					if (star.type == 'accuracy' && (star.value == null || star.value < 0 || star.value >= 100))
						warn(node.id, '"${node.id}": la precision tiene que ser de 0 a 99 (hay que pasar de ella).');
					if (star.type == 'misses' && (star.value == null || star.value < 1))
						warn(node.id, '"${node.id}": pide menos de ${star.value} fallos, que no se puede.');
					if ((star.type == 'hearts' || star.type == 'sloppy') && (star.value == null || star.value < 0))
						warn(node.id, '"${node.id}": la mision "${star.type}" necesita un numero (0 o mas).');
					if (star.type == 'health' && (star.value == null || star.value < 0 || star.value >= 100))
						warn(node.id, '"${node.id}": la vida tiene que ser de 0 a 99 (hay que pasar de ella).');
				}
			}
			if (node.item != null && node.item.length > 0)
			{
				if (stars(node).length < 1) warn(node.id, '"${node.id}": da un objeto con sus estrellas, pero no tiene ninguna.');
				if (Items.info(node.item) == null) warn(node.id, '"${node.id}": el objeto "${node.item}" no existe (backend/Items.hx).');
			}

			if (node.keyItem != null && node.keyItem.length > 0)
			{
				if (stars(node).length < 1) warn(node.id, '"${node.id}": da un key item con sus estrellas, pero no tiene ninguna.');
				if (Items.keyInfo(node.keyItem) == null) warn(node.id, '"${node.id}": el key item "${node.keyItem}" no existe (backend/Items.hx).');
				if (node.item != null && node.item.length > 0) warn(node.id, '"${node.id}": da un objeto y un key item; en el menu previo solo se ve el key item.');
			}

			if (node.note != null && node.note.length > 0)
			{
				if (stars(node).length < 1) warn(node.id, '"${node.id}": da una nota con sus estrellas, pero no tiene ninguna.');
				if (node.item != null && node.item.length > 0) warn(node.id, '"${node.id}": da un objeto y una nota; en el menu previo solo se ve el objeto.');
				if (!Lambda.exists(states.CodesState.loadCodes(), entry -> entry.code == node.note && entry.note))
					warn(node.id, '"${node.id}": el codigo "${node.note}" de su nota no esta en data/codes.json con "note": true.');
			}

			// warp: tuberia de ida y vuelta con un warp del mundo destino que apunte aqui
			if (node.type == 'warp')
			{
				var dest:OverworldFile = (node.world != null && node.world.length > 0) ? loadCached(node.world) : null;
				var partner:OverworldNodeFile = (dest != null && name != null) ? partnerOf(name, node) : null;
				if (node.world == null || node.world.length < 1) warn(node.id, '"${node.id}": el warp no tiene mundo destino.');
				else if (dest == null) pending(node.id, '"${node.id}": lleva a "${node.world}", un mundo que todavia no existe.');
				else if (name != null && partner == null)
					warn(node.id, '"${node.id}": "${node.world}" no tiene ningun warp que vuelva aqui, asi que BF aparecera alli en su nodo inicial.');
				// los dos extremos esperando al otro: ninguno se abre nunca
				else if (partner != null && !node.unlocked && !anyoneUnlocks(file, node.id) && node.needLevels <= 0
					&& !partner.unlocked && !anyoneUnlocks(dest, partner.id) && partner.needLevels <= 0)
					warn(node.id, '"${node.id}": ni este warp ni su pareja de "${node.world}" se abren nunca: que algo desbloquee uno de los dos (p. ej. el castillo).');
				// regla del usuario (07/12/2026; sustituye a la del 16/11/2026, "la que abre el castillo es gris"): cada
				// mundo tiene una sola tuberia gris y es la que va al mundo principal; las verdes van a otros mundos
				if (isGrayPipe(node.image) && name != HUB_WORLD)
				{
					if (node.world != HUB_WORLD && exists(HUB_WORLD))
						warn(node.id, '"${node.id}": las tuberias grises solo van al mundo principal ("$HUB_WORLD"); para otro mundo, una verde (overworld/pipe).');
					var first:OverworldNodeFile = Lambda.find(file.nodes, n -> n.type == 'warp' && isGrayPipe(n.image));
					if (first != null && first != node)
						warn(node.id, '"${node.id}": ya hay una tuberia gris en este mundo ("${first.id}"); solo puede haber una.');
				}
			}

			if (node.type == 'level' && (node.song == null || node.song.length < 1))
				warn(node.id, '"${node.id}": es un nivel sin cancion.');
			if (node.type == 'level' && node.nextSong != null && node.nextSong.length > 0 && Paths.formatToSongPath(node.nextSong) == Paths.formatToSongPath(node.song))
				warn(node.id, '"${node.id}": detras de su cancion va otra vez la misma.');
			if (node.type == 'door' && (node.key == null || node.key.length < 1))
				warn(node.id, '"${node.id}": es una puerta sin "Llave": no se abre nunca.');
			if (node.type == 'shop' && (node.shop == null || node.shop.length < 1))
				warn(node.id, '"${node.id}": es una tienda sin "Tienda": no lleva a ninguna.');
			if (node.danmaku != null && node.danmaku.length > 0 && !DanmakuData.exists(node.danmaku))
				warn(node.id, '"${node.id}": su nivel danmaku "${node.danmaku}" no existe (data/danmaku/${node.danmaku}.json).');

			if (node.type == 'world')
			{
				var target:OverworldFile = (node.world != null && node.world.length > 0) ? loadCached(node.world) : null;
				if (target == null) warn(node.id, '"${node.id}": apunta a un mundo que no existe.');
				else if (name != null && node.world == name)
					warn(node.id, '"${node.id}": lleva a este mismo mundo, asi que nunca se completa.');
				else if (!Lambda.exists(target.nodes, n -> canBeCompleted(n)))
					warn(node.id, '"${node.id}": el mundo "${node.world}" no tiene nada que superar, asi que este nodo nunca se completa.');
				// dos nodos 'world' que se apuntan entre si: el padre pareceria hijo de su hijo
				else if (name != null && Lambda.exists(target.nodes, n -> n.type == 'world' && n.world == name))
					warn(node.id, '"${node.id}": "${node.world}" tiene a su vez un nodo "world" que vuelve aqui. Para volver de un submundo usa una salida "exit" sin destino.');
				// el castillo solo se completa si se puede superar todo lo de dentro
				else if (!worldClearable(node.world, name != null ? [name] : []))
					warn(node.id, '"${node.id}": "${node.world}" no se puede superar entero (tiene algo inalcanzable dentro), asi que este nodo nunca se completa ni abre lo suyo.');
			}

			// dos warps (o dos salidas con destino) hacia el mismo mundo: hay que decir cual va con cual (`pair`), o las dos
			// llevarian a la misma puerta de alli
			if ((node.type == 'warp' || node.type == 'exit') && node.world != null && node.world.length > 0)
			{
				var named:Bool = node.pair != null && node.pair.length > 0;
				if (named && name != null && loadCached(node.world) != null && partnerOf(name, node) == null)
					warn(node.id, '"${node.id}": su pareja "${node.pair}" no existe en "${node.world}" o no es una puerta que vuelva aqui.');
				var first:OverworldNodeFile = Lambda.find(file.nodes, n -> n.type == node.type && n.world == node.world
					&& (n.pair == null || n.pair.length < 1 || n.pair == node.pair));
				if (first != null && first != node && (!named || first.pair == node.pair))
					warn(node.id, '"${node.id}": ya hay otro ${node.type} hacia "${node.world}" ("${first.id}"). Di en "Pareja" con cual va cada uno.');
			}

			// salida con destino: transicion de lado a otro mundo
			if (node.type == 'exit' && node.world != null && node.world.length > 0)
			{
				var dest:OverworldFile = loadCached(node.world);
				var back:OverworldNodeFile = (dest != null && name != null) ? partnerOf(name, node) : null;
				if (dest == null) pending(node.id, '"${node.id}": la salida lleva a "${node.world}", un mundo que todavia no existe.');
				else if (name != null && back == null)
					warn(node.id, '"${node.id}": "${node.world}" no tiene ninguna salida de vuelta hacia aqui, asi que BF aparecera alli en su nodo inicial.');
			}

			// salida sin destino: vuelve al mapa de fuera, que sale de la pila o del castillo que lleva
			// aqui. Si no hay castillo ni se llega de lado desde otro mapa, no tiene a donde volver.
			if (node.type == 'exit' && (node.world == null || node.world.length < 1) && name != null
				&& parentsOf(name).length < 1 && nodesInto(name, 'exit').length < 1)
				warn(node.id, '"${node.id}": salida sin "Mundo destino", pero ningun castillo lleva a este mundo: no sabria a donde volver.');

			if (node.unlocks == null || node.unlocks.length < 1) continue;

			for (target in node.unlocks)
			{
				if (target == node.id) warn(node.id, '"${node.id}": se desbloquea a si mismo.');
				else if (!counts.exists(target)) warn(node.id, '"${node.id}": desbloquea "$target", que no existe.');
			}

			if (!canBeCompleted(node))
				warn(node.id, '"${node.id}": es "${node.type}" y nunca se completa, asi que no desbloquea nada.');
		}

		// un submundo sin salida deja a BF encerrado: ESC ya no saca de el
		if (name != null && !Lambda.exists(file.nodes, n -> n.type == 'exit'))
		{
			var parent:Array<String> = findParentWorld(name);
			if (parent != null)
				warn(null, 'Es un submundo (se entra desde "${parent[0]}") y no tiene ningun nodo "exit": BF no podria salir.');
		}

		// un submundo con castillos en varios mapas: superarlo completa todos, y una salida sin
		// pila (tras llegar por un warp) vuelve siempre al primero
		if (name != null)
		{
			var parentNames:Array<String> = [];
			for (parent in parentsOf(name))
				if (!parentNames.contains(parent[0])) parentNames.push(parent[0]);
			if (parentNames.length > 1)
				warn(null, 'Se entra a este mundo desde varios mapas (${parentNames.join(', ')}): superarlo completa los castillos de todos, y una salida sin destino vuelve a "${parentNames[0]}" si no se entro por un castillo.');
		}

		var start:OverworldNodeFile = findNode(file, file.startNode);
		if (start == null) warn(null, 'El nodo inicial "${file.startNode}" no existe.');
		else if (!openAtStart(file, name, start)) warn(start.id, 'El nodo inicial "${start.id}" no esta desbloqueado al empezar.');
		else if (start.type == 'exit') warn(start.id, 'El nodo inicial "${start.id}" es una salida: BF apareceria en ella (suelen estar fuera de pantalla).');

		if (firstStartNode(file, name) == null)
		{
			warn(null, 'Ningun nodo esta desbloqueado al empezar: BF no tiene donde aparecer.');
			return problems;
		}

		clearableCache.clear(); // los submundos se miran de nuevo en cada revision
		var reached:Map<String, Bool> = simulateReachable(file, name);
		for (node in file.nodes)
			if (!reached.exists(node.id) && !flagged.exists(node.id))
			{
				problems.push({node: node.id, text: '"${node.id}": inalcanzable aunque completes todo lo que se puede.'});
				flagged.set(node.id, true);
			}

		// la partida entera, mundo a mundo: encuentra lo que solo se abre desde otro mundo al que
		// no se llega antes (p. ej. un warp que solo abre un nivel al que solo se llega por el)
		var first:String = gameStartWorld();
		if (name != null && (name == first || exists(first)))
		{
			var closedDoors:Array<String> = [];
			var game:Map<String, Bool> = simulateGame(name, file, closedDoors);
			for (node in file.nodes)
			{
				if (!closedDoors.contains('$name::${node.id}')) continue;
				var back:OverworldNodeFile = partnerOf(name, node);
				note(node.id, '"${node.id}": se puede pisar antes de que se abra su salida de vuelta en "${node.world}"'
					+ (back != null ? ' ("${back.id}")' : '') + ': BF llegaria alli a su nodo inicial.');
			}
			if (!Lambda.exists(file.nodes, n -> game.exists('$name::${n.id}')))
				note(null, 'Jugando desde el principio (desde "$first") nunca se llega a este mundo: enlazalo con un castillo, una salida o un warp.');
			else
			{
				for (node in file.nodes)
					if (!flagged.exists(node.id) && !game.exists('$name::${node.id}'))
						problems.push({node: node.id, text: '"${node.id}": jugando desde el principio nunca se llega (lo que lo abre esta en otro mundo al que no se llega antes, o se espera a si mismo).'});
			}
		}

		return problems;
	}

	// ------------------------------------------------------------------ listados

	/** Los mundos que hay en disco (en cache hasta el siguiente clearWorldCache). No modificar la lista. */
	public static function listWorlds():Array<String>
	{
		if (worldListCache == null) worldListCache = readWorldList();
		return worldListCache;
	}

	static function readWorldList():Array<String>
	{
		var list:Array<String> = [];
		#if sys
		for (dir in Mods.directoriesWithFile(Paths.getSharedPath(), '$FOLDER/'))
		{
			for (file in FileSystem.readDirectory(dir))
			{
				if (!file.toLowerCase().endsWith('.json')) continue;

				var name:String = file.substr(0, file.length - 5);
				if (!list.contains(name)) list.push(name);
			}
		}
		#end
		sortStrings(list);
		return list;
	}

	public static function listImages(?folder:String = 'overworld'):Array<String>
	{
		var list:Array<String> = [];
		#if sys
		for (dir in Mods.directoriesWithFile(Paths.getSharedPath(), 'images/$folder/'))
			scanImages(dir, folder, list);
		#end
		sortStrings(list);
		return list;
	}

	#if sys
	static function scanImages(dir:String, prefix:String, list:Array<String>)
	{
		if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return;

		for (file in FileSystem.readDirectory(dir))
		{
			var full:String = dir + file;
			if (FileSystem.isDirectory(full)) scanImages(full + '/', '$prefix/$file', list);
			else if (file.toLowerCase().endsWith('.png'))
			{
				var key:String = '$prefix/' + file.substr(0, file.length - 4);
				if (!list.contains(key)) list.push(key);
			}
		}
	}
	#end

	static var animCache:Map<String, Array<String>> = new Map<String, Array<String>>();

	/**
	 * Prefijos de animacion de un atlas Sparrow (quita los digitos del final). Va en cache: el
	 * editor lo pide en cada seleccion, y un atlas de 2000 tiles es un XML grande de analizar.
	 * Se devuelve una copia para que quien la reciba pueda modificarla.
	 */
	public static function listAnimations(image:String):Array<String>
	{
		if (image == null || image.length < 1) return [];
		if (!animCache.exists(image)) animCache.set(image, readAnimations(image));
		return animCache.get(image).copy();
	}

	static function readAnimations(image:String):Array<String>
	{
		var list:Array<String> = [];
		var txt:String = Paths.getTextFromFile('images/$image.xml');
		if (txt == null) return list;

		var reg:EReg = ~/name="([^"]*)"/;
		var pos:Int = 0;
		while (pos < txt.length && reg.matchSub(txt, pos))
		{
			var matched:String = reg.matched(1);
			var found = reg.matchedPos();
			pos = found.pos + found.len;

			var end:Int = matched.length;
			while (end > 0)
			{
				var code:Null<Int> = matched.charCodeAt(end - 1);
				if (code != null && code >= 48 && code <= 57) end--;
				else break;
			}

			var prefix:String = matched.substr(0, end);
			if (prefix.length > 0 && !list.contains(prefix)) list.push(prefix);
		}
		return list;
	}

	// ------------------------------------------------- info y categoria de imagen

	static var infoCache:Map<String, OverworldImageInfo> = new Map<String, OverworldImageInfo>();

	public static function clearImageCache()
	{
		infoCache.clear();
		animCache.clear();
		atlasCache.clear();
		imageCache.clear();
		frameSizeCache.clear();
	}

	/** Por imagen: el tamaño sin recortar de cada fotograma de su atlas, por nombre. */
	static var frameSizeCache:Map<String, Map<String, Array<Int>>> = new Map<String, Map<String, Array<Int>>>();

	/**
	 * Tamaño [ancho, alto] del fotograma que enseña un sprite con esa animación (el primero cuyo nombre empieza por
	 * ella, como al cargarlo). imageInfo() da solo el del primer fotograma del atlas, que en una biblioteca de
	 * decorados de tamaños distintos no vale (en props/mm_forest es el lago, de 106 px: cada arbol hacia crecer el mapa).
	 */
	public static function frameSize(key:String, anim:String):Array<Int>
	{
		var info:OverworldImageInfo = imageInfo(key);
		var fallback:Array<Int> = [info.frameWidth, info.frameHeight];
		if (anim == null || anim.length < 1) return fallback;

		var frames:Map<String, Array<Int>> = frameSizeCache.get(key);
		if (frames == null)
		{
			frames = new Map<String, Array<Int>>();
			var xml:String = Paths.getTextFromFile('images/$key.xml');
			if (xml != null && xml.length > 0)
			{
				var tagReg:EReg = ~/<SubTexture[^>]*>/;
				var pos:Int = 0;
				while (pos < xml.length && tagReg.matchSub(xml, pos))
				{
					var tag:String = tagReg.matched(0);
					var found = tagReg.matchedPos();
					pos = found.pos + found.len;
					var name:String = attr(tag, 'name');
					if (name == null || frames.exists(name)) continue;
					var w:Null<Int> = Std.parseInt(attr(tag, 'frameWidth'));
					var h:Null<Int> = Std.parseInt(attr(tag, 'frameHeight'));
					if (w == null || h == null || w <= 0 || h <= 0)
					{
						w = Std.parseInt(attr(tag, 'width'));
						h = Std.parseInt(attr(tag, 'height'));
					}
					if (w != null && h != null) frames.set(name, [w, h]);
				}
			}
			frameSizeCache.set(key, frames);
		}

		if (frames.exists(anim)) return frames.get(anim);
		if (frames.exists(anim + '0000')) return frames.get(anim + '0000');
		for (name => size in frames)
			if (StringTools.startsWith(name, anim)) return size;
		return fallback;
	}

	static function attr(tag:String, name:String):String
	{
		var reg:EReg = new EReg('\\s' + name + '="([^"]*)"', '');
		return reg.match(tag) ? reg.matched(1) : null;
	}

	/** Tamaño, numero de frames y animaciones de una imagen (con o sin atlas). */
	public static function imageInfo(key:String):OverworldImageInfo
	{
		if (infoCache.exists(key)) return infoCache.get(key);

		var info:OverworldImageInfo = {width: 0, height: 0, frameWidth: 0, frameHeight: 0, frameCount: 0, anims: []};

		var xml:String = Paths.getTextFromFile('images/$key.xml');
		if (xml != null && xml.length > 0)
		{
			info.anims = listAnimations(key);

			// el frame sin recortar manda: es el tamaño "real" del dibujo
			var frameReg:EReg = ~/frameWidth="(-?[0-9]+)"[^>]*frameHeight="(-?[0-9]+)"/;
			if (frameReg.match(xml))
			{
				info.frameWidth = Std.parseInt(frameReg.matched(1));
				info.frameHeight = Std.parseInt(frameReg.matched(2));
			}

			if (info.frameWidth <= 0 || info.frameHeight <= 0)
			{
				var sizeReg:EReg = ~/ width="([0-9]+)"[^>]*height="([0-9]+)"/;
				if (sizeReg.match(xml))
				{
					info.frameWidth = Std.parseInt(sizeReg.matched(1));
					info.frameHeight = Std.parseInt(sizeReg.matched(2));
				}
			}

			var subReg:EReg = ~/<SubTexture/;
			var pos:Int = 0;
			while (pos < xml.length && subReg.matchSub(xml, pos))
			{
				info.frameCount++;
				var found = subReg.matchedPos();
				pos = found.pos + found.len;
			}
		}

		readPngSize(key, info);

		if (info.frameWidth <= 0 || info.frameHeight <= 0)
		{
			info.frameWidth = info.width;
			info.frameHeight = info.height;
		}
		if (info.frameCount < 1) info.frameCount = 1;

		infoCache.set(key, info);
		return info;
	}

	static function readPngSize(key:String, info:OverworldImageInfo)
	{
		#if sys
		var path:String = Paths.getPath('images/$key.png', IMAGE);
		if (!FileSystem.exists(path)) return;

		try
		{
			var bytes:haxe.io.Bytes = File.getBytes(path);
			if (bytes.length < 24) return;

			// cabecera IHDR de PNG: ancho y alto en big endian
			info.width = (bytes.get(16) << 24) | (bytes.get(17) << 16) | (bytes.get(18) << 8) | bytes.get(19);
			info.height = (bytes.get(20) << 24) | (bytes.get(21) << 16) | (bytes.get(22) << 8) | bytes.get(23);
		}
		catch (e:Dynamic) {}
		#end
	}

	/**
	 * Clasifica una imagen para poder filtrar los desplegables del editor:
	 * 'player' (tiene animaciones de andar), 'bg' (dibujo grande) o 'node' (el resto).
	 */
	public static function categoryOf(key:String):String
	{
		var info:OverworldImageInfo = imageInfo(key);

		for (anim in info.anims)
			if (anim.toLowerCase().indexOf('walk') > -1) return 'player';

		// lo de una carpeta "backgrounds" es fondo aunque sea pequeno (un mar en mosaico de 32x32)
		if (key.indexOf('backgrounds/') > -1) return 'bg';
		if (info.frameWidth >= 120 && info.frameHeight >= 90) return 'bg';
		return 'node';
	}

	public static function filterImages(images:Array<String>, category:String):Array<String>
	{
		var result:Array<String> = [];
		for (image in images)
			if (categoryOf(image) == category) result.push(image);
		return result;
	}

	// Si existe la imagen / su atlas, por clave. buildSprite lo pregunta por cada sprite, y con
	// miles de tiles pintados las comprobaciones de disco eran la mayor parte de cargar un mapa.
	static var atlasCache:Map<String, Bool> = new Map<String, Bool>();
	static var imageCache:Map<String, Bool> = new Map<String, Bool>();

	public static function hasAtlas(image:String):Bool
	{
		if (image == null || image.length < 1) return false;
		if (atlasCache.exists(image)) return atlasCache.get(image);

		var found:Bool = false;
		#if sys
		found = FileSystem.exists(Paths.getPath('images/$image.xml', TEXT));
		#end
		if (!found) found = Paths.fileExists('images/$image.xml', TEXT);
		atlasCache.set(image, found);
		return found;
	}

	public static function imageExists(image:String):Bool
	{
		if (image == null || image.length < 1) return false;
		if (imageCache.exists(image)) return imageCache.get(image);

		var found:Bool = false;
		#if sys
		found = FileSystem.exists(Paths.getPath('images/$image.png', IMAGE));
		#end
		if (!found) found = Paths.fileExists('images/$image.png', IMAGE);
		imageCache.set(image, found);
		return found;
	}

	public static function listSongs():Array<String>
	{
		var list:Array<String> = [];

		WeekData.reloadWeekFiles(null);
		for (weekName in WeekData.weeksList)
		{
			var week:WeekData = WeekData.weeksLoaded.get(weekName);
			if (week == null || week.songs == null) continue;

			for (raw in week.songs)
			{
				var songData:Array<Dynamic> = cast raw;
				if (songData == null || songData.length < 1) continue;

				var name:String = Paths.formatToSongPath(Std.string(songData[0]));
				if (name.length > 0 && !list.contains(name)) list.push(name);
			}
		}

		#if sys
		for (dir in Mods.directoriesWithFile(Paths.getSharedPath(), 'data/'))
		{
			for (file in FileSystem.readDirectory(dir))
			{
				var full:String = dir + file;
				if (!FileSystem.isDirectory(full)) continue;
				if (list.contains(file)) continue;

				// vale cualquier chart de la cancion, lleve sufijo de dificultad o no
				var lowerName:String = file.toLowerCase();
				for (chart in FileSystem.readDirectory(full))
				{
					var lowerChart:String = chart.toLowerCase();
					if (lowerChart.endsWith('.json') && lowerChart.startsWith(lowerName))
					{
						list.push(file);
						break;
					}
				}
			}
		}
		#end

		sortStrings(list);
		return list;
	}

	/** Solo las canciones que declara esa semana, en su orden. Sin semana, todas las de la build. */
	/**
	 * Canciones de una semana (sin semana: todas las de la build). En cache hasta el siguiente
	 * clearWorldCache(): el editor la pide en cada nodo que se elige, y leer todas las semanas y
	 * carpetas de charts cada vez se notaba.
	 */
	public static function listSongsOfWeek(week:String):Array<String>
	{
		var key:String = week == null ? '' : week;
		if (!songsCache.exists(key)) songsCache.set(key, readSongsOfWeek(week));
		return songsCache.get(key).copy();
	}

	static var songsCache:Map<String, Array<String>> = new Map<String, Array<String>>();

	static function readSongsOfWeek(week:String):Array<String>
	{
		if (week == null || week.length < 1) return listSongs();

		WeekData.reloadWeekFiles(null);

		var data:WeekData = WeekData.weeksLoaded.get(week);
		if (data == null || data.songs == null) return [];

		var list:Array<String> = [];
		for (raw in data.songs)
		{
			var songData:Array<Dynamic> = cast raw;
			if (songData == null || songData.length < 1) continue;

			var name:String = Paths.formatToSongPath(Std.string(songData[0]));
			if (name.length > 0 && !list.contains(name)) list.push(name);
		}

		return list;
	}

	public static function listWeeks():Array<String>
	{
		WeekData.reloadWeekFiles(null);
		return WeekData.weeksList.copy();
	}

	static function sortStrings(list:Array<String>)
		list.sort(function(a:String, b:String):Int return a < b ? -1 : (a > b ? 1 : 0));
}
