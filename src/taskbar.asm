;================================================================
; taskbar.asm — применение прозрачности, поиск панелей задач,
;               WinEvent-хук, таймер и цикл сообщений
;================================================================

;------------------------------------------------
; ApplyTransparency(hwnd)  — RCX = HWND
;------------------------------------------------
proc ForegroundProcessMatches uses rbx rsi rdi
    mov     rbx, rcx
    invoke  GetForegroundWindow
    test    rax, rax
    jz      .no
    invoke  GetWindowThreadProcessId, rax, addr foregroundProcessId
    cmp     dword [foregroundProcessId], 0
    je      .no

    invoke  OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION, FALSE, [foregroundProcessId]
    test    rax, rax
    jz      .no
    mov     [hForegroundProcess], rax
    mov     dword [foregroundPathLength], MAX_PATH
    invoke  QueryFullProcessImageNameW, rax, 0, addr foregroundPath, addr foregroundPathLength
    mov     esi, eax
    invoke  CloseHandle, [hForegroundProcess]
    mov     qword [hForegroundProcess], 0
    test    esi, esi
    jz      .no

    lea     rsi, [foregroundPath]
    mov     rdi, rsi
  .basename:
    movzx   eax, word [rsi]
    test    eax, eax
    jz      .compare
    cmp     ax, '\'
    je      .after_slash
    cmp     ax, '/'
    jne     .next
  .after_slash:
    lea     rdi, [rsi + 2]
  .next:
    add     rsi, 2
    jmp     .basename
  .compare:
    invoke  lstrcmpiW, rdi, rbx
    test    eax, eax
    setz    al
    movzx   eax, al
    ret
  .no:
    xor     eax, eax
    ret
endp

proc ForegroundClassMatches uses rbx rsi, pClass
    mov     [pClass], rcx
    locals
        szClass rw CLASS_NAME_CCH
    endl
    invoke  GetForegroundWindow
    test    rax, rax
    jz      .no
    invoke  GetClassNameW, rax, addr szClass, CLASS_NAME_CCH
    test    eax, eax
    jz      .no
    invoke  lstrcmpiW, addr szClass, [pClass]
    test    eax, eax
    setz    al
    movzx   eax, al
    ret
  .no:
    xor     eax, eax
    ret
endp

; Match a Unicode shell value against UTF-8, pipe-separated wildcard rules.
proc WideRuleMatches uses rbx rsi rdi r12, pWide, pRule
    locals
        tokenBuffer rb MAX_PATH
        patternBuffer rw MAX_PATH
    endl
    mov     [pWide], rcx
    mov     [pRule], rdx
    mov     rsi, [pRule]
  .token:
    lea     rdi, [tokenBuffer]
  .copy:
    mov     al, [rsi]
    test    al, al
    jz      .token_end
    cmp     al, '|'
    je      .token_end
    stosb
    inc     rsi
    jmp     .copy
  .token_end:
    mov     byte [rdi], 0
    cmp     byte [tokenBuffer], 0
    je      .advance
    invoke  MultiByteToWideChar, CP_UTF8, 0, addr tokenBuffer, -1, addr patternBuffer, MAX_PATH
    test    eax, eax
    jz      .advance
    invoke  PathMatchSpecW, [pWide], addr patternBuffer
    test    eax, eax
    jz      .yes
  .advance:
    cmp     byte [rsi], 0
    je      .no
    inc     rsi
    jmp     .token
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

proc WindowProcessRuleMatches uses rbx rsi rdi, hwnd, pRule
    mov     [hwnd], rcx
    mov     [pRule], rdx
    mov     rbx, [hwnd]
    test    rbx, rbx
    jz      .no
    invoke  GetWindowThreadProcessId, rbx, addr foregroundProcessId
    cmp     dword [foregroundProcessId], 0
    je      .no
    invoke  OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION, FALSE, [foregroundProcessId]
    test    rax, rax
    jz      .no
    mov     rbx, rax
    mov     dword [foregroundPathLength], MAX_PATH
    invoke  QueryFullProcessImageNameW, rbx, 0, addr foregroundPath, addr foregroundPathLength
    mov     esi, eax
    invoke  CloseHandle, rbx
    test    esi, esi
    jz      .no
    lea     rsi, [foregroundPath]
    mov     rdi, rsi
  .basename:
    movzx   eax, word [rsi]
    test    eax, eax
    jz      .compare
    cmp     ax, '\'
    je      .after_slash
    cmp     ax, '/'
    jne     .next
  .after_slash:
    lea     rdi, [rsi + 2]
  .next:
    add     rsi, 2
    jmp     .basename
  .compare:
    fastcall WideRuleMatches, rdi, [pRule]
    ret
  .no:
    xor     eax, eax
    ret
endp

