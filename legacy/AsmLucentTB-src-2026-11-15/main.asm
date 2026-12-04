;================================================================
; AsmLucentTB — прозрачная панель задач Windows 10/11
; x86-64, FASM 1.73+, PE64 GUI
;
; Сборка: build.bat  (нужны переменная INCLUDE → <FASM>\INCLUDE)
;
; Аргументы:
;   --event      (по умолчанию) хук + таймер, остаётся в памяти
;   --oneshot    применить прозрачность и выйти
;================================================================

format PE64 GUI 6.0 NX at 140000000h    ; NX + ASLR (секция .reloc), стандартная база x64
entry start

stack 100000h,1000h                     ; 1 МБ / 4 КБ, как у обычных линкеров
heap  100000h,1000h

include 'WIN64A.INC'

include 'constants.inc'

;================================================================
; Код
;================================================================
section '.text' code readable executable

include 'init.asm'
include 'config.asm'
include 'taskbar.asm'
include 'process.asm'
include 'registry.asm'
include 'autostart.asm'
include 'update.asm'

;------------------------------------------------
; FatalError(pText) — сообщение об ошибке и выход с кодом 1
;------------------------------------------------
proc FatalError, pText
    mov     [pText], rcx
    invoke  MessageBoxW, 0, [pText], addr szMsgTitle, MB_FATAL
    invoke  ExitProcess, 1
endp

;------------------------------------------------
; Точка входа
;------------------------------------------------
start:
    sub     rsp, 8                      ; на входе RSP ≡ 8 (mod 16) — выравниваем

    call    Initialize
    test    eax, eax
    jz      .init_failed

    call    ParseCommandLine
    call    InitConfig
    call    SetupAutostart

    cmp     dword [dwRunMode], MODE_ONESHOT
    je      .oneshot

    ;------------------------------------------------
    ; Режим event: хук → применить → цикл сообщений
    ;------------------------------------------------
    call    AcquireSingleInstance
    test    eax, eax
    jz      .exit                       ; уже работает другая копия

    call    InstallTaskbarHook
    test    eax, eax
    jz      .hook_failed

    call    ApplyToAllTaskbars
    call    ScheduleUpdateCheck
    call    RunMessageLoop
    call    UninstallTaskbarHook
    jmp     .exit

  .oneshot:
    call    WaitForTaskbar

  .exit:
    invoke  ExitProcess, 0

  .init_failed:
    fastcall FatalError, addr szMsgInitFailed
  .hook_failed:
    fastcall FatalError, addr szMsgHookFailed

;================================================================
; Данные, импорты, ресурсы
;================================================================
include 'data.inc'
include 'imports.inc'
