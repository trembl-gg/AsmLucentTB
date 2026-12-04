;================================================================
; config.asm — AsmLucentTB.cfg (лежит рядом с exe)
;
; Формат (key=value, регистр не важен, ';' и '#' — комментарии):
;
;   transparency=100     ; 0..100, 100 = полностью прозрачная панель
;   autostart=1          ; 1 = запускать с Windows, 0 = нет, ask = спросить
;                        ; (также принимаются yes/true/on и no/false/off)
;
; Файл создаётся при первом запуске. Изменения применяются после
; перезапуска программы.
;================================================================

;------------------------------------------------
; GetConfigPath(pOut) — путь к cfg в каталоге exe
; pOut — буфер минимум MAX_PATH + 32 WCHAR.  TRUE при успехе.
;------------------------------------------------
proc GetConfigPath uses rbx rsi
    mov     rbx, rcx
    invoke  GetModuleFileNameW, 0, rbx, MAX_PATH
    test    eax, eax
    jz      .fail
    cmp     eax, MAX_PATH               ; путь усечён
    jae     .fail

    lea     rsi, [rbx + rax*2]          ; конец строки
  .find_slash:
    cmp     rsi, rbx
    jbe     .fail
    sub     rsi, 2
    cmp     word [rsi], '\'
    jne     .find_slash

    add     rsi, 2                      ; сразу после последнего '\'
    invoke  lstrcpyW, rsi, addr szCfgFileName
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; MatchAnyString(pStr, pTable) — TRUE, если строка (без учёта регистра)
; совпадает с любой строкой таблицы указателей (таблица заканчивается нулём)
;------------------------------------------------
proc MatchAnyString uses rbx rsi rdi
    mov     rsi, rcx
    mov     rdi, rdx
  .next:
    mov     rbx, [rdi]
    test    rbx, rbx
    jz      .no
    invoke  lstrcmpiA, rsi, rbx
    test    eax, eax
    jz      .yes
    add     rdi, 8
    jmp     .next
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; ApplyConfigPair(pKey, pValue) — ASCII, оба NUL-терминированы
; Неизвестные ключи и некорректные значения игнорируются.
;------------------------------------------------
proc ApplyConfigPair uses rbx rsi
    mov     rbx, rcx                    ; ключ
    mov     rsi, rdx                    ; значение

    invoke  lstrcmpiA, rbx, addr szKeyTransparency
    test    eax, eax
    jnz     .try_autostart

    ; --- transparency: десятичное число, необязательный '%' в конце
    mov     rcx, rsi
    xor     eax, eax                    ; значение
    xor     edx, edx                    ; количество цифр
  .digit:
    movzx   r8d, byte [rcx]
    sub     r8d, '0'
    cmp     r8d, 9
    ja      .digits_done
    imul    eax, eax, 10
    add     eax, r8d
    inc     edx
    inc     rcx
    cmp     eax, 1000                   ; защита от переполнения
    jb      .digit
  .digits_done:
    test    edx, edx
    jz      .done                       ; цифр нет — оставляем прежнее значение
    cmp     eax, 100
    jbe     .store_transparency
    mov     eax, 100
  .store_transparency:
    mov     [dwTransparency], eax
    jmp     .done

  .try_autostart:
    invoke  lstrcmpiA, rbx, addr szKeyAutostart
    test    eax, eax
    jnz     .done

    fastcall MatchAnyString, rsi, addr tblYes
    test    eax, eax
    jz      .not_yes
    mov     dword [dwAutostart], AUTOSTART_YES
    jmp     .done
  .not_yes:
    fastcall MatchAnyString, rsi, addr tblNo
    test    eax, eax
    jz      .ask
    mov     dword [dwAutostart], AUTOSTART_NO
    jmp     .done
  .ask:
    mov     dword [dwAutostart], AUTOSTART_ASK   ; "ask" и любые другие значения
  .done:
    ret
endp

