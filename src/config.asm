;================================================================
; config.asm — AsmLucentTB.cfg (лежит рядом с exe)
;
; Формат (key=value, регистр не важен, ';' и '#' — комментарии):
;
;   transparency=100     ; 0..100, 100 = полностью прозрачная панель
;   color=000000         ; RGB-оттенок цветового слоя в формате RRGGBB
;   appearance=clear     ; прозрачная панель без размытия
;   maximized=opaque     ; эффект для развернутого окна (или inherit)
;   startmenu=acrylic    ; эффект для меню «Пуск» (или inherit)
;   search=blur          ; эффект для поиска Windows (или inherit)
;   taskview=clear       ; эффект представления задач (или inherit)
;   desktop=opaque       ; эффект рабочего стола (или inherit)
;   batterysaver=blur    ; эффект режима экономии заряда (или inherit)
;   transparency_search=35 ; необязательное переопределение глобального уровня
;   color_maximized=336699 ; необязательный цвет для отдельного профиля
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

proc GetTtbSettingsPath uses rbx rsi
    mov     rbx, rcx
    invoke  GetModuleFileNameW, 0, rbx, MAX_PATH
    test    eax, eax
    jz      .fail
    cmp     eax, MAX_PATH
    jae     .fail
    lea     rsi, [rbx + rax*2]
  .find_slash:
    cmp     rsi, rbx
    jbe     .fail
    sub     rsi, 2
    cmp     word [rsi], '\'
    jne     .find_slash
    add     rsi, 2
    invoke  lstrcpyW, rsi, addr szTtbSettingsFileName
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

proc ParseTransparency uses rbx
    mov     rbx, rcx
    invoke  lstrcmpiA, rbx, addr szAppearanceInherit
    test    eax, eax
    jz      .inherit
    mov     rcx, rbx
    xor     eax, eax
    xor     r9d, r9d
  .digit:
    movzx   r8d, byte [rcx]
    sub     r8d, '0'
    cmp     r8d, 9
    ja      .digits_done
    inc     r9d
    cmp     eax, 100
    jae     .next_digit
    imul    eax, eax, 10
    add     eax, r8d
    cmp     eax, 100
    jbe     .next_digit
    mov     eax, 100
  .next_digit:
    inc     rcx
    jmp     .digit
  .digits_done:
    test    r9d, r9d
    jz      .invalid
    cmp     byte [rcx], '%'
    jne     .check_end
    inc     rcx
  .check_end:
    cmp     byte [rcx], 0
    jne     .invalid
    ret
  .inherit:
    mov     eax, APPEARANCE_INHERIT
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

;------------------------------------------------
; ParseAppearance(pValue) — преобразует имя эффекта в AccentState.
; EAX = APPEARANCE_* или APPEARANCE_INVALID при неверном значении.
;------------------------------------------------
proc ParseAppearance uses rbx
    mov     rbx, rcx
    invoke  lstrcmpiA, rbx, addr szAppearanceNormal
    test    eax, eax
    jz      .normal
    invoke  lstrcmpiA, rbx, addr szAppearanceOpaque
    test    eax, eax
    jz      .opaque
    invoke  lstrcmpiA, rbx, addr szAppearanceClear
    test    eax, eax
    jz      .clear
    invoke  lstrcmpiA, rbx, addr szAppearanceBlur
    test    eax, eax
    jz      .blur
    invoke  lstrcmpiA, rbx, addr szAppearanceAcrylic
    test    eax, eax
    jz      .acrylic
    invoke  lstrcmpiA, rbx, addr szAppearanceLegacyFluent
    test    eax, eax
    jz      .acrylic
    invoke  lstrcmpiA, rbx, addr szAppearanceInherit
    test    eax, eax
    jz      .inherit
    mov     eax, APPEARANCE_INVALID
    ret
  .opaque:
    mov     eax, APPEARANCE_OPAQUE
    ret
  .normal:
    mov     eax, APPEARANCE_NORMAL
    ret
  .clear:
    mov     eax, APPEARANCE_CLEAR
    ret
  .blur:
    mov     eax, APPEARANCE_BLUR
    ret
  .acrylic:
    mov     eax, APPEARANCE_ACRYLIC
    ret
  .inherit:
    mov     eax, APPEARANCE_INHERIT
    ret
endp

;------------------------------------------------
; ParseColor(pValue) — six hexadecimal digits in RRGGBB order.
; EAX = color, or APPEARANCE_INVALID for invalid input.
;------------------------------------------------
proc ParseColor
    mov     rdx, rcx
    xor     eax, eax
    mov     ecx, 6
  .digit:
    movzx   r8d, byte [rdx]
    test    r8d, r8d
    jz      .invalid
    cmp     r8d, '0'
    jb      .invalid
    cmp     r8d, '9'
    jbe     .decimal
    or      r8d, 20h
    cmp     r8d, 'a'
    jb      .invalid
    cmp     r8d, 'f'
    ja      .invalid
    sub     r8d, 'a' - 10
    jmp     .append
  .decimal:
    sub     r8d, '0'
  .append:
    shl     eax, 4
    or      eax, r8d
    inc     rdx
    loop    .digit
    cmp     byte [rdx], 0
    jne     .invalid
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

proc ParseProfileColor uses rbx
    mov     rbx, rcx
    invoke  lstrcmpiA, rbx, addr szAppearanceInherit
    test    eax, eax
    jz      .inherit
    fastcall ParseColor, rbx
    ret
  .inherit:
    mov     eax, APPEARANCE_INHERIT
    ret
endp

; ParseBoolean returns TRUE/FALSE, or APPEARANCE_INVALID.
proc ParseBoolean uses rbx
    mov     rbx, rcx
    fastcall MatchAnyString, rbx, addr tblYes
    test    eax, eax
    jz      .not_yes
    mov     eax, TRUE
    ret
  .not_yes:
    fastcall MatchAnyString, rbx, addr tblNo
    test    eax, eax
    jz      .invalid
    xor     eax, eax
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

proc BooleanName
    test    ecx, ecx
    jz      .no
    lea     rax, [szValYes]
    ret
  .no:
    lea     rax, [szValNo]
    ret
endp

; StoreRule copies one UTF-8 rule into a bounded NUL-terminated buffer.
proc StoreRule uses rbx rsi rdi, pOut, pValue
    mov     [pOut], rcx
    mov     [pValue], rdx
    mov     rsi, rdx
    invoke  lstrlenA, rsi
    cmp     eax, MAX_PATH
    jae     .invalid
    inc     eax
    mov     ecx, eax
    mov     rdi, [pOut]
    rep     movsb
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc AppendIgnoredWindowPattern uses rbx rsi rdi r12 r13, filterKind, pPattern
    mov     [filterKind], rcx
    mov     [pPattern], rdx
    cmp     dword [dwIgnoredWindowCount], MAX_IGNORED_WINDOWS
    jae     .invalid
    invoke  lstrlenA, [pPattern]
    cmp     eax, MAX_PATH
    jae     .invalid
    test    eax, eax
    jz      .success
    mov     r12d, eax

    mov     rax, [filterKind]
    mov     eax, eax
    cmp     eax, JSON_RULE_PROCESS
    je      .process
    cmp     eax, JSON_RULE_CLASS
    je      .class
    cmp     eax, JSON_RULE_TITLE
    jne     .invalid
    lea     rbx, [ignoredTitleRules]
    jmp     .append
  .process:
    lea     rbx, [ignoredProcessRules]
    jmp     .append
  .class:
    lea     rbx, [ignoredClassRules]
  .append:
    invoke  lstrlenA, rbx
    mov     r13d, eax
    test    eax, eax
    jz      .copy
    mov     byte [rbx + rax], '|'
    inc     r13d
  .copy:
    lea     rdi, [rbx + r13]
    mov     rsi, [pPattern]
    mov     ecx, r12d
    rep     movsb
    mov     byte [rdi], 0
    inc     dword [dwIgnoredWindowCount]
  .success:
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc StoreIgnoredWindowList uses rbx rsi rdi r12 r13, filterKind, pRuleList
    locals
        tokenBuffer rb MAX_PATH
    endl
    mov     [filterKind], rcx
    mov     rsi, rdx
  .next:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .success
    cmp     al, '|'
    jne     .token
    inc     rsi
    jmp     .next
  .token:
    lea     rdi, [tokenBuffer]
    xor     r12d, r12d
  .copy:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .token_done
    cmp     al, '|'
    je      .token_done
    cmp     r12d, MAX_PATH - 1
    jae     .invalid
    stosb
    inc     rsi
    inc     r12d
    jmp     .copy
  .token_done:
    mov     byte [rdi], 0
    test    r12d, r12d
    jz      .next
    fastcall AppendIgnoredWindowPattern, [filterKind], addr tokenBuffer
    test    eax, eax
    jz      .invalid
    jmp     .next
  .success:
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc ApplyProfileConfigPair uses rbx rsi rdi r12 r13
    mov     rbx, rcx
    mov     rsi, rdx
    lea     rdi, [tblProfileBlurKeys]
    lea     r12, [dwProfileBlur10]
    xor     r13d, r13d
  .blur_loop:
    mov     rdx, [rdi]
    invoke  lstrcmpiA, rbx, rdx
    test    eax, eax
    jz      .set_blur
    add     rdi, 8
    inc     r13d
    cmp     r13d, PROFILE_COUNT
    jb      .blur_loop

    lea     rdi, [tblProfileShowPeekKeys]
    lea     r12, [dwProfileShowPeek]
    xor     r13d, r13d
  .show_peek_loop:
    mov     rdx, [rdi]
    invoke  lstrcmpiA, rbx, rdx
    test    eax, eax
    jz      .set_show_peek
    add     rdi, 8
    inc     r13d
    cmp     r13d, PROFILE_COUNT
    jb      .show_peek_loop

    lea     rdi, [tblProfileShowLineKeys]
    lea     r12, [dwProfileShowLine]
    xor     r13d, r13d
  .show_line_loop:
    mov     rdx, [rdi]
    invoke  lstrcmpiA, rbx, rdx
    test    eax, eax
    jz      .set_show_line
    add     rdi, 8
    inc     r13d
    cmp     r13d, PROFILE_COUNT
    jb      .show_line_loop

    lea     rdi, [tblProfileTransparencyKeys]
    lea     r12, [dwProfileTransparency]
    mov     r13d, 1
  .transparency_loop:
    mov     rdx, [rdi]
    invoke  lstrcmpiA, rbx, rdx
    test    eax, eax
    jz      .set_transparency
    add     rdi, 8
    inc     r13d
    cmp     r13d, PROFILE_COUNT
    jb      .transparency_loop

    lea     rdi, [tblProfileColorKeys]
    lea     r12, [dwProfileTintColors]
    mov     r13d, 1
  .color_loop:
    mov     rdx, [rdi]
    invoke  lstrcmpiA, rbx, rdx
    test    eax, eax
    jz      .set_color
    add     rdi, 8
    inc     r13d
    cmp     r13d, PROFILE_COUNT
    jb      .color_loop
    xor     eax, eax
    ret
  .set_blur:
    fastcall ParseBlurRadiusTenths, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [r12 + r13*4], eax
    mov     eax, TRUE
    ret
  .set_show_peek:
    fastcall ParseBoolean, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [r12 + r13*4], eax
    mov     eax, TRUE
    ret
  .set_show_line:
    fastcall ParseBoolean, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [r12 + r13*4], eax
    mov     eax, TRUE
    ret
  .set_transparency:
    fastcall ParseTransparency, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [r12 + r13*4], eax
    mov     eax, TRUE
    ret
  .set_color:
    fastcall ParseProfileColor, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [r12 + r13*4], eax
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