proc WindowClassRuleMatches uses rbx, hwnd, pRule
    mov     [hwnd], rcx
    mov     [pRule], rdx
    cmp     qword [hwnd], 0
    je      .no
    invoke  GetClassNameW, [hwnd], addr foregroundClass, CLASS_NAME_CCH
    test    eax, eax
    jz      .no
    fastcall WideRuleMatches, addr foregroundClass, [pRule]
    ret
  .no:
    xor     eax, eax
    ret
endp

proc WindowTitleRuleMatches uses rbx, hwnd, pRule
    mov     [hwnd], rcx
    mov     [pRule], rdx
    cmp     qword [hwnd], 0
    je      .no
    invoke  GetWindowTextW, [hwnd], addr foregroundTitle, MAX_PATH
    test    eax, eax
    jz      .no
    fastcall WideRuleMatches, addr foregroundTitle, [pRule]
    ret
  .no:
    xor     eax, eax
    ret
endp

; With no rules, every ordinary visible app window qualifies.
; When any rule exists, a match of process, class, or title qualifies.
proc VisibleWindowRuleMatches, hwnd
    mov     [hwnd], rcx
    cmp     byte [visibleProcessRule], 0
    jne     .process
    cmp     byte [visibleClassRule], 0
    jne     .class
    cmp     byte [visibleTitleRule], 0
    jne     .title
    mov     eax, TRUE
    ret
  .process:
    fastcall WindowProcessRuleMatches, [hwnd], addr visibleProcessRule
    test    eax, eax
    jnz     .yes
  .class:
    cmp     byte [visibleClassRule], 0
    je      .title
    fastcall WindowClassRuleMatches, [hwnd], addr visibleClassRule
    test    eax, eax
    jnz     .yes
  .title:
    cmp     byte [visibleTitleRule], 0
    je      .no
    fastcall WindowTitleRuleMatches, [hwnd], addr visibleTitleRule
    ret
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

proc WindowIgnoredMatches, hwnd
    mov     [hwnd], rcx
    cmp     dword [dwIgnoredWindowCount], 0
    je      .no
    cmp     byte [ignoredProcessRules], 0
    je      .class
    fastcall WindowProcessRuleMatches, [hwnd], addr ignoredProcessRules
    test    eax, eax
    jnz     .yes
  .class:
    cmp     byte [ignoredClassRules], 0
    je      .title
    fastcall WindowClassRuleMatches, [hwnd], addr ignoredClassRules
    test    eax, eax
    jnz     .yes
  .title:
    cmp     byte [ignoredTitleRules], 0
    je      .no
    fastcall WindowTitleRuleMatches, [hwnd], addr ignoredTitleRules
    ret
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

proc ResolveWindowRule uses rbx rdi r12 r13 r14 r15, profile, hwnd, inactive
    mov     r13d, ecx
    mov     r14, rdx
    mov     r15d, r8d
    mov     dword [windowRuleResolved], FALSE
    mov     dword [windowRuleAccent], APPEARANCE_INHERIT
    mov     dword [windowRuleColor], APPEARANCE_INHERIT
    mov     dword [windowRuleAlpha], APPEARANCE_INHERIT
    mov     dword [windowRuleShowPeek], APPEARANCE_INHERIT
    mov     dword [windowRuleShowLine], APPEARANCE_INHERIT
    mov     dword [windowRuleBlur10], APPEARANCE_INHERIT
    xor     r12d, r12d
  .next_rule:
    cmp     r12d, [dwWindowRuleCount]
    jae     .no
    mov     eax, r12d
    imul    eax, WINDOW_RULE_STRIDE
    lea     rbx, [windowRuleTable]
    add     rbx, rax
    cmp     [rbx + WINDOW_RULE_PROFILE], r13d
    jne     .advance
    cmp     dword [rbx + WINDOW_RULE_ENABLED], FALSE
    je      .advance
    test    r15d, r15d
    jz      .match_selector
    cmp     dword [rbx + WINDOW_RULE_HAS_INACTIVE], TRUE
    jne     .advance
  .match_selector:
    mov     eax, [rbx + WINDOW_RULE_KIND]
    cmp     eax, JSON_RULE_PROCESS
    je      .process
    cmp     eax, JSON_RULE_CLASS
    je      .class
    cmp     eax, JSON_RULE_TITLE
    jne     .advance
    lea     rdi, [rbx + WINDOW_RULE_PATTERN]
    fastcall WindowTitleRuleMatches, r14, rdi
    jmp     .matched
  .process:
    lea     rdi, [rbx + WINDOW_RULE_PATTERN]
    fastcall WindowProcessRuleMatches, r14, rdi
    jmp     .matched
  .class:
    lea     rdi, [rbx + WINDOW_RULE_PATTERN]
    fastcall WindowClassRuleMatches, r14, rdi
  .matched:
    test    eax, eax
    jz      .advance
    test    r15d, r15d
    jz      .active_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_ACCENT], APPEARANCE_INHERIT
    jne     .inactive_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_COLOR], APPEARANCE_INHERIT
    jne     .inactive_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_ALPHA], APPEARANCE_INHERIT
    jne     .inactive_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_SHOW_PEEK], APPEARANCE_INHERIT
    jne     .inactive_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_SHOW_LINE], APPEARANCE_INHERIT
    jne     .inactive_fields
    cmp     dword [rbx + WINDOW_RULE_INACTIVE_BLUR10], APPEARANCE_INHERIT
    je      .advance
  .inactive_fields:
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_ACCENT]
    mov     [windowRuleAccent], eax
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_COLOR]
    mov     [windowRuleColor], eax
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_ALPHA]
    mov     [windowRuleAlpha], eax
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_SHOW_PEEK]
    mov     [windowRuleShowPeek], eax
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_SHOW_LINE]
    mov     [windowRuleShowLine], eax
    mov     eax, [rbx + WINDOW_RULE_INACTIVE_BLUR10]
    mov     [windowRuleBlur10], eax
    jmp     .resolved
  .active_fields:
    mov     eax, [rbx + WINDOW_RULE_ACCENT]
    mov     [windowRuleAccent], eax
    mov     eax, [rbx + WINDOW_RULE_COLOR]
    mov     [windowRuleColor], eax
    mov     eax, [rbx + WINDOW_RULE_ALPHA]
    mov     [windowRuleAlpha], eax
    mov     eax, [rbx + WINDOW_RULE_SHOW_PEEK]
    mov     [windowRuleShowPeek], eax
    mov     eax, [rbx + WINDOW_RULE_SHOW_LINE]
    mov     [windowRuleShowLine], eax
    mov     eax, [rbx + WINDOW_RULE_BLUR10]
    mov     [windowRuleBlur10], eax
  .resolved:
    mov     dword [windowRuleResolved], TRUE
    mov     eax, TRUE
    ret
  .advance:
    inc     r12d
    jmp     .next_rule
  .no:
    xor     eax, eax
    ret