;------------------------------------------------
; ParseConfig(pText) — разбор текста конфига построчно
; Буфер изменяется на месте (ключи и значения терминируются нулём).
;------------------------------------------------
proc ParseConfig uses rbx rsi rdi r12
    mov     rsi, rcx

  .next_line:
    mov     al, [rsi]
    test    al, al
    jz      .done
    cmp     al, ' '
    je      .skip_char
    cmp     al, 9
    je      .skip_char
    cmp     al, 10
    je      .skip_char
    cmp     al, 13
    je      .skip_char
    cmp     al, ';'
    je      .comment
    cmp     al, '#'
    je      .comment
    jmp     .key

  .skip_char:
    inc     rsi
    jmp     .next_line

  .comment:                             ; пропускаем остаток строки
    inc     rsi
    mov     al, [rsi]
    test    al, al
    jz      .done
    cmp     al, 10
    je      .next_line
    jmp     .comment

  .key:
    mov     rdi, rsi                    ; RDI = начало ключа
  .scan_key:
    mov     al, [rsi]
    cmp     al, '='
    je      .got_equals
    test    al, al
    jz      .done                       ; в последней строке нет '='
    cmp     al, 10
    je      .next_line                  ; строка без '=' — игнорируем
    inc     rsi
    jmp     .scan_key

  .got_equals:
    mov     r12, rsi                    ; R12 = позиция '='
    mov     rbx, r12                    ; обрезаем пробелы справа от ключа
  .trim_key:
    cmp     rbx, rdi
    jbe     .key_done
    movzx   eax, byte [rbx - 1]
    cmp     al, ' '
    je      .trim_key_step
    cmp     al, 9
    jne     .key_done
  .trim_key_step:
    dec     rbx
    jmp     .trim_key
  .key_done:
    mov     byte [rbx], 0               ; ключ = [RDI]

    lea     rsi, [r12 + 1]
  .skip_value_ws:
    mov     al, [rsi]
    cmp     al, ' '
    je      .skip_value_step
    cmp     al, 9
    jne     .value_start
  .skip_value_step:
    inc     rsi
    jmp     .skip_value_ws

  .value_start:
    mov     rbx, rsi                    ; RBX = начало значения
  .scan_value:
    mov     al, [rsi]
    test    al, al
    jz      .value_end
    cmp     al, 10
    je      .value_end
    cmp     al, 13
    je      .value_end
    cmp     al, ';'                     ; комментарий в конце строки
    je      .value_end
    cmp     al, '#'
    je      .value_end
    inc     rsi
    jmp     .scan_value

  .value_end:
    movzx   r12d, byte [rsi]            ; запоминаем, чем закончилось значение
    mov     rcx, rsi                    ; обрезаем пробелы справа от значения
  .trim_value:
    cmp     rcx, rbx
    jbe     .value_done
    movzx   eax, byte [rcx - 1]
    cmp     al, ' '
    je      .trim_value_step
    cmp     al, 9
    jne     .value_done
  .trim_value_step:
    dec     rcx
    jmp     .trim_value
  .value_done:
    mov     byte [rcx], 0
    mov     byte [rsi], 0

    fastcall ApplyConfigPair, rdi, rbx

    test    r12d, r12d
    jz      .done                       ; конец текста
    cmp     r12d, ';'
    je      .comment
    cmp     r12d, '#'
    je      .comment
    inc     rsi
    jmp     .next_line

  .done:
    ret
endp

