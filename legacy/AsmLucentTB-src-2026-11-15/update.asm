;================================================================
; update.asm — проверка новой версии через GitHub API
; Выполняется в отдельном потоке и не блокирует основной.
;================================================================

;------------------------------------------------
; FindSubstring(pHaystack, pNeedle)  — ASCII
; Возврат: RAX = указатель на совпадение или 0
;------------------------------------------------
proc FindSubstring uses rsi rdi
    mov     rsi, rcx                    ; haystack
    mov     rdi, rdx                    ; needle
  .scan:
    cmp     byte [rsi], 0
    je      .not_found
    xor     ecx, ecx
  .cmp:
    mov     al, [rdi + rcx]
    test    al, al
    jz      .found                      ; needle закончился — совпало
    cmp     al, [rsi + rcx]
    jne     .next
    inc     ecx
    jmp     .cmp
  .next:
    inc     rsi
    jmp     .scan
  .found:
    mov     rax, rsi
    ret
  .not_found:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; ParseTagName(pJson, pOut)
; Достаёт значение "tag_name" (с любыми пробелами вокруг ':'), убирает
; ведущую 'v' и копирует в pOut.  TRUE, если версия найдена.
;------------------------------------------------
proc ParseTagName uses rsi rdi, pJson, pOut
    mov     [pOut], rdx
    fastcall FindSubstring, rcx, addr szTagNameKey
    test    rax, rax
    jz      .fail
    lea     rsi, [rax + TAG_NAME_KEY_LEN]

  .find_value:                          ; пропускаем ':' и пробелы до открывающей кавычки
    mov     al, [rsi]
    cmp     al, '"'
    je      .value
    cmp     al, ':'
    je      .skip
    cmp     al, ' '
    je      .skip
    cmp     al, 9
    je      .skip
    cmp     al, 13
    je      .skip
    cmp     al, 10
    je      .skip
    jmp     .fail
  .skip:
    inc     rsi
    jmp     .find_value

  .value:
    inc     rsi
    cmp     byte [rsi], 'v'
    je      .strip_v
    cmp     byte [rsi], 'V'
    jne     .copy_start
  .strip_v:
    inc     rsi

  .copy_start:
    mov     rdi, [pOut]
    mov     ecx, VERSION_BUFFER_SIZE - 1
  .copy:
    mov     al, [rsi]
    cmp     al, '"'
    je      .copied
    test    al, al
    jz      .copied
    mov     [rdi], al
    inc     rsi
    inc     rdi
    dec     ecx
    jnz     .copy
  .copied:
    mov     byte [rdi], 0
    cmp     rdi, [pOut]
    je      .fail                       ; пустая версия
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; IsNewerVersion(pA, pB) — TRUE, если версия A строго новее B
; Сравнение по числовым компонентам "1.2.3.4" (не как строк).
;------------------------------------------------
proc IsNewerVersion uses rbx rsi rdi
    mov     rsi, rcx
    mov     rdi, rdx
    mov     ebx, 4                      ; максимум 4 компонента

  .part:
    xor     eax, eax                    ; EAX = число из A
  .digits_a:
    movzx   ecx, byte [rsi]
    sub     ecx, '0'
    cmp     ecx, 9
    ja      .end_a
    imul    eax, eax, 10
    add     eax, ecx
    inc     rsi
    jmp     .digits_a
  .end_a:
    cmp     byte [rsi], '.'
    jne     .b
    inc     rsi

  .b:
    xor     edx, edx                    ; EDX = число из B
  .digits_b:
    movzx   ecx, byte [rdi]
    sub     ecx, '0'
    cmp     ecx, 9
    ja      .end_b
    imul    edx, edx, 10
    add     edx, ecx
    inc     rdi
    jmp     .digits_b
  .end_b:
    cmp     byte [rdi], '.'
    jne     .compare
    inc     rdi

  .compare:
    cmp     eax, edx
    ja      .newer
    jb      .not_newer
    dec     ebx
    jnz     .part
  .not_newer:
    xor     eax, eax
    ret
  .newer:
    mov     eax, TRUE
    ret
endp

