// Tamil for Windows: a native window (WebView2, part of Windows) around the shared offline page in the "web" folder.
#include <windows.h>
#include <shlobj.h>
#include <shellapi.h>
#include <dwmapi.h>
#include <wrl.h>
#include <string>
#include "WebView2.h"
using namespace Microsoft::WRL;

static const wchar_t* HOST = L"tamil.example";               // made-up secure address, answered from the web folder
static const wchar_t* START = L"https://tamil.example/index.html";
static ComPtr<ICoreWebView2Controller> controller;
static ComPtr<ICoreWebView2> web;

static bool dark() {
    DWORD v = 1, n = sizeof v;
    RegGetValueW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", L"AppsUseLightTheme", RRF_RT_REG_DWORD, nullptr, &v, &n);
    return v == 0;
}
static void fail(HWND w, HRESULT hr) {
    wchar_t t[400];
    swprintf_s(t, L"Tamil Typing could not start its window (0x%08X).\n\nIt needs Microsoft Edge WebView2 Runtime, which is normally part of Windows. Open Microsoft's download page?", (unsigned)hr);
    if (MessageBoxW(w, t, L"Tamil Typing", MB_ICONERROR | MB_YESNO) == IDYES)
        ShellExecuteW(w, L"open", L"https://developer.microsoft.com/microsoft-edge/webview2/", nullptr, nullptr, SW_SHOWNORMAL);
    PostQuitMessage(1);
}
static bool ours(LPCWSTR uri) { std::wstring p = std::wstring(L"https://") + HOST + L"/"; return uri && !wcsncmp(uri, p.c_str(), p.size()); }

static HRESULT ready(HWND w, ICoreWebView2Controller* c) {
    controller = c;
    HRESULT hr = c->get_CoreWebView2(&web);
    if (FAILED(hr)) return hr;
    RECT r; GetClientRect(w, &r); c->put_Bounds(r);
    ComPtr<ICoreWebView2Controller2> c2;
    if (SUCCEEDED(controller.As(&c2))) { COREWEBVIEW2_COLOR bg = dark() ? COREWEBVIEW2_COLOR{255, 0x12, 0x15, 0x13} : COREWEBVIEW2_COLOR{255, 0xF4, 0xF5, 0xF2}; c2->put_DefaultBackgroundColor(bg); }
    ComPtr<ICoreWebView2Settings> s;
    if (SUCCEEDED(web->get_Settings(&s))) { s->put_IsStatusBarEnabled(FALSE); s->put_AreDevToolsEnabled(FALSE); }

    wchar_t exe[MAX_PATH]; GetModuleFileNameW(nullptr, exe, MAX_PATH);
    std::wstring dir(exe); dir = dir.substr(0, dir.find_last_of(L'\\')) + L"\\web";
    ComPtr<ICoreWebView2_3> w3;
    if (FAILED(hr = web.As(&w3))) return hr;
    if (FAILED(hr = w3->SetVirtualHostNameToFolderMapping(HOST, dir.c_str(), COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY_CORS))) return hr;

    EventRegistrationToken t;
    // the microphone for our own page; nothing else for anybody
    web->add_PermissionRequested(Callback<ICoreWebView2PermissionRequestedEventHandler>([](ICoreWebView2*, ICoreWebView2PermissionRequestedEventArgs* a) -> HRESULT {
        COREWEBVIEW2_PERMISSION_KIND k; LPWSTR uri = nullptr; a->get_PermissionKind(&k); a->get_Uri(&uri);
        bool ok = ours(uri) && (k == COREWEBVIEW2_PERMISSION_KIND_MICROPHONE || k == COREWEBVIEW2_PERMISSION_KIND_CLIPBOARD_READ);
        CoTaskMemFree(uri);
        return a->put_State(ok ? COREWEBVIEW2_PERMISSION_STATE_ALLOW : COREWEBVIEW2_PERMISSION_STATE_DENY);
    }).Get(), &t);
    web->add_NavigationStarting(Callback<ICoreWebView2NavigationStartingEventHandler>([](ICoreWebView2*, ICoreWebView2NavigationStartingEventArgs* a) -> HRESULT {
        LPWSTR uri = nullptr; a->get_Uri(&uri); if (!ours(uri)) a->put_Cancel(TRUE); CoTaskMemFree(uri); return S_OK;
    }).Get(), &t);
    web->add_ProcessFailed(Callback<ICoreWebView2ProcessFailedEventHandler>([](ICoreWebView2* v, ICoreWebView2ProcessFailedEventArgs* a) -> HRESULT {
        COREWEBVIEW2_PROCESS_FAILED_KIND k; a->get_ProcessFailedKind(&k);
        return k == COREWEBVIEW2_PROCESS_FAILED_KIND_RENDER_PROCESS_EXITED ? v->Reload() : S_OK;
    }).Get(), &t);
    c->MoveFocus(COREWEBVIEW2_MOVE_FOCUS_REASON_PROGRAMMATIC);
    return web->Navigate(START);
}