; Parse a non-negative blur radius and return tenths, bounded to 0..100.0.
proc ParseBlurRadiusTenths uses rbx rsi r12
    mov     rsi, rcx
    xor     ebx, ebx
    cmp     byte [rsi], 0
    je      .invalid
  .integer:
    movzx   eax, byte [rsi]
    cmp     al, '.'
    je      .fraction
    test    al, al
    jz      .whole_number
    sub     eax, '0'
    cmp     eax, 9
    ja      .invalid
    imul    ebx, 10
    add     ebx, eax
    cmp     ebx, 100
    ja      .invalid
    inc     rsi
    jmp     .integer
  .fraction:
    inc     rsi
    movzx   eax, byte [rsi]
    sub     eax, '0'
    cmp     eax, 9
    ja      .invalid
    imul    ebx, 10
    add     ebx, eax
    inc     rsi
    xor     r12d, r12d
  .fraction_tail:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .range
    sub     eax, '0'
    cmp     eax, 9
    ja      .invalid
    test    r12d, r12d
    jnz     .next_fraction
    cmp     eax, 5
    jb      .next_fraction
    inc     ebx
  .next_fraction:
    inc     r12d
    inc     rsi
    jmp     .fraction_tail
  .whole_number:
    imul    ebx, 10
  .range:
    cmp     ebx, 1000
    ja      .invalid
    mov     eax, ebx
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

;------------------------------------------------
; ApplyConfigPair(pKey, pValue) — ASCII, оба NUL-терминированы
; Неизвестные ключи и некорректные значения игнорируются.
;------------------------------------------------
proc ParseSignedInteger uses rbx rsi r12
    mov     rsi, rcx
    xor     ebx, ebx
    mov     r12d, 1
    cmp     byte [rsi], 0
    je      .invalid
    cmp     byte [rsi], '-'
    jne     .digit
    mov     r12d, -1
    inc     rsi
    cmp     byte [rsi], 0
    je      .invalid
  .digit:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .done
    sub     eax, '0'
    cmp     eax, 9
    ja      .invalid
    cmp     ebx, 10000000h
    jae     .invalid
    imul    ebx, 10
    add     ebx, eax
    inc     rsi
    jmp     .digit
  .done:
    test    rsi, rsi
    jz      .invalid
    mov     eax, ebx
    imul    eax, r12d
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

proc ParseRuleNumber uses rbx, pTokens, index
    mov     rbx, [pTokens]
    mov     rax, [index]
    mov     eax, eax
    mov     rcx, [rbx + rax*8]
    call    ParseSignedInteger
    ret
endp

proc ParseStoredWindowRule uses rbx rsi rdi r12 r13 r14 r15
    locals
        tokens rq 17
        tokenIndex dd ?
        ruleSlot dq ?
        colorHigh dd ?
        hexLength dd ?
    endl
    cmp     dword [dwWindowRuleCount], MAX_WINDOW_RULES
    jae     .invalid
    mov     rsi, rcx
    lea     rdi, [tokens]
    mov     dword [tokenIndex], 0
  .split:
    mov     [rdi], rsi
  .scan:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .last_token
    cmp     al, '|'
    je      .delimiter
    inc     rsi
    jmp     .scan
  .delimiter:
    cmp     dword [tokenIndex], 16
    jae     .invalid
    mov     byte [rsi], 0
    inc     rsi
    add     rdi, 8
    inc     dword [tokenIndex]
    jmp     .split
  .last_token:
    cmp     dword [tokenIndex], 16
    jne     .invalid

    lea     rcx, [tokens]
    fastcall ParseRuleNumber, rcx, 0
    cmp     eax, 0
    jl      .invalid
    cmp     eax, PROFILE_COUNT
    jae     .invalid
    mov     r12d, eax
    fastcall ParseRuleNumber, addr tokens, 1
    cmp     eax, JSON_RULE_PROCESS
    jb      .invalid
    cmp     eax, JSON_RULE_TITLE
    ja      .invalid
    mov     r13d, eax
    fastcall ParseRuleNumber, addr tokens, 2
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
    mov     r14d, eax
    mov     eax, [dwWindowRuleCount]
    imul    eax, WINDOW_RULE_STRIDE
    lea     rbx, [windowRuleTable]
    add     rbx, rax
    mov     [ruleSlot], rbx
    mov     [rbx + WINDOW_RULE_PROFILE], r12d
    mov     [rbx + WINDOW_RULE_KIND], r13d
    mov     [rbx + WINDOW_RULE_ENABLED], r14d

    fastcall ParseRuleNumber, addr tokens, 3
    cmp     eax, APPEARANCE_INHERIT
    je      .store_accent
    cmp     eax, APPEARANCE_EFFECT_COUNT
    jne     .validate_accent
    mov     eax, APPEARANCE_ACRYLIC
  .validate_accent:
    cmp     eax, APPEARANCE_NORMAL
    jb      .invalid
    cmp     eax, APPEARANCE_EFFECT_COUNT - 1
    ja      .invalid
  .store_accent:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_ACCENT], eax
    fastcall ParseRuleNumber, addr tokens, 4
    cmp     eax, APPEARANCE_INHERIT
    je      .store_color
    cmp     eax, 0FFFFFFh
    ja      .invalid
    test    eax, eax
    js      .invalid
  .store_color:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_COLOR], eax
    fastcall ParseRuleNumber, addr tokens, 5
    cmp     eax, APPEARANCE_INHERIT
    je      .store_alpha
    test    eax, eax
    js      .invalid
    cmp     eax, 100
    ja      .invalid
  .store_alpha:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_ALPHA], eax

    fastcall ParseRuleNumber, addr tokens, 6
    cmp     eax, APPEARANCE_INHERIT
    je      .store_peek
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
  .store_peek:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_SHOW_PEEK], eax
    fastcall ParseRuleNumber, addr tokens, 7
    cmp     eax, APPEARANCE_INHERIT
    je      .store_line
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
  .store_line:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_SHOW_LINE], eax
    fastcall ParseRuleNumber, addr tokens, 8
    cmp     eax, APPEARANCE_INHERIT
    jl      .invalid
    cmp     eax, 1000
    ja      .invalid
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_BLUR10], eax

    fastcall ParseRuleNumber, addr tokens, 9
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_HAS_INACTIVE], eax
    fastcall ParseRuleNumber, addr tokens, 10
    cmp     eax, APPEARANCE_INHERIT
    je      .store_inactive_accent
    cmp     eax, APPEARANCE_EFFECT_COUNT
    jne     .validate_inactive_accent
    mov     eax, APPEARANCE_ACRYLIC
  .validate_inactive_accent:
    cmp     eax, APPEARANCE_NORMAL
    jb      .invalid
    cmp     eax, APPEARANCE_EFFECT_COUNT - 1
    ja      .invalid
  .store_inactive_accent:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_ACCENT], eax
    fastcall ParseRuleNumber, addr tokens, 11
    cmp     eax, APPEARANCE_INHERIT
    je      .store_inactive_color
    test    eax, eax
    js      .invalid
    cmp     eax, 0FFFFFFh
    ja      .invalid
  .store_inactive_color:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_COLOR], eax
    fastcall ParseRuleNumber, addr tokens, 12
    cmp     eax, APPEARANCE_INHERIT
    je      .store_inactive_alpha
    test    eax, eax
    js      .invalid
    cmp     eax, 100
    ja      .invalid
  .store_inactive_alpha:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_ALPHA], eax
    fastcall ParseRuleNumber, addr tokens, 13
    cmp     eax, APPEARANCE_INHERIT
    je      .store_inactive_peek
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
  .store_inactive_peek:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_SHOW_PEEK], eax
    fastcall ParseRuleNumber, addr tokens, 14
    cmp     eax, APPEARANCE_INHERIT
    je      .store_inactive_line
    cmp     eax, FALSE
    jb      .invalid
    cmp     eax, TRUE
    ja      .invalid
  .store_inactive_line:
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_SHOW_LINE], eax
    fastcall ParseRuleNumber, addr tokens, 15
    cmp     eax, APPEARANCE_INHERIT
    jl      .invalid
    cmp     eax, 1000
    ja      .invalid
    mov     rbx, [ruleSlot]
    mov     [rbx + WINDOW_RULE_INACTIVE_BLUR10], eax

    mov     rsi, [tokens + 16*8]
    invoke  lstrlenA, rsi
    cmp     eax, (MAX_PATH - 1)*2
    ja      .invalid
    test    eax, 1
    jnz     .invalid
    mov     [hexLength], eax
    lea     rdi, [windowRuleTable]
    mov     rbx, [ruleSlot]
    lea     rdi, [rbx + WINDOW_RULE_PATTERN]
    mov     dword [tokenIndex], 0
  .decode_hex:
    mov     eax, [tokenIndex]
    cmp     eax, [hexLength]
    jae     .finish_hex
    movzx   ecx, byte [rsi + rax]
    call    JsonHexNibble
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    shl     eax, 4
    mov     [colorHigh], eax
    mov     edx, [tokenIndex]
    movzx   ecx, byte [rsi + rdx + 1]
    call    JsonHexNibble
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    or      eax, [colorHigh]
    stosb
    add     dword [tokenIndex], 2
    jmp     .decode_hex
  .finish_hex:
    mov     byte [rdi], 0
    inc     dword [dwWindowRuleCount]
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc ApplyConfigPair uses rbx rsi
    mov     rbx, rcx                    ; ключ
    mov     rsi, rdx                    ; значение

    invoke  lstrcmpiA, rbx, addr szKeyTransparency
    test    eax, eax
    jnz     .try_appearance

    fastcall ParseTransparency, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    cmp     eax, APPEARANCE_INHERIT
    je      .done
    mov     [dwTransparency], eax
    jmp     .done

  .try_appearance:
    invoke  lstrcmpiA, rbx, addr szKeyColor
    test    eax, eax
    jnz     .try_appearance_name
    fastcall ParseColor, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwTintColor], eax
    jmp     .done

  .try_appearance_name:
    invoke  lstrcmpiA, rbx, addr szKeyAppearance
    test    eax, eax
    jnz     .try_maximized
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INHERIT
    je      .done
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwAppearance], eax
    jmp     .done

  .try_maximized:
    invoke  lstrcmpiA, rbx, addr szKeyMaximized
    test    eax, eax
    jnz     .try_visible
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwMaximizedAppearance], eax
    jmp     .done

  .try_visible:
    invoke  lstrcmpiA, rbx, addr szKeyVisible
    test    eax, eax
    jnz     .try_startmenu
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwVisibleAppearance], eax
    jmp     .done

  .try_startmenu:
    invoke  lstrcmpiA, rbx, addr szKeyStartMenu
    test    eax, eax
    jnz     .try_search
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwStartAppearance], eax
    jmp     .done

  .try_search:
    invoke  lstrcmpiA, rbx, addr szKeySearch
    test    eax, eax
    jnz     .try_taskview
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwSearchAppearance], eax
    jmp     .done

  .try_taskview:
    invoke  lstrcmpiA, rbx, addr szKeyTaskView
    test    eax, eax
    jnz     .try_desktop
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwTaskViewAppearance], eax
    jmp     .done

  .try_desktop:
    invoke  lstrcmpiA, rbx, addr szKeyDesktop
    test    eax, eax
    jnz     .try_battery
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwDesktopAppearance], eax
    jmp     .done

  .try_battery:
    invoke  lstrcmpiA, rbx, addr szKeyBattery
    test    eax, eax
    jnz     .try_peek
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwBatteryAppearance], eax
    jmp     .done

  .try_peek:
    invoke  lstrcmpiA, rbx, addr szKeyPeek
    test    eax, eax
    jnz     .try_autostart
    fastcall ParseAppearance, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwPeekAppearance], eax
    jmp     .done

  .try_autostart:
    invoke  lstrcmpiA, rbx, addr szKeyAutostart
    test    eax, eax
    jnz     .try_hide_tray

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
    jmp     .done
  .try_hide_tray:
    invoke  lstrcmpiA, rbx, addr szKeyHideTray
    test    eax, eax
    jnz     .try_disable_saving
    fastcall ParseBoolean, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwHideTray], eax
    jmp     .done
  .try_disable_saving:
    invoke  lstrcmpiA, rbx, addr szKeyDisableSaving
    test    eax, eax
    jnz     .try_xaml_menu
    fastcall ParseBoolean, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwDisableSaving], eax
    jmp     .done
  .try_xaml_menu:
    invoke  lstrcmpiA, rbx, addr szKeyXamlContextMenu
    test    eax, eax
    jnz     .try_visible_process
    fastcall ParseBoolean, rsi
    cmp     eax, APPEARANCE_INVALID
    je      .done
    mov     [dwUseXamlContextMenu], eax
    jmp     .done
  .try_visible_process:
    invoke  lstrcmpiA, rbx, addr szKeyLanguage
    test    eax, eax
    jnz     .visible_process
    fastcall SetMenuLanguage, rsi
    jmp     .done
  .visible_process:
    invoke  lstrcmpiA, rbx, addr szKeyVisibleProcess
    test    eax, eax
    jnz     .try_visible_class
    fastcall StoreRule, addr visibleProcessRule, rsi
    jmp     .done
  .try_visible_class:
    invoke  lstrcmpiA, rbx, addr szKeyVisibleClass
    test    eax, eax
    jnz     .try_visible_title
    fastcall StoreRule, addr visibleClassRule, rsi
    jmp     .done
  .try_visible_title:
    invoke  lstrcmpiA, rbx, addr szKeyVisibleTitle
    test    eax, eax
    jnz     .try_ignored_process
    fastcall StoreRule, addr visibleTitleRule, rsi
    jmp     .done
  .try_ignored_process:
    invoke  lstrcmpiA, rbx, addr szKeyIgnoredProcess
    test    eax, eax
    jnz     .try_ignored_class
    fastcall StoreIgnoredWindowList, JSON_RULE_PROCESS, rsi
    jmp     .done
  .try_ignored_class:
    invoke  lstrcmpiA, rbx, addr szKeyIgnoredClass
    test    eax, eax
    jnz     .try_ignored_title
    fastcall StoreIgnoredWindowList, JSON_RULE_CLASS, rsi
    jmp     .done
  .try_ignored_title:
    invoke  lstrcmpiA, rbx, addr szKeyIgnoredTitle
    test    eax, eax
    jnz     .try_rule
    fastcall StoreIgnoredWindowList, JSON_RULE_TITLE, rsi
    jmp     .done
  .try_rule:
    invoke  lstrcmpiA, rbx, addr szKeyRule
    test    eax, eax
    jnz     .try_profile
    fastcall ParseStoredWindowRule, rsi
    jmp     .done
  .try_profile:
    fastcall ApplyProfileConfigPair, rbx, rsi
  .done:
    ret