endp

; Visible-window profile applies only to a normal top-level app window.
; Shell surfaces are handled before this check in GetCurrentAppearance.
proc IsVisibleUserWindow uses rbx, hwnd
    locals
        cloaked dd ?
        name rw CLASS_NAME_CCH
    endl
    mov     [hwnd], rcx
    mov     rbx, rcx
    test    rbx, rbx
    jz      .no
    fastcall IsStyledMenuWindow, rbx
    test    eax, eax
    jnz     .no
    invoke  GetShellWindow
    cmp     rbx, rax
    je      .no
    invoke  IsWindowVisible, rbx
    test    eax, eax
    jz      .no
    invoke  IsIconic, rbx
    test    eax, eax
    jnz     .no
    invoke  GetWindowLongPtrW, rbx, GWL_EXSTYLE
    test    eax, WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE
    jnz     .no
    mov     dword [cloaked], 0
    invoke  DwmGetWindowAttribute, rbx, 14, addr cloaked, 4 ; DWMWA_CLOAKED
    cmp     dword [cloaked], 0
    jne     .no
    invoke  GetClassNameW, rbx, addr name, CLASS_NAME_CCH
    test    eax, eax
    jz      .no
    invoke  lstrcmpiW, addr name, addr szDesktopClass2
    test    eax, eax
    jz      .no
    fastcall IsTaskbarWindow, rbx
    test    eax, eax
    jnz     .no
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

proc HasInactiveWindowRules uses rbx r12
    xor     r12d, r12d
  .next:
    cmp     r12d, [dwWindowRuleCount]
    jae     .no
    mov     eax, r12d
    imul    eax, WINDOW_RULE_STRIDE
    lea     rbx, [windowRuleTable]
    add     rbx, rax
    cmp     dword [rbx + WINDOW_RULE_ENABLED], FALSE
    je      .advance
    cmp     dword [rbx + WINDOW_RULE_HAS_INACTIVE], TRUE
    jne     .advance
    mov     eax, [rbx + WINDOW_RULE_PROFILE]
    cmp     eax, PROFILE_VISIBLE
    je      .yes
    cmp     eax, PROFILE_MAXIMIZED
    je      .yes
  .advance:
    inc     r12d
    jmp     .next
  .yes:
    mov     eax, TRUE
    ret
  .no:
    xor     eax, eax
    ret
endp

; The topmost visible background app with an explicit inactive rule wins.
proc InactiveWindowRuleEnumProc uses rbx, hwnd, hMonitor
    locals
        profile dd ?
    endl

    mov     [hwnd], rcx
    mov     [hMonitor], rdx
    invoke  MonitorFromWindow, [hwnd], TRAY_MONITOR_NEAREST
    cmp     rax, [hMonitor]
    jne     .continue
    invoke  GetForegroundWindow
    cmp     rax, [hwnd]
    je      .continue
    fastcall IsVisibleUserWindow, [hwnd]
    test    eax, eax
    jz      .continue
    fastcall WindowIgnoredMatches, [hwnd]
    test    eax, eax
    jnz     .continue
    invoke  IsZoomed, [hwnd]
    test    eax, eax
    jz      .visible
    mov     dword [profile], PROFILE_MAXIMIZED
    jmp     .resolve
  .visible:
    mov     dword [profile], PROFILE_VISIBLE
  .resolve:
    fastcall ResolveWindowRule, [profile], [hwnd], TRUE
    test    eax, eax
    jnz     .found
  .continue:
    mov     eax, TRUE
    ret
  .found:
    xor     eax, eax
    ret
