;================================================================
; taskbar.asm — применение прозрачности, поиск панелей задач,
;               WinEvent-хук, таймер и цикл сообщений
;================================================================

;------------------------------------------------
; ApplyTransparency(hwnd)  — RCX = HWND
;------------------------------------------------
proc ApplyTransparency
    test    rcx, rcx
    jz      .done
    invoke  pfnSetWindowCompositionAttribute, rcx, addr compositionData
  .done:
    ret
endp

;------------------------------------------------
; IsTaskbarWindow(hwnd)  — RCX = HWND
; TRUE, если класс окна — основная или дополнительная панель задач
;------------------------------------------------
proc IsTaskbarWindow
    locals
        szClass rw CLASS_NAME_CCH
    endl

    invoke  GetClassNameW, rcx, addr szClass, CLASS_NAME_CCH
    test    eax, eax
    jz      .no

    invoke  lstrcmpiW, addr szClass, addr szTaskbarClass
    test    eax, eax
    jz      .yes

    invoke  lstrcmpiW, addr szClass, addr szSecondaryClass
    test    eax, eax
    jnz     .no
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; TaskbarEnumProc — callback для EnumWindows
; RCX = HWND, RDX = LPARAM (указатель на DWORD-счётчик найденных панелей)
;------------------------------------------------
proc TaskbarEnumProc uses rbx rsi
    mov     rbx, rcx
    mov     rsi, rdx

    fastcall IsTaskbarWindow, rbx
    test    eax, eax
    jz      .next

    inc     dword [rsi]
    fastcall ApplyTransparency, rbx
  .next:
    mov     eax, TRUE                   ; продолжить перечисление
    ret
endp

;------------------------------------------------
; ApplyToAllTaskbars — EAX = количество обработанных панелей
;------------------------------------------------
proc ApplyToAllTaskbars
    locals
        count dd ?
    endl

    mov     dword [count], 0
    invoke  EnumWindows, addr TaskbarEnumProc, addr count
    mov     eax, [count]
    ret
endp

;------------------------------------------------
; WaitForTaskbar — ограниченное ожидание панели задач (запуск с логона)
;------------------------------------------------
proc WaitForTaskbar uses rbx
    mov     ebx, TASKBAR_WAIT_ATTEMPTS
  .retry:
    call    ApplyToAllTaskbars
    test    eax, eax
    jnz     .done
    invoke  Sleep, TASKBAR_WAIT_INTERVAL
    dec     ebx
    jnz     .retry
  .done:
    ret
endp

;------------------------------------------------
; WinEventProc — callback SetWinEventHook
; RCX=hHook  EDX=event  R8=hwnd  R9D=idObject
;
; Вызывается на каждое создание/показ любого окна в системе, поэтому
; сначала идут самые дешёвые проверки, GetClassNameW — в последнюю очередь.
;------------------------------------------------
proc WinEventProc uses rbx
    cmp     edx, EVENT_OBJECT_DESTROY   ; диапазон хука захватывает и DESTROY
    je      .skip
    cmp     r9d, OBJID_WINDOW           ; только окна (idObject — LONG, поэтому r9d)
    jne     .skip
    test    r8, r8
    jz      .skip

    mov     rbx, r8
    fastcall IsTaskbarWindow, rbx
    test    eax, eax
    jz      .skip
    fastcall ApplyTransparency, rbx
  .skip:
    ret
endp

;------------------------------------------------
; RefreshTimerProc — страховочное переприменение
; (Shell может сбросить accent без пересоздания окна)
;------------------------------------------------
proc RefreshTimerProc
    call    ApplyToAllTaskbars
    ret
endp

;------------------------------------------------
; InstallTaskbarHook — TRUE при успехе
;------------------------------------------------
proc InstallTaskbarHook
    invoke  SetWinEventHook, EVENT_OBJECT_CREATE, EVENT_OBJECT_SHOW,\
            0, addr WinEventProc, 0, 0, WINEVENT_FLAGS
    mov     [hWinEventHook], rax
    test    rax, rax
    setnz   al
    movzx   eax, al
    ret
endp

;------------------------------------------------
; UninstallTaskbarHook
;------------------------------------------------
proc UninstallTaskbarHook
    mov     rcx, [hWinEventHook]
    test    rcx, rcx
    jz      .done
    invoke  UnhookWinEvent, rcx
    mov     qword [hWinEventHook], 0
  .done:
    ret
endp

;------------------------------------------------
; RunMessageLoop — нужен и для OUTOFCONTEXT-хука, и для таймера
;------------------------------------------------
proc RunMessageLoop
    locals
        msg MSG
    endl

if REFRESH_INTERVAL_MS
    invoke  SetTimer, 0, 0, REFRESH_INTERVAL_MS, addr RefreshTimerProc
end if

  .loop:
    invoke  GetMessageW, addr msg, 0, 0, 0
    test    eax, eax
    jle     .done                       ; 0 = WM_QUIT, -1 = ошибка
    invoke  DispatchMessageW, addr msg
    jmp     .loop
  .done:
    ret
endp