endp

; JSON helpers used by the TranslucentTB settings importer.
proc JsonSkipWhitespace uses rsi
    mov     rsi, [jsonCursor]
  .next:
    movzx   eax, byte [rsi]
    cmp     al, ' '
    je      .space
    cmp     al, 9
    je      .space
    cmp     al, 10
    je      .space
    cmp     al, 13
    je      .space
    cmp     al, '/'
    jne     .done
    cmp     byte [rsi + 1], '/'
    je      .line_comment
    cmp     byte [rsi + 1], '*'
    je      .block_comment
    jmp     .done
  .space:
    inc     rsi
    jmp     .next
  .line_comment:
    add     rsi, 2
  .line_loop:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .done
    inc     rsi
    cmp     al, 10
    jne     .line_loop
    jmp     .next
  .block_comment:
    add     rsi, 2
  .block_loop:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .done
    cmp     al, '*'
    jne     .block_step
    cmp     byte [rsi + 1], '/'
    jne     .block_step
    add     rsi, 2
    jmp     .next
  .block_step:
    inc     rsi
    jmp     .block_loop
  .done:
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
endp

; Reads a quoted JSON string into UTF-8 jsonStringBuffer.
proc JsonHexDigit
    movzx   eax, byte [rsi]
    cmp     al, '0'
    jb      .upper
    cmp     al, '9'
    ja      .upper
    sub     al, '0'
    movzx   eax, al
    ret
  .upper:
    cmp     al, 'A'
    jb      .lower
    cmp     al, 'F'
    ja      .lower
    sub     al, 'A' - 10
    movzx   eax, al
    ret
  .lower:
    cmp     al, 'a'
    jb      .invalid
    cmp     al, 'f'
    ja      .invalid
    sub     al, 'a' - 10
    movzx   eax, al
    ret
  .invalid:
    mov     eax, 0FFFFFFFFh
    ret
endp