endp

; Aero Peek only affects the taskbar whose visible Show Desktop button is hit.
proc AeroPeekButtonEnumProc, hwnd, lParam
    locals
        szClass rw CLASS_NAME_CCH
    endl
    mov     [hwnd], rcx
    mov     [lParam], rdx
    cmp     rcx, [hAeroPeekHit]
    je      .class
    invoke  IsChild, [hwnd], [hAeroPeekHit]
    test    eax, eax
    jz      .continue
  .class:
    invoke  GetClassNameW, [hwnd], addr szClass, CLASS_NAME_CCH
    test    eax, eax
    jz      .continue
    invoke  lstrcmpiW, addr szClass, addr szPeekButtonClass
    test    eax, eax
    jz      .hit
    invoke  lstrcmpiW, addr szClass, addr szPeekButtonClass2
    test    eax, eax
    jnz     .continue
  .hit:
    mov     rax, [lParam]
    mov     [hAeroPeekTaskbar], rax
    xor     eax, eax
    ret
  .continue:
    mov     eax, TRUE
    ret
endp

proc IsAeroPeekActive uses rbx
    mov     qword [hAeroPeekTaskbar], 0
    invoke  GetCursorPos, addr aeroPeekCursor
    test    eax, eax
    jz      .done
    invoke  WindowFromPoint, qword [aeroPeekCursor]
    mov     [hAeroPeekHit], rax
    mov     rbx, rax
    test    rbx, rbx
    jz      .done
  .parent:
    fastcall IsTaskbarWindow, rbx
    test    eax, eax
    jnz     .taskbar
    invoke  GetAncestor, rbx, 1 ; GA_PARENT (not the owner window)
    mov     rbx, rax
    test    rbx, rbx
    jnz     .parent
    jmp     .done
  .taskbar:
    invoke  EnumChildWindows, rbx, addr AeroPeekButtonEnumProc, rbx
  .done:
    ret
endp

; Enumerate in Z order: keep the first candidate of each type on this monitor.
struct TASKBAR_WINDOWS
    monitor dq ?
    visible dq ?
    maximized dq ?
ends

proc DynamicWindowEnumProc uses rbx rsi, hwnd, windows
    mov     rbx, rcx
    mov     rsi, rdx
    invoke  MonitorFromWindow, rbx, TRAY_MONITOR_NEAREST
    cmp     rax, [rsi+TASKBAR_WINDOWS.monitor]
    jne     .continue
    fastcall IsVisibleUserWindow, rbx
    test    eax, eax
    jz      .continue
    fastcall WindowIgnoredMatches, rbx
    test    eax, eax
    jnz     .continue
    cmp     dword [dwMaximizedAppearance], APPEARANCE_INHERIT
    je      .visible
    invoke  IsZoomed, rbx
    test    eax, eax
    jz      .visible
    ; Maximized always outranks visible, so the first match ends the scan.
    mov     [rsi+TASKBAR_WINDOWS.maximized], rbx
    xor     eax, eax
    ret
  .visible:
    cmp     dword [dwVisibleAppearance], APPEARANCE_INHERIT
    je      .continue
    cmp     qword [rsi+TASKBAR_WINDOWS.visible], 0
    jne     .continue
    fastcall VisibleWindowRuleMatches, rbx
    test    eax, eax
    jz      .continue
    mov     [rsi+TASKBAR_WINDOWS.visible], rbx
    cmp     dword [dwMaximizedAppearance], APPEARANCE_INHERIT
    jne     .continue
    xor     eax, eax
    ret
  .continue:
    mov     eax, TRUE
    ret
endp

