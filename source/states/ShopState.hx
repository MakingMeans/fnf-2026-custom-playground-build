package states;

import backend.Cards;
import backend.Items;
import backend.MapHints;
import backend.OfferingBox;
import backend.OverworldData;
import backend.Shops;
import backend.TaskKiller;
import objects.UndertaleUI;
import objects.shops.ShopSkin;

/**
 * Algo que se vende (data/gaster_shop/items.json). Lo que es un objeto del inventario (backend/Items.hx) va al inventario y se puede
 * comprar siempre; lo demas se compra una vez y se apunta en la partida (Cards.giveItem).
 */
typedef ShopItem =
{
	var id:String;
	var name:String;
	var price:Int;
	var text:String;
	@:optional var shop:Dynamic;    // solo en esa tienda (un texto) o en esas (una lista); sin el, en todas
	@:optional var stars:Int;       // el star power que hace falta para comprarlo (20/12/2026); sin el, nada
	@:optional var help:Array<String>; // los duenos que no dicen que lo tienen hasta ganarse su ayuda (Shops.won)
}

/**
 * Un tema de TALK. De sus versiones se dice la ultima cuyo requisito se cumple; si ninguna, el tema no sale. Con `chapters` (la historia, 25/12/2026) no se
 * salta ninguna: cada vez que se pregunta cuenta la siguiente de las que se pueden contar ya y, al acabarlas, vuelve a la primera.
 */
typedef ShopTopic =
{
	var name:String;
	var variants:Array<ShopVariant>;
	@:optional var chapters:Bool;
}

typedef ShopVariant =
{
	var lines:Array<ShopLine>;
	@:optional var stars:Int;     // al menos este star power
	@:optional var cards:Int;     // al menos estas cartas
	@:optional var beaten:String; // ese nivel superado ("mundo::nodo")
	@:optional var won:Bool;      // ganada su ayuda
	@:optional var cursed:Bool;   // ya ha caido alguna maldicion
	@:optional var fell:Bool;     // ya se ha caido del puente de W12 (states/RaymondFallState)
	@:optional var keepsake:Bool; // ya ha reconocido su key item (Shops.recognised)
	@:optional var all:Bool;      // los cuatro han reconocido el suyo
}

/**
 * Las cuatro tiendas del mapa (24/12/2026; docs/specs/shops.md): Gaster en W3, Femme en W5, Tetoling en W6 y Spongephanes en W8. Aqui esta lo que hacen todas; el
 * aspecto de cada una es su ShopSkin. Lo que dice cada dueno, en data/gaster_shop/<tienda>.json: `first` (la primera vez) y `return` (las demas), `talk` (los
 * temas), `lines` (frases sueltas) y `words` (rotulos).
 *
 * Tras el saludo sale el menu: BUY (con su precio: Shops.price), SELL, PRAY (desde la primera maldicion), TALK y LEAVE. Femme, Tetoling y Spongephanes piden
 * ganarse su ayuda: retan solos la segunda vez que se entra, o la primera si se lleva una maldicion que saben quitar. Lo que esconden no se anuncia.
 */
class ShopState extends MusicBeatState
{
	/** Cuantos se pueden comprar de una vez, como mucho (21/12/2026). */
	static inline final MAX_QTY:Int = 8;
	/** Cada cuanto cambia la ayuda entre lo que hace el objeto y lo que se dice de su precio, donde no caben las dos. */
	static inline final HINT_TIME:Float = 2.6;

	var shopId:String;
	var owner:ShopOwner;
	var skin:ShopSkin;
	/** Apuntar en la partida que se ha estado (las pruebas con -gaster-shop no lo apuntan). */
	var remember:Bool;
	/** Como se llega: null, desde el mapa; 'won' o 'lost', de su duelo o su quiz. */
	var arrive:String;

	var data:Dynamic = {};
	var shared:Dynamic = null; // items.json: lo que se vende en todas
	var items:Array<ShopItem> = [];
	var topics:Array<ShopTopic> = [];

	// lo que se esta diciendo
	var lines:Array<ShopLine> = [];
	var lineIndex:Int = -1;
	var onLinesEnd:Void->Void;
	var full:String = '';
	var shown:Int = 0;
	var letterTimer:Float = 0;

	// lo que hay en pantalla
	var view:ShopView = {screen: 'talk'};
	/** Que se hace con cada respuesta de una pregunta: la de no y la de si. */
	var answers:Array<Void->Void> = [];
	var hintTime:Float = 0;
	var hinting:Bool = false;
	/** La fila que espera el segundo ENTER para venderse (solo Gaster; los demas preguntan). */
	var asked:Int = -1;
	/** Por donde iba el cursor de cada lista. */
	var places:Map<String, Int> = new Map();
	var greeting:Bool = true;
	var leaving:Bool = false;

	public function new(shopId:String, ?remember:Bool = true, ?arrive:String)
	{
		super();
		this.shopId = shopId;
		this.remember = remember;
		this.arrive = arrive;
	}