proc JsonReadString uses rsi rdi r12 r13 r14 r15
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '"'
    jne     .invalid
    inc     rsi
    lea     rdi, [jsonStringBuffer]
    xor     r12d, r12d
  .copy:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .invalid
    cmp     al, '"'
    je      .finish
    cmp     al, '\'
    je      .escape
    cmp     al, 20h
    jb      .invalid
    cmp     r12d, JSON_STRING_SIZE - 1
    jae     .invalid
    stosb
    inc     rsi
    inc     r12d
    jmp     .copy
  .escape:
    inc     rsi
    movzx   eax, byte [rsi]
    test    al, al
    jz      .invalid
    cmp     al, 'u'
    je      .unicode_escape
    cmp     al, 'n'
    je      .newline
    cmp     al, 'r'
    je      .carriage
    cmp     al, 't'
    je      .tab
    cmp     al, 'b'
    je      .backspace
    cmp     al, 'f'
    je      .formfeed
    cmp     al, '"'
    je      .literal_escape
    cmp     al, '\'
    je      .literal_escape
    cmp     al, '/'
    jne     .invalid
  .literal_escape:
    cmp     r12d, JSON_STRING_SIZE - 1
    jae     .invalid
    stosb
    inc     rsi
    inc     r12d
    jmp     .copy
  .newline:
    mov     al, 10
    jmp     .escaped_control
  .carriage:
    mov     al, 13
    jmp     .escaped_control
  .tab:
    mov     al, 9
    jmp     .escaped_control
  .backspace:
    mov     al, 8
    jmp     .escaped_control
  .formfeed:
    mov     al, 12
  .escaped_control:
    inc     rsi
    cmp     r12d, JSON_STRING_SIZE - 1
    jae     .invalid
    stosb
    inc     r12d
    jmp     .copy
  .unicode_escape:
    inc     rsi                      ; first hexadecimal digit after '\u'
    xor     r13d, r13d
    mov     r14d, 4
  .unicode_hex:
    call    JsonHexDigit
    cmp     eax, 0FFFFFFFFh
    je      .invalid
    shl     r13d, 4
    or      r13d, eax
    inc     rsi
    dec     r14d
    jnz     .unicode_hex

    cmp     r13d, 0D800h
    jb      .encode_unicode
    cmp     r13d, 0DBFFh
    ja      .check_unpaired_low
    cmp     byte [rsi], '\'
    jne     .invalid
    inc     rsi
    cmp     byte [rsi], 'u'
    jne     .invalid
    inc     rsi
    xor     r15d, r15d
    mov     r14d, 4
  .low_surrogate_hex:
    call    JsonHexDigit
    cmp     eax, 0FFFFFFFFh
    je      .invalid
    shl     r15d, 4
    or      r15d, eax
    inc     rsi
    dec     r14d
    jnz     .low_surrogate_hex
    cmp     r15d, 0DC00h
    jb      .invalid
    cmp     r15d, 0DFFFh
    ja      .invalid
    mov     eax, r13d
    sub     eax, 0D800h
    shl     eax, 10
    mov     ecx, r15d
    sub     ecx, 0DC00h
    add     eax, ecx
    add     eax, 10000h
    mov     r13d, eax
    jmp     .encode_unicode
  .check_unpaired_low:
    cmp     r13d, 0DFFFh
    jbe     .invalid
  .encode_unicode:
    test    r13d, r13d               ; embedded NUL cannot be represented here
    jz      .invalid
    cmp     r13d, 7Fh
    jbe     .utf8_one
    cmp     r13d, 7FFh
    jbe     .utf8_two
    cmp     r13d, 0FFFFh
    jbe     .utf8_three
    cmp     r13d, 10FFFFh
    ja      .invalid
    cmp     r12d, JSON_STRING_SIZE - 5
    ja      .invalid
    mov     eax, r13d
    shr     eax, 18
    or      al, 0F0h
    stosb
    mov     eax, r13d
    shr     eax, 12
    and     al, 3Fh
    or      al, 80h
    stosb
    mov     eax, r13d
    shr     eax, 6
    and     al, 3Fh
    or      al, 80h
    stosb
    mov     eax, r13d
    and     al, 3Fh
    or      al, 80h
    stosb
    add     r12d, 4
    jmp     .copy
  .utf8_three:
    cmp     r12d, JSON_STRING_SIZE - 4
    ja      .invalid
    mov     eax, r13d
    shr     eax, 12
    or      al, 0E0h
    stosb
    mov     eax, r13d
    shr     eax, 6
    and     al, 3Fh
    or      al, 80h
    stosb
    mov     eax, r13d
    and     al, 3Fh
    or      al, 80h
    stosb
    add     r12d, 3
    jmp     .copy
  .utf8_two:
    cmp     r12d, JSON_STRING_SIZE - 3
    ja      .invalid
    mov     eax, r13d
    shr     eax, 6
    or      al, 0C0h
    stosb
    mov     eax, r13d
    and     al, 3Fh
    or      al, 80h
    stosb
    add     r12d, 2
    jmp     .copy
  .utf8_one:
    cmp     r12d, JSON_STRING_SIZE - 1
    jae     .invalid
    mov     eax, r13d
    stosb
    inc     r12d
    jmp     .copy
  .finish:
    inc     rsi
    xor     eax, eax
    stosb
    mov     [jsonCursor], rsi
    mov     [jsonStringLength], r12d
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonReadAtom uses rsi rdi r12
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    lea     rdi, [jsonStringBuffer]
    xor     r12d, r12d
  .copy:
    movzx   eax, byte [rsi]
    test    al, al
    jz      .finish
    cmp     al, ' '
    je      .finish
    cmp     al, 9
    je      .finish
    cmp     al, 10
    je      .finish
    cmp     al, 13
    je      .finish
    cmp     al, ','
    je      .finish
    cmp     al, '}'
    je      .finish
    cmp     al, ']'
    je      .finish
    cmp     r12d, JSON_STRING_SIZE - 1
    jae     .invalid
    stosb
    inc     rsi
    inc     r12d
    jmp     .copy
  .finish:
    test    r12d, r12d
    jz      .invalid
    xor     eax, eax
    stosb
    mov     [jsonCursor], rsi
    mov     [jsonStringLength], r12d
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonReadBoolean
    call    JsonReadAtom
    test    eax, eax
    jz      .invalid
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonTrue
    test    eax, eax
    jz      .yes
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonFalse
    test    eax, eax
    jnz     .invalid
    xor     eax, eax
    ret
  .yes:
    mov     eax, TRUE
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

; Skip a value, including arbitrarily nested objects within JSON_MAX_DEPTH.
proc JsonSkipValue uses rsi r12
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '"'
    je      .string
    cmp     byte [rsi], '{'
    je      .container
    cmp     byte [rsi], '['
    je      .container
    call    JsonReadAtom
    ret
  .string:
    call    JsonReadString
    ret
  .container:
    mov     dword [jsonSkipDepth], 1
    cmp     byte [rsi], '{'
    jne     .array
    mov     byte [jsonSkipStack], '}'
    jmp     .open
  .array:
    mov     byte [jsonSkipStack], ']'
  .open:
    inc     rsi
    mov     [jsonCursor], rsi
  .scan:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    movzx   eax, byte [rsi]
    test    al, al
    jz      .invalid
    cmp     al, '"'
    je      .quoted
    cmp     al, '{'
    je      .nested_object
    cmp     al, '['
    je      .nested_array
    cmp     al, '}'
    je      .closing
    cmp     al, ']'
    je      .closing
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .scan
  .quoted:
    call    JsonReadString
    test    eax, eax
    jz      .invalid
    jmp     .scan
  .nested_object:
    mov     r12d, [jsonSkipDepth]
    cmp     r12d, JSON_MAX_DEPTH
    jae     .invalid
    lea     rax, [jsonSkipStack]
    mov     byte [rax + r12], '}'
    inc     dword [jsonSkipDepth]
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .scan
  .nested_array:
    mov     r12d, [jsonSkipDepth]
    cmp     r12d, JSON_MAX_DEPTH
    jae     .invalid
    lea     rax, [jsonSkipStack]
    mov     byte [rax + r12], ']'
    inc     dword [jsonSkipDepth]
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .scan
  .closing:
    mov     r12d, [jsonSkipDepth]
    dec     r12d
    lea     rdx, [jsonSkipStack]
    cmp     al, [rdx + r12]
    jne     .invalid
    dec     dword [jsonSkipDepth]
    inc     rsi
    mov     [jsonCursor], rsi
    cmp     dword [jsonSkipDepth], 0
    jne     .scan
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonHexNibble
    movzx   eax, cl
    cmp     al, '0'
    jb      .alpha
    cmp     al, '9'
    ja      .alpha
    sub     eax, '0'
    ret
  .alpha:
    or      al, 20h
    cmp     al, 'a'
    jb      .invalid
    cmp     al, 'f'
    ja      .invalid
    sub     eax, 'a' - 10
    ret
  .invalid:
    mov     eax, APPEARANCE_INVALID
    ret
endp

