;================================================================
; constants.inc — константы и структуры
;================================================================

TRUE  = 1
FALSE = 0

;------------------------------------------------
; Режимы запуска
;------------------------------------------------
MODE_EVENT   = 0                ; hook + таймер, процесс остаётся в памяти
MODE_ONESHOT = 1                ; применить прозрачность и выйти

;------------------------------------------------
; Настройки поведения
;------------------------------------------------
REFRESH_INTERVAL_MS   = 500     ; страховочное переприменение (0 — выключить)
TASKBAR_WAIT_ATTEMPTS = 30      ; one-shot: ждём появления панели задач
TASKBAR_WAIT_INTERVAL = 100     ; мс между попытками
UPDATE_CHECK_DELAY_MS = 10000   ; через сколько после старта проверять обновления (сеть при логоне)
CLASS_NAME_CCH        = 32      ; хватает для Shell_SecondaryTrayWnd (22 символа)

;------------------------------------------------
; Конфигурационный файл (рядом с exe)
;------------------------------------------------
CFG_BUFFER_SIZE       = 262144
JSON_MAX_DEPTH        = 16
JSON_STRING_SIZE      = 1024
MAX_WINDOW_RULES      = 128
MAX_IGNORED_WINDOWS   = 128
WINDOW_RULE_STRIDE    = 328
WINDOW_RULE_PROFILE   = 0
WINDOW_RULE_KIND      = 4
WINDOW_RULE_ACCENT    = 8
WINDOW_RULE_COLOR     = 12
WINDOW_RULE_ALPHA     = 16
WINDOW_RULE_SHOW_PEEK = 20
WINDOW_RULE_SHOW_LINE = 24
WINDOW_RULE_BLUR10    = 28
WINDOW_RULE_HAS_INACTIVE = 32
WINDOW_RULE_INACTIVE_ACCENT = 36
WINDOW_RULE_INACTIVE_COLOR  = 40
WINDOW_RULE_INACTIVE_ALPHA  = 44
WINDOW_RULE_INACTIVE_SHOW_PEEK = 48
WINDOW_RULE_INACTIVE_SHOW_LINE = 52
WINDOW_RULE_INACTIVE_BLUR10 = 56
WINDOW_RULE_ENABLED  = 60
WINDOW_RULE_PATTERN   = 64
WINDOW_FILTER_STRIDE  = 264
WINDOW_FILTER_KIND    = 0
WINDOW_FILTER_PATTERN = 4
JSON_RULE_PROCESS     = 1
JSON_RULE_CLASS       = 2
JSON_RULE_TITLE       = 3
DEFAULT_TRANSPARENCY  = 100     ; 100 = полностью прозрачная панель
APPEARANCE_NORMAL     = 0
APPEARANCE_OPAQUE     = 1
APPEARANCE_CLEAR      = 2
APPEARANCE_BLUR        = 3
APPEARANCE_ACRYLIC     = 4
APPEARANCE_EFFECT_COUNT = 5
APPEARANCE_INHERIT     = 0FFFFFFFFh
APPEARANCE_INVALID     = 0FFFFFFFEh
PROFILE_BASE          = 0
PROFILE_MAXIMIZED     = 1
PROFILE_STARTMENU     = 2
PROFILE_SEARCH        = 3
PROFILE_TASKVIEW      = 4
PROFILE_DESKTOP       = 5
PROFILE_BATTERY       = 6
PROFILE_PEEK          = 7
PROFILE_VISIBLE       = 8
PROFILE_COUNT         = 9
; Contiguous backup spans 23 fixed DWORDs plus five DWORD arrays per profile.
CONFIG_STATE_DWORD_COUNT = 23 + PROFILE_COUNT*5
CONFIG_STATE_CORE_BYTES = CONFIG_STATE_DWORD_COUNT*4
IGNORED_RULE_BUFFER_SIZE = MAX_IGNORED_WINDOWS*MAX_PATH
CONFIG_STATE_RULE_BYTES = MAX_PATH*3 + 4 + IGNORED_RULE_BUFFER_SIZE*3 + 4 + MAX_WINDOW_RULES*WINDOW_RULE_STRIDE + 16
if WINDOW_RULE_STRIDE < WINDOW_RULE_PATTERN + MAX_PATH
    err 'WINDOW_RULE_STRIDE is too small for a full pattern'
end if
AUTOSTART_NO          = 0
AUTOSTART_YES         = 1
AUTOSTART_ASK         = 2       ; решение ещё не принято — спросить при запуске
MENU_LANGUAGE_ENGLISH = 0
MENU_LANGUAGE_RUSSIAN = 1

;------------------------------------------------
; SetWindowCompositionAttribute
;------------------------------------------------
WCA_ACCENT_POLICY                 = 19
ACCENT_DISABLED                   = 0
ACCENT_ENABLE_GRADIENT             = 1
ACCENT_ENABLE_TRANSPARENTGRADIENT  = 2
ACCENT_ENABLE_BLURBEHIND           = 3
ACCENT_ENABLE_ACRYLICBLURBEHIND    = 4
ACCENT_FLAG_USE_GRADIENT           = 2

