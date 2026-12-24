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

#define attributeDarkMode 20
#define attributeDarkModeFallback 19

#define attributeCaptionColor 34
#define attributeTextColor 35
#define attributeBorderColor 36

struct HandleData {
	DWORD pid = 0;
	HWND handle = 0;
};

BOOL CALLBACK findByPID(HWND handle, LPARAM lParam) {
	DWORD targetPID = ((HandleData*)lParam)->pid;
	DWORD curPID = 0;

	GetWindowThreadProcessId(handle, &curPID);
	if (targetPID != curPID || GetWindow(handle, GW_OWNER) != (HWND)0 || !IsWindowVisible(handle)) {
		return TRUE;
	}

	((HandleData*)lParam)->handle = handle;
	return FALSE;
}

HWND curHandle = 0;
void getHandle() {
	if (curHandle == (HWND)0) {
		HandleData data;
		data.pid = GetCurrentProcessId();
		EnumWindows(findByPID, (LPARAM)&data);
		curHandle = data.handle;
	}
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
			// basta con el primer dibujo: los dos iconos no comparten ninguno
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