; Parse #RGB, #RGBA, #RRGGBB, or #RRGGBBAA.
proc ParseTtbJsonColor uses rsi rdi rbx r12 r13
    locals
        normalized rb 9
        colorLength dd ?
    endl
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    lea     rsi, [jsonStringBuffer]
    mov     eax, [jsonStringLength]
    cmp     byte [rsi], '#'
    jne     .length
    inc     rsi
    dec     eax
  .length:
    mov     [colorLength], eax
    lea     rdi, [normalized]
    cmp     eax, 3
    je      .short_rgb
    cmp     eax, 4
    je      .short_rgba
    cmp     eax, 6
    je      .long_rgb
    cmp     eax, 8
    je      .long_rgba
    jmp     .invalid
  .short_rgb:
    mov     ecx, 3
  .short_rgb_loop:
    mov     al, [rsi]
    stosb
    stosb
    inc     rsi
    loop    .short_rgb_loop
    mov     al, 'F'
    stosb
    stosb
    jmp     .terminate
  .short_rgba:
    mov     ecx, 4
  .short_rgba_loop:
    mov     al, [rsi]
    stosb
    stosb
    inc     rsi
    loop    .short_rgba_loop
    jmp     .terminate
  .long_rgb:
    mov     ecx, 6
    rep     movsb
    mov     byte [rdi], 'F'
    mov     byte [rdi + 1], 'F'
    add     rdi, 2
    jmp     .terminate
  .long_rgba:
    mov     ecx, 8
    rep     movsb
  .terminate:
    mov     byte [rdi], 0
    mov     bl, [normalized+6]
    mov     byte [normalized+6], 0
    fastcall ParseColor, addr normalized
    mov     [normalized+6], bl
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [jsonParsedColor], eax
    lea     rsi, [normalized + 6]
    movzx   ecx, byte [rsi]
    call    JsonHexNibble
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    shl     eax, 4
    mov     r12d, eax
    movzx   ecx, byte [rsi + 1]
    call    JsonHexNibble
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    or      eax, r12d
    mov     [jsonParsedAlpha], eax
    mov     eax, TRUE
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonParseWindowRuleSettings uses rsi rdi r12
    locals
        previousInactive dd ?
        previousInactiveEnabled dd ?
        inactiveEnabledResult dd ?
        recursiveResult dd ?
    endl
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .skip_value
    inc     rsi
    mov     [jsonCursor], rsi
  .next_property:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .object_done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonAccent
    test    eax, eax
    jz      .accent
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonColor
    test    eax, eax
    jz      .color
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonEnabled
    test    eax, eax
    jz      .enabled
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonShowPeek
    test    eax, eax
    jz      .show_peek
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonShowLine
    test    eax, eax
    jz      .show_line
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonBlurRadius
    test    eax, eax
    jz      .blur_radius
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonInactive
    test    eax, eax
    jz      .inactive
    jmp     .skip_property
  .accent:
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    fastcall ParseAppearance, addr jsonStringBuffer
    cmp     eax, APPEARANCE_INVALID
    je      .next_value
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .inactive_accent
    mov     [rdi + WINDOW_RULE_ACCENT], eax
    jmp     .next_value
  .inactive_accent:
    mov     [rdi + WINDOW_RULE_INACTIVE_ACCENT], eax
    jmp     .next_value
  .color:
    fastcall ParseTtbJsonColor
    test    eax, eax
    jz      .invalid
    mov     eax, 255
    sub     eax, [jsonParsedAlpha]
    imul    eax, eax, 100
    add     eax, 127
    xor     edx, edx
    mov     ecx, 255
    div     ecx
    mov     r12d, eax
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .inactive_color
    mov     eax, [jsonParsedColor]
    mov     [rdi + WINDOW_RULE_COLOR], eax
    mov     [rdi + WINDOW_RULE_ALPHA], r12d
    jmp     .next_value
  .inactive_color:
    mov     eax, [jsonParsedColor]
    mov     [rdi + WINDOW_RULE_INACTIVE_COLOR], eax
    mov     [rdi + WINDOW_RULE_INACTIVE_ALPHA], r12d
    jmp     .next_value
  .enabled:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    test    eax, eax
    jnz     .enabled_value
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .disable_inactive
    mov     dword [rdi + WINDOW_RULE_ENABLED], FALSE
    jmp     .next_value
  .disable_inactive:
    mov     dword [jsonRuleInactiveEnabled], FALSE
    mov     dword [rdi + WINDOW_RULE_INACTIVE_ACCENT], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_COLOR], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_ALPHA], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_SHOW_PEEK], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_SHOW_LINE], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_BLUR10], APPEARANCE_INHERIT
    jmp     .next_value
  .enabled_value:
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    je      .next_value
    mov     dword [jsonRuleInactiveEnabled], TRUE
    mov     dword [rdi + WINDOW_RULE_HAS_INACTIVE], TRUE
    jmp     .next_value
  .show_peek:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .inactive_show_peek
    mov     [rdi + WINDOW_RULE_SHOW_PEEK], eax
    jmp     .next_value
  .inactive_show_peek:
    mov     [rdi + WINDOW_RULE_INACTIVE_SHOW_PEEK], eax
    mov     dword [rdi + WINDOW_RULE_HAS_INACTIVE], TRUE
    jmp     .next_value
  .show_line:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .inactive_show_line
    mov     [rdi + WINDOW_RULE_SHOW_LINE], eax
    jmp     .next_value
  .inactive_show_line:
    mov     [rdi + WINDOW_RULE_INACTIVE_SHOW_LINE], eax
    mov     dword [rdi + WINDOW_RULE_HAS_INACTIVE], TRUE
    jmp     .next_value
  .blur_radius:
    fastcall JsonReadAtom
    test    eax, eax
    jz      .invalid
    fastcall ParseBlurRadiusTenths, addr jsonStringBuffer
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     rdi, [jsonRuleSlot]
    cmp     dword [jsonRuleInactive], FALSE
    jne     .inactive_blur_radius
    mov     [rdi + WINDOW_RULE_BLUR10], eax
    jmp     .next_value
  .inactive_blur_radius:
    mov     [rdi + WINDOW_RULE_INACTIVE_BLUR10], eax
    mov     dword [rdi + WINDOW_RULE_HAS_INACTIVE], TRUE
    jmp     .next_value
  .inactive:
    mov     eax, [jsonRuleInactive]
    mov     [previousInactive], eax
    test    eax, eax
    jnz     .skip_property
    mov     eax, [jsonRuleInactiveEnabled]
    mov     [previousInactiveEnabled], eax
    mov     dword [jsonRuleInactiveEnabled], TRUE
    mov     dword [jsonRuleInactive], TRUE
    fastcall JsonParseWindowRuleSettings
    mov     [recursiveResult], eax
    mov     eax, [jsonRuleInactiveEnabled]
    mov     [inactiveEnabledResult], eax
    mov     eax, [previousInactive]
    mov     [jsonRuleInactive], eax
    mov     eax, [previousInactiveEnabled]
    mov     [jsonRuleInactiveEnabled], eax
    cmp     dword [recursiveResult], FALSE
    je      .invalid
    mov     rdi, [jsonRuleSlot]
    mov     eax, [inactiveEnabledResult]
    mov     [rdi + WINDOW_RULE_HAS_INACTIVE], eax
    jmp     .next_value
  .skip_property:
    fastcall JsonSkipValue
    test    eax, eax
    jz      .invalid
  .next_value:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .comma
    cmp     byte [rsi], '}'
    jne     .invalid
    jmp     .object_done
  .comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_property
  .object_done:
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
  .skip_value:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonParseRuleSelectors uses rsi rdi r12
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .skip_value
    inc     rsi
    mov     [jsonCursor], rsi
  .next_selector:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    cmp     dword [dwWindowRuleCount], MAX_WINDOW_RULES
    jae     .invalid
    mov     r12d, [jsonStringLength]
    cmp     r12d, MAX_PATH - 1
    jae     .invalid
    lea     rsi, [jsonStringBuffer]
    lea     rdi, [jsonRulePattern]
    mov     ecx, r12d
    rep     movsb
    mov     byte [rdi], 0
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, [dwWindowRuleCount]
    imul    eax, WINDOW_RULE_STRIDE
    lea     rdi, [windowRuleTable]
    add     rdi, rax
    mov     [jsonRuleSlot], rdi
    mov     eax, [jsonRuleProfile]
    mov     [rdi + WINDOW_RULE_PROFILE], eax
    mov     eax, [jsonRuleKind]
    mov     [rdi + WINDOW_RULE_KIND], eax
    mov     dword [rdi + WINDOW_RULE_ACCENT], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_COLOR], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_ALPHA], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_SHOW_PEEK], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_SHOW_LINE], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_BLUR10], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_HAS_INACTIVE], FALSE
    mov     dword [rdi + WINDOW_RULE_INACTIVE_ACCENT], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_COLOR], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_ALPHA], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_SHOW_PEEK], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_SHOW_LINE], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_INACTIVE_BLUR10], APPEARANCE_INHERIT
    mov     dword [rdi + WINDOW_RULE_ENABLED], TRUE
    lea     rdi, [rdi + WINDOW_RULE_PATTERN]
    lea     rsi, [jsonRulePattern]
    mov     ecx, r12d
    inc     ecx
    rep     movsb
    mov     dword [jsonRuleInactive], FALSE
    mov     dword [jsonRuleInactiveEnabled], TRUE
    fastcall JsonParseWindowRuleSettings
    test    eax, eax
    jz      .invalid
    inc     dword [dwWindowRuleCount]
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .comma
    cmp     byte [rsi], '}'
    jne     .invalid
  .done:
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
  .comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_selector
  .skip_value:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonParseWindowRules uses rsi r12
    mov     [jsonRuleProfile], ecx
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .skip_value
    inc     rsi
    mov     [jsonCursor], rsi
  .next_property:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    xor     r12d, r12d
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonProcessName
    test    eax, eax
    jz      .process
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonWindowClass
    test    eax, eax
    jz      .class
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonWindowTitle
    test    eax, eax
    jz      .title
    jmp     .unknown_kind
  .process:
    mov     r12d, JSON_RULE_PROCESS
    jmp     .kind_ready
  .class:
    mov     r12d, JSON_RULE_CLASS
    jmp     .kind_ready
  .title:
    mov     r12d, JSON_RULE_TITLE
  .kind_ready:
    mov     [jsonRuleKind], r12d
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi
    fastcall JsonParseRuleSelectors
    test    eax, eax
    jz      .invalid
    jmp     .next_value
  .unknown_kind:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi
    fastcall JsonSkipValue
    test    eax, eax
    jz      .invalid
  .next_value:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .comma
    cmp     byte [rsi], '}'
    jne     .invalid
    jmp     .done
  .comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_property
  .done:
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
  .skip_value:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonParseAppearance uses rbx rsi rdi r12 r13 r14
    mov     [jsonProfileId], ecx
    mov     [jsonOptionalProfile], edx
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .skip_non_object

    lea     rdi, [tblProfileAppearancePtrs]
    mov     eax, [jsonProfileId]
    mov     rdi, [rdi + rax*8]
    mov     eax, [rdi]
    mov     [jsonAppearanceValue], eax
    mov     eax, [jsonProfileId]
    test    eax, eax
    jnz     .profile_defaults
    mov     eax, [dwTintColor]
    mov     [jsonColorValue], eax
    mov     eax, [dwTransparency]
    mov     [jsonTransparencyValue], eax
    jmp     .presentation_defaults
  .profile_defaults:
    lea     rdi, [dwProfileTintColors]
    mov     eax, [jsonProfileId]
    mov     eax, [rdi + rax*4]
    cmp     eax, APPEARANCE_INHERIT
    jne     .profile_color_ready
    xor     eax, eax
  .profile_color_ready:
    mov     [jsonColorValue], eax
    lea     rdi, [dwProfileTransparency]
    mov     eax, [jsonProfileId]
    mov     eax, [rdi + rax*4]
    cmp     eax, APPEARANCE_INHERIT
    jne     .profile_alpha_ready
    mov     eax, DEFAULT_TRANSPARENCY
  .profile_alpha_ready:
    mov     [jsonTransparencyValue], eax
  .presentation_defaults:
    lea     rdi, [dwProfileShowPeek]
    mov     eax, [jsonProfileId]
    mov     eax, [rdi + rax*4]
    mov     [jsonShowPeekValue], eax
    lea     rdi, [dwProfileShowLine]
    mov     eax, [jsonProfileId]
    mov     eax, [rdi + rax*4]
    mov     [jsonShowLineValue], eax
    lea     rdi, [dwProfileBlur10]
    mov     eax, [jsonProfileId]
    mov     eax, [rdi + rax*4]
    mov     [jsonBlurRadiusValue], eax
    mov     dword [jsonEnabledSeen], FALSE
    mov     dword [jsonEnabledValue], TRUE
    cmp     dword [jsonOptionalProfile], FALSE
    je      .object_start
    cmp     dword [jsonAppearanceValue], APPEARANCE_INHERIT
    jne     .object_start
    mov     dword [jsonEnabledValue], FALSE

  .object_start:
    mov     rsi, [jsonCursor]
    inc     rsi
    mov     [jsonCursor], rsi
  .next_property:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .object_done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi

    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonAccent
    test    eax, eax
    jz      .accent
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonColor
    test    eax, eax
    jz      .color
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonEnabled
    test    eax, eax
    jz      .enabled
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonShowPeek
    test    eax, eax
    jz      .show_peek
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonShowLine
    test    eax, eax
    jz      .show_line
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonBlurRadius
    test    eax, eax
    jz      .blur_radius
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonRules
    test    eax, eax
    jz      .rules
    jmp     .skip_property

  .accent:
    fastcall JsonReadString
    test    eax, eax
    jz      .skip_property
    fastcall ParseAppearance, addr jsonStringBuffer
    cmp     eax, APPEARANCE_INVALID
    je      .next_value
    mov     [jsonAppearanceValue], eax
    jmp     .next_value
  .color:
    fastcall ParseTtbJsonColor
    test    eax, eax
    jz      .skip_property
    mov     eax, [jsonParsedColor]
    mov     [jsonColorValue], eax
    mov     eax, 255
    sub     eax, [jsonParsedAlpha]
    imul    eax, eax, 100
    add     eax, 127
    xor     edx, edx
    mov     ecx, 255
    div     ecx
    mov     [jsonTransparencyValue], eax
    jmp     .next_value
  .enabled:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_property
    mov     [jsonEnabledValue], eax
    mov     dword [jsonEnabledSeen], TRUE
    jmp     .next_value
  .show_peek:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_property
    mov     [jsonShowPeekValue], eax
    jmp     .next_value
  .show_line:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_property
    mov     [jsonShowLineValue], eax
    jmp     .next_value
  .blur_radius:
    fastcall JsonReadAtom
    test    eax, eax
    jz      .invalid
    fastcall ParseBlurRadiusTenths, addr jsonStringBuffer
    cmp     eax, APPEARANCE_INVALID
    je      .invalid
    mov     [jsonBlurRadiusValue], eax
    jmp     .next_value
  .rules:
    fastcall JsonParseWindowRules, [jsonProfileId]
    test    eax, eax
    jz      .invalid
    jmp     .next_value
  .skip_property:
    fastcall JsonSkipValue
    test    eax, eax
    jz      .invalid
  .next_value:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .consume_comma
    cmp     byte [rsi], '}'
    jne     .invalid
    jmp     .object_done
  .consume_comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_property
  .object_done:
    inc     rsi
    mov     [jsonCursor], rsi
    cmp     dword [jsonOptionalProfile], FALSE
    je      .store
    cmp     dword [jsonEnabledValue], FALSE
    jne     .store
    mov     dword [jsonAppearanceValue], APPEARANCE_INHERIT
  .store:
    mov     eax, [jsonProfileId]
    lea     rdi, [tblProfileAppearancePtrs]
    mov     rdi, [rdi + rax*8]
    mov     eax, [jsonAppearanceValue]
    mov     [rdi], eax
    mov     eax, [jsonProfileId]
    test    eax, eax
    jnz     .store_profile
    mov     eax, [jsonColorValue]
    mov     [dwTintColor], eax
    mov     eax, [jsonTransparencyValue]
    mov     [dwTransparency], eax
    jmp     .store_visual_flags
  .store_profile:
    lea     rdi, [dwProfileTintColors]
    mov     eax, [jsonProfileId]
    mov     edx, [jsonColorValue]
    mov     [rdi + rax*4], edx
    lea     rdi, [dwProfileTransparency]
    mov     eax, [jsonProfileId]
    mov     edx, [jsonTransparencyValue]
    mov     [rdi + rax*4], edx
  .store_visual_flags:
    lea     rdi, [dwProfileShowPeek]
    mov     eax, [jsonProfileId]
    mov     edx, [jsonShowPeekValue]
    mov     [rdi + rax*4], edx
    lea     rdi, [dwProfileShowLine]
    mov     eax, [jsonProfileId]
    mov     edx, [jsonShowLineValue]
    mov     [rdi + rax*4], edx
    lea     rdi, [dwProfileBlur10]
    mov     eax, [jsonProfileId]
    mov     edx, [jsonBlurRadiusValue]
    mov     [rdi + rax*4], edx
    mov     eax, TRUE
    ret

  .skip_non_object:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc ResetTtbJsonDefaults uses rdi
    call    ResetConfigDefaults
    mov     dword [dwAppearance], APPEARANCE_CLEAR
    mov     dword [dwTransparency], 100
    mov     dword [dwTintColor], 0
    mov     dword [dwMaximizedAppearance], APPEARANCE_ACRYLIC
    mov     dword [dwVisibleAppearance], APPEARANCE_INHERIT
    mov     dword [dwStartAppearance], APPEARANCE_INHERIT
    mov     dword [dwSearchAppearance], APPEARANCE_INHERIT
    mov     dword [dwTaskViewAppearance], APPEARANCE_NORMAL
    mov     dword [dwDesktopAppearance], APPEARANCE_INHERIT
    mov     dword [dwBatteryAppearance], APPEARANCE_INHERIT
    mov     dword [dwPeekAppearance], APPEARANCE_INHERIT
    lea     rdi, [dwProfileTransparency]
    mov     eax, 100
    mov     ecx, PROFILE_COUNT
    rep     stosd
    lea     rdi, [dwProfileTintColors]
    xor     eax, eax
    mov     ecx, PROFILE_COUNT
    rep     stosd
    ret
