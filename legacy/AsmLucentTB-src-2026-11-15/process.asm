;================================================================
; process.asm — завершение TranslucentTB.exe
;================================================================

;------------------------------------------------
; KillTranslucentTB — TRUE, если процесс был найден
;------------------------------------------------
proc KillTranslucentTB uses rbx rsi rdi
    locals
        pe PROCESSENTRY32W
    endl

    xor     esi, esi                    ; ESI = найден ли TranslucentTB

    invoke  CreateToolhelp32Snapshot, TH32CS_SNAPPROCESS, 0
    cmp     rax, INVALID_HANDLE_VALUE
    je      .done
    mov     rbx, rax                    ; RBX = snapshot

    mov     dword [pe.dwSize], sizeof.PROCESSENTRY32W
    invoke  Process32FirstW, rbx, addr pe
    test    eax, eax
    jz      .close

  .check:
    invoke  lstrcmpiW, addr pe.szExeFile, addr szTTBProcess
    test    eax, eax
    jnz     .next

    mov     esi, TRUE
    invoke  OpenProcess, PROCESS_KILL_ACCESS, FALSE, [pe.th32ProcessID]
    test    rax, rax
    jz      .next
    mov     rdi, rax                    ; RDI = handle процесса

    invoke  TerminateProcess, rdi, 0
    invoke  WaitForSingleObject, rdi, KILL_WAIT_MS
    invoke  CloseHandle, rdi

  .next:
    invoke  Process32NextW, rbx, addr pe
    test    eax, eax
    jnz     .check

  .close:
    invoke  CloseHandle, rbx
  .done:
    mov     eax, esi
    ret
endp