;------------------------------------------------
; LoadConfig — читает cfg.  TRUE, если файл существует и прочитан.
; Значения по умолчанию выставляются до чтения.
;------------------------------------------------
proc LoadConfig uses rbx rsi
    locals
        szPath rw MAX_PATH + 32
        cbRead dd ?
    endl

    mov     dword [dwTransparency], DEFAULT_TRANSPARENCY
    mov     dword [dwAutostart], AUTOSTART_ASK

    fastcall GetConfigPath, addr szPath
    test    eax, eax
    jz      .fail

    invoke  CreateFileW, addr szPath, GENERIC_READ, FILE_SHARE_READ, 0,\
            OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp     rax, INVALID_HANDLE_VALUE
    je      .fail
    mov     rbx, rax

    mov     dword [cbRead], 0
    invoke  ReadFile, rbx, addr cfgBuffer, CFG_BUFFER_SIZE - 1, addr cbRead, 0
    mov     esi, eax
    invoke  CloseHandle, rbx
    test    esi, esi
    jz      .fail

    lea     rdx, [cfgBuffer]
    mov     eax, [cbRead]
    mov     byte [rdx + rax], 0

    cmp     word [rdx], 0BBEFh          ; UTF-8 BOM (EF BB BF), если редактор добавил
    jne     .parse
    cmp     byte [rdx + 2], 0BFh
    jne     .parse
    add     rdx, 3
  .parse:
    fastcall ParseConfig, rdx
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; WriteConfig — записывает текущие dwTransparency / dwAutostart
; Если каталог недоступен для записи — молча возвращает FALSE
; (программа продолжает работать с настройками в памяти).
;------------------------------------------------
proc WriteConfig uses rbx rsi
    locals
        szPath    rw MAX_PATH + 32
        szText    rb 768
        cbText    dd ?
        cbWritten dd ?
    endl

    fastcall GetConfigPath, addr szPath
    test    eax, eax
    jz      .fail

    lea     rsi, [szValAsk]
    cmp     dword [dwAutostart], AUTOSTART_YES
    jne     .not_yes
    lea     rsi, [szValYes]
    jmp     .format
  .not_yes:
    cmp     dword [dwAutostart], AUTOSTART_NO
    jne     .format
    lea     rsi, [szValNo]

  .format:
    invoke  wsprintfA, addr szText, addr szFmtConfig, [dwTransparency], rsi
    invoke  lstrlenA, addr szText
    mov     [cbText], eax

    invoke  CreateFileW, addr szPath, GENERIC_WRITE, 0, 0,\
            CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp     rax, INVALID_HANDLE_VALUE
    je      .fail
    mov     rbx, rax

    mov     dword [cbWritten], 0
    invoke  WriteFile, rbx, addr szText, [cbText], addr cbWritten, 0
    mov     esi, eax
    invoke  CloseHandle, rbx

    xor     eax, eax
    test    esi, esi
    setnz   al
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; UpdateAccentColor — переводит % прозрачности в ARGB-цвет градиента
;   alpha = (100 - transparency) * 255 / 100   (чёрный цвет, alpha = непрозрачность)
; 100% -> alpha 0 (полностью прозрачная), 0% -> alpha 255 (непрозрачная)
;------------------------------------------------
proc UpdateAccentColor
    mov     eax, 100
    sub     eax, [dwTransparency]
    imul    eax, eax, 255
    add     eax, 50                     ; округление
    xor     edx, edx
    mov     ecx, 100
    div     ecx
    shl     eax, 24
    mov     [accentColor], eax
    ret
endp

;------------------------------------------------
; MigrateLegacyAutostart — первый запуск без cfg: берём решение из того,
; что осталось от прошлых версий, чтобы не задавать вопрос повторно.
;   запись в Run есть            -> autostart=1
;   раньше отказался             -> autostart=0
;   иначе                        -> autostart=ask
;------------------------------------------------
proc MigrateLegacyAutostart uses rbx
    xor     ebx, ebx                    ; EBX = пользователь ранее отказывался

    ; старая версия хранила флаг отказа прямо в Run — забираем и чистим
    fastcall RegValueExists, addr szRunKey, addr szLegacyNoPrompt
    test    eax, eax
    jz      .check_key
    fastcall RegDeleteHKCUValue, addr szRunKey, addr szLegacyNoPrompt
    mov     ebx, TRUE

  .check_key:
    fastcall RegValueExists, addr szAppKey, addr szNoPromptValue
    test    eax, eax
    jz      .decide
    mov     ebx, TRUE

  .decide:
    mov     dword [dwAutostart], AUTOSTART_ASK
    fastcall RegValueExists, addr szRunKey, addr szRunValueName
    test    eax, eax
    jz      .not_installed
    mov     dword [dwAutostart], AUTOSTART_YES
    ret
  .not_installed:
    test    ebx, ebx
    jz      .done
    mov     dword [dwAutostart], AUTOSTART_NO
  .done:
    ret
endp

;------------------------------------------------
; InitConfig — читает cfg (создаёт, если его нет) и применяет прозрачность
;------------------------------------------------
proc InitConfig
    call    LoadConfig
    test    eax, eax
    jnz     .loaded

    call    MigrateLegacyAutostart
    call    WriteConfig
  .loaded:
    call    UpdateAccentColor
    ret
endp