endp

proc JsonParseIgnoredArray uses rsi, filterKind
    mov     [filterKind], rcx
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '['
    jne     .skip_value
    inc     rsi
    mov     [jsonCursor], rsi
  .next:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ']'
    je      .done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    fastcall AppendIgnoredWindowPattern, [filterKind], addr jsonStringBuffer
    test    eax, eax
    jz      .invalid
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .comma
    cmp     byte [rsi], ']'
    jne     .invalid
  .done:
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
  .comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next
  .skip_value:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc JsonParseIgnoredWindows uses rsi r12
    locals
        filterKind dd ?
    endl
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .skip_value
    inc     rsi
    mov     [jsonCursor], rsi
  .next_property:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .object_done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid
    xor     r12d, r12d
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonProcessName
    test    eax, eax
    jnz     .check_class
    mov     r12d, JSON_RULE_PROCESS
    jmp     .key_ready
  .check_class:
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonWindowClass
    test    eax, eax
    jnz     .check_title
    mov     r12d, JSON_RULE_CLASS
    jmp     .key_ready
  .check_title:
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonWindowTitle
    test    eax, eax
    jnz     .key_ready
    mov     r12d, JSON_RULE_TITLE
  .key_ready:
    mov     [filterKind], r12d
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid
    inc     rsi
    mov     [jsonCursor], rsi
    cmp     dword [filterKind], 0
    je      .skip_property
    fastcall JsonParseIgnoredArray, [filterKind]
    test    eax, eax
    jz      .invalid
    jmp     .next_value
  .skip_property:
    fastcall JsonSkipValue
    test    eax, eax
    jz      .invalid
  .next_value:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .comma
    cmp     byte [rsi], '}'
    jne     .invalid
    jmp     .object_done
  .comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_property
  .object_done:
    inc     rsi
    mov     [jsonCursor], rsi
    mov     eax, TRUE
    ret
  .skip_value:
    fastcall JsonSkipValue
    ret
  .invalid:
    xor     eax, eax
    ret
endp

proc ParseTtbJson uses rbx rsi r12
    mov     rbx, rcx
    mov     [jsonCursor], rbx
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    jne     .invalid
    mov     ebx, [dwAutostart]
    call    ResetTtbJsonDefaults
    mov     [dwAutostart], ebx
    inc     rsi
    mov     [jsonCursor], rsi
  .next_property:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '}'
    je      .root_done
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid_reset
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ':'
    jne     .invalid_reset
    inc     rsi
    mov     [jsonCursor], rsi

    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonDesktop
    test    eax, eax
    jz      .desktop
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonVisible
    test    eax, eax
    jz      .visible
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonMaximized
    test    eax, eax
    jz      .maximized
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonStart
    test    eax, eax
    jz      .start
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonSearch
    test    eax, eax
    jz      .search
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonTaskView
    test    eax, eax
    jz      .taskview
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonBattery
    test    eax, eax
    jz      .battery
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonHideTray
    test    eax, eax
    jz      .hide_tray
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonDisableSaving
    test    eax, eax
    jz      .disable_saving
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonXamlContextMenu
    test    eax, eax
    jz      .xaml_context_menu
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonLanguage
    test    eax, eax
    jz      .language
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonIgnored
    test    eax, eax
    jz      .ignored_windows
    invoke  lstrcmpiA, addr jsonStringBuffer, addr szJsonEnabled
    test    eax, eax
    jz      .enabled
    jmp     .skip_value
  .desktop:
    fastcall JsonParseAppearance, PROFILE_BASE, FALSE
    jmp     .check_value
  .visible:
    fastcall JsonParseAppearance, PROFILE_VISIBLE, TRUE
    jmp     .check_value
  .maximized:
    fastcall JsonParseAppearance, PROFILE_MAXIMIZED, TRUE
    jmp     .check_value
  .start:
    fastcall JsonParseAppearance, PROFILE_STARTMENU, TRUE
    jmp     .check_value
  .search:
    fastcall JsonParseAppearance, PROFILE_SEARCH, TRUE
    jmp     .check_value
  .taskview:
    fastcall JsonParseAppearance, PROFILE_TASKVIEW, TRUE
    jmp     .check_value
  .battery:
    fastcall JsonParseAppearance, PROFILE_BATTERY, TRUE
    jmp     .check_value
  .hide_tray:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_value
    mov     [dwHideTray], eax
    jmp     .advance
  .disable_saving:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_value
    mov     [dwDisableSaving], eax
    jmp     .advance
  .xaml_context_menu:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_value
    mov     [dwUseXamlContextMenu], eax
    jmp     .advance
  .language:
    fastcall JsonReadString
    test    eax, eax
    jz      .invalid_reset
    fastcall SetMenuLanguage, addr jsonStringBuffer
    jmp     .advance
  .ignored_windows:
    fastcall JsonParseIgnoredWindows
    test    eax, eax
    jz      .invalid_reset
    jmp     .advance
  .enabled:
    fastcall JsonReadBoolean
    cmp     eax, APPEARANCE_INVALID
    je      .skip_value
    test    eax, eax
    jz      .global_disabled
    mov     dword [dwAppearance], APPEARANCE_CLEAR
    jmp     .advance
  .global_disabled:
    mov     dword [dwAppearance], APPEARANCE_NORMAL
    jmp     .advance
  .skip_value:
    fastcall JsonSkipValue
    test    eax, eax
    jz      .invalid_reset
    jmp     .advance
  .check_value:
    test    eax, eax
    jz      .invalid_reset
  .advance:
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], ','
    je      .consume_comma
    cmp     byte [rsi], '}'
    jne     .invalid_reset
    jmp     .root_done
  .consume_comma:
    inc     rsi
    mov     [jsonCursor], rsi
    jmp     .next_property
  .root_done:
    inc     rsi
    mov     [jsonCursor], rsi
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], 0
    jne     .invalid_reset
    mov     eax, TRUE
    ret
  .invalid_reset:
    mov     ebx, [dwAutostart]
    call    ResetConfigDefaults
    mov     [dwAutostart], ebx
  .invalid:
    xor     eax, eax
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
; LoadConfigFromPath(pPath) — читает выбранный конфиг.
; Значения по умолчанию выставляются только после успешного чтения.
;------------------------------------------------
; Default to the Windows UI language; unknown explicit languages leave the default.
proc SetMenuLanguage uses rbx
    mov     rbx, rcx
    invoke  lstrcmpiA, rbx, addr szLanguageEnglish
    test    eax, eax
    jnz     .try_russian
    mov     dword [dwMenuLanguage], MENU_LANGUAGE_ENGLISH
    ret
  .try_russian:
    invoke  lstrcmpiA, rbx, addr szLanguageRussian
    test    eax, eax
    jz      .russian
    invoke  lstrcmpiA, rbx, addr szLanguageRussianShort
    test    eax, eax
    jnz     .done
  .russian:
    mov     dword [dwMenuLanguage], MENU_LANGUAGE_RUSSIAN
  .done:
    ret
endp