; GetCurrentAppearance — выбирает профиль для Start, Search и окон
; в максимальном размере; возвращает базовый эффект при отсутствии совпадения.
proc GetCurrentAppearance uses rbx r12 r13, hMonitor, hTaskbar
    locals
        windows TASKBAR_WINDOWS
    endl
    mov     [hMonitor], rcx
    mov     [hTaskbar], rdx
    ; Match TranslucentTB's dynamic-mode precedence: battery, Task View,
    ; Start, Search, maximized window, visible window, then desktop. Aero Peek
    ; modifies the selected state below according to that profile's show_peek.
    cmp     dword [dwBatteryAppearance], APPEARANCE_INHERIT
    je      .taskview
    invoke  GetSystemPowerStatus, addr systemPowerStatus
    test    eax, eax
    jz      .taskview
    cmp     byte [systemPowerStatus + 3], 0
    je      .taskview
    mov     eax, [dwBatteryAppearance]
    mov     edx, PROFILE_BATTERY
    jmp     .selected

  .taskview:
    cmp     dword [dwTaskViewAppearance], APPEARANCE_INHERIT
    je      .start
    fastcall ForegroundClassMatches, addr szTaskViewClass
    test    eax, eax
    jnz     .taskview_active
    fastcall ForegroundClassMatches, addr szTaskViewClass2
    test    eax, eax
    jnz     .taskview_active

  .start:
    cmp     dword [dwStartAppearance], APPEARANCE_INHERIT
    je      .search
    mov     r12d, [dwStartAppearance]
    mov     r13d, PROFILE_STARTMENU
    fastcall ForegroundProcessMatches, addr szStartProcess
    test    eax, eax
    jnz     .shell_active

  .search:
    cmp     dword [dwSearchAppearance], APPEARANCE_INHERIT
    je      .foreground
    mov     r12d, [dwSearchAppearance]
    mov     r13d, PROFILE_SEARCH
    fastcall ForegroundProcessMatches, addr szSearchProcess
    test    eax, eax
    jnz     .shell_active
    fastcall ForegroundProcessMatches, addr szSearchProcess2
    test    eax, eax
    jnz     .shell_active
    fastcall ForegroundProcessMatches, addr szSearchProcess3
    test    eax, eax
    jnz     .shell_active

  .foreground:
    cmp     dword [dwMaximizedAppearance], APPEARANCE_INHERIT
    jne     .find_windows
    cmp     dword [dwVisibleAppearance], APPEARANCE_INHERIT
    je      .desktop
  .find_windows:
    mov     rax, [hMonitor]
    mov     [windows.monitor], rax
    mov     qword [windows.visible], 0
    mov     qword [windows.maximized], 0
    invoke  EnumWindows, addr DynamicWindowEnumProc, addr windows
    cmp     qword [windows.maximized], 0
    jne     .maximized_active
    cmp     qword [windows.visible], 0
    jne     .visible_active
  .desktop:
    cmp     dword [dwDesktopAppearance], APPEARANCE_INHERIT
    jne     .desktop_active
  .base:
    mov     edx, PROFILE_BASE
    mov     eax, [dwAppearance]
    jmp     .selected
  .taskview_active:
    mov     eax, [dwTaskViewAppearance]
    mov     edx, PROFILE_TASKVIEW
    jmp     .selected
  .shell_active:
    ; Start and Search occupy one display. Keep the other bars on their own profiles.
    invoke  GetForegroundWindow
    invoke  MonitorFromWindow, rax, TRAY_MONITOR_NEAREST
    cmp     rax, [hMonitor]
    jne     .foreground
    mov     eax, r12d
    mov     edx, r13d
    jmp     .selected
  .maximized_active:
    mov     eax, [dwMaximizedAppearance]
    mov     edx, PROFILE_MAXIMIZED
    jmp     .selected
  .visible_active:
    mov     eax, [dwVisibleAppearance]
    mov     edx, PROFILE_VISIBLE
    jmp     .selected
  .desktop_active:
    mov     eax, [dwDesktopAppearance]
    mov     edx, PROFILE_DESKTOP
    jmp     .selected
  .selected:
    ; show_peek decides whether the selected profile remains styled when the
    ; shell's Show Desktop button is hovered. An explicit aeropeek profile
    ; remains an AsmLucentTB extension and overrides the inherited style.
    mov     r12d, eax
    mov     r13d, edx
    cmp     dword [dwAeroPeekCacheValid], TRUE
    je      .peek_state_ready
    call    IsAeroPeekActive
  .peek_state_ready:
    mov     rax, [hTaskbar]
    cmp     rax, [hAeroPeekTaskbar]
    jne     .return_selected
    mov     eax, [dwPeekAppearance]
    cmp     eax, APPEARANCE_INHERIT
    je      .return_selected
    mov     edx, PROFILE_PEEK
    ret
  .return_selected:
    mov     eax, r12d
    mov     edx, r13d
    ret
endp