;------------------------------------------------
; CheckForUpdates — TRUE, если на GitHub есть версия новее текущей
;------------------------------------------------
proc CheckForUpdates uses rbx rsi rdi
    locals
        pChunk   dq ?                   ; куда писать следующий кусок
        cbChunk  dd ?                   ; сколько ещё влезает в буфер
        cbRead   dd ?                   ; сколько вернул WinHttpReadData
        cbTotal  dd ?                   ; всего прочитано
        dwResult dd ?
    endl

    xor     ebx, ebx                    ; RBX = hSession
    xor     esi, esi                    ; RSI = hConnect
    xor     edi, edi                    ; RDI = hRequest
    mov     dword [cbTotal], 0
    mov     dword [dwResult], FALSE

    invoke  WinHttpOpen, addr szUserAgent, WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, 0, 0, 0
    mov     rbx, rax
    test    rax, rax
    jz      .cleanup

    invoke  WinHttpConnect, rbx, addr szApiHost, INTERNET_DEFAULT_HTTPS_PORT, 0
    mov     rsi, rax
    test    rax, rax
    jz      .cleanup

    invoke  WinHttpOpenRequest, rsi, addr szGet, addr szApiPath, 0, 0, 0, WINHTTP_FLAG_SECURE
    mov     rdi, rax
    test    rax, rax
    jz      .cleanup

    invoke  WinHttpSetTimeouts, rdi, 5000, 5000, 5000, 8000

    invoke  WinHttpSendRequest, rdi, 0, 0, 0, 0, 0, 0
    test    eax, eax
    jz      .cleanup

    invoke  WinHttpReceiveResponse, rdi, 0
    test    eax, eax
    jz      .cleanup

    ;------------------------------------------------
    ; Читаем тело ответа в updateBuffer до конца или до заполнения
    ;------------------------------------------------
  .read:
    mov     eax, [cbTotal]
    mov     ecx, UPDATE_BUFFER_SIZE - 1
    sub     ecx, eax
    jz      .read_done                  ; буфер полон
    mov     [cbChunk], ecx
    lea     rdx, [updateBuffer]
    add     rdx, rax
    mov     [pChunk], rdx

    invoke  WinHttpReadData, rdi, [pChunk], [cbChunk], addr cbRead
    test    eax, eax
    jz      .cleanup
    mov     eax, [cbRead]
    test    eax, eax
    jz      .read_done                  ; данных больше нет
    add     [cbTotal], eax
    jmp     .read

  .read_done:
    lea     rdx, [updateBuffer]
    mov     eax, [cbTotal]
    mov     byte [rdx + rax], 0

    fastcall ParseTagName, addr updateBuffer, addr latestVersion
    test    eax, eax
    jz      .cleanup

    fastcall IsNewerVersion, addr latestVersion, addr szCurrentVersion
    mov     [dwResult], eax

  .cleanup:
    test    rdi, rdi
    jz      .close_connect
    invoke  WinHttpCloseHandle, rdi
  .close_connect:
    test    rsi, rsi
    jz      .close_session
    invoke  WinHttpCloseHandle, rsi
  .close_session:
    test    rbx, rbx
    jz      .done
    invoke  WinHttpCloseHandle, rbx
  .done:
    mov     eax, [dwResult]
    ret
endp

;------------------------------------------------
; NotifyUpdateAvailable — диалог "Открыть страницу релизов?"
;------------------------------------------------
proc NotifyUpdateAvailable
    locals
        szMessage rw 512
    endl

    invoke  wsprintfW, addr szMessage, addr szFmtUpdate, addr szCurrentVersionW, addr latestVersion
    invoke  MessageBoxW, 0, addr szMessage, addr szUpdateTitle, MB_ASK
    cmp     eax, IDYES
    jne     .done
    invoke  ShellExecuteW, 0, addr szOpen, addr szReleasesUrl, 0, 0, SW_SHOWNORMAL
  .done:
    ret
endp

;------------------------------------------------
; UpdateThreadProc / SpawnUpdateThread
;------------------------------------------------
proc UpdateThreadProc
    call    CheckForUpdates
    test    eax, eax
    jz      .done
    call    NotifyUpdateAvailable
  .done:
    xor     eax, eax
    ret
endp

proc SpawnUpdateThread
    invoke  CreateThread, 0, 0, addr UpdateThreadProc, 0, 0, 0
    test    rax, rax
    jz      .done
    invoke  CloseHandle, rax
  .done:
    ret
endp

;------------------------------------------------
; Проверка обновлений стартует по одноразовому таймеру главного потока:
; при логоне сеть может быть ещё не готова, а блокирующий Sleep в потоке не нужен.
; UpdateTimerProc: RCX=hwnd(0)  EDX=WM_TIMER  R8=idEvent  R9D=время
;------------------------------------------------
proc UpdateTimerProc
    invoke  KillTimer, 0, r8                    ; одноразовый
    call    SpawnUpdateThread
    ret
endp

proc ScheduleUpdateCheck
    invoke  SetTimer, 0, 0, UPDATE_CHECK_DELAY_MS, addr UpdateTimerProc
    ret
endp