proc ResetConfigDefaults uses rdi
    mov     dword [dwTransparency], DEFAULT_TRANSPARENCY
    mov     dword [dwTintColor], 0
    mov     dword [dwAutostart], AUTOSTART_ASK
    mov     dword [dwHideTray], FALSE
    mov     dword [dwDisableSaving], FALSE
    mov     dword [dwUseXamlContextMenu], TRUE
    invoke  GetUserDefaultUILanguage
    and     eax, 03FFh
    cmp     eax, 019h     ; LANG_RUSSIAN
    sete    al
    movzx   eax, al
    mov     [dwMenuLanguage], eax
    lea     rdi, [visibleProcessRule]
    mov     ecx, MAX_PATH * 3 / 8
    xor     eax, eax
    rep     stosq
    mov     dword [rdi], 0
    lea     rdi, [dwIgnoredWindowCount]
    mov     ecx, CONFIG_STATE_RULE_BYTES - MAX_PATH*3
    xor     eax, eax
    rep     stosb
    mov     dword [dwAppearance], APPEARANCE_CLEAR
    mov     dword [dwMaximizedAppearance], APPEARANCE_INHERIT
    mov     dword [dwVisibleAppearance], APPEARANCE_INHERIT
    mov     dword [dwStartAppearance], APPEARANCE_INHERIT
    mov     dword [dwSearchAppearance], APPEARANCE_INHERIT
    mov     dword [dwTaskViewAppearance], APPEARANCE_INHERIT
    mov     dword [dwDesktopAppearance], APPEARANCE_INHERIT
    mov     dword [dwBatteryAppearance], APPEARANCE_INHERIT
    mov     dword [dwPeekAppearance], APPEARANCE_INHERIT
    lea     rdi, [dwProfileTransparency]
    mov     eax, APPEARANCE_INHERIT
    mov     ecx, PROFILE_COUNT
    rep     stosd
    lea     rdi, [dwProfileTintColors]
    mov     ecx, PROFILE_COUNT
    rep     stosd
    call    ResetPresentationDefaults
    ret
endp

proc ResetPresentationDefaults
    mov     dword [dwProfileShowPeek + PROFILE_BASE*4], FALSE
    mov     dword [dwProfileShowPeek + PROFILE_MAXIMIZED*4], TRUE
    mov     dword [dwProfileShowPeek + PROFILE_STARTMENU*4], TRUE
    mov     dword [dwProfileShowPeek + PROFILE_SEARCH*4], TRUE
    mov     dword [dwProfileShowPeek + PROFILE_VISIBLE*4], TRUE
    mov     dword [dwProfileShowPeek + PROFILE_TASKVIEW*4], FALSE
    mov     dword [dwProfileShowPeek + PROFILE_DESKTOP*4], FALSE
    mov     dword [dwProfileShowPeek + PROFILE_BATTERY*4], TRUE
    mov     dword [dwProfileShowPeek + PROFILE_PEEK*4], TRUE
    mov     dword [dwProfileShowLine + PROFILE_BASE*4], FALSE
    mov     dword [dwProfileShowLine + PROFILE_MAXIMIZED*4], TRUE
    mov     dword [dwProfileShowLine + PROFILE_STARTMENU*4], TRUE
    mov     dword [dwProfileShowLine + PROFILE_SEARCH*4], TRUE
    mov     dword [dwProfileShowLine + PROFILE_VISIBLE*4], FALSE
    mov     dword [dwProfileShowLine + PROFILE_TASKVIEW*4], TRUE
    mov     dword [dwProfileShowLine + PROFILE_DESKTOP*4], FALSE
    mov     dword [dwProfileShowLine + PROFILE_BATTERY*4], FALSE
    mov     dword [dwProfileShowLine + PROFILE_PEEK*4], FALSE
    lea     rdi, [dwProfileBlur10]
    mov     eax, 90
    mov     ecx, PROFILE_COUNT
    rep     stosd
    ret
endp

; Keep a malformed imported JSON from replacing the settings already in memory.
proc BackupConfigState uses rsi rdi
    lea     rsi, [dwTransparency]
    lea     rdi, [configStateBackup]
    mov     ecx, CONFIG_STATE_CORE_BYTES
    rep     movsb
    lea     rsi, [visibleProcessRule]
    mov     ecx, CONFIG_STATE_RULE_BYTES
    rep     movsb
    ret
endp

proc RestoreConfigState uses rsi rdi
    lea     rsi, [configStateBackup]
    lea     rdi, [dwTransparency]
    mov     ecx, CONFIG_STATE_CORE_BYTES
    rep     movsb
    lea     rsi, [configStateBackup + CONFIG_STATE_CORE_BYTES]
    lea     rdi, [visibleProcessRule]
    mov     ecx, CONFIG_STATE_RULE_BYTES
    rep     movsb
    ret
endp

proc LoadConfigFromPath uses rbx rsi rdi, pPath, validate
    locals
        cbRead dd ?
        pData dq ?
    endl

    mov     [pPath], rcx
    mov     [validate], rdx
    invoke  CreateFileW, [pPath], GENERIC_READ, FILE_SHARE_READ, 0,\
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
    mov     [pData], rdx
    mov     [jsonCursor], rdx
    call    JsonSkipWhitespace
    mov     rsi, [jsonCursor]
    cmp     byte [rsi], '{'
    je      .parse_json
    cmp     qword [validate], 0
    je      .apply_cfg
    mov     rsi, [pData]
    lea     rdi, [szConfigMagic]
  .check_magic:
    mov     al, [rdi]
    test    al, al
    jz      .apply_cfg
    cmp     al, [rsi]
    jne     .invalid
    inc     rdi
    inc     rsi
    jmp     .check_magic
  .apply_cfg:
    call    ResetConfigDefaults
    fastcall ParseConfig, [pData]
    mov     eax, TRUE
    ret
  .parse_json:
    fastcall ParseTtbJson, [pData]
    ret
  .invalid:
    xor     eax, eax
    ret
  .fail:
    xor     eax, eax
    ret
endp

; LoadConfig — чита config beside the executable.
proc LoadConfig uses rbx
    locals
        szPath rw MAX_PATH + 32
        jsonPath rw MAX_PATH + 32
    endl
    fastcall GetConfigPath, addr szPath
    test    eax, eax
    jz      .fail
    fastcall LoadConfigFromPath, addr szPath, FALSE
    test    eax, eax
    jnz     .done
    fastcall GetTtbSettingsPath, addr jsonPath
    test    eax, eax
    jz      .fail
    fastcall LoadConfigFromPath, addr jsonPath, FALSE
    test    eax, eax
    jz      .fail
    ; Keep the upstream JSON intact and migrate the parsed values to our cfg.
    call    WriteConfig
    mov     eax, TRUE
  .done:
    ret
  .fail:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; AppearanceName(state) — указатель на текстовое имя эффекта.
;------------------------------------------------
proc AppearanceName
    cmp     ecx, APPEARANCE_NORMAL
    je      .normal
    cmp     ecx, APPEARANCE_OPAQUE
    je      .opaque
    cmp     ecx, APPEARANCE_BLUR
    je      .blur
    cmp     ecx, APPEARANCE_ACRYLIC
    je      .acrylic
    cmp     ecx, APPEARANCE_INHERIT
    je      .inherit
    lea     rax, [szAppearanceClear]
    ret
  .normal:
    lea     rax, [szAppearanceNormal]
    ret
  .opaque:
    lea     rax, [szAppearanceOpaque]
    ret
  .blur:
    lea     rax, [szAppearanceBlur]
    ret
  .acrylic:
    lea     rax, [szAppearanceAcrylic]
    ret
  .inherit:
    lea     rax, [szAppearanceInherit]
    ret
endp

proc AppendProfileConfigLines uses rbx rsi rdi r12 r13 r14 r15
    locals
        pTransparencyKeys dq ?
        pProfileColorKeys dq ?
        pProfileBlurKeys dq ?
        pProfileShowPeekKeys dq ?
        pProfileShowLineKeys dq ?
        blurFraction dd ?
    endl
    mov     rbx, rcx                    ; следующий байт выходного буфера
    lea     r14, [dwProfileBlur10]
    lea     rax, [tblProfileBlurKeys]
    mov     [pProfileBlurKeys], rax
    xor     r12d, r12d
  .blur_profile:
    mov     eax, [r14 + r12*4]
    xor     edx, edx
    mov     ecx, 10
    div     ecx
    mov     r13d, eax
    mov     [blurFraction], edx
    mov     rax, [pProfileBlurKeys]
    mov     rsi, [rax + r12*8]
    invoke  wsprintfA, rbx, addr szFmtProfileBlurRadius, rsi, r13d, [blurFraction]
    add     rbx, rax
    inc     r12d
    cmp     r12d, PROFILE_COUNT
    jb      .blur_profile

    lea     r14, [dwProfileShowPeek]
    lea     rax, [tblProfileShowPeekKeys]
    mov     [pProfileShowPeekKeys], rax
    xor     r12d, r12d
  .show_peek_profile:
    mov     ecx, [r14 + r12*4]
    fastcall BooleanName, ecx
    mov     r13, rax
    mov     rax, [pProfileShowPeekKeys]
    mov     rsi, [rax + r12*8]
    invoke  wsprintfA, rbx, addr szFmtProfileBoolean, rsi, r13
    add     rbx, rax
    inc     r12d
    cmp     r12d, PROFILE_COUNT
    jb      .show_peek_profile

    lea     r14, [dwProfileShowLine]
    lea     rax, [tblProfileShowLineKeys]
    mov     [pProfileShowLineKeys], rax
    xor     r12d, r12d
  .show_line_profile:
    mov     ecx, [r14 + r12*4]
    fastcall BooleanName, ecx
    mov     r13, rax
    mov     rax, [pProfileShowLineKeys]
    mov     rsi, [rax + r12*8]
    invoke  wsprintfA, rbx, addr szFmtProfileBoolean, rsi, r13
    add     rbx, rax
    inc     r12d
    cmp     r12d, PROFILE_COUNT
    jb      .show_line_profile

    lea     r14, [dwProfileTransparency]
    lea     r15, [dwProfileTintColors]
    lea     rax, [tblProfileTransparencyKeys]
    mov     [pTransparencyKeys], rax
    lea     rax, [tblProfileColorKeys]
    mov     [pProfileColorKeys], rax
    mov     r12d, 1
  .next_profile:
    mov     eax, [r14 + r12*4]
    cmp     eax, APPEARANCE_INHERIT
    je      .color
    mov     r13d, eax
    mov     rax, [pTransparencyKeys]
    mov     rsi, [rax + r12*8 - 8]
    invoke  wsprintfA, rbx, addr szFmtProfileTransparency, rsi, r13d
    add     rbx, rax
  .color:
    mov     eax, [r15 + r12*4]
    cmp     eax, APPEARANCE_INHERIT
    je      .advance
    mov     r13d, eax
    mov     rax, [pProfileColorKeys]
    mov     rsi, [rax + r12*8 - 8]
    invoke  wsprintfA, rbx, addr szFmtProfileColor, rsi, r13d
    add     rbx, rax
  .advance:
    inc     r12d
    cmp     r12d, PROFILE_COUNT
    jb      .next_profile
    mov     byte [rbx], 0
    ret