;------------------------------------------------
; Реестр / процессы / сообщения
; (то, чего нет в WIN64A.INC, либо определено неверно)
;------------------------------------------------
HKEY_CURRENT_USER    = 0FFFFFFFF80000001h   ; в WIN64A.INC без знакового расширения
ERROR_ALREADY_EXISTS = 183
ERROR_FILE_NOT_FOUND   = 2
ERROR_CLASS_ALREADY_EXISTS = 1410
ERROR_WRITE_FAULT      = 29
PROCESS_QUERY_LIMITED_INFORMATION = 1000h
CSIDL_STARTUP          = 7
SHGFP_TYPE_CURRENT     = 0

MB_ASK   = MB_YESNO or MB_ICONQUESTION
MB_FATAL = MB_OK or MB_ICONERROR

;------------------------------------------------
; WinEvent
;------------------------------------------------
EVENT_SYSTEM_FOREGROUND = 0003h
EVENT_OBJECT_CREATE     = 8000h
EVENT_OBJECT_DESTROY    = 8001h
EVENT_OBJECT_SHOW       = 8002h
WINEVENT_OUTOFCONTEXT   = 0
WINEVENT_SKIPOWNPROCESS = 2
WINEVENT_FLAGS          = WINEVENT_OUTOFCONTEXT or WINEVENT_SKIPOWNPROCESS
OBJID_WINDOW            = 0
GWL_EXSTYLE             = -20
WS_EX_TOOLWINDOW        = 00000080h
WS_EX_NOACTIVATE        = 08000000h
WS_EX_TRANSPARENT       = 00000020h
WS_POPUP                = 80000000h
WS_VISIBLE              = 10000000h
HWND_TOPMOST             = -1
SW_HIDE                 = 0
SW_SHOWNA               = 8
SWP_NOSIZE              = 1
SWP_NOZORDER             = 4
SWP_NOACTIVATE           = 10h
MF_BYPOSITION            = 400h
MF_SEPARATOR             = 800h
RO_INIT_SINGLETHREADED   = 0
HEAP_ZERO_MEMORY         = 8
HRESULT_S_OK             = 0
HRESULT_E_FAIL           = 80004005h
HRESULT_E_NOINTERFACE    = 80004002h
HRESULT_E_POINTER       = 80004003h
HRESULT_E_OUTOFMEMORY   = 8007000Eh
XAML_PLACEMENT_TOP       = 1
XAML_PLACEMENT_BOTTOM    = 2
CP_UTF8                 = 65001

; System tray menu
WM_TRAY_CALLBACK         = 8001h
WM_REAPPLY_CURRENT_STATE = 8002h
WM_OPEN_TRAY_MENU        = 8003h
WM_DISPLAYCHANGE         = 007Eh
ASM_WM_DWMCOMPOSITIONCHANGED = 031Eh
ASM_WM_THEMECHANGED      = 031Ah
WM_ERASEBKGND            = 0014h
ASM_WM_HOTKEY             = 0312h
ASM_HOTKEY_ID_DYNAMIC_STATE = 1
ASM_MOD_ALT               = 1
ASM_MOD_CONTROL           = 2
ASM_MOD_SHIFT             = 4
ASM_MOD_NOREPEAT           = 4000h
ASM_VK_F1                 = 70h
ASM_PM_NOREMOVE            = 0
NIN_SELECT               = 0400h
NIN_KEYSELECT            = 0401h
TRAY_ICON_ID             = 1
NOTIFYICON_VERSION_4     = 4
TRAY_MONITOR_NEAREST      = 2
TRAY_MONITORINFO_SIZE     = 40
DWMWA_BORDER_COLOR       = 34
DWMWA_COLOR_DEFAULT      = 0FFFFFFFFh
DWMWA_COLOR_NONE         = 0FFFFFFFEh
TRAY_COMMAND_BASE        = 100
TRAY_COMMAND_MAXIMIZED   = 110
TRAY_COMMAND_STARTMENU   = 120
TRAY_COMMAND_SEARCH      = 130
TRAY_COMMAND_VISIBLE     = 140
TRAY_COMMAND_TRANSPARENCY = 300
TRAY_COMMAND_TASKVIEW    = 150
TRAY_COMMAND_DESKTOP    = 160
TRAY_COMMAND_BATTERY    = 170
TRAY_COMMAND_PEEK       = 180
TRAY_COMMAND_TRANSPARENCY_STRIDE = 100
TRAY_COMMAND_COLOR       = 1200
TRAY_COMMAND_COLOR_INHERIT = 1210
TRAY_COMMAND_AUTOSTART   = 1300
TRAY_COMMAND_CONFIG      = 1301
TRAY_COMMAND_EXIT        = 1302
TRAY_COMMAND_IMPORT      = 1303
TRAY_COMMAND_EXPORT      = 1304
TRAY_COMMAND_TIPS        = 1305
TRAY_COMMAND_SHOW_PEEK   = 1310
TRAY_COMMAND_SHOW_LINE   = 1320
TRAY_COMMAND_DISABLE_SAVING = 1330
TRAY_COMMAND_HIDE_TRAY   = 1331
TRAY_COMMAND_RESET_DYNAMIC_STATE = 1332
TRAY_COMMAND_RESET_SETTINGS = 1333
TRAY_COMMAND_USE_XAML_CONTEXT_MENU = 1334
if TRAY_COMMAND_SHOW_PEEK + PROFILE_COUNT - 1 >= TRAY_COMMAND_SHOW_LINE
    err 'Show Peek command IDs overlap Show line commands'
