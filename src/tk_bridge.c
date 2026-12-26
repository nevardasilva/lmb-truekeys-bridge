// SPDX-License-Identifier: GPL-3.0-or-later
// tk_bridge.dll: starts truekeys inside Larp More Better 0.9's converted game (larp.exe).
// - LMB loads it from its mods folder after its own changes to the game and before game code runs.
// - truekeys' stand-in only starts when the header shows the original SizeOfImage. The converted
//   exe has extra sections, so the original size is shown while truekeys loads.
// - Three call sites that truekeys redirects were turned into jumps for LMB's own mouse (vehicle
//   auto-center, map camera, map cursor). LMB's mouse is off here, so they get their stock call back.
#include <windows.h>
#define BUILD_STAMP 0x6AF783D4u
#define BUILD_SIZE  0x0B06D000u
static HANDLE lf = INVALID_HANDLE_VALUE;
static void put(const char *s) { DWORD n = 0, w; while (s[n]) n++; if (lf != INVALID_HANDLE_VALUE) WriteFile(lf, s, n, &w, NULL); }
static void hex(const char *label, unsigned long long v) {
    char b[24]; int i = 0, d; put(label); b[i++] = '0'; b[i++] = 'x';
    for (d = 60; d >= 0; d -= 4) { int x = (int)((v >> d) & 15); if (i > 2 || x || d == 0) b[i++] = (char)(x < 10 ? '0' + x : 'A' + x - 10); }
    b[i++] = '\r'; b[i++] = '\n'; b[i] = 0; put(b);
}
struct site { DWORD at, to; };
static const struct site SITES[3] = { { 0x007C5EE1, 0x00B69900 }, { 0x02322EC3, 0x02324020 }, { 0x02323392, 0x023246D0 } };
static void stock_calls(unsigned char *base) {
    for (int i = 0; i < 3; i++) {
        unsigned char *p = base + SITES[i].at; int rel = (int)(SITES[i].to - (SITES[i].at + 5)); DWORD old, tmp;
        hex("site ", SITES[i].at);
        if (p[0] == 0xE8 && *(int *)(p + 1) == rel) { put("  stock call\r\n"); continue; }
        if (p[0] != 0xE8 && p[0] != 0xE9) { put("  unknown code, left alone\r\n"); continue; }
        if (!VirtualProtect(p, 5, PAGE_EXECUTE_READWRITE, &old)) { put("  not writable, left alone\r\n"); continue; }
        p[0] = 0xE8; *(int *)(p + 1) = rel;
        VirtualProtect(p, 5, old, &tmp); FlushInstructionCache(GetCurrentProcess(), p, 5);
        put("  stock call put back\r\n");
    }
}
static void start(HINSTANCE self) {
    WCHAR on[8], path[1024], game[1024]; DWORD n, k, old = 0, tmp, err;
    n = GetEnvironmentVariableW(L"LARP_TRUEKEYS", on, 8);
    if (n != 1 || on[0] != L'1') return;
    n = GetModuleFileNameW(self, path, 1000);
    if (!n || n >= 1000) return;
    for (k = n; k && path[k - 1] != L'\\'; k--) {}
    lstrcpyW(path + k, L"tk_bridge.log");
    lf = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    put("tk_bridge 1.0.0 for LMB 0.9\r\n");
    unsigned char *base = (unsigned char *)GetModuleHandleW(NULL);
    if (!base || *(WORD *)base != 0x5A4D) { put("no game image\r\n"); return; }
    unsigned char *nt = base + *(DWORD *)(base + 0x3C);
    DWORD stamp = *(DWORD *)(nt + 8), *size = (DWORD *)(nt + 0x18 + 56), had = *size;
    hex("image ", (unsigned long long)base); hex("stamp ", stamp); hex("size ", had);
    if (stamp != BUILD_STAMP || had < BUILD_SIZE) { put("this is not the converted build 1.0.2.1: truekeys not started\r\n"); return; }
    n = GetEnvironmentVariableW(L"LARP_GAME_DIR", game, 900);
    if (!n || n >= 900) { put("LARP_GAME_DIR is not set: start the game from larp-launcher.exe\r\n"); return; }
    n = (DWORD)lstrlenW(game);
    while (n && (game[n - 1] == L'\\' || game[n - 1] == L'/')) game[--n] = 0;
    lstrcatW(game, L"\\amd_fidelityfx_loader_xbox.dll");
    if (GetFileAttributesW(game) == INVALID_FILE_ATTRIBUTES) { put("amd_fidelityfx_loader_xbox.dll not in the game folder: is truekeys installed?\r\n"); return; }
    stock_calls(base);
    BOOL shown = FALSE;
    if (had != BUILD_SIZE) {
        if (!VirtualProtect(size, 4, PAGE_READWRITE, &old)) { hex("header not writable, error ", GetLastError()); return; }
        *size = BUILD_SIZE; shown = TRUE;
    }
    HMODULE tk = LoadLibraryExW(game, NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
    err = tk ? 0 : GetLastError();
    if (shown) { *size = had; VirtualProtect(size, 4, old, &tmp); }
    if (!tk) { hex("truekeys did not load, error ", err); return; }
    hex("truekeys loaded at ", (unsigned long long)tk);
    put(GetProcAddress(tk, "truekeys_dll_main") ? "truekeys started\r\n" : "the DLL in the game folder is the original, not truekeys\r\n");
}
BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID r) {
    (void)r;
    if (reason == DLL_PROCESS_ATTACH) { DisableThreadLibraryCalls(self); start(self); if (lf != INVALID_HANDLE_VALUE) { CloseHandle(lf); lf = INVALID_HANDLE_VALUE; } }
    return TRUE;
}
