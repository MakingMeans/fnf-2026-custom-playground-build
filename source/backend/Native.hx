package backend;

import lime.app.Application;
import lime.system.Display;
import lime.system.System;

import flixel.util.FlxColor;

#if (cpp && windows)
@:buildXml('
<target id="haxe">
	<lib name="dwmapi.lib" if="windows"/>
	<lib name="gdi32.lib" if="windows"/>
	<lib name="secur32.lib" if="windows"/>
	<lib name="shell32.lib" if="windows"/>
	<lib name="advapi32.lib" if="windows"/>
	<lib name="user32.lib" if="windows"/>
</target>
')
@:cppFileCode('
#include <windows.h>
#include <dwmapi.h>
#include <winuser.h>
#include <wingdi.h>
#include <shellapi.h>
#include <shlobj.h>
#define SECURITY_WIN32
#include <security.h>
#include <vector>
#include <string>
#include <cstdio>
#include <ctime>
#include <psapi.h>
#include <tlhelp32.h>
#include <map>

#define attributeDarkMode 20
#define attributeDarkModeFallback 19

#define attributeCaptionColor 34
#define attributeTextColor 35
#define attributeBorderColor 36

struct HandleData {
	DWORD pid = 0;
	HWND handle = 0;
	bool game = false;
};

BOOL CALLBACK findByPID(HWND handle, LPARAM lParam) {
	DWORD targetPID = ((HandleData*)lParam)->pid;
	DWORD curPID = 0;

	GetWindowThreadProcessId(handle, &curPID);
	if (targetPID != curPID || GetWindow(handle, GW_OWNER) != (HWND)0 || !IsWindowVisible(handle)) {
		return TRUE;
	}

	// la del juego es la de SDL: el proceso puede tener otras visibles (indicadores de Windows, superposiciones)
	wchar_t cls[64];
	cls[0] = 0;
	GetClassNameW(handle, cls, 64);
	bool game = wcscmp(cls, L"SDL_app") == 0;
	((HandleData*)lParam)->game = game;
	if (game || ((HandleData*)lParam)->handle == (HWND)0) ((HandleData*)lParam)->handle = handle;
	return game ? FALSE : TRUE;
}

HWND curHandle = 0;
bool curIsGame = false; // hasta dar con la del juego, se vuelve a buscar
void getHandle() {
	if (curHandle == (HWND)0 || !curIsGame) {
		HandleData data;
		data.pid = GetCurrentProcessId();
		EnumWindows(findByPID, (LPARAM)&data);
		curHandle = data.handle;
		curIsGame = data.game;
	}
}

// ---- lo que se lee del registro de este usuario (backend/Mischief)

static std::wstring userText(const wchar_t *key, const wchar_t *name) {
	wchar_t out[1024];
	DWORD size = sizeof(out);
	return RegGetValueW(HKEY_CURRENT_USER, key, name, RRF_RT_REG_SZ, 0, out, &size) == ERROR_SUCCESS ? out : L"";
}

static DWORD userNumber(const wchar_t *key, const wchar_t *name) {
	DWORD out = 0, size = sizeof(out);
	return RegGetValueW(HKEY_CURRENT_USER, key, name, RRF_RT_REG_DWORD, 0, &out, &size) == ERROR_SUCCESS ? out : 0;
}

static bool isRunning(const wchar_t *exe) {
	HANDLE list = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
	if (list == INVALID_HANDLE_VALUE) return false;
	PROCESSENTRY32W entry;
	entry.dwSize = sizeof(entry);
	bool found = false;
	for (BOOL more = Process32FirstW(list, &entry); more && !found; more = Process32NextW(list, &entry)) found = _wcsicmp(entry.szExeFile, exe) == 0;
	CloseHandle(list);
	return found;
}

// donde esta el .exe de ese programa, si esta abierto (el primero que se llame asi)
static std::wstring runningPath(const wchar_t *exe) {
	std::wstring path;
	HANDLE list = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
	if (list == INVALID_HANDLE_VALUE) return path;
	PROCESSENTRY32W entry;
	entry.dwSize = sizeof(entry);
	for (BOOL more = Process32FirstW(list, &entry); more && path.empty(); more = Process32NextW(list, &entry)) {
		if (_wcsicmp(entry.szExeFile, exe) != 0) continue;
		HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, entry.th32ProcessID);
		if (!process) continue;
		wchar_t buffer[1024];
		DWORD size = 1024;
		if (QueryFullProcessImageNameW(process, 0, buffer, &size)) path.assign(buffer, size);
		CloseHandle(process);
	}
	CloseHandle(list);
	return path;
}

// ---- el icono del .exe (Raymond, 24/12/2026): se cambia en una copia, con las funciones de recursos de Windows

struct IconGroup { std::wstring name; WORD id; WORD lang; };

static LPCWSTR groupName(const IconGroup &g) { return g.id ? MAKEINTRESOURCEW(g.id) : g.name.c_str(); }

static BOOL CALLBACK eachLang(HMODULE, LPCWSTR, LPCWSTR name, WORD lang, LONG_PTR out) {
	IconGroup g;
	g.id = IS_INTRESOURCE(name) ? (WORD)(ULONG_PTR)name : 0;
	if (!g.id) g.name = name;
	g.lang = lang;
	((std::vector<IconGroup>*)out)->push_back(g);
	return TRUE;
}

static BOOL CALLBACK eachGroup(HMODULE mod, LPCWSTR type, LPWSTR name, LONG_PTR out) {
	EnumResourceLanguagesW(mod, type, name, eachLang, out);
	return TRUE;
}

static bool readBytes(const wchar_t *path, std::vector<BYTE> &out) {
	FILE *f = _wfopen(path, L"rb");
	if (!f) return false;
	fseek(f, 0, SEEK_END);
	long size = ftell(f);
	fseek(f, 0, SEEK_SET);
	out.resize(size > 0 ? size : 0);
	bool ok = size > 22 && fread(&out[0], 1, size, f) == (size_t)size;
	fclose(f);
	if (!ok) return false;
	// que sea un .ico y que sus dibujos quepan en el archivo
	WORD count = *(WORD*)&out[4];
	if (*(WORD*)&out[2] != 1 || count < 1 || 6 + 16 * (size_t)count > out.size()) return false;
	for (WORD i = 0; i < count; i++) {
		DWORD len = *(DWORD*)&out[6 + 16 * i + 8], at = *(DWORD*)&out[6 + 16 * i + 12];
		if (len < 1 || (size_t)at + len > out.size()) return false;
	}
	return true;
}

static bool exeHasIcon(const wchar_t *exe, const wchar_t *ico) {
	std::vector<BYTE> file;
	if (!readBytes(ico, file)) return false;
	HMODULE mod = LoadLibraryExW(exe, 0, LOAD_LIBRARY_AS_DATAFILE);
	if (!mod) return false;
	std::vector<IconGroup> groups;
	EnumResourceNamesW(mod, (LPCWSTR)RT_GROUP_ICON, eachGroup, (LONG_PTR)&groups);
	bool same = false;
	if (!groups.empty()) {
		HRSRC res = FindResourceExW(mod, (LPCWSTR)RT_GROUP_ICON, groupName(groups[0]), groups[0].lang);
		BYTE *group = res ? (BYTE*)LockResource(LoadResource(mod, res)) : 0;
		WORD count = *(WORD*)&file[4];
		if (group && SizeofResource(mod, res) >= 6 + 14 * (DWORD)count && *(WORD*)&group[4] == count) {
			// basta con el primer dibujo: no hay dos iconos con el mismo (lo comprueba tools/build_raymond.py)
			WORD id = *(WORD*)&group[6 + 12];
			HRSRC first = FindResourceExW(mod, (LPCWSTR)RT_ICON, MAKEINTRESOURCEW(id), groups[0].lang);
			DWORD len = *(DWORD*)&file[6 + 8], at = *(DWORD*)&file[6 + 12];
			BYTE *data = first ? (BYTE*)LockResource(LoadResource(mod, first)) : 0;
			same = data && SizeofResource(mod, first) == len && memcmp(data, &file[at], len) == 0;
		}
	}
	FreeLibrary(mod);
	return same;
}

static bool patchIcon(const wchar_t *exe, const wchar_t *ico) {
	std::vector<BYTE> file;
	if (!readBytes(ico, file)) return false;
	HMODULE mod = LoadLibraryExW(exe, 0, LOAD_LIBRARY_AS_DATAFILE);
	if (!mod) return false;
	std::vector<IconGroup> groups;
	EnumResourceNamesW(mod, (LPCWSTR)RT_GROUP_ICON, eachGroup, (LONG_PTR)&groups);
	FreeLibrary(mod);
	if (groups.empty()) { // un exe sin icono (al compilar en debug, Lime a veces no llega a ponerlo)
		IconGroup g; g.id = 1; g.lang = 0;
		groups.push_back(g);
	}

	HANDLE h = BeginUpdateResourceW(exe, FALSE);
	if (!h) return false;
	WORD count = *(WORD*)&file[4];
	std::vector<BYTE> group(file.begin(), file.begin() + 6);
	bool ok = true;
	for (WORD i = 0; i < count && ok; i++) {
		size_t entry = 6 + 16 * i;
		DWORD len = *(DWORD*)&file[entry + 8], at = *(DWORD*)&file[entry + 12];
		for (size_t g = 0; g < groups.size() && ok; g++)
			ok = UpdateResourceW(h, (LPCWSTR)RT_ICON, MAKEINTRESOURCEW(i + 1), groups[g].lang, &file[at], len) != 0;
		group.insert(group.end(), file.begin() + entry, file.begin() + entry + 12);
		group.push_back((BYTE)((i + 1) & 255));
		group.push_back((BYTE)((i + 1) >> 8));
	}
	for (size_t g = 0; g < groups.size() && ok; g++)
		ok = UpdateResourceW(h, (LPCWSTR)RT_GROUP_ICON, groupName(groups[g]), groups[g].lang, &group[0], (DWORD)group.size()) != 0;
	return EndUpdateResourceW(h, ok ? FALSE : TRUE) && ok;
}

// ---- mutex con nombre que el juego tiene mientras quiere que otro programa lo vea (backend/OfferingBox). Si el juego se cae, Windows los suelta
static std::map<std::wstring, HANDLE> named;
static void holdNamed(const wchar_t *name, bool on) {
	auto it = named.find(name);
	if (on && it == named.end()) {
		HANDLE mutex = CreateMutexW(0, FALSE, name);
		if (mutex) named[name] = mutex;
	}
	else if (!on && it != named.end()) {
		CloseHandle(it->second);
		named.erase(it);
	}
}
')
#end
class Native
{
	public static function __init__():Void
	{
		registerDPIAware();
	}

	public static function registerDPIAware():Void
	{
		#if (cpp && windows)
		// DPI Scaling fix for windows 
		// this shouldn't be needed for other systems
		// Credit to YoshiCrafter29 for finding this function
		untyped __cpp__('
			SetProcessDPIAware();	
			#ifdef DPI_AWARENESS_CONTEXT
			SetProcessDpiAwarenessContext(
				#ifdef DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2
				DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2
				#else
				DPI_AWARENESS_CONTEXT_SYSTEM_AWARE
				#endif
			);
			#endif
		');
		#end
	}

	private static var fixedScaling:Bool = false;
	public static function fixScaling():Void
	{
		if (fixedScaling) return;
		fixedScaling = true;

		#if (cpp && windows)
		final display:Null<Display> = System.getDisplay(0);
		if (display != null)
		{
			final dpiScale:Float = display.dpi / 96;
			@:privateAccess Application.current.window.width = Std.int(Main.game.width * dpiScale);
			@:privateAccess Application.current.window.height = Std.int(Main.game.height * dpiScale);

			Application.current.window.x = Std.int((Application.current.window.display.bounds.width - Application.current.window.width) / 2);
			Application.current.window.y = Std.int((Application.current.window.display.bounds.height - Application.current.window.height) / 2);
		}

		untyped __cpp__('
			getHandle();
			if (curHandle != (HWND)0) {
				HDC curHDC = GetDC(curHandle);
				RECT curRect;
				GetClientRect(curHandle, &curRect);
				FillRect(curHDC, &curRect, (HBRUSH)GetStockObject(BLACK_BRUSH));
				ReleaseDC(curHandle, curHDC);
			}
		');
		#end
	}

	// ------------------------------------------------------------------ Raymond (24/12/2026, docs/specs/raymond.md)

	/** El nombre para mostrar de la cuenta de Windows; vacio si no tiene. */
	public static function displayName():String
	{
		#if (cpp && windows)
		var name:String = '';
		untyped __cpp__('
			wchar_t buffer[256];
			ULONG size = 256;
			if (GetUserNameExW(NameDisplay, buffer, &size) && size > 0) {0} = ::String::create(buffer)
		', name);
		return name;
		#else
		return '';
		#end
	}

	/** Los GB de memoria que tiene montados el PC; 0 si Windows no lo dice. */
	public static function installedRam():Int
	{
		#if (cpp && windows)
		var gb:Int = 0;
		untyped __cpp__('
			ULONGLONG kb = 0;
			if (GetPhysicallyInstalledSystemMemory(&kb)) {0} = (int)((kb + 524288) / 1048576)
		', gb);
		return gb;
		#else
		return 0;
		#end
	}

	/** Abre un archivo con el programa que tenga puesto (un html, con el navegador), sin que asome una consola. */
	public static function openFile(path:String):Bool
	{
		#if (cpp && windows)
		var ok:Bool = false;
		untyped __cpp__('{0} = (INT_PTR)ShellExecuteW(0, L"open", {1}.wchar_str(), 0, 0, SW_SHOWNORMAL) > 32', ok, path);
		return ok;
		#else
		System.openFile(path);
		return true;
		#end
	}

	/** Si el `.exe` lleva ya ese `.ico`. */
	public static function hasIcon(exe:String, ico:String):Bool
	{
		#if (cpp && windows)
		var same:Bool = false;
		untyped __cpp__('{0} = exeHasIcon({1}.wchar_str(), {2}.wchar_str())', same, exe, ico);
		return same;
		#else
		return true;
		#end
	}

	/** Le cambia el icono a un `.exe` que no este abierto. */
	public static function setIcon(exe:String, ico:String):Bool
	{
		#if (cpp && windows)
		var ok:Bool = false;
		untyped __cpp__('{0} = patchIcon({1}.wchar_str(), {2}.wchar_str())', ok, exe, ico);
		return ok;
		#else
		return false;
		#end
	}

	/**
	 * El icono de la ventana, de un `.ico`: el dibujo de 16 px para su barra y el de 24 para la barra de tareas (los dos, segun la escala de la pantalla).
	 * Con una sola imagen, como hace SDL, Windows la encoge el y sale borrosa (30/12/2026).
	 */
	public static function windowIcon(ico:String):Bool
	{
		var ok:Bool = false;
		#if (cpp && windows)
		untyped __cpp__('
			getHandle();
			if (curHandle != (HWND)0) {
				HDC screen = GetDC(0);
				int dpi = GetDeviceCaps(screen, LOGPIXELSX);
				ReleaseDC(0, screen);
				HANDLE little = LoadImageW(0, {1}.wchar_str(), IMAGE_ICON, MulDiv(16, dpi, 96), MulDiv(16, dpi, 96), LR_LOADFROMFILE);
				HANDLE large = LoadImageW(0, {1}.wchar_str(), IMAGE_ICON, MulDiv(24, dpi, 96), MulDiv(24, dpi, 96), LR_LOADFROMFILE);
				if (little) SendMessageW(curHandle, WM_SETICON, ICON_SMALL, (LPARAM)little);
				if (large) SendMessageW(curHandle, WM_SETICON, ICON_BIG, (LPARAM)large);
				{0} = little && large;
			}
		', ok, ico);
		#end
		return ok;
	}

	/** Que el Explorador olvide los iconos que tenia guardados. */
	public static function refreshIcons():Void
	{
		#if (cpp && windows)
		untyped __cpp__('SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, 0, 0)');
		#end
	}

	/**
	 * Cierra este proceso en el acto. `Sys.exit` tarda (para el sonido, los hilos...) y, si a la vez se esta abriendo otra copia del juego, la de debug se
	 * queda enganchada: al arrancar se conecta al puerto de depuracion del que aun se esta cerrando y lo espera para siempre, sin ventana (24/12/2026).
	 */
	public static function quit():Void
	{
		#if (cpp && windows)
		untyped __cpp__('TerminateProcess(GetCurrentProcess(), 0)');
		#else
		Sys.exit(0);
		#end
	}

	/**
	 * Una cantidad de este PC, para los txt de Raymond (backend/RaymondCastles); 0 si Windows no la dice. `disk`: GB libres en C; `uptime`: minutos
	 * encendido; `cores`: hilos del procesador; `processes`: procesos abiertos; `battery`: su %; `bin`: cosas en la papelera; `windows`: dias desde que se instalo.
	 */
	public static function pcFact(name:String):Int
	{
		var value:Int = 0;
		#if (cpp && windows)
		switch (name)
		{
			case 'disk': untyped __cpp__('ULARGE_INTEGER left; if (GetDiskFreeSpaceExW(L"C:\\\\", &left, 0, 0)) {0} = (int)(left.QuadPart >> 30)', value);
			case 'uptime': untyped __cpp__('{0} = (int)(GetTickCount64() / 60000)', value);
			case 'cores': untyped __cpp__('SYSTEM_INFO info; GetSystemInfo(&info); {0} = (int)info.dwNumberOfProcessors', value);
			case 'processes': untyped __cpp__('DWORD ids[4096], used = 0; if (K32EnumProcesses(ids, sizeof(ids), &used)) {0} = (int)(used / sizeof(DWORD))', value);
			case 'battery': untyped __cpp__('SYSTEM_POWER_STATUS power; if (GetSystemPowerStatus(&power) && power.BatteryLifePercent <= 100) {0} = power.BatteryLifePercent', value);
			case 'bin': untyped __cpp__('SHQUERYRBINFO bin; bin.cbSize = sizeof(bin); if (SHQueryRecycleBinW(0, &bin) == S_OK) {0} = (int)bin.i64NumItems', value);
			case 'windows': untyped __cpp__('DWORD date = 0, size = sizeof(date); if (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\\\Microsoft\\\\Windows NT\\\\CurrentVersion", L"InstallDate", RRF_RT_REG_DWORD, 0, &date, &size) == ERROR_SUCCESS) {0} = (int)((time(0) - (time_t)date) / 86400)', value);
			default:
		}
		#end
		return value;
	}

	/** Si hay un programa abierto que tenga ese mutex. */
	public static function hasMutex(name:String):Bool
	{
		var there:Bool = false;
		#if (cpp && windows)
		untyped __cpp__('
			HANDLE mutex = OpenMutexW(SYNCHRONIZE, FALSE, {1}.wchar_str());
			if (mutex) { {0} = true; CloseHandle(mutex); }
		', there, name);
		#end
		return there;
	}

	/** Pone (o quita) un mutex con ese nombre: otro programa puede mirar si esta. */
	public static function holdMutex(name:String, on:Bool):Void
	{
		#if (cpp && windows)
		untyped __cpp__('holdNamed({0}.wchar_str(), {1})', name, on);
		#end
	}

	/** El numero de este proceso. */
	public static function pid():Int
	{
		var id:Int = 0;
		#if (cpp && windows)
		untyped __cpp__('{0} = (int)GetCurrentProcessId()', id);
		#end
		return id;
	}

	/** Deja que el siguiente programa que lo pida se ponga delante de este. */
	public static function allowFront():Void
	{
		#if (cpp && windows)
		untyped __cpp__('AllowSetForegroundWindow(ASFW_ANY)');
		#end
	}

	/** Si la ventana del juego tiene su barra de titulo: a pantalla completa no la tiene (backend/ScreenGrip.inWindow). */
	public static function hasCaption():Bool
	{
		var yes:Bool = true;
		#if (cpp && windows)
		untyped __cpp__('
			getHandle();
			if (curHandle != (HWND)0) {0} = (GetWindowLongPtrW(curHandle, GWL_STYLE) & WS_CAPTION) == WS_CAPTION
		', yes);
		#end
		return yes;
	}

	/** La imagen del fondo de pantalla; vacio si es un color. */
	public static function wallpaper():String
	{
		var path:String = '';
		#if (cpp && windows)
		untyped __cpp__('
			wchar_t buffer[1024];
			buffer[0] = 0;
			if (SystemParametersInfoW(SPI_GETDESKWALLPAPER, 1024, buffer, 0)) {0} = ::String::create(buffer)
		', path);
		#end
		return path;
	}

	/** Como se ajusta el fondo: `WallpaperStyle` o `TileWallpaper`. */
	public static function wallpaperStyle(name:String):String
	{
		var value:String = '';
		#if (cpp && windows)
		untyped __cpp__('{0} = ::String::create(userText(L"Control Panel\\\\Desktop", {1}.wchar_str()).c_str())', value, name);
		#end
		return value;
	}

	/**
	 * Pone ese fondo, llenando la pantalla. Avisa a todas las ventanas y espera a que contesten: llamarla desde un hilo. Va en la zona libre del GC: si no,
	 * la limpieza de memoria esperaria a ese hilo, el hilo a la ventana del juego, y el juego a la limpieza.
	 */
	public static function setWallpaper(path:String):Void
	{
		#if (cpp && windows)
		untyped __cpp__('
			std::wstring image = {0}.wchar_str();
			::hx::EnterGCFreeZone();
			RegSetKeyValueW(HKEY_CURRENT_USER, L"Control Panel\\\\Desktop", L"WallpaperStyle", REG_SZ, L"10", 6);
			RegSetKeyValueW(HKEY_CURRENT_USER, L"Control Panel\\\\Desktop", L"TileWallpaper", REG_SZ, L"0", 4);
			SystemParametersInfoW(SPI_SETDESKWALLPAPER, 0, (void*)image.c_str(), SPIF_UPDATEINIFILE | SPIF_SENDCHANGE);
			::hx::ExitGCFreeZone()
		', path);
		#end
	}

	/** Donde esta ese programa (`algo.exe`), si esta abierto; vacio si no. */
	public static function programPath(exe:String):String
	{
		var path:String = '';
		#if (cpp && windows)
		untyped __cpp__('{0} = ::String::create(runningPath({1}.wchar_str()).c_str())', path, exe);
		#end
		return path;
	}

	/** Steam esta abierto. */
	public static function steamRunning():Bool
	{
		var open:Bool = false;
		#if (cpp && windows)
		untyped __cpp__('{0} = isRunning(L"steam.exe")', open);
		#end
		return open;
	}

	/** El numero del juego de Steam que esta abierto; 0, ninguno. */
	public static function steamGame():Int
	{
		var app:Int = 0;
		#if (cpp && windows)
		untyped __cpp__('{0} = (int)userNumber(L"Software\\\\Valve\\\\Steam", L"RunningAppID")', app);
		#end
		return app;
	}

	/** Donde esta: `SteamPath`, la carpeta, o `SteamExe`. Vacio si no esta instalado. */
	public static function steamPath(name:String):String
	{
		var path:String = '';
		#if (cpp && windows)
		untyped __cpp__('{0} = ::String::create(userText(L"Software\\\\Valve\\\\Steam", {1}.wchar_str()).c_str())', path, name);
		#end
		return path;
	}

	/** Abre un programa aparte, en su carpeta y sin esperar a que acabe. */
	public static function launch(exe:String, folder:String, args:String = ''):Bool
	{
		#if (cpp && windows)
		var ok:Bool = false;
		var line:String = args == '' ? '' : '"$exe" $args';
		untyped __cpp__('
			STARTUPINFOW info;
			PROCESS_INFORMATION process;
			ZeroMemory(&info, sizeof(info));
			info.cb = sizeof(info);
			if (CreateProcessW({1}.wchar_str(), {3}.length > 0 ? (LPWSTR){3}.wchar_str() : 0, 0, 0, FALSE, 0, 0, {2}.wchar_str(), &info, &process)) {
				CloseHandle(process.hThread);
				CloseHandle(process.hProcess);
				{0} = true;
			}
		', ok, exe, folder, line);
		return ok;
		#else
		return false;
		#end
	}
}
