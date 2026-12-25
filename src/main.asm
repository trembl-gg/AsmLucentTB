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
include 'encoding/utf8.inc'

include 'constants.inc'

;================================================================
; Код
;================================================================
section '.text' code readable executable

include 'init.asm'
include 'config.asm'
include 'taskbar.asm'
include 'registry.asm'
include 'autostart.asm'
include 'update.asm'
include 'tray.asm'
include 'menustyle.asm'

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

    call    ReadSystemTransparency
    call    ParseCommandLine
    cmp     dword [dwRunMode], MODE_ONESHOT
    je      .oneshot

    ;------------------------------------------------
    ; Режим event: WinEvent-хуки ускоряют обновление, таймер страхует их.
    ;------------------------------------------------
    call    AcquireSingleInstance
    test    eax, eax
    jnz     .single_instance
    ; A second launch should recover the resident instance when its tray
    ; registration or taskbar accent was lost, instead of exiting silently.
    invoke  FindWindowW, addr szTrayClass, 0
    test    rax, rax
    jz      .exit
    mov     edx, WM_REAPPLY_CURRENT_STATE
    cmp     dword [dwOpenMenu], TRUE
    jne     .notify
    mov     edx, WM_OPEN_TRAY_MENU
  .notify:
    invoke  PostMessageW, rax, rdx, 0, 0
    jmp     .exit

  .single_instance:

    call    InitConfig
    call    SetupAutostart
    call    InstallTrayIcon
    ; A missing notification area must not prevent taskbar styling from running.

    call    InstallTaskbarHook
    ; Keep running when a hook is denied; the refresh timer still applies profiles.

    call    ApplyToAllTaskbars
    cmp     dword [dwAccentApplyFailed], TRUE
    jne     .accent_applied
    invoke  MessageBoxW, 0, addr szMsgAccentFailed, addr szMsgTitle, MB_FATAL
  .accent_applied:
    call    ScheduleUpdateCheck
    cmp     dword [dwOpenMenu], TRUE
    jne     .run_loop
    invoke  PostMessageW, [hTrayWindow], WM_OPEN_TRAY_MENU, 0, 0
  .run_loop:
    call    RunMessageLoop
    call    UninstallTaskbarHook
    call    CloseStyledRoot
    mov     dword [dwRestoreTaskbars], TRUE
    call    ApplyToAllTaskbars
    call    RemoveTrayIcon
    jmp     .exit

  .oneshot:
    call    InitConfig
    call    WaitForTaskbar

  .exit:
    invoke  ExitProcess, 0

  .init_failed:
    fastcall FatalError, addr szMsgInitFailed
;================================================================
; Данные, импорты, ресурсы
;================================================================
include 'data.inc'
include 'imports.inc'