proc ApplyTransparency uses rbx r12 r13
    locals
        dwmBorderColor dd ?
        currentBorder dd ?
        hMonitor dq ?
    endl
    test    rcx, rcx
    jz      .done
    mov     rbx, rcx
    cmp     dword [dwRestoreTaskbars], TRUE
    jne     .profile
    mov     dword [accentPolicy], ACCENT_DISABLED
    mov     dword [accentPolicy+4], 0
    mov     dword [accentColor], 0
    fastcall SetTaskbarAccent, rbx
    mov     dword [dwmBorderColor], DWMWA_COLOR_DEFAULT
    jmp     .set_border
  .profile:
    invoke  MonitorFromWindow, rbx, TRAY_MONITOR_NEAREST
    mov     [hMonitor], rax
    fastcall GetCurrentAppearance, rax, rbx
    mov     r12d, eax
    mov     [dwActiveProfile], edx
    invoke  GetForegroundWindow
    mov     r13, rax
    invoke  MonitorFromWindow, r13, TRAY_MONITOR_NEAREST
    cmp     rax, [hMonitor]
    je      .resolve_rule
    xor     r13d, r13d
  .resolve_rule:
    fastcall ResolveWindowRule, [dwActiveProfile], r13, FALSE
    cmp     dword [windowRuleResolved], TRUE
    je      .rule_accent_done
    mov     eax, [dwActiveProfile]
    cmp     eax, PROFILE_VISIBLE
    je      .resolve_inactive_rule
    cmp     eax, PROFILE_MAXIMIZED
    jne     .rule_accent_done
  .resolve_inactive_rule:
    call    HasInactiveWindowRules
    test    eax, eax
    jz      .rule_accent_done
    invoke  EnumWindows, addr InactiveWindowRuleEnumProc, [hMonitor]
  .rule_accent_done:
    cmp     dword [windowRuleResolved], TRUE
    jne     .accent_rule_applied
    cmp     dword [windowRuleAccent], APPEARANCE_INHERIT
    je      .accent_rule_applied
    mov     r12d, [windowRuleAccent]
  .accent_rule_applied:
    cmp     rbx, [hAeroPeekTaskbar]
    jne     .peek_style_done
    mov     edx, [dwActiveProfile]
    lea     rax, [dwProfileShowPeek]
    mov     r13d, [rax + rdx*4]
    cmp     dword [windowRuleResolved], TRUE
    jne     .peek_style_value
    cmp     dword [windowRuleShowPeek], APPEARANCE_INHERIT
    je      .peek_style_value
    mov     r13d, [windowRuleShowPeek]
  .peek_style_value:
    test    r13d, r13d
    jnz     .peek_style_done
    mov     r12d, APPEARANCE_NORMAL
  .peek_style_done:
  .store_appearance:
    mov     [accentPolicy], r12d
    mov     edx, [dwActiveProfile]
    cmp     r12d, APPEARANCE_NORMAL
    je      .restore_normal
    mov     edx, [dwActiveProfile]
    mov     r10d, ACCENT_FLAG_USE_GRADIENT
    cmp     r12d, ACCENT_ENABLE_ACRYLICBLURBEHIND
    jne     .store_accent_flags
    xor     r10d, r10d
  .store_accent_flags:
    mov     [accentPolicy + 4], r10d
    mov     r8d, [dwTintColor]
    mov     r9d, [dwTransparency]
    lea     r10, [dwProfileTintColors]
    mov     eax, [r10 + rdx*4]
    cmp     eax, APPEARANCE_INHERIT
    je      .base_tint
    mov     r8d, eax
  .base_tint:
    lea     r10, [dwProfileTransparency]
    mov     eax, [r10 + rdx*4]
    cmp     eax, APPEARANCE_INHERIT
    je      .base_transparency
    mov     r9d, eax
  .base_transparency:
    cmp     dword [windowRuleResolved], TRUE
    jne     .store_active_colors
    cmp     dword [windowRuleColor], APPEARANCE_INHERIT
    je      .rule_alpha
    mov     r8d, [windowRuleColor]
  .rule_alpha:
    cmp     dword [windowRuleAlpha], APPEARANCE_INHERIT
    je      .store_active_colors
    mov     r9d, [windowRuleAlpha]
  .store_active_colors:
    mov     [dwActiveTintColor], r8d
    mov     [dwActiveTransparency], r9d
  .try_accent:
    ; Check both direct blur and the fallback from rejected acrylic.
    cmp     dword [accentPolicy], ACCENT_ENABLE_BLURBEHIND
    jne     .compose
    cmp     dword [dwSystemTransparency], FALSE
    jne     .compose
    mov     dword [accentPolicy], ACCENT_ENABLE_TRANSPARENTGRADIENT
  .compose:
    call    UpdateAccentColor
    fastcall SetTaskbarAccent, rbx
    test    eax, eax
    jnz     .apply_line
    ; If Explorer rejects a blur mode, fall back without losing tint/alpha.
    mov     eax, [accentPolicy]
    cmp     eax, ACCENT_ENABLE_ACRYLICBLURBEHIND
    je      .fallback_blur
    cmp     eax, ACCENT_ENABLE_BLURBEHIND
    jne     .accent_failed
    mov     dword [accentPolicy], ACCENT_ENABLE_TRANSPARENTGRADIENT
    jmp     .try_accent
  .fallback_blur:
    mov     dword [accentPolicy], ACCENT_ENABLE_BLURBEHIND
    mov     dword [accentPolicy+4], ACCENT_FLAG_USE_GRADIENT
    jmp     .try_accent
  .accent_failed:
    mov     dword [dwAccentApplyFailed], TRUE
    jmp     .apply_line
  .restore_normal:
    ; Clear our accent and restore the shell's own border color.
    mov     dword [accentPolicy], ACCENT_DISABLED
    mov     dword [accentPolicy + 4], 0
    mov     dword [accentColor], 0
    fastcall SetTaskbarAccent, rbx
    mov     dword [dwmBorderColor], DWMWA_COLOR_DEFAULT
    jmp     .set_border
  .apply_line:
    mov     edx, [dwActiveProfile]
    lea     rax, [dwProfileShowLine]
    mov     r13d, [rax + rdx*4]
    cmp     dword [windowRuleResolved], TRUE
    jne     .line_color
    cmp     dword [windowRuleShowLine], APPEARANCE_INHERIT
    je      .line_color
    mov     r13d, [windowRuleShowLine]
  .line_color:
    mov     eax, DWMWA_COLOR_NONE
    test    r13d, r13d
    jz      .store_line_color
    mov     eax, DWMWA_COLOR_DEFAULT
  .store_line_color:
    mov     [dwmBorderColor], eax
  .set_border:
    ; Some builds expose DWM_BORDER_COLOR only through the setter.
    invoke  DwmGetWindowAttribute, rbx, DWMWA_BORDER_COLOR, addr currentBorder, 4
    test    eax, eax
    js      .write_border
    mov     eax, [currentBorder]
    cmp     eax, [dwmBorderColor]
    je      .done
  .write_border:
    invoke  DwmSetWindowAttribute, rbx, DWMWA_BORDER_COLOR, addr dwmBorderColor, 4
  .done:
    ret