endp

proc AppendVisibleRuleLines uses rbx
    mov     rbx, rcx
    cmp     byte [visibleProcessRule], 0
    je      .class
    invoke  wsprintfA, rbx, addr szFmtVisibleProcess, addr visibleProcessRule
    add     rbx, rax
  .class:
    cmp     byte [visibleClassRule], 0
    je      .title
    invoke  wsprintfA, rbx, addr szFmtVisibleClass, addr visibleClassRule
    add     rbx, rax
  .title:
    cmp     byte [visibleTitleRule], 0
    je      .done
    invoke  wsprintfA, rbx, addr szFmtVisibleTitle, addr visibleTitleRule
    add     rbx, rax
  .done:
    mov     byte [rbx], 0
    ret
endp

proc AppendIgnoredWindowLines uses rbx
    mov     rbx, rcx
    fastcall AppendConfigString, rbx, addr szKeyIgnoredProcess, addr ignoredProcessRules
    fastcall AppendConfigString, rax, addr szKeyIgnoredClass, addr ignoredClassRules
    fastcall AppendConfigString, rax, addr szKeyIgnoredTitle, addr ignoredTitleRules
    ret
endp

; Concatenate long mask lists without wsprintf's 1024-byte limit.
proc AppendConfigString uses rbx rsi, pOut, pKey, pValue
    mov     rbx, rcx
    mov     [pKey], rdx
    mov     rsi, r8
    cmp     byte [rsi], 0
    je      .done
    invoke  lstrcpyA, rbx, [pKey]
    invoke  lstrlenA, rbx
    add     rbx, rax
    mov     byte [rbx], '='
    inc     rbx
    invoke  lstrcpyA, rbx, rsi
    invoke  lstrlenA, rsi
    add     rbx, rax
    mov     word [rbx], 0A0Dh
    add     rbx, 2
    mov     byte [rbx], 0
  .done:
    mov     rax, rbx
    ret
endp

proc AppendWindowRuleLines uses rbx rsi rdi r12 r13 r14 r15
    locals
        pOut dq ?
        pRule dq ?
        patternLength dd ?
    endl
    mov     [pOut], rcx
    xor     r12d, r12d
  .next_rule:
    cmp     r12d, [dwWindowRuleCount]
    jae     .done
    mov     eax, r12d
    imul    eax, WINDOW_RULE_STRIDE
    lea     rsi, [windowRuleTable]
    add     rsi, rax
    mov     [pRule], rsi
    lea     rcx, [rsi + WINDOW_RULE_PATTERN]
    invoke  lstrlenA, rcx
    mov     [patternLength], eax
    lea     rdi, [windowRuleHex]
    xor     r14d, r14d
    lea     r15, [szHexDigits]
  .encode:
    cmp     r14d, [patternLength]
    jae     .encoded
    mov     rsi, [pRule]
    movzx   eax, byte [rsi + WINDOW_RULE_PATTERN + r14]
    mov     edx, eax
    shr     eax, 4
    and     eax, 0Fh
    mov     al, [r15 + rax]
    stosb
    mov     eax, edx
    and     eax, 0Fh
    mov     al, [r15 + rax]
    stosb
    inc     r14d
    jmp     .encode
  .encoded:
    mov     byte [rdi], 0
    mov     rsi, [pRule]
    invoke  wsprintfA, [pOut], addr szFmtWindowRule,\
            dword [rsi + WINDOW_RULE_PROFILE], dword [rsi + WINDOW_RULE_KIND],\
            dword [rsi + WINDOW_RULE_ENABLED], dword [rsi + WINDOW_RULE_ACCENT],\
            dword [rsi + WINDOW_RULE_COLOR], dword [rsi + WINDOW_RULE_ALPHA],\
            dword [rsi + WINDOW_RULE_SHOW_PEEK], dword [rsi + WINDOW_RULE_SHOW_LINE],\
            dword [rsi + WINDOW_RULE_BLUR10], dword [rsi + WINDOW_RULE_HAS_INACTIVE],\
            dword [rsi + WINDOW_RULE_INACTIVE_ACCENT], dword [rsi + WINDOW_RULE_INACTIVE_COLOR],\
            dword [rsi + WINDOW_RULE_INACTIVE_ALPHA], dword [rsi + WINDOW_RULE_INACTIVE_SHOW_PEEK],\
            dword [rsi + WINDOW_RULE_INACTIVE_SHOW_LINE], dword [rsi + WINDOW_RULE_INACTIVE_BLUR10],\
            addr windowRuleHex
    add     [pOut], rax
    inc     r12d
    jmp     .next_rule
  .done:
    mov     rdi, [pOut]
    mov     byte [rdi], 0
    ret
endp

;------------------------------------------------
; WriteConfig — записывает текущие настройки
; Если каталог недоступен для записи — молча возвращает FALSE
; (программа продолжает работать с настройками в памяти).
;------------------------------------------------
proc WriteConfig uses rbx rsi rdi r12 r13 r14 r15
    locals
        szPath    rw MAX_PATH + 32
        szTemp    rw MAX_PATH + 36
        cbText    dd ?
        cbWritten dd ?
        batteryName dq ?
        peekName dq ?
        visibleName dq ?
        hideTrayName dq ?
        disableSavingName dq ?
        xamlContextMenuName dq ?
        languageName dq ?
    endl

    cmp     dword [dwDisableSaving], TRUE
    je      .success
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
    fastcall AppearanceName, [dwAppearance]
    mov     rdi, rax
    fastcall AppearanceName, [dwMaximizedAppearance]
    mov     r12, rax
    fastcall AppearanceName, [dwVisibleAppearance]
    mov     [visibleName], rax
    fastcall AppearanceName, [dwStartAppearance]
    mov     r13, rax
    fastcall AppearanceName, [dwSearchAppearance]
    mov     r14, rax
    fastcall AppearanceName, [dwTaskViewAppearance]
    mov     r15, rax
    fastcall AppearanceName, [dwDesktopAppearance]
    mov     rbx, rax
    fastcall AppearanceName, [dwBatteryAppearance]
    mov     [batteryName], rax
    fastcall AppearanceName, [dwPeekAppearance]
    mov     [peekName], rax
    fastcall BooleanName, [dwHideTray]
    mov     [hideTrayName], rax
    fastcall BooleanName, [dwDisableSaving]
    mov     [disableSavingName], rax
    fastcall BooleanName, [dwUseXamlContextMenu]
    mov     [xamlContextMenuName], rax
    lea     rax, [szLanguageEnglish]
    lea     rcx, [szLanguageRussian]
    cmp     dword [dwMenuLanguage], MENU_LANGUAGE_RUSSIAN
    cmove   rax, rcx
    mov     [languageName], rax
    invoke  wsprintfA, addr cfgBuffer, addr szFmtConfig, [dwTransparency], [dwTintColor], rdi, r12, [visibleName], r13, r14, r15, rbx, [batteryName], [peekName], [hideTrayName], [disableSavingName], [xamlContextMenuName], [languageName], rsi
    invoke  lstrlenA, addr cfgBuffer
    lea     rcx, [cfgBuffer]
    add     rcx, rax
    fastcall AppendProfileConfigLines, rcx
    invoke  lstrlenA, addr cfgBuffer
    lea     rcx, [cfgBuffer]
    add     rcx, rax
    fastcall AppendVisibleRuleLines, rcx
    invoke  lstrlenA, addr cfgBuffer
    lea     rcx, [cfgBuffer]
    add     rcx, rax
    fastcall AppendIgnoredWindowLines, rcx
    invoke  lstrlenA, addr cfgBuffer
    lea     rcx, [cfgBuffer]
    add     rcx, rax
    fastcall AppendWindowRuleLines, rcx
    invoke  lstrlenA, addr cfgBuffer
    mov     [cbText], eax

    invoke  lstrcpyW, addr szTemp, addr szPath
    invoke  lstrlenW, addr szTemp
    lea     rax, [szTemp+rax*2]
    invoke  lstrcpyW, rax, addr szConfigTempSuffix
    invoke  CreateFileW, addr szTemp, GENERIC_WRITE, 0, 0,\
            CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp     rax, INVALID_HANDLE_VALUE
    je      .fail
    mov     rbx, rax

    mov     dword [cbWritten], 0
    invoke  WriteFile, rbx, addr cfgBuffer, [cbText], addr cbWritten, 0
    mov     esi, eax
    invoke  CloseHandle, rbx

    test    esi, esi
    jz      .discard
    mov     eax, [cbWritten]
    cmp     eax, [cbText]
    jne     .discard
    invoke  MoveFileExW, addr szTemp, addr szPath, 9 ; REPLACE_EXISTING | WRITE_THROUGH
    test    eax, eax
    jnz     .success
  .discard:
    invoke  DeleteFileW, addr szTemp
    jmp     .fail
  .success:
    mov     eax, TRUE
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
    cmp     dword [accentPolicy], ACCENT_ENABLE_GRADIENT
    jne     .transparency
    mov     eax, [dwActiveTintColor]
    bswap   eax
    shr     eax, 8
    or      eax, 0FF000000h
    mov     [accentColor], eax
    ret
  .transparency:
    mov     eax, 100
    sub     eax, [dwActiveTransparency]
    imul    eax, eax, 255
    add     eax, 50                     ; округление
    xor     edx, edx
    mov     ecx, 100
    div     ecx
    cmp     dword [accentPolicy], ACCENT_ENABLE_ACRYLICBLURBEHIND
    jne     .store_alpha
    test    eax, eax
    jnz     .store_alpha
    mov     eax, 1                     ; Acrylic rejects a completely transparent tint.
  .store_alpha:
    shl     eax, 24
    mov     ecx, [dwActiveTintColor]
    bswap   ecx
    shr     ecx, 8                     ; cfg RRGGBB -> AccentPolicy BBGGRR
    or      eax, ecx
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