end if
if TRAY_COMMAND_SHOW_LINE + PROFILE_COUNT - 1 >= TRAY_COMMAND_DISABLE_SAVING
    err 'Show line command IDs overlap advanced options'
end if
if TRAY_COMMAND_TRANSPARENCY + (PROFILE_COUNT - 1)*TRAY_COMMAND_TRANSPARENCY_STRIDE + 21 >= TRAY_COMMAND_COLOR
    err 'Transparency menu command IDs overlap tint commands'
end if
if TRAY_COMMAND_COLOR + PROFILE_COUNT - 1 >= TRAY_COMMAND_COLOR_INHERIT + 1
    err 'Tint menu command IDs overlap inherit commands'
end if
if TRAY_COMMAND_COLOR_INHERIT + PROFILE_COUNT - 1 >= TRAY_COMMAND_AUTOSTART
    err 'Tint menu command IDs overlap global commands'
end if
NIM_ADD                  = 0
NIM_MODIFY               = 1
NIM_DELETE               = 2
NIF_MESSAGE              = 1
NIF_ICON                 = 2
NIF_TIP                  = 4
NIF_STATE                = 8
NIF_SHOWTIP              = 80h
NIS_HIDDEN               = 1
TPM_RIGHTALIGN            = 8
TPM_BOTTOMALIGN           = 20h
MF_DISABLED              = 2
MF_GRAYED                 = 1
MF_CHECKED                = 8
MF_POPUP                  = 10h

;------------------------------------------------
; WinHTTP
;------------------------------------------------
WINHTTP_ACCESS_TYPE_DEFAULT_PROXY = 0
WINHTTP_FLAG_SECURE               = 00800000h
INTERNET_DEFAULT_HTTPS_PORT       = 443

CURRENT_VERSION      equ '1.0.0'
FILE_VERSION         equ '1.0.0.0'      ; для VERSIONINFO — держать в соответствии с CURRENT_VERSION
UPDATE_BUFFER_SIZE   = 8192
VERSION_BUFFER_SIZE  = 64

; Full Windows 7+ NOTIFYICONDATA layout (Win64, 976 bytes).
struct TRAY_TRACKMOUSEEVENT
    cbSize       dd ?
    dwFlags      dd ?
    hwndTrack    dq ?
    dwHoverTime  dd ?,?
ends

struct NOTIFYICONDATAW_FULL
    cbSize             dd ?,?
    hWnd               dq ?
    uID                dd ?
    uFlags             dd ?
    uCallbackMessage   dd ?,?
    hIcon              dq ?
    szTip              du 128 dup (?)
    dwState            dd ?
    dwStateMask         dd ?
    szInfo              du 256 dup (?)
    uTimeout           dd ?
    szInfoTitle         du 64 dup (?)
    dwInfoFlags         dd ?
    guidItem            rb 16
    hBalloonIcon        dq ?
ends

if sizeof.NOTIFYICONDATAW_FULL <> 976
    err 'NOTIFYICONDATAW_FULL: unexpected size'
end if

; OPENFILENAMEW, including the Windows 2000+ tail fields (x64, 152 bytes).
struct OPENFILENAMEW_FULL
    lStructSize       dq ?
    hwndOwner         dq ?
    hInstance         dq ?
    lpstrFilter       dq ?
    lpstrCustomFilter dq ?
    nMaxCustFilter    dd ?
    nFilterIndex      dd ?
    lpstrFile         dq ?
    nMaxFile          dd ?
                      dd ?
    lpstrFileTitle    dq ?
    nMaxFileTitle     dd ?
                      dd ?
    lpstrInitialDir   dq ?
    lpstrTitle        dq ?
    Flags             dd ?
    nFileOffset       dw ?
    nFileExtension    dw ?
    lpstrDefExt       dq ?
    lCustData         dq ?
    lpfnHook          dq ?
    lpTemplateName    dq ?
    pvReserved        dq ?
    dwReserved        dd ?
    FlagsEx           dd ?
ends

if sizeof.OPENFILENAMEW_FULL <> 152
    err 'OPENFILENAMEW_FULL: unexpected size'
end if