endp

ACCENT_CACHE_SLOTS = 16
ACCENT_RECOVER_MS = 5000
struct CACHED_ACCENT
    window dq ?
    policy dq ?
    color dd ?
    pad dd ?
    until dq ?
ends

; Use the live policy when the shell exposes it. Older shells can refuse a
; cross-process read, so throttle identical writes but still recover resets.
proc SetTaskbarAccent uses rbx rsi rdi r12 r13, hwnd
    locals
        current rq 2
        query rq 3
    endl
    mov     rbx, rcx
    cmp     qword [pfnGetWindowCompositionAttribute], 0
    je      .cached
    mov     qword [query], WCA_ACCENT_POLICY
    lea     rax, [current]
    mov     qword [query+8], rax
    mov     qword [query+16], 16
    invoke  pfnGetWindowCompositionAttribute, rbx, addr query
    test    eax, eax
    jz      .cached
    mov     rax, qword [current]
    cmp     rax, qword [accentPolicy]
    jne     .write_live
    mov     eax, dword [current+8]
    cmp     eax, [accentColor]
    je      .unchanged
  .write_live:
    invoke  pfnSetWindowCompositionAttribute, rbx, addr compositionData
    ret
  .cached:
    lea     rsi, [taskbarAccentCache]
    mov     rdi, rsi
    mov     ecx, ACCENT_CACHE_SLOTS
  .slot:
    cmp     rbx, [rsi+CACHED_ACCENT.window]
    je      .found
    mov     rax, [rdi+CACHED_ACCENT.until]
    cmp     rax, [rsi+CACHED_ACCENT.until]
    cmova   rdi, rsi
    add     rsi, sizeof.CACHED_ACCENT
    loop    .slot
    mov     rsi, rdi
    xor     r13d, r13d
    jmp     .now
  .found:
    mov     r13, [rsi+CACHED_ACCENT.until]
  .now:
    invoke  GetTickCount64
    mov     r12, rax
    cmp     rax, r13
    jae     .write_cached
    mov     rax, qword [accentPolicy]
    cmp     rax, [rsi+CACHED_ACCENT.policy]
    jne     .write_cached
    mov     eax, [accentColor]
    cmp     eax, [rsi+CACHED_ACCENT.color]
    je      .unchanged
  .write_cached:
    invoke  pfnSetWindowCompositionAttribute, rbx, addr compositionData
    test    eax, eax
    jz      .done
    cmp     dword [accentPolicy], ACCENT_DISABLED
    jne     .remember
    cmp     [rsi+CACHED_ACCENT.window], rbx
    jne     .refresh_normal
    cmp     dword [rsi+CACHED_ACCENT.policy], ACCENT_DISABLED
    je      .remember
  .refresh_normal:
    ; Ask Explorer to repaint its own Normal brush once per transition.
    invoke  PostMessageW, rbx, ASM_WM_DWMCOMPOSITIONCHANGED, 1, 0
  .remember:
    mov     [rsi+CACHED_ACCENT.window], rbx
    mov     rdx, qword [accentPolicy]
    mov     [rsi+CACHED_ACCENT.policy], rdx
    mov     edx, [accentColor]
    mov     [rsi+CACHED_ACCENT.color], edx
    ; Explorer can reset an individual bar without a notification. When
    ; readback is unavailable, repair clear bars on the next timer tick.
    mov     eax, ACCENT_RECOVER_MS
    cmp     dword [accentPolicy], ACCENT_ENABLE_TRANSPARENTGRADIENT
    jne     .expire
    mov     eax, REFRESH_INTERVAL_MS
  .expire:
    add     r12, rax
    mov     [rsi+CACHED_ACCENT.until], r12
  .unchanged:
    mov     eax, TRUE
  .done:
    ret
endp

