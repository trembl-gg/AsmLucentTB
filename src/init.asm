;================================================================
; init.asm — инициализация, аргументы командной строки, single-instance
;
; Конвенция проекта: функции-предикаты возвращают
;   EAX = TRUE (1) / FALSE (0)
; Win32-обёртки (реестр) возвращают LSTATUS как есть (0 = успех).
;================================================================

;------------------------------------------------
; Initialize — получает SetWindowCompositionAttribute
; Возврат: TRUE при успехе
;------------------------------------------------
proc Initialize uses rbx
    invoke  GetModuleHandleW, addr szUser32     ; user32 уже загружен импортом
    test    rax, rax
    jz      .fail

    mov     rbx, rax
    invoke  GetProcAddress, rbx, addr szSetWindowCompAttr
    mov     [pfnSetWindowCompositionAttribute], rax
    test    rax, rax
    jz      .fail

    invoke  GetProcAddress, rbx, addr szGetWindowCompAttr
    mov     [pfnGetWindowCompositionAttribute], rax
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; ParseCommandLine — заполняет dwRunMode
; Аргументы сравниваются целиком (а не как подстрока в пути к exe)
;------------------------------------------------
proc ParseCommandLine uses rbx rsi rdi
    locals
        argc dd ?
    endl

    mov     dword [dwRunMode], MODE_EVENT

    invoke  GetCommandLineW
    invoke  CommandLineToArgvW, rax, addr argc
    test    rax, rax
    jz      .done
    mov     rbx, rax                    ; argv
    mov     esi, 1                      ; argv[0] — путь к exe

  .next:
    cmp     esi, [argc]
    jae     .free
    mov     rdi, [rbx + rsi*8]

    invoke  lstrcmpiW, rdi, addr szArgOneshot
    test    eax, eax
    jnz     .try_event
    mov     dword [dwRunMode], MODE_ONESHOT
    jmp     .advance

  .try_event:
    invoke  lstrcmpiW, rdi, addr szArgEvent
    test    eax, eax
    jnz     .try_menu
    mov     dword [dwRunMode], MODE_EVENT
    jmp     .advance
  .try_menu:
    invoke  lstrcmpiW, rdi, addr szArgMenu
    test    eax, eax
    jnz     .advance
    mov     dword [dwOpenMenu], TRUE
  .advance:
    inc     esi
    jmp     .next

  .free:
    invoke  LocalFree, rbx
  .done:
    ret
endp

;------------------------------------------------
; AcquireSingleInstance — TRUE, если других копий нет
; Мьютекс живёт до конца процесса, поэтому не закрывается.
;------------------------------------------------
proc AcquireSingleInstance
    ; CreateMutexW reports ERROR_ALREADY_EXISTS only for a pre-existing
    ; mutex, but may leave the thread's previous last-error value untouched
    ; when it creates a new one. Clear it so opening an existing cfg file
    ; earlier in startup cannot make this instance exit as a duplicate.
    invoke  SetLastError, 0
    invoke  CreateMutexW, 0, FALSE, addr szMutexName
    test    rax, rax
    jz      .ok                         ; мьютекс не создался — не мешаем запуску
    invoke  GetLastError
    cmp     eax, ERROR_ALREADY_EXISTS
    je      .already
  .ok:
    mov     eax, TRUE
    ret
  .already:
    xor     eax, eax
    ret
endp
