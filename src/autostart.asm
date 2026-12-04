; Startup integration for AsmLucentTB only.
; Existing TranslucentTB processes and startup entries are left untouched.

proc SetupAutostart
    cmp     dword [dwRunMode], MODE_ONESHOT
    je      .done
    cmp     dword [dwAutostart], AUTOSTART_YES
    je      .enable
    cmp     dword [dwAutostart], AUTOSTART_NO
    je      .disable

    invoke  MessageBoxW, 0, addr szMsgAsk, addr szMsgTitle, MB_ASK
    cmp     eax, IDYES
    jne     .declined
    mov     dword [dwAutostart], AUTOSTART_YES
    call    WriteConfig
    jmp     .enable

  .declined:
    mov     dword [dwAutostart], AUTOSTART_NO
    call    WriteConfig
  .disable:
    call    RemoveAutostart
    test    eax, eax
    jz      .error
    jmp     .done
  .enable:
    call    InstallAutostart
    test    eax, eax
    jz      .error
    jmp     .done
  .error:
    ; Do not block the taskbar at logon; the tray toggle reports failures.
  .done:
    ret
endp
