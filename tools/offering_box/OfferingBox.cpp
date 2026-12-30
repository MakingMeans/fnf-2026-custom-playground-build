// El programa de Raymond (el usuario, 25/12/2026; docs/specs/offering-box.md): una sola ventana con su tienda y con los ocho candados del TASK KILLER.
//
// Habla con el juego por dos archivos de VERY_IMPORTANT_STUFF\offering_box: `in.txt` (del juego a la pagina) y `out.txt` (al reves), un mensaje por linea.
// Las dos paginas (shop.html y locks.html) las escribe ahi el juego. No usa la red: la resolucion de nombres va cortada, solo se puede navegar a esas dos
// paginas y ellas llevan `default-src 'none'`. No lee, ni toca, ningun otro archivo ni programa.
//
// `OfferingBox.exe undo` (lo llama UNDO_EVERYTHING.bat) vuelve a poner el fondo de pantalla que habia antes del de Raymond y, si ella paro Wallpaper Engine para
// que se viera el suyo, le manda seguir con su propia orden (`-control play`). Nada mas (backend/Mischief).
//
// Uso: OfferingBox.exe [carpeta] [pid del juego] [pagina]. Con doble clic: la carpeta es la suya. Se compila con tools/offering_box/build.bat.
//
// Solo existe mientras el juego lo necesita (el usuario, 26/12/2026): el juego tiene el mutex WANTED mientras puede estar abierto y HELD mientras espera
// algo de el. Sin WANTED no se abre (a mano, con un error) y, abierto, se cierra. Con HELD no se deja cerrar: ni la X, ni Alt+F4, ni el boton de la pagina.
// El Administrador de tareas y apagar el PC siguen igual, y al cerrarse o caerse el juego Windows suelta los dos.
// Con GUIDE (29/12/2026: el juego abierto y la primera sesion con Raymond acabada) se puede abrir a mano, por la guia de objetos de la tienda, y se queda hasta
// que lo cierre el jugador o se cierre el juego. El que lanza el juego no mira GUIDE.
// Con /DPRUEBA (pruebas en un escritorio oculto): sin abrir el navegador si falla WebView2 y sin el sonido del error.
#include <windows.h>
#include <windowsx.h>
#include <shellapi.h>
#include <shlwapi.h>
#include <dwmapi.h>
#include <tlhelp32.h>
#include <wrl.h>
#include <string>
#include <vector>
#include <cstdlib>
#include <ctime>
#include "WebView2.h"
#include "WebView2EnvironmentOptions.h"

using namespace Microsoft::WRL;
using std::wstring;
using std::string;

static const wchar_t *CLASS_NAME = L"OfferingBoxWindow", *MUTEX_NAME = L"FNF2026_OfferingBox", *HOST = L"https://offering-box.example/";
static const wchar_t *WANTED = L"FNF2026_OfferingBox_Wanted", *HELD = L"FNF2026_OfferingBox_Held", *GUIDE = L"FNF2026_OfferingBox_Guide"; // los pone el juego (backend/OfferingBox)
static const int FLEES = 3;           // veces que la ventana se escapa de la X
static const UINT_PTR POLL = 1, RUN = 2, WATCH = 3;

static HWND window;
static ComPtr<ICoreWebView2Controller> controller;
static ComPtr<ICoreWebView2> web;
static wstring folder, firstPage = L"shop";
static DWORD game = 0;
static LONGLONG readAt = 0;           // por donde va in.txt
static bool ready = false;            // la pagina ya escucha
static bool byHand = false;           // abierto con doble clic, no por el juego
static std::vector<wstring> waiting;  // lo que llego antes
static int fled = 0;
static RECT from, to;
static ULONGLONG runStart = 0;

static wstring wide(const string &text) {
    int n = MultiByteToWideChar(CP_UTF8, 0, text.data(), (int)text.size(), 0, 0);
    wstring out(n, 0);
    MultiByteToWideChar(CP_UTF8, 0, text.data(), (int)text.size(), &out[0], n);
    return out;
}