proc ResetAccentCache uses rdi
    lea     rdi, [taskbarAccentCache]
    xor     eax, eax
    mov     ecx, ACCENT_CACHE_SLOTS*sizeof.CACHED_ACCENT/8
    rep stosq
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
; TaskbarEnumProc — EnumWindows callback. Count and apply both the primary
; and every secondary taskbar regardless of z-order or monitor topology.
;------------------------------------------------
proc TaskbarEnumProc uses rbx, hwnd, lParam
    mov     [hwnd], rcx
    mov     [lParam], rdx
    fastcall IsTaskbarWindow, [hwnd]
    test    eax, eax
    jz      .continue
    mov     rbx, [lParam]
    inc     dword [rbx]
    fastcall ApplyTransparency, [hwnd]
  .continue:
    mov     eax, TRUE
    ret
endp

; Some Windows 11 secondary taskbars are descendants rather than top-level windows.
proc TaskbarTopLevelEnumProc uses rbx, hwnd, lParam
    mov     [hwnd], rcx
    mov     [lParam], rdx
    fastcall TaskbarEnumProc, [hwnd], [lParam]
    invoke  EnumChildWindows, [hwnd], addr TaskbarEnumProc, [lParam]
    mov     eax, TRUE
    ret
endp

;------------------------------------------------
; ApplyToAllTaskbars — EAX = количество обработанных панелей
;------------------------------------------------
proc ApplyToAllTaskbars
    locals
        taskbarCount dd ?
    endl

    mov     dword [taskbarCount], 0
    mov     dword [dwAccentApplyFailed], FALSE
    cmp     dword [dwRestoreTaskbars], TRUE
    je      .apply
    call    IsAeroPeekActive
  .apply:
    mov     dword [dwAeroPeekCacheValid], TRUE
    invoke  EnumWindows, addr TaskbarTopLevelEnumProc, addr taskbarCount
    mov     dword [dwAeroPeekCacheValid], FALSE
    mov     eax, [taskbarCount]
    ret
endp

proc ResetDynamicState
    call    ResetAccentCache
    call    ApplyToAllTaskbars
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
    cmp     edx, EVENT_SYSTEM_FOREGROUND
    je      .foreground_changed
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
    call    ResetAccentCache
    fastcall ApplyTransparency, rbx
    jmp     .skip
  .foreground_changed:
    call    ApplyToAllTaskbars
  .skip:
    ret
endp

;------------------------------------------------
; RefreshTimerProc — страховочное переприменение
; (Shell может сбросить accent без пересоздания окна)
;------------------------------------------------
proc RefreshTimerProc
    call    RetryTrayIcon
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
    jz      .fail
    invoke  SetWinEventHook, EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND,\
            0, addr WinEventProc, 0, 0, WINEVENT_FLAGS
    mov     [hForegroundHook], rax
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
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
    mov     rcx, [hForegroundHook]
    test    rcx, rcx
    jz      .finished
    invoke  UnhookWinEvent, rcx
    mov     qword [hForegroundHook], 0
  .finished:
    ret
endp

;------------------------------------------------
; RunMessageLoop — нужен и для OUTOFCONTEXT-хука, и для таймера
;------------------------------------------------
proc RunMessageLoop
    locals
        msg MSG
    endl

; Match TranslucentTB's manual dynamic-state restore shortcut. A collision
; with another global hotkey is harmless; the timer and tray menu still work.
    invoke  PeekMessageW, addr msg, 0, 0, 0, ASM_PM_NOREMOVE
    mov     dword [dwDynamicHotkeyRegistered], FALSE
    invoke  RegisterHotKey, 0, ASM_HOTKEY_ID_DYNAMIC_STATE, ASM_MOD_CONTROL or ASM_MOD_ALT or ASM_MOD_SHIFT or ASM_MOD_NOREPEAT, ASM_VK_F1
    test    eax, eax
    jz      .timer
    mov     dword [dwDynamicHotkeyRegistered], TRUE

.timer:
if REFRESH_INTERVAL_MS
    invoke  SetTimer, 0, 0, REFRESH_INTERVAL_MS, addr RefreshTimerProc
end if

  .loop:
    invoke  GetMessageW, addr msg, 0, 0, 0
    test    eax, eax
    jle     .done                       ; 0 = WM_QUIT, -1 = ошибка
    cmp     dword [msg.message], ASM_WM_HOTKEY
    jne     .dispatch
    cmp     qword [msg.wParam], ASM_HOTKEY_ID_DYNAMIC_STATE
    jne     .dispatch
    call    ResetDynamicState
    jmp     .loop
  .dispatch:
    invoke  DispatchMessageW, addr msg
    jmp     .loop
  .done:
    cmp     dword [dwDynamicHotkeyRegistered], TRUE
    jne     .return
    invoke  UnregisterHotKey, 0, ASM_HOTKEY_ID_DYNAMIC_STATE
    mov     dword [dwDynamicHotkeyRegistered], FALSE
  .return:
    ret
endp
