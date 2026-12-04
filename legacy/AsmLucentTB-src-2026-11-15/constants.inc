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
KILL_WAIT_MS          = 3000    ; ожидание завершения TranslucentTB

;------------------------------------------------
; Конфигурационный файл (рядом с exe)
;------------------------------------------------
CFG_BUFFER_SIZE       = 2048
DEFAULT_TRANSPARENCY  = 100     ; 100 = полностью прозрачная панель
AUTOSTART_NO          = 0
AUTOSTART_YES         = 1
AUTOSTART_ASK         = 2       ; решение ещё не принято — спросить при запуске

;------------------------------------------------
; SetWindowCompositionAttribute
;------------------------------------------------
WCA_ACCENT_POLICY                 = 19
ACCENT_ENABLE_TRANSPARENTGRADIENT = 2

;------------------------------------------------
; Реестр / процессы / сообщения
; (то, чего нет в WIN64A.INC, либо определено неверно)
;------------------------------------------------
HKEY_CURRENT_USER    = 0FFFFFFFF80000001h   ; в WIN64A.INC без знакового расширения
ERROR_ALREADY_EXISTS = 183
TH32CS_SNAPPROCESS   = 2
PROCESS_KILL_ACCESS  = PROCESS_TERMINATE or SYNCHRONIZE   ; SYNCHRONIZE нужен для Wait

MB_ASK   = MB_YESNO or MB_ICONQUESTION
MB_FATAL = MB_OK or MB_ICONERROR

;------------------------------------------------
; WinEvent
;------------------------------------------------
EVENT_OBJECT_CREATE     = 8000h
EVENT_OBJECT_DESTROY    = 8001h
EVENT_OBJECT_SHOW       = 8002h
WINEVENT_OUTOFCONTEXT   = 0
WINEVENT_SKIPOWNPROCESS = 2
WINEVENT_FLAGS          = WINEVENT_OUTOFCONTEXT or WINEVENT_SKIPOWNPROCESS
OBJID_WINDOW            = 0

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

;------------------------------------------------
; PROCESSENTRY32W (x64, sizeof = 568)
;------------------------------------------------
struct PROCESSENTRY32W
    dwSize              dd ?
    cntUsage            dd ?
    th32ProcessID       dd ?
                        dd ?            ; выравнивание под ULONG_PTR
    th32DefaultHeapID   dq ?
    th32ModuleID        dd ?
    cntThreads          dd ?
    th32ParentProcessID dd ?
    pcPriClassBase      dd ?
    dwFlags             dd ?
    szExeFile           dw MAX_PATH dup (?)
                        dd ?            ; хвостовое выравнивание структуры
ends

if sizeof.PROCESSENTRY32W <> 568
    err 'PROCESSENTRY32W: unexpected size'
end if