/** Hay alguien con ese mutex. */
static bool there(const wchar_t *name) {
    HANDLE mutex = OpenMutexW(SYNCHRONIZE, FALSE, name);
    if (!mutex) return false;
    CloseHandle(mutex);
    return true;
}

/** Puede estar abierto: lo necesita el juego o, abierto a mano, por la guia de objetos. */
static bool welcome() {
    return there(WANTED) || (byHand && there(GUIDE));
}

// ------------------------------------------------------------------ los mensajes
static LONGLONG sizeOf(const wstring &path) {
    WIN32_FILE_ATTRIBUTE_DATA info;
    if (!GetFileAttributesExW(path.c_str(), GetFileExInfoStandard, &info)) return 0;
    return ((LONGLONG)info.nFileSizeHigh << 32) | info.nFileSizeLow;
}

/** Al juego: solo letras, numeros y poco mas, y corto. */
static void tellGame(const wstring &text) {
    string line;
    for (wchar_t c : text) if (line.size() < 120 && ((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c == ' ' || c == '_')) line += (char)c;
    line += "\n";
    HANDLE file = CreateFileW((folder + L"\\out.txt").c_str(), FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if (file == INVALID_HANDLE_VALUE) return;
    DWORD done;
    WriteFile(file, line.data(), (DWORD)line.size(), &done, 0);
    CloseHandle(file);
}

static void goTo(const wstring &page) {
    // «shop», «locks», «shop#shutdown»...
    size_t at = page.find(L'#');
    wstring name = page.substr(0, at), part = at == wstring::npos ? L"" : page.substr(at);
    if (name != L"shop" && name != L"locks") return;
    if (!PathFileExistsW((folder + L"\\" + name + L".html").c_str())) return;
    ready = false;
    // con ?n= para que cambiar solo el # tambien vuelva a cargarla (el juego la puede haber reescrito)
    if (web) web->Navigate((HOST + name + L".html?n=" + std::to_wstring(GetTickCount64()) + part).c_str());
}

/** El juego que lo abrio: si se cierra, esto se cierra con el (el usuario, 25/12/2026). */
static HANDLE gameProcess = 0;

/** La mas grande de las suyas: el juego tiene alguna otra diminuta (30/12/2026). */
static BOOL CALLBACK findGame(HWND w, LPARAM out) {
    DWORD pid = 0;
    GetWindowThreadProcessId(w, &pid);
    if (pid != game || !IsWindowVisible(w) || GetWindow(w, GW_OWNER)) return TRUE;
    HWND best = *(HWND *)out;
    RECT a = {}, b = {};
    GetWindowRect(w, &a);
    if (best) GetWindowRect(best, &b);
    if (IsIconic(w) || (LONGLONG)(a.right - a.left) * (a.bottom - a.top) > (LONGLONG)(b.right - b.left) * (b.bottom - b.top)) *(HWND *)out = w;
    return TRUE;
}

/** Pone delante la ventana del juego (solo la del que la abrio). */
static void showGame() {
    HWND found = 0;
    if (game) EnumWindows(findGame, (LPARAM)&found);
    if (found) SetForegroundWindow(found);
}

/** Donde estaba la ventana del juego antes de ponerse al lado: al cerrarse esto, vuelve. */
static HWND moved = 0;
static RECT movedFrom;

/**
 * El juego a la izquierda y esto a la derecha, que se vean los dos (el usuario, 30/12/2026: el codigo se escribe a la vez en los dos), y el teclado para el
 * juego. Si no caben enteros, el juego queda delante y de esto asoma lo de la derecha.
 */
static void dock() {
    HWND other = 0;
    if (game) EnumWindows(findGame, (LPARAM)&other);
    if (!other || IsZoomed(other) || IsIconic(other)) return;
    MONITORINFO screen = {sizeof(screen)};
    GetMonitorInfoW(MonitorFromWindow(other, MONITOR_DEFAULTTONEAREST), &screen);
    RECT area = screen.rcWork, g, me;
    GetWindowRect(other, &g);
    GetWindowRect(window, &me);
    int gw = g.right - g.left, gh = g.bottom - g.top, room = area.right - area.left - gw;
    if (room < 0) return;
    int w = max(560, min((int)(me.right - me.left), room)), h = min((int)(me.bottom - me.top), (int)(area.bottom - area.top));
    if (!moved) { moved = other; movedFrom = g; }
    int space = max(0, room - w);
    SetWindowPos(other, 0, area.left + space / 3, g.top, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS);
    int y = max((int)area.top, min(g.top + (gh - h) / 2, (int)area.bottom - h));
    SetWindowPos(window, 0, area.right - w - space / 3, y, w, h, SWP_NOZORDER | SWP_NOACTIVATE);
    SetForegroundWindow(other);
}

/** Al irse, el juego vuelve a su sitio (si nadie lo ha movido ya de tamano). */
static void undock() {
    if (moved && IsWindow(moved) && !IsZoomed(moved) && !IsIconic(moved)) {
        RECT now;
        GetWindowRect(moved, &now);
        if (now.right - now.left == movedFrom.right - movedFrom.left)
            SetWindowPos(moved, 0, movedFrom.left, movedFrom.top, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS);
    }
    moved = 0;
}

/** Se necesita: no se cierra. Tiembla, para que se vea que ha oido. */
static void refuse() {
    if (IsZoomed(window) || IsIconic(window)) return;
    RECT r;
    GetWindowRect(window, &r);
    for (int step : {-16, 14, -11, 8, -5, 3, 0}) {
        SetWindowPos(window, 0, r.left + step, r.top, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
        Sleep(28);
    }
}

static void toPage(const wstring &line) {
    if (line == L"quit") { showGame(); DestroyWindow(window); return; }
    if (line == L"front") { if (IsIconic(window)) ShowWindow(window, SW_RESTORE); SetForegroundWindow(window); return; }
    if (line == L"dock") { dock(); return; }
    if (line.compare(0, 5, L"page ") == 0) { goTo(line.substr(5)); return; }
    if (ready && web) web->PostWebMessageAsString(line.c_str());
    else waiting.push_back(line);
}

static void fromPage(const wstring &line) {
    if (line == L"ready") {
        ready = true;
        std::vector<wstring> now;
        now.swap(waiting);
        for (auto &one : now) toPage(one);
    }
    else if (line == L"game") showGame();
    else if (line.compare(0, 5, L"page ") == 0) goTo(line.substr(5));
    else if (line == L"close") { if (there(HELD)) refuse(); else { tellGame(L"closed"); DestroyWindow(window); } }
    else tellGame(line);
}

static void poll() {
    wstring path = folder + L"\\in.txt";
    LONGLONG size = sizeOf(path);
    if (size < readAt) readAt = 0; // el juego lo ha empezado de nuevo
    if (size == readAt) return;
    HANDLE file = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0);
    if (file == INVALID_HANDLE_VALUE) return;
    LARGE_INTEGER at;
    at.QuadPart = readAt;
    SetFilePointerEx(file, at, 0, FILE_BEGIN);
    string text((size_t)min(size - readAt, (LONGLONG)8192), 0);
    DWORD got = 0;
    ReadFile(file, &text[0], (DWORD)text.size(), &got, 0);
    CloseHandle(file);
    text.resize(got);
    size_t end = text.rfind('\n');
    if (end == string::npos) return; // a medio escribir
    readAt += end + 1;
    size_t start = 0;
    while (start <= end) {
        size_t stop = text.find('\n', start);
        string line = text.substr(start, stop - start);
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (!line.empty()) toPage(wide(line));
        if (!IsWindow(window)) return;
        start = stop + 1;
    }
}

// ------------------------------------------------------------------ la ventana
/** Se escapa a otra parte de la pantalla, lejos del raton. */
static void flee() {
    fled++;
    MONITORINFO screen = {sizeof(screen)};
    GetMonitorInfoW(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &screen);
    if (IsZoomed(window)) ShowWindow(window, SW_RESTORE);
    GetWindowRect(window, &from);
    int w = from.right - from.left, h = from.bottom - from.top;
    int spanX = max(1L, screen.rcWork.right - screen.rcWork.left - w), spanY = max(1L, screen.rcWork.bottom - screen.rcWork.top - h);
    POINT mouse;
    GetCursorPos(&mouse);
    int best = -1;
    for (int i = 0; i < 12; i++) {
        int x = screen.rcWork.left + rand() % spanX, y = screen.rcWork.top + rand() % spanY;
        int far_ = abs(x + w - mouse.x) + abs(y - mouse.y) + (x + w > mouse.x && x < mouse.x && y < mouse.y && y + 60 > mouse.y ? -5000 : 0);
        if (far_ > best) { best = far_; to = {x, y, x + w, y + h}; }
    }
    runStart = GetTickCount64();
    SetTimer(window, RUN, 10, 0);
    toPage(L"flee " + std::to_wstring(fled));
}

static LRESULT CALLBACK proc(HWND w, UINT message, WPARAM wp, LPARAM lp) {
    switch (message) {
    case WM_NCLBUTTONDOWN:
        // solo la X con el raton: Alt+F4, el menu de la ventana y la barra de tareas la cierran siempre. Abierta a mano para leer la guia no se escapa
        if (wp == HTCLOSE && fled < FLEES && ready && there(WANTED)) { flee(); return 0; }
        break;
    case WM_TIMER:
        if (wp == WATCH) { // el juego se ha cerrado o ya no lo necesita (aunque la pagina no haya llegado a cargar)
            if (gameProcess && WaitForSingleObject(gameProcess, 0) == WAIT_OBJECT_0) DestroyWindow(w);
            else if (!welcome()) { showGame(); DestroyWindow(w); }
            return 0;
        }
        if (wp == POLL) {
            poll();
        }
        else {
            double t = min(1.0, (GetTickCount64() - runStart) / 260.0), k = 1 - (1 - t) * (1 - t) * (1 - t);
            SetWindowPos(w, 0, from.left + (int)((to.left - from.left) * k), from.top + (int)((to.top - from.top) * k), 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
            if (t >= 1) KillTimer(w, RUN);
        }
        return 0;
    case WM_SIZE:
        if (controller) {
            RECT area;
            GetClientRect(w, &area);
            controller->put_Bounds(area);
            controller->put_IsVisible(wp != SIZE_MINIMIZED);
        }
        return 0;
    case WM_DPICHANGED: {
        RECT *next = (RECT *)lp;
        SetWindowPos(w, 0, next->left, next->top, next->right - next->left, next->bottom - next->top, SWP_NOZORDER | SWP_NOACTIVATE);
        return 0;
    }
    case WM_GETMINMAXINFO: ((MINMAXINFO *)lp)->ptMinTrackSize = {520, 420}; return 0;
    case WM_CLOSE:
        if (there(HELD)) { refuse(); return 0; }
        tellGame(L"closed");
        DestroyWindow(w);
        return 0;
    case WM_DESTROY:
        undock();
        if (controller) controller->Close();
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(w, message, wp, lp);
}

/** Sin WebView2: la tienda en el navegador, como antes, y el juego sigue sin mensajes. */
static void giveUp() {
    tellGame(L"nowebview");
#ifndef PRUEBA
    ShellExecuteW(0, L"open", (folder + L"\\" + firstPage.substr(0, firstPage.find(L'#')) + L".html").c_str(), 0, 0, SW_SHOWNORMAL);
#endif
    DestroyWindow(window);
}

static HRESULT setUp(ICoreWebView2Controller *made) {
    controller = made;
    controller->get_CoreWebView2(&web);
    ComPtr<ICoreWebView2Settings> settings;
    web->get_Settings(&settings);
    settings->put_AreDevToolsEnabled(FALSE);
    settings->put_AreDefaultContextMenusEnabled(FALSE);
    settings->put_IsStatusBarEnabled(FALSE);
    settings->put_AreHostObjectsAllowed(FALSE);
    settings->put_AreDefaultScriptDialogsEnabled(FALSE);
    ComPtr<ICoreWebView2Settings4> more;
    if (SUCCEEDED(settings.As(&more))) { more->put_IsGeneralAutofillEnabled(FALSE); more->put_IsPasswordAutosaveEnabled(FALSE); }
    ComPtr<ICoreWebView2_3> folders;
    if (FAILED(web.As(&folders))) { giveUp(); return S_OK; }
    folders->SetVirtualHostNameToFolderMapping(L"offering-box.example", folder.c_str(), COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY);

    EventRegistrationToken token;
    web->add_NavigationStarting(Callback<ICoreWebView2NavigationStartingEventHandler>([](ICoreWebView2 *, ICoreWebView2NavigationStartingEventArgs *args) -> HRESULT {
        LPWSTR uri = 0;
        args->get_Uri(&uri);
        if (!uri || wcsncmp(uri, HOST, wcslen(HOST))) args->put_Cancel(TRUE);
        CoTaskMemFree(uri);
        return S_OK;
    }).Get(), &token);
    web->add_NewWindowRequested(Callback<ICoreWebView2NewWindowRequestedEventHandler>([](ICoreWebView2 *, ICoreWebView2NewWindowRequestedEventArgs *args) -> HRESULT {
        args->put_Handled(TRUE);
        return S_OK;
    }).Get(), &token);
    web->add_PermissionRequested(Callback<ICoreWebView2PermissionRequestedEventHandler>([](ICoreWebView2 *, ICoreWebView2PermissionRequestedEventArgs *args) -> HRESULT {
        COREWEBVIEW2_PERMISSION_KIND kind;
        args->get_PermissionKind(&kind);
        args->put_State(COREWEBVIEW2_PERMISSION_STATE_DENY);
        return S_OK;
    }).Get(), &token);
    web->add_DocumentTitleChanged(Callback<ICoreWebView2DocumentTitleChangedEventHandler>([](ICoreWebView2 *sender, IUnknown *) -> HRESULT {
        LPWSTR title = 0;
        sender->get_DocumentTitle(&title);
        if (title) SetWindowTextW(window, title);
        CoTaskMemFree(title);
        return S_OK;
    }).Get(), &token);
    web->add_WebMessageReceived(Callback<ICoreWebView2WebMessageReceivedEventHandler>([](ICoreWebView2 *, ICoreWebView2WebMessageReceivedEventArgs *args) -> HRESULT {
        LPWSTR text = 0;
        if (SUCCEEDED(args->TryGetWebMessageAsString(&text)) && text) fromPage(text);
        CoTaskMemFree(text);
        return S_OK;
    }).Get(), &token);

    RECT area;
    GetClientRect(window, &area);
    controller->put_Bounds(area);
    goTo(firstPage);
    SetTimer(window, POLL, 150, 0);
    return S_OK;
}

/** Ese programa esta abierto, y desde ese mismo archivo. */
static bool runningFrom(const wstring &path) {
    HANDLE list = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (list == INVALID_HANDLE_VALUE) return false;
    PROCESSENTRY32W entry = {sizeof(entry)};
    bool found = false;
    for (BOOL more = Process32FirstW(list, &entry); more && !found; more = Process32NextW(list, &entry)) {
        if (_wcsicmp(entry.szExeFile, PathFindFileNameW(path.c_str()))) continue;
        HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, entry.th32ProcessID);
        if (!process) continue;
        wchar_t own[1024];
        DWORD size = 1024;
        found = QueryFullProcessImageNameW(process, 0, own, &size) && !_wcsicmp(own, path.c_str());
        CloseHandle(process);
    }
    CloseHandle(list);
    return found;
}

/** Wallpaper Engine, si ella lo paro: que siga. Solo ese programa, solo esa orden y solo si sigue abierto (si no, no hay nada que reanudar). */
static wstring resume(const wstring &engine, bool run) {
    const wchar_t *name = PathFindFileNameW(engine.c_str());
    if (engine.empty() || (_wcsicmp(name, L"wallpaper32.exe") && _wcsicmp(name, L"wallpaper64.exe")) || !runningFrom(engine)) return L"";
    wstring order = L"\"" + engine + L"\" -control play";
    if (!run) return order;
    wstring line = order;
    STARTUPINFOW info = {sizeof(info)};
    PROCESS_INFORMATION process;
    if (CreateProcessW(engine.c_str(), &line[0], 0, 0, FALSE, 0, 0, engine.substr(0, engine.size() - wcslen(name)).c_str(), &info, &process)) {
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
    }
    return order;
}

/**
 * Repone el fondo apuntado en undo.txt: la copia guardada, el archivo de donde salia, WallpaperStyle, TileWallpaper y el Wallpaper Engine que paro.
 * check: solo escribe en undo_check.txt que haria, para probarlo sin tocar el PC (con /DPRUEBA, ademas, manda seguir al Wallpaper Engine apuntado: el de mentira).
 */
static int undo(bool check) {
    HANDLE file = CreateFileW((folder + L"\\undo.txt").c_str(), GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0);
    if (file == INVALID_HANDLE_VALUE) return 1;
    char buffer[4096];
    DWORD got = 0;
    ReadFile(file, buffer, sizeof(buffer), &got, 0);
    CloseHandle(file);
    std::vector<wstring> lines(1);
    for (wchar_t c : wide(string(buffer, got))) {
        if (c == '\n') lines.push_back(L"");
        else if (c != '\r') lines.back() += c;
    }
    lines.resize(5);
    // el archivo de siempre, si sigue ahi; si no (o si era el que guarda Windows, que ya es otro), la copia
    bool own = lines[1].empty() || lines[1].find(L"TranscodedWallpaper") != wstring::npos || !PathFileExistsW(lines[1].c_str());
    wstring image = !own ? lines[1] : lines[0].empty() ? L"" : folder + L"\\" + lines[0];
    if (check) {
        HANDLE out = CreateFileW((folder + L"\\undo_check.txt").c_str(), GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0);
#ifdef PRUEBA
        const bool run = true;
#else
        const bool run = false;
#endif
        wstring text = image + L"\n" + lines[2] + L"\n" + lines[3] + L"\n" + resume(lines[4], run) + L"\n";
        DWORD wrote = 0;
        WriteFile(out, text.c_str(), (DWORD)text.size() * 2, &wrote, 0);
        CloseHandle(out);
        return 0;
    }
    const wchar_t *names[] = {L"WallpaperStyle", L"TileWallpaper"};
    for (int i = 0; i < 2; i++)
        if (!lines[2 + i].empty()) RegSetKeyValueW(HKEY_CURRENT_USER, L"Control Panel\\Desktop", names[i], REG_SZ, lines[2 + i].c_str(), (DWORD)(lines[2 + i].size() + 1) * 2);
    BOOL done = SystemParametersInfoW(SPI_SETDESKWALLPAPER, 0, (void *)image.c_str(), SPIF_UPDATEINIFILE | SPIF_SENDCHANGE);
    resume(lines[4], true);
    return done ? 0 : 1;
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE, LPWSTR, int) {
    int count = 0;
    LPWSTR *args = CommandLineToArgvW(GetCommandLineW(), &count);
    wchar_t self[MAX_PATH * 4];
    GetModuleFileNameW(0, self, MAX_PATH * 4);
    PathRemoveFileSpecW(self);
    if (count > 1 && !wcscmp(args[1], L"undo")) {
        folder = wstring(self) + L"\\offering_box";
        return undo(count > 2 && !wcscmp(args[2], L"check"));
    }

    // solo si el juego lo necesita, o a mano por la guia. Abierto a mano cuando no, un error; si lo lanzo el juego y ya no hace falta, nada
    byHand = count < 2;
    if (byHand && !there(WANTED)) firstPage = L"shop#items";
    if (!welcome()) {
#ifdef PRUEBA
        const UINT icon = 0;
#else
        const UINT icon = MB_ICONERROR;
#endif
        if (count < 2) MessageBoxW(0, L"Nobody is asking for an offering right now.\nOpen the game first. It knows when to let you in.", L"OfferingBox.exe", MB_OK | icon);
        return 0;
    }

    HANDLE mutex = CreateMutexW(0, TRUE, MUTEX_NAME);
    if (GetLastError() == ERROR_ALREADY_EXISTS) { // ya esta abierto: se pone delante
        HWND other = FindWindowW(CLASS_NAME, 0);
        if (other) { if (IsIconic(other)) ShowWindow(other, SW_RESTORE); SetForegroundWindow(other); }
        return 0;
    }
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    CoInitializeEx(0, COINIT_APARTMENTTHREADED);
    srand((unsigned)time(0));

    folder = wstring(count > 1 ? args[1] : self) + L"\\offering_box";
    if (count > 2) game = _wtoi(args[2]);
    if (game) gameProcess = OpenProcess(SYNCHRONIZE, FALSE, game);
    if (count > 3) firstPage = args[3];
    if (count < 2) readAt = sizeOf(folder + L"\\in.txt"); // con doble clic, lo ya dicho no cuenta

    if (!PathFileExistsW((folder + L"\\shop.html").c_str())) {
        MessageBoxW(0, L"This box is empty.\nSomebody has to open it from the inside first.", L"The Offering Box", MB_ICONINFORMATION);
        return 0;
    }

    WNDCLASSW type = {};
    type.lpfnWndProc = proc;
    type.hInstance = instance;
    type.lpszClassName = CLASS_NAME;
    type.hCursor = LoadCursor(0, IDC_ARROW);
    type.hIcon = LoadIconW(instance, MAKEINTRESOURCEW(1));
    type.hbrBackground = CreateSolidBrush(RGB(0, 128, 128));
    RegisterClassW(&type);
    double scale = GetDpiForSystem() / 96.0;
    RECT work;
    SystemParametersInfoW(SPI_GETWORKAREA, 0, &work, 0);
    int w = min((int)(1080 * scale), (int)((work.right - work.left) * 0.8)), h = min((int)(780 * scale), (int)((work.bottom - work.top) * 0.85));
    window = CreateWindowExW(0, CLASS_NAME, L"The Offering Box", WS_OVERLAPPEDWINDOW, work.left + (work.right - work.left - w) / 2, work.top + (work.bottom - work.top - h) / 2, w, h, 0, 0, instance, 0);
    ShowWindow(window, SW_SHOWNORMAL);
    SetForegroundWindow(window);
    tellGame(L"opened");
    SetTimer(window, WATCH, 150, 0);

    wchar_t temp[MAX_PATH];
    GetTempPathW(MAX_PATH, temp);
    auto options = Make<CoreWebView2EnvironmentOptions>();
    // nada de red: ni la pagina ni lo que el navegador haga por su cuenta
    options->put_AdditionalBrowserArguments(L"--host-resolver-rules=\"MAP * ~NOTFOUND\" --disable-background-networking --disable-component-update --disable-sync --no-pings --autoplay-policy=no-user-gesture-required");
    HRESULT made = CreateCoreWebView2EnvironmentWithOptions(0, (wstring(temp) + L"OfferingBox").c_str(), options.Get(),
        Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>([](HRESULT result, ICoreWebView2Environment *environment) -> HRESULT {
            if (FAILED(result) || !environment) { giveUp(); return S_OK; }
            environment->CreateCoreWebView2Controller(window, Callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>([](HRESULT result, ICoreWebView2Controller *made) -> HRESULT {
                if (FAILED(result) || !made) { giveUp(); return S_OK; }
                return setUp(made);
            }).Get());
            return S_OK;
        }).Get());
    if (FAILED(made)) giveUp();

    MSG message;
    while (GetMessageW(&message, 0, 0, 0) > 0) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    CloseHandle(mutex);
    return 0;
}