static LRESULT CALLBACK proc(HWND w, UINT m, WPARAM a, LPARAM b) {
    switch (m) {
    case WM_SIZE: if (controller) { RECT r; GetClientRect(w, &r); controller->put_Bounds(r); } return 0;
    case WM_MOVE: if (controller) controller->NotifyParentWindowPositionChanged(); return 0;
    case WM_SETFOCUS: if (controller) controller->MoveFocus(COREWEBVIEW2_MOVE_FOCUS_REASON_PROGRAMMATIC); return 0;
    case WM_DPICHANGED: { RECT* r = (RECT*)b; SetWindowPos(w, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE); return 0; }
    case WM_GETMINMAXINFO: { UINT d = GetDpiForWindow(w); ((MINMAXINFO*)b)->ptMinTrackSize = {MulDiv(380, d, 96), MulDiv(460, d, 96)}; return 0; }
    case WM_DESTROY: if (controller) controller->Close(); PostQuitMessage(0); return 0;
    }
    return DefWindowProcW(w, m, a, b);
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR, int show) {
    CreateMutexW(nullptr, FALSE, L"TamilAppRunning"); // one window; the installer also looks for this name
    if (GetLastError() == ERROR_ALREADY_EXISTS) {
        if (HWND o = FindWindowW(L"TamilWindow", nullptr)) { if (IsIconic(o)) ShowWindow(o, SW_RESTORE); SetForegroundWindow(o); }
        return 0;
    }
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    WNDCLASSEXW c{sizeof c}; c.lpfnWndProc = proc; c.hInstance = inst; c.lpszClassName = L"TamilWindow";
    c.hCursor = LoadCursor(nullptr, IDC_ARROW); c.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(1));
    c.hIconSm = (HICON)LoadImageW(inst, MAKEINTRESOURCEW(1), IMAGE_ICON, GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), 0);
    c.hbrBackground = CreateSolidBrush(dark() ? RGB(0x12, 0x15, 0x13) : RGB(0xF4, 0xF5, 0xF2));
    RegisterClassExW(&c);
    UINT d = GetDpiForSystem();
    HWND w = CreateWindowExW(0, c.lpszClassName, L"Tamil Typing", WS_OVERLAPPEDWINDOW, CW_USEDEFAULT, CW_USEDEFAULT, MulDiv(780, d, 96), MulDiv(820, d, 96), nullptr, nullptr, inst, nullptr);
    BOOL dk = dark(); DwmSetWindowAttribute(w, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &dk, sizeof dk);
    ShowWindow(w, show);

    std::wstring data; PWSTR local = nullptr;
    if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &local))) data = std::wstring(local) + L"\\Tamil";
    CoTaskMemFree(local);
    HRESULT hr = CreateCoreWebView2EnvironmentWithOptions(nullptr, data.c_str(), nullptr,
        Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>([w](HRESULT r, ICoreWebView2Environment* env) -> HRESULT {
            if (FAILED(r)) { fail(w, r); return S_OK; }
            return env->CreateCoreWebView2Controller(w, Callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>([w](HRESULT r, ICoreWebView2Controller* c) -> HRESULT {
                if (SUCCEEDED(r)) r = ready(w, c);
                if (FAILED(r)) fail(w, r);
                return S_OK;
            }).Get());
        }).Get());
    if (FAILED(hr)) fail(w, hr);
    MSG m; while (GetMessageW(&m, nullptr, 0, 0) > 0) { TranslateMessage(&m); DispatchMessageW(&m); }
    return (int)m.wParam;
}
