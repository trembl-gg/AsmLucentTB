;================================================================
; autostart.asm — перехват TranslucentTB и автозагрузка по настройке cfg
;
;   autostart=1    прописать автозагрузку (путь к exe обновляется при каждом запуске)
;   autostart=0    убрать запись из автозагрузки
;   autostart=ask  решение не принято: спросить (в one-shot не спрашиваем)
;
; Если найден TranslucentTB, он завершается, его записи из Run удаляются,
; а при autostart=ask автозагрузка включается (как и раньше).
; В one-shot режиме диалоги не показываются.
;================================================================

proc SetupAutostart uses rbx
    call    KillTranslucentTB           ; найден как процесс?
    mov     ebx, eax
    call    RemoveTTBAutostart          ; или как запись автозагрузки?
    or      ebx, eax                    ; EBX = TranslucentTB был обнаружен

    mov     eax, [dwAutostart]
    cmp     eax, AUTOSTART_YES
    je      .enable
    cmp     eax, AUTOSTART_NO
    je      .disable

    ;------------------------------------------------
    ; autostart=ask
    ;------------------------------------------------
    test    ebx, ebx
    jnz     .takeover                   ; TranslucentTB найден — решение очевидно

    cmp     dword [dwRunMode], MODE_ONESHOT
    je      .out                        ; в one-shot вопросов не задаём

    invoke  MessageBoxW, 0, addr szMsgAsk, addr szMsgTitle, MB_ASK
    cmp     eax, IDYES
    jne     .declined

    mov     dword [dwAutostart], AUTOSTART_YES
    call    WriteConfig
    call    InstallAutostart
    jmp     .out

  .declined:
    mov     dword [dwAutostart], AUTOSTART_NO
    call    WriteConfig
    jmp     .out

    ;------------------------------------------------
    ; TranslucentTB найден при autostart=ask — забираем автозагрузку себе
    ;------------------------------------------------
  .takeover:
    mov     dword [dwAutostart], AUTOSTART_YES
    call    WriteConfig
    ; дальше — как при autostart=1

    ;------------------------------------------------
    ; autostart=1
    ;------------------------------------------------
  .enable:
    call    InstallAutostart
    test    ebx, ebx
    jz      .out                        ; TranslucentTB не было — работаем молча

    cmp     dword [dwRunMode], MODE_ONESHOT
    je      .out
    test    eax, eax
    jz      .error
    invoke  MessageBoxW, 0, addr szMsgReplaced, addr szMsgTitle, MB_OK
    jmp     .out
  .error:
    invoke  MessageBoxW, 0, addr szMsgAutostartError, addr szMsgTitle, MB_FATAL
    jmp     .out

    ;------------------------------------------------
    ; autostart=0
    ;------------------------------------------------
  .disable:
    fastcall RegDeleteHKCUValue, addr szRunKey, addr szRunValueName
  .out:
    ret
endp