	/** Olvida que se visito una tienda (la siguiente vez se vuelve a decir lo de la primera). */
	public static function forgetVisit(shopId:String)
	{
		Shops.forget(shopId);
	}

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;
		owner = Shops.ownerOf(shopId);
		try data = backend.Shops.read(shopId) catch (e:Dynamic) data = {};
		try shared = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json')) catch (e:Dynamic) shared = {items: []};
		topics = data.talk != null ? data.talk : [];
		loadItems();
		add(skin = ShopSkin.make(owner));

		// Iron Blue ya es de Raymond (backend/TaskKiller): aqui no queda nadie
		deserted = shopId == 'gaster_w3' && TaskKiller.moved();
		if (deserted)
		{
			skin.desert();
			super.create();
			FlxG.camera.fade(FlxColor.BLACK, 1.6, true);
			tell(phrases('deserted'), leave);
			return;
		}

		// se entra desde negro (el mapa se cierra con mosaico y fundido) y la musica entra en fundido
		FlxG.sound.playMusic(Paths.music(data.music != null ? data.music : 'gaster_shop'), 0);
		FlxG.sound.music.fadeIn(1, 0, data.volume != null ? data.volume : 0.7);
		super.create();
		FlxG.camera.fade(FlxColor.BLACK, 1, true);

		if (arrive != null)
		{
			greeting = false;
			tell(phrases(arrive), openMain);
			return;
		}
		if (lockTalk()) return;
		var visits:Int = Shops.visits(shopId);
		var words:Array<ShopLine> = visits > 0 && Reflect.hasField(data, 'return') ? Reflect.field(data, 'return') : data.first;
		// lleva su key item: lo primero que ve. La primera visita, despues de presentarse
		var seen:Bool = Shops.recognises(owner) && phrases('keepsake').length > 0;
		if (seen) words = (visits > 0 ? [] : words.copy()).concat(phrases('keepsake'));
		if (words == null || words.length < 1) words = [{text: '...'}];
		words = words.copy();
		var hurt = backend.CharacterFiles.complaint(owner.id); // le han borrado el archivo
		if (hurt != null)
		{
			words = [for (line in hurt) ({text: line.text, face: line.face} : ShopLine)].concat(seen ? phrases('keepsake') : []);
			visits = 1;
		}
		if (!skin.chatty && !seen) // en las demas, la oferta se dice ya con el menu delante
		{
			var offer:ShopLine = offerLine();
			if (offer != null) words.push(offer);
		}
		meeting = Shops.visits(shopId) < 1;
		if (remember && !meeting) Shops.visit(shopId);
		if (seen) showKeepsake(visits > 0 ? 0 : words.length - phrases('keepsake').length);
		tell(words, function()
		{
			met();
			if (seen) Shops.recognise(owner.id); // hasta el final: si se cierra a medias, lo vuelve a decir
			hideKeepsake();
			challenge(visits);
		});
	}

	/** Se esta presentando. La primera visita cuenta al acabar (o al irse): si se cierra el juego antes, la siguiente vez se presenta desde el principio. */
	var meeting:Bool = false;

	function met()
	{
		if (meeting && remember) Shops.visit(shopId);
		meeting = false;
	}

	// ------------------------------------------------------------------ el octavo candado (25/12/2026, backend/TaskKiller, docs/specs/task-killer.md)
	/** Raymond lo echo de aqui. */
	var deserted:Bool = false;
	/** Segundos que lleva Gaster girando los anillos desde su lado (la pagina, en su programa); -1: no. */
	var turning:Float = -1;

	/** Con los candados a medias, Gaster no vende: ayuda, o dice lo que falta. true: ya esta hablando de ello. */
	function lockTalk():Bool
	{
		if (owner.id != 'gaster' || !TaskKiller.working()) return false;
		if (TaskKiller.moved())
		{
			if (TaskKiller.step >= TaskKiller.TOLD) return false;
			greeting = false;
			if (remember) Shops.visit(shopId);
			var half:Map<String, String> = TaskKiller.otherHalf();
			tell([for (line in phrases('second_half')) filledLine(line, half)], function()
			{
				TaskKiller.tellHalf();
				tell(phrases('five_names'), openMain);
			});
			return true;
		}
		if (shopId != 'gaster_w3') return false;
		if (remember) Shops.visit(shopId);
		if (TaskKiller.ready())
		{
			greeting = false;
			tell(phrases('help'), turnLocks);
		}
		else tell(phrases('seven_first'), openMain);
		return true;
	}

	function filledLine(line:ShopLine, fill:Map<String, String>):ShopLine
	{
		var text:String = line.text;
		for (key => value in fill) text = text.replace('{$key}', value);
		return {text: text, face: line.face};
	}

	/** Abre el programa por el octavo candado: el gira, el jugador aguanta. */
	function turnLocks()
	{
		turning = 0;
		OfferingBox.open('locks#l8');
		OfferingBox.send('help');
		start(phrase('turning'));
	}

	function updateLocks(elapsed:Float)
	{
		turning += elapsed;
		for (message in OfferingBox.poll())
		{
			if (message.startsWith('held')) start(phrase('held'));
			else if (message == 'cut')
			{
				cutOff();
				return;
			}
		}
		// sin el programa (o si lo cierra), lo cuenta el y la historia sigue igual
		if (turning > 3 && !OfferingBox.alive())
		{
			turning = -1;
			tell(phrases('alone'), cutOff);
		}
	}

	/** A media palabra: un tajo, negro y un golpe. */
	function cutOff()
	{
		turning = -1;
		leaving = true;
		finishTyping();
		TaskKiller.cut();
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		FlxG.sound.play(Paths.sound('raymond/snd_noise'), 0.8);
		var slash:FlxSprite = UndertaleUI.slash(640, 300, 5);
		slash.scrollFactor.set();
		add(slash);
		new FlxTimer().start(0.32, function(_)
		{
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'), 0.9);
			var dark:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
			dark.scale.set(FlxG.width, FlxG.height);
			dark.updateHitbox();
			dark.scrollFactor.set();
			add(dark);
		});
		new FlxTimer().start(1.5, _ -> FlxG.sound.play(Paths.sound('raymond/snd_impact'), 0.9));
		new FlxTimer().start(3.4, _ -> MusicBeatState.switchState(new RaymondState('iron_blue')));
	}

	// ------------------------------------------------------------------ su key item (25/12/2026, docs/HISTORIA.md)
	var keepsake:FlxSprite;
	/** La frase en la que se ensena. */
	var keepsakeFrom:Int = -1;

	function showKeepsake(from:Int)
	{
		keepsakeFrom = from;
		var spot:Array<Float> = skin.keepsakeSpot();
		keepsake = UndertaleUI.item(0, 0, owner.keepsake, 6);
		keepsake.setPosition(Math.round(spot[0] - keepsake.width / 2), Math.round(spot[1] - keepsake.height / 2));
		keepsake.scrollFactor.set();
		keepsake.alpha = 0;
		add(keepsake);
	}

	function hideKeepsake()
	{
		if (keepsake == null) return;
		var old:FlxSprite = keepsake;
		keepsake = null;
		FlxTween.cancelTweensOf(old);
		FlxTween.tween(old, {alpha: 0, y: old.y + 24}, 0.35, {ease: FlxEase.quadIn, onComplete: _ -> remove(old, true).destroy()});
	}

	// ------------------------------------------------------------------ frases y rotulos
	/** Si va maldito, lo nota: con una que sabe quitar, se ofrece. */
	function offerLine():ShopLine
		return phrase(Curses.mine().length < 1 ? 'offer' : Lambda.exists(Curses.mine(), id -> owner.heals.contains(id)) ? 'offer_cursed' : 'offer_smell');

	/** Las frases de ese nombre. */
	function phrases(name:String):Array<ShopLine>
	{
		var found:Dynamic = data.lines != null ? Reflect.field(data.lines, name) : null;
		if (found == null) return [];
		return Std.isOfType(found, Array) ? found : [found];
	}

	/** Una de ellas, al azar. */
	function phrase(name:String, ?fill:Map<String, String>):ShopLine
	{
		var all:Array<ShopLine> = phrases(name);
		if (all.length < 1) return null;
		var line:ShopLine = FlxG.random.getObject(all);
		if (fill == null) return line;
		var text:String = line.text;
		for (key => value in fill) text = text.replace('{$key}', value);
		return {text: text, face: line.face, after: line.after, voice: line.voice};
	}

	function word(name:String):String
	{
		var found:Dynamic = data.words != null ? Reflect.field(data.words, name) : null;
		return found == null ? '' : Std.string(found);
	}

	/** Los nombres y las ayudas estan en mayusculas, como habla Gaster; los demas los escriben normal. */
	function written(text:String):String
		return owner.id == 'gaster' ? text : Shops.soft(text);

	function nameOf(item:ShopItem):String
	{
		if (owner.id == 'gaster') return item.name;
		var info = Items.info(item.id);
		return info != null ? info.name : Shops.title(item.name);
	}

	/** Empieza a decir una frase. */
	function start(line:ShopLine)
	{
		full = line.text;
		shown = 0;
		letterTimer = 0;
		skin.say(line);
	}

	/** Dice esas frases, una por cuadro, y despues hace `then`. */
	function tell(list:Array<ShopLine>, then:Void->Void)
	{
		lines = list;
		lineIndex = -1;
		onLinesEnd = then;
		show({screen: 'talk'});
		nextLine();
	}

	function nextLine()
	{
		lineIndex++;
		if (keepsake != null && lineIndex == keepsakeFrom && lineIndex < lines.length)
		{
			FlxG.sound.play(Paths.sound('raymond/snd_bell'), 0.5);
			keepsake.y += 24;
			FlxTween.tween(keepsake, {alpha: 1, y: keepsake.y - 24}, 0.45, {ease: FlxEase.quadOut});
		}
		if (lineIndex >= lines.length) onLinesEnd();
		else start(lines[lineIndex]);
	}

	/** Dice una frase (si no la hay, nada) y despues hace `then`. */
	function speak(name:String, then:Void->Void, ?fill:Map<String, String>)
	{
		var line:ShopLine = phrase(name, fill);
		tell(line != null ? [line] : [], then);
	}

	/** Con la lista ya abierta, suelta una frase mientras se elige. */
	function mutter(name:String)
	{
		var line:ShopLine = !skin.speaks() ? null : name == 'offer' ? offerLine() : phrase(name);
		if (line != null) start(line);
	}

	inline function typing():Bool
		return shown < full.length;

	function finishTyping()
	{
		shown = full.length;
		skin.type(full);
	}

	function show(next:ShopView)
	{
		view = next;
		if (view.screen != 'talk') hideKeepsake();
		asked = -1;
		hintTime = 0;
		hinting = false;
		skin.open(view);
	}

	// ------------------------------------------------------------------ lo que vende
	/** Lo que vende esta tienda, todavia no se ha comprado y no esconde. */
	function loadItems()
	{
		items = [
			for (item in (shared.items : Array<ShopItem>))
				if (!Cards.hasItem(item.id) && !Items.hasKey(item.id) && soldHere(item.shop) && TaskKiller.forSale(item.id)
					&& (item.help == null || !item.help.contains(owner.id) || Shops.won(owner.id))) item
		];
	}

	function soldHere(shop:Dynamic):Bool
	{
		if (shop == null) return true;
		var here:String = shopId == 'gaster_w0' ? 'gaster_w3' : shopId; // se llevo lo suyo
		return Std.isOfType(shop, Array) ? (shop : Array<String>).contains(here) : shop == here;
	}

	/** El star power que pide (con -shop-need <n>, en las pruebas, lo que cuesta 1500 o mas pide n). */
	function needsStars(item:ShopItem):Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-shop-need');
		if (at > -1 && at + 1 < Sys.args().length && item.price >= 1500) return Std.parseInt(Sys.args()[at + 1]);
		#end
		return item.stars != null ? item.stars : 0;
	}

	inline function cost(item:ShopItem):Int
		return Shops.price(owner, item.id, item.price);

	/** Los precios de Gaster llevan detras la moneda; en los demas se ve de otra forma. */
	inline function coins(value:Int):String
		return owner.id == 'gaster' ? '$value EXP' : '$value';

	/** Lo que se tiene de un objeto y los huecos de la bolsa. */
	function facts(label:String, value:Int, id:String):Array<Array<String>>
	{
		var out:Array<Array<String>> = [[label, '$value']];
		if (Items.info(id) != null)
		{
			out.push(['YOURS', '' + Items.bag().filter(have -> have.id == id).length]);
			out.push(['BAG', '${Items.bag().length}/${Items.bag().length + Items.freeSlots()}']);
		}
		return out;
	}

	// ------------------------------------------------------------------ las listas
	function list(screen:String, rows:Array<ShopRow>, ?back:Bool = true)
	{
		greeting = false;
		if (back) rows.push({name: written('BACK'), price: '', text: '', picture: null, pick: backToMain});
		var row:Int = places.exists(screen) ? places.get(screen) : 0;
		full = ''; // lo ultimo que ha dicho ya esta dicho
		shown = 0;
		show({screen: screen, rows: rows, row: 0, top: 0});
		moveTo(Std.int(Math.min(row, rows.length - 1)));
	}

	function moveTo(row:Int)
	{
		view.row = row;
		places.set(view.screen, row);
		var count:Int = view.rows.length;
		view.top = count <= skin.maxRows ? 0 : Std.int(FlxMath.bound(view.top, Math.max(0, row - skin.maxRows + 1), Math.min(row, count - skin.maxRows)));
		asked = -1;
		hintTime = 0;
		hinting = false;
		skin.refresh();
		if (skin.speaks()) skin.type(full.substr(0, shown)); // la pantalla se ha vuelto a dibujar
	}

	/** BUY, SELL, PRAY, TALK y LEAVE: los objetos solo se ven al elegir (23/12/2026). */
	function openMain()
	{
		var first:Bool = !places.exists('main');
		var rows:Array<ShopRow> = [
			menuRow('BUY', openBuy),
			menuRow('SELL', openSell)
		];
		// rezar no existe hasta la primera maldicion (el usuario, 24/12/2026)
		if (Curses.everCursed()) rows.push(menuRow('PRAY', openPray));
		rows.push(menuRow('TALK', openTalk));
		rows.push(menuRow('LEAVE', speak.bind('leave', leave)));
		list('main', rows, false);
		mutter(first && arrive == null ? 'offer' : 'idle');
	}

	function menuRow(name:String, pick:Void->Void):ShopRow
		return {name: name, price: '', text: word(name.toLowerCase()), picture: null, pick: pick};

	function backToMain()
	{
		skin.sfx('back');
		openMain();
	}

	function openBuy()
	{
		loadItems();
		var power:Int = OverworldData.starPower();
		var rows:Array<ShopRow> = [
			for (item in items)
			{
				var need:Int = needsStars(item);
				var mood:Int = Shops.mood(owner, item.id);
				need > power ? {name: '? ? ?', price: '$need', text: written('NEEDS $need STAR POWER.'), picture: '?', pick: notYet.bind(need), stars: need} : {
					name: nameOf(item), price: coins(cost(item)), text: written(item.text), picture: item.id, pick: buy.bind(item), mood: mood,
					was: mood == 0 ? null : '${item.price}', remark: mood == 0 ? '' : word(mood < 0 ? 'cheap' : 'dear'), facts: facts('PRICE', cost(item), item.id)
				};
			}
		];
		list('buy', rows);
		if (view.rows.length > 1) mutter('buy');
	}

	/** Lo que se lleva en el inventario, hueco a hueco, con lo que paga por cada cosa. */
	function openSell()
	{
		if (Items.bag().length < 1)
		{
			speak('nothing', openMain);
			return;
		}
		var rows:Array<ShopRow> = [
			for (i => have in Items.bag())
			{
				var info:ItemInfo = Items.info(have.id);
				var pays:Int = Shops.pays(owner, have.id);
				var mood:Int = pays > info.sell ? -1 : pays < info.sell ? 1 : 0;
				{
					name: owner.id == 'gaster' ? info.name.toUpperCase() : info.name, price: coins(pays),
					text: word(have.on ? 'sell_on' : info.unique ? 'sell_unique' : 'sell_normal'), picture: have.id, pick: sell.bind(i), mood: mood,
					was: mood == 0 ? null : '${info.sell}', remark: mood == 0 ? '' : word(mood < 0 ? 'wants' : 'dislikes'), facts: facts('PAYS', pays, have.id)
				};
			}
		];
		list('sell', rows);
		mutter('sell');
	}

	/** Las maldiciones que se llevan: las que quita este dueno, primero; las demas, en gris y con quien puede (24/12/2026). */
	function openPray()
	{
		if (Curses.mine().length < 1)
		{
			speak('pure', openMain);
			return;
		}
		var his:Array<ShopRow> = [];
		var others:Array<ShopRow> = [];
		for (id in Curses.mine())
		{
			var info = Curses.info(id);
			var name:String = 'The ' + info.name.substr('Curse of the '.length);
			if (owner.id == 'gaster') name = name.toUpperCase();
			var text:String = owner.id == 'gaster' ? info.text.toUpperCase() : info.text;
			if (owner.heals.contains(id)) his.push({name: name, price: coins(Curses.PRAYER), text: text, picture: 'curse:$id', pick: pray.bind(id, name)});
			else
			{
				var healer:String = Shops.healer(id).name;
				others.push({name: name, price: word('not_mine'), text: word('ask').replace('{WHO}', owner.id == 'gaster' ? healer.toUpperCase() : healer), picture: 'curse:$id', pick: notMine, gray: true});
			}
		}
		list('pray', his.concat(others));
		mutter(his.length > 0 ? 'pray' : 'pray_none');
	}

	function notMine()
	{
		skin.sfx('wrong');
		speak('pray_none', openPray);
	}

	function openTalk()
	{
		var rows:Array<ShopRow> = [];
		// lo que ha pedido y aun no se ha ganado
		if (!Shops.won(owner.id) && Shops.asked(owner.id) > 0) rows.push({name: word('challenge'), price: '', text: word('challenge_text'), picture: null, pick: offerChallenge});
		if (word('hints').length > 0) rows.push({name: word('hints'), price: '', text: '', picture: null, pick: tellHint});
		for (topic in topics)
			if (versionOf(topic) != null) rows.push({name: topic.name, price: '', text: '', picture: null, pick: talk.bind(topic)});
		list('topics', rows);
		mutter('talk');
	}

	/** Un camino secreto de los que sabe, gratis (MapHints), y vuelve a los temas. */
	function tellHint()
	{
		var hint = MapHints.next(owner.id);
		if (hint == null)
		{
			speak(MapHints.further(owner.id) ? 'hints_further' : 'hints_none', openTalk);
			return;
		}
		MapHints.give(hint);
		tell([for (text in hint.lines) {text: text}], openTalk);
	}

	/** En las pruebas con -gaster-shop, que no apuntan nada: los capitulos ya contados (`-shop-chapter <n>`: los n primeros). */
	var chaptersHere:Array<Int> = #if debug Sys.args().contains('-shop-chapter') ? [for (i in 0...Std.parseInt(Sys.args()[Sys.args().indexOf('-shop-chapter') + 1])) i] : #end [];

	/** Dice lo que toque de ese tema, segun el progreso, y vuelve a los temas. */
	function talk(topic:ShopTopic)
	{
		if (topic.chapters != true)
		{
			tell(versionOf(topic).lines, openTalk);
			return;
		}
		// el primero que toque y no haya contado, aunque se abra uno de en medio; contados todos, empieza otra vuelta
		var ready:Array<Int> = [for (i in 0...topic.variants.length) if (meets(topic.variants[i])) i];
		var told:Array<Int> = remember ? Shops.chapters(owner.id, topic.name, ready) : chaptersHere;
		var next:Int = Lambda.find(ready, i -> !told.contains(i)) ?? -1;
		if (next < 0)
		{
			told = [];
			next = ready[0];
		}
		told.push(next);
		if (remember) Shops.tell(owner.id, topic.name, told);
		else chaptersHere = told;
		tell(topic.variants[next].lines, openTalk);
	}

	function versionOf(topic:ShopTopic):ShopVariant
	{
		var said:ShopVariant = null;
		for (variant in topic.variants) if (meets(variant)) said = variant;
		return said;
	}

	function meets(variant:ShopVariant):Bool
	{
		if (variant.stars != null && OverworldData.starPower() < variant.stars) return false;
		if (variant.cards != null && Cards.owned().length < variant.cards) return false;
		if (variant.won == true && !Shops.won(owner.id)) return false;
		if (variant.cursed == true && !Curses.everCursed()) return false;
		if (variant.keepsake == true && !Shops.recognised(owner.id)) return false;
		if (variant.all == true && Lambda.exists(Shops.OWNERS, who -> !Shops.recognised(who.id))) return false;
		var fall:Null<Int> = FlxG.save.data.raymondFall;
		if (variant.fell == true && (fall == null || fall < RaymondFallState.DONE) #if debug && !Sys.args().contains('-shop-fell') #end) return false;
		if (variant.beaten != null)
		{
			var bits:Array<String> = variant.beaten.split('::');
			if (!OverworldData.isCompleted(bits[0], bits[1])) return false;
		}
		return true;
	}

	// ------------------------------------------------------------------ comprar y vender
	/** Lo cerrado: dice cuanto falta. */
	function notYet(need:Int)
	{
		skin.sfx('wrong');
		speak('not_yet', openBuy, ['STARS' => '$need']);
	}

	function buy(item:ShopItem)
	{
		var bagItem:Bool = Items.info(item.id) != null;
		if (OverworldData.getXP() < cost(item))
		{
			skin.sfx('wrong');
			speak('poor', openBuy);
		}
		else if (bagItem && !Items.hasRoom())
		{
			// bolsa llena (21/12/2026): se niega y ofrece vender (o volver)
			skin.sfx('wrong');
			ask({screen: 'full', title: word('full'), name: nameOf(item), picture: item.id, options: [word('no_back'), word('yes_sell')]}, phrase('full'), openBuy, openSell);
		}
		else if (maxQuantity(item) > 1) howMany(item);
		else confirmBuy(item, 1);
	}

	/**
	 * Cuantos caben: lo que se puede repetir (los objetos de la bolsa y la Star Shard) tiene un tope de MAX_QTY, lo que da la EXP y, los de la
	 * bolsa, los huecos libres. Lo que se compra una vez es siempre 1.
	 */
	function maxQuantity(item:ShopItem):Int
	{
		var bagItem:Bool = Items.info(item.id) != null;
		if (!bagItem && item.id != Items.STAR_SHARD) return 1;
		var most:Int = Std.int(Math.min(MAX_QTY, Std.int(OverworldData.getXP() / Math.max(1, cost(item)))));
		if (bagItem) most = Std.int(Math.min(most, Items.freeSlots()));
		return Std.int(Math.max(1, most));
	}

	/** Una pregunta con dos respuestas: empieza en la de no. */
	function ask(question:ShopView, line:ShopLine, no:Void->Void, yes:Void->Void)
	{
		question.choice = 0;
		answers = [no, yes];
		show(question);
		start(line != null ? line : {text: ''});
	}

	function filled(item:String, price:Int, qty:Int = 1, text:String = ''):Map<String, String>
		return ['ITEM' => item, 'PRICE' => '$price', 'QTY' => '$qty', 'TEXT' => text];

	var most:Int = 1;

	/** "< N >": se cambia con las cuatro flechas. */
	function howMany(item:ShopItem)
	{
		var name:String = nameOf(item);
		most = maxQuantity(item);
		ask({
			screen: 'many', title: word('how_many'), name: name, picture: item.id, options: [word('no_back'), word('yes_many')], price: '${cost(item)}', qty: 1,
			free: Items.info(item.id) != null ? Items.freeSlots() : -1
		}, phrase('ask_many', filled(name, cost(item))), openBuy, () -> confirmBuy(item, view.qty));
		view.choice = 1;
		skin.refresh();
		eachPrice = cost(item);
	}

	var eachPrice:Int = 0;

	function confirmBuy(item:ShopItem, qty:Int)
	{
		var name:String = nameOf(item);
		var price:Int = cost(item) * qty;
		ask({screen: 'ask', title: word('buy_it'), name: qty > 1 ? '$qty x $name' : name, picture: item.id, options: [word('no'), word('yes')], price: '$price'},
			phrase(qty > 1 ? 'ask_some' : 'ask_one', filled(name, price, qty, written(item.text))), openBuy, () -> pay(item, qty));
	}

	/** Al inventario, a la partida (lo que se compra una vez) o, el fragmento de estrella, al star power. `qty` unidades. */
	function pay(item:ShopItem, qty:Int)
	{
		OverworldData.addXP(-cost(item) * qty);
		if (item.id == Items.STAR_SHARD) for (i in 0...qty) OverworldData.addStarShard();
		else if (Items.info(item.id) != null) for (i in 0...qty) Items.give(item.id);
		else if (!Items.giveKey(item.id)) Cards.giveItem(item.id); // los key items van a su pagina del inventario
		skin.wallet();
		skin.sfx('buy');
		if (item.id == Items.GLITCHED) tell(phrases('bought_glitched'), openBuy); // lo que pide a cambio, entero (el usuario, 25/12/2026)
		else speak('bought', openBuy);
	}

	/** Lo que se vende no vuelve: Gaster espera un segundo ENTER, y los demas preguntan. */
	function sell(index:Int)
	{
		var id:String = Items.bag()[index].id;
		var pays:Int = Shops.pays(owner, id);
		if (!skin.chatty)
		{
			if (asked != view.row)
			{
				asked = view.row;
				skin.sfx('move');
				skin.hint(word('sell_again'));
				return;
			}
			sold(index, pays);
			return;
		}
		var name:String = Items.info(id).name;
		ask({screen: 'ask', title: word('sell_it'), name: name, picture: id, options: [word('no'), word('yes')], price: '$pays'}, phrase('ask_sell', filled(name, pays)), openSell, () -> sold(index, pays));
	}

	function sold(index:Int, pays:Int)
	{
		Items.remove(index);
		OverworldData.addXP(pays);
		skin.wallet();
		skin.sfx('sell');
		speak('sold', Items.bag().length > 0 ? openSell : openMain);
	}

	// ------------------------------------------------------------------ PRAY: las maldiciones de Raymond
	function pray(id:String, name:String)
	{
		if (!Shops.won(owner.id)) challengeNow(); // primero, su duelo
		else if (OverworldData.getXP() < Curses.PRAYER)
		{
			skin.sfx('wrong');
			speak('poor_pray', openPray);
		}
		else ask({screen: 'ask', title: word('pray_it'), name: name, picture: 'curse:$id', options: [word('no'), word('yes')], price: '${Curses.PRAYER}'},
			phrase('ask_pray', filled(name, Curses.PRAYER)), openPray, () -> lift(id));
	}

	/** Pagado: fuera esa maldicion. */
	function lift(id:String)
	{
		OverworldData.addXP(-Curses.PRAYER);
		Curses.lift(id);
		skin.wallet();
		skin.sfx('pray');
		FlxG.camera.flash(0x90F8F8FF, 0.6);
		if (Curses.mine().length > 0) speak('prayed', openPray);
		else speak('prayed_all', openMain);
	}

	// ------------------------------------------------------------------ ganarse su ayuda
	/** Tras el saludo: reta la segunda vez que se entra, o ya, si se lleva una maldicion que sabe quitar. */
	function challenge(visits:Int)
	{
		greeting = false; // desde aqui, atras se salta la frase en vez de irse
		if (Shops.won(owner.id))
		{
			openMain();
			return;
		}
		var needed:Bool = Lambda.exists(Curses.mine(), id -> owner.heals.contains(id));
		var told:Int = Shops.asked(owner.id);
		var ready:Bool = owner.id != 'tetoling' || Shops.quizReady();
		if (needed || (visits > 0 && told < 1) || (told == 1 && ready && owner.id == 'tetoling')) offerChallenge();
		else openMain();
	}

	/** Lo que pide: el duelo, o el quiz con sus canciones ganadas. */
	function offerChallenge()
	{
		var teto:Bool = owner.id == 'tetoling';
		var ready:Bool = !teto || Shops.quizReady();
		var again:Bool = Shops.asked(owner.id) > 0;
		if (remember) Shops.ask(owner.id, ready ? 2 : 1);
		var fill:Map<String, String> = ['DONE' => '${Shops.vocaloidWins()}', 'ALL' => '${Shops.TETO_SONGS}'];
		if (!ready) tell(again ? [phrase('songs', fill)] : phrases('challenge').concat([phrase('songs', fill)]), openMain);
		else tell(again ? [] : teto ? [for (line in phrases('quiz')) {text: line.text.replace('{DONE}', '${Shops.vocaloidWins()}'), face: line.face, voice: line.voice}] : phrases('challenge'), askChallenge);
	}

	/** Al querer rezar sin haberse ganado su ayuda. */
	function challengeNow()
	{
		skin.sfx('wrong');
		tell(phrases('pray_first'), offerChallenge);
	}

	function askChallenge()
		ask({screen: 'duel', title: word('duel_title'), name: word('duel_name'), options: [word('duel_no'), word('duel_yes')]}, phrase('ask_duel'), () -> speak('refused', openMain), accept);

	function accept()
	{
		skin.sfx('pick');
		if (owner.id == 'tetoling')
		{
			leaveTo(() -> MusicBeatState.switchState(new TetoQuizState(shopId, remember)));
			return;
		}
		if (!Shops.prepareDuel(owner, shopId))
		{
			speak('refused', openMain);
			return;
		}
		leaveTo(OverworldState.goToSong);
	}

	// ------------------------------------------------------------------ cada fotograma
	#if debug
	var debugTime:Float = 0;
	var debugMenu:Bool = false;
	var debugBought:Bool = false;

	/** Las pruebas: -shop-main, -shop-menu, -shop-sell, -shop-pray, -shop-talk [fila], -shop-buy [fila] (ademas la elige a los 2 s), -shop-duel (el reto) y -shop-leave (sale sola a los 3 s). */
	function debug(elapsed:Float):Bool
	{
		var args:Array<String> = Sys.args();
		debugTime += elapsed;
		if (debugTime > 3 && args.contains('-shop-leave'))
		{
			leave();
			return true;
		}
		if (!debugMenu && arrive == null)
			for (arg => screen in ['-shop-main' => 'main', '-shop-talk' => 'topics', '-shop-sell' => 'sell', '-shop-pray' => 'pray', '-shop-menu' => 'buy', '-shop-buy' => 'buy', '-shop-duel' => 'duel'])
			{
				var at:Int = args.indexOf(arg);
				if (at < 0) continue;
				debugMenu = true;
				var row:Null<Int> = at + 1 < args.length ? Std.parseInt(args[at + 1]) : null;
				if (row != null) places.set(screen, row);
				switch (screen)
				{
					case 'main': openMain();
					case 'topics': openTalk();
					case 'sell': openSell();
					case 'pray': openPray();
					case 'duel': offerChallenge();
					default: openBuy();
				}
				break;
			}
		if (view.rows != null && debugTime > 2 && !debugBought && args.contains('-shop-buy'))
		{
			debugBought = true;
			view.rows[view.row].pick();
		}
		return false;
	}
	#end

	override function update(elapsed:Float)
	{
		if (owner.id != 'gaster') FlxG.camera.scroll.set(); // Psych la recoloca al crear el estado
		super.update(elapsed);
		if (leaving) return;
		#if debug if (debug(elapsed)) return; #end

		if (typing())
		{
			letterTimer += elapsed;
			var before:Int = shown;
			while (letterTimer >= skin.letterTime && typing())
			{
				letterTimer -= skin.letterTime;
				shown++;
				var letter:String = full.charAt(shown - 1);
				if (letter != ' ' && letter != '\n') skin.voice();
			}
			if (shown != before) skin.type(full.substr(0, shown));
		}
		if (turning >= 0)
		{
			updateLocks(elapsed);
			return;
		}

		if (view.options != null) updateQuestion();
		else if (view.rows != null) updateList(elapsed);
		else updateTalk();
	}

	/** Hablando: ENTER acaba la frase o pasa a la siguiente; atras se las salta (y en el saludo, se va). */
	function updateTalk()
	{
		if (controls.justPressed('ow_back'))
		{
			if (greeting) leave();
			else
			{
				finishTyping();
				onLinesEnd();
			}
		}
		else if (controls.justPressed('ow_accept'))
		{
			if (typing()) finishTyping();
			else nextLine();
		}
	}

	function updateList(elapsed:Float)
	{
		var row:ShopRow = view.rows[view.row];
		// donde no caben las dos ayudas se turnan
		if (row.remark != null && row.remark.length > 0 && asked < 0)
		{
			hintTime += elapsed;
			if (hintTime > HINT_TIME)
			{
				hintTime = 0;
				hinting = !hinting;
				skin.hint(hinting ? row.remark : row.text);
			}
		}
		var side:Bool = view.screen == 'main';
		if (controls.justPressed('ow_back'))
		{
			if (view.screen == 'main') speak('leave', leave);
			else backToMain();
		}
		else if (controls.justPressed('ow_up') || side && controls.justPressed('ow_left')) step(-1);
		else if (controls.justPressed('ow_down') || side && controls.justPressed('ow_right')) step(1);
		else if (controls.justPressed('ow_accept')) row.pick();
	}

	function step(by:Int)
	{
		skin.sfx('move');
		moveTo(FlxMath.wrap(view.row + by, 0, view.rows.length - 1));
	}

	/** Las preguntas: se contestan al acabar de escribirse (ENTER antes la termina). */
	function updateQuestion()
	{
		if (typing() && controls.justPressed('ow_accept'))
		{
			finishTyping();
			return;
		}
		var less:Bool = controls.justPressed('ow_left') || controls.justPressed('ow_down');
		var more:Bool = controls.justPressed('ow_right') || controls.justPressed('ow_up');
		if (controls.justPressed('ow_back')) answer(0);
		else if (controls.justPressed('ow_accept')) answer(view.choice);
		else if (less || more)
		{
			skin.sfx('move');
			if (view.qty != null)
			{
				view.qty = Std.int(FlxMath.bound(view.qty + (more ? 1 : -1), 1, most));
				view.price = '${eachPrice * view.qty}';
			}
			else view.choice = 1 - view.choice;
			skin.refresh();
			skin.type(full.substr(0, shown));
		}
	}

	function answer(choice:Int)
	{
		if (choice == 0) skin.sfx('back');
		else if (view.qty != null) skin.sfx('pick');
		answers[choice]();
	}

	// ------------------------------------------------------------------ irse
	function leave()
		leaveTo(OverworldState.backFromShop);

	/** Lo que haga el dueno al despedirse, la sala se funde a negro y `then`. */
	function leaveTo(then:Void->Void)
	{
		if (leaving) return;
		leaving = true;
		met();
		if (deserted)
		{
			FlxG.camera.fade(FlxColor.BLACK, 0.8, false, then);
			return;
		}
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(owner.id == 'gaster' ? 2.1 : 0.7, 0);
		skin.leave(() -> FlxG.camera.fade(FlxColor.BLACK, 0.5, false, then));
	}
}
