; The HMENU tree is shared with the system fallback. Styled popups render it
; with native ListBoxes for keyboard navigation and accessibility.
MENU_ICON_WIDTH = 16
STYLE_MENU_BACKGROUND = 002A2A2Ah
STYLE_MENU_SELECTED = 003D3D3Dh
STYLE_MENU_DIVIDER = 00393939h
STYLE_SPI_GETHIGHCONTRAST = 42h
STYLE_HCF_HIGHCONTRASTON = 1
STYLE_LOGPIXELSY = 90

proc MenuText
    mov     rax, rcx
    cmp     dword [dwMenuLanguage], MENU_LANGUAGE_RUSSIAN
    jne     .done
    lea     rdx, [tblRussianMenuTexts]
  .lookup:
    cmp     qword [rdx], 0
    je      .done
    cmp     [rdx], rcx
    je      .translate
    add     rdx, 16
    jmp     .lookup
  .translate:
    mov     rax, [rdx+8]
  .done:
    ret
endp

proc MenuPx
    mov     eax, ecx
    imul    eax, [menuDpi]
    add     eax, 48
    cdq
    mov     ecx, 96
    idiv    ecx
    ret
endp

proc BeginMenuStyle uses rbx, hwnd, hPopup
    locals
        hc rb 16
    endl
    mov     [hwnd], rcx
    mov     [hPopup], rdx
    cmp     dword [dwUseXamlContextMenu], TRUE
    jne     .done
    ; High contrast is supplied by the unmodified system menus.
    mov     qword [hc], 16
    mov     qword [hc+8], 0
    invoke  SystemParametersInfoW, STYLE_SPI_GETHIGHCONTRAST, 16, addr hc, 0
    test    eax, eax
    jz      .done
    test    dword [hc+4], STYLE_HCF_HIGHCONTRASTON
    jnz     .done
    mov     dword [menuDpi], 96
    invoke  GetDC, [hwnd]
    test    rax, rax
    jz      .resources
    mov     rbx, rax
    invoke  GetDeviceCaps, rbx, STYLE_LOGPIXELSY
    test    eax, eax
    jle     .release_dc
    mov     [menuDpi], eax
  .release_dc:
    invoke  ReleaseDC, [hwnd], rbx
  .resources:
    invoke  CreateSolidBrush, STYLE_MENU_BACKGROUND
    mov     [menuBrush], rax
    invoke  CreateSolidBrush, STYLE_MENU_SELECTED
    mov     [menuSelectionBrush], rax
    invoke  CreateSolidBrush, STYLE_MENU_DIVIDER
    mov     [menuDividerBrush], rax
    fastcall MenuPx, 14
    neg     eax
    movsxd  rax, eax
    invoke  CreateFontW, rax, 0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 5, 0, addr szMenuFont
    mov     [menuFont], rax
    fastcall MenuPx, MENU_ICON_WIDTH
    neg     eax
    movsxd  rax, eax
    invoke  CreateFontW, rax, 0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 5, 0, addr szMenuIconFont
    mov     [menuIconFont], rax
    cmp     qword [menuBrush], 0
    je      .done
    cmp     qword [menuSelectionBrush], 0
    je      .done
    cmp     qword [menuDividerBrush], 0
    je      .done
    cmp     qword [menuFont], 0
    je      .done
    cmp     qword [menuIconFont], 0
    je      .done
    mov     rax, [hPopup]
    mov     [menuRoot], rax
  .done:
    ret
endp

proc EndMenuStyle uses rbx rsi
    lea     rbx, [menuBrush]
    mov     esi, 5
  .next:
    mov     rcx, [rbx]
    test    rcx, rcx
    jz      .advance
    invoke  DeleteObject, rcx
    mov     qword [rbx], 0
  .advance:
    add     rbx, 8
    dec     esi
    jnz     .next
    mov     qword [menuRoot], 0
    ret
endp

proc DrawTrayMenuItem uses rbx rsi rdi r12 r13 r14 r15
    locals
        bounds RECT
        textBuffer rw 128
        pLabel dq ?
        symbol rw 2
        oldFont dq ?
        oldColor dd ?
        oldMode dd ?
    endl
    mov     rbx, rcx
    cmp     dword [rbx+DRAWITEMSTRUCT.CtlType], ODT_MENU
    jne     .skip
    mov     rdi, [rbx+DRAWITEMSTRUCT.hDC]
    mov     rsi, [rbx+DRAWITEMSTRUCT.hwndItem]
    mov     r12d, dword [rbx+DRAWITEMSTRUCT.itemData+4]
    lea     r13, [rbx+DRAWITEMSTRUCT.rcItem]
    mov     r15, [menuBrush]
    test    dword [rbx+DRAWITEMSTRUCT.itemState], ODS_SELECTED
    cmovnz  r15, [menuSelectionBrush]
    invoke  FillRect, rdi, r13, r15
    invoke  GetMenuStringW, rsi, r12d, addr textBuffer, 128, MF_BYPOSITION
    test    eax, eax
    jz      .separator
    lea     rax, [textBuffer]
    jmp     .draw
  .separator:
    mov     rax, [r13]
    mov     qword [bounds], rax
    mov     eax, [r13+8]
    mov     [bounds.right], eax
    mov     eax, [bounds.top]
    inc     eax
    mov     [bounds.bottom], eax
    invoke  FillRect, rdi, addr bounds, [menuDividerBrush]
    jmp     .done
  .draw:
    mov     [pLabel], rax
    invoke  SetBkMode, rdi, 1
    mov     [oldMode], eax
    invoke  SetTextColor, rdi, 00FFFFFFh
    mov     [oldColor], eax
    invoke  SelectObject, rdi, [menuFont]
    mov     [oldFont], rax
    mov     rax, [r13]
    mov     qword [bounds], rax
    mov     rax, [r13+8]
    mov     qword [bounds+8], rax
    fastcall MenuPx, 42
    add     [bounds.left], eax
    fastcall MenuPx, 34
    sub     [bounds.right], eax
    invoke  DrawTextW, rdi, [pLabel], -1, addr bounds, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS

    xor     r14d, r14d
    test    dword [rbx+DRAWITEMSTRUCT.itemState], ODS_CHECKED
    jz      .root_icon
    mov     r14d, 0E73Eh ; check mark
    jmp     .icon
  .root_icon:
    cmp     rsi, [menuRoot]
    jne     .arrow
    cmp     r12d, trayRootIconCount
    jae     .arrow
    lea     rax, [trayRootIcons]
    movzx   r14d, word [rax+r12*2]
  .icon:
    test    r14d, r14d
    jz      .arrow
    mov     [symbol], r14w
    mov     word [symbol+2], 0
    invoke  SelectObject, rdi, [menuIconFont]
    fastcall MenuPx, 14
    add     eax, [r13]
    mov     [bounds.left], eax
    invoke  DrawTextW, rdi, addr symbol, 1, addr bounds, DT_SINGLELINE or DT_VCENTER
  .arrow:
    mov     eax, [r13+RECT.right]
    mov     [bounds.right], eax
    invoke  GetSubMenu, rsi, r12d
    test    rax, rax
    jz      .restore
    mov     word [symbol], 0E76Ch
    invoke  SelectObject, rdi, [menuIconFont]
    fastcall MenuPx, 15
    sub     dword [bounds.right], eax
    fastcall MenuPx, 24
    mov     edx, [bounds.right]
    sub     edx, eax
    mov     [bounds.left], edx
    invoke  DrawTextW, rdi, addr symbol, 1, addr bounds, DT_RIGHT or DT_SINGLELINE or DT_VCENTER
  .restore:
    invoke  SelectObject, rdi, [oldFont]
    invoke  SetTextColor, rdi, [oldColor]
    invoke  SetBkMode, rdi, [oldMode]
  .done:
    mov     eax, TRUE
    ret
  .skip:
    xor     eax, eax
    ret
endp

; Four levels cover Advanced -> Transparency -> Profile -> Percentage.
STYLE_MENU_MAX_DEPTH = 4
STYLE_LBS = 0161h
STYLE_LB_GETCURSEL = 0188h
STYLE_LB_SETCURSEL = 0186h
STYLE_LB_SETITEMHEIGHT = 01A0h
STYLE_LB_ADDSTRING = 0180h
STYLE_LB_GETITEMRECT = 0198h
STYLE_LB_ITEMFROMPOINT = 01A9h
STYLE_GWLP_WNDPROC = -4
STYLE_GWLP_USERDATA = -21
STYLE_SPI_GETMENUSHOWDELAY = 006Ah
STYLE_TIMER_HOVER = 1
WM_STYLED_MENU_SELECT = 8004h
WM_STYLED_MENU_FOCUS = 8005h
WM_STYLED_MENU_BACK = 8006h

struct STYLED_POPUP
    window dq ?
    listbox dq ?
    source dq ?
    listProc dq ?
    pendingRow dd ?
    openedRow dd ?
    side dd ?,?
ends

proc ShowStyledRoot uses rbx rdi, owner, flags
    locals
        wc WNDCLASSEX
    endl
    mov     [menuTrayOwner], rcx
    mov     [flags], rdx
    lea     rdi, [wc]
    xor     eax, eax
    mov     ecx, sizeof.WNDCLASSEX/8
    rep stosq
    mov     dword [wc.cbSize], sizeof.WNDCLASSEX
    lea     rax, [StyledPopupProc]
    mov     [wc.lpfnWndProc], rax
    invoke  GetModuleHandleW, 0
    mov     [wc.hInstance], rax
    lea     rax, [szStyledMenuClass]
    mov     [wc.lpszClassName], rax
    invoke  LoadCursorW, 0, IDC_ARROW
    mov     [wc.hCursor], rax
    invoke  RegisterClassExW, addr wc
    test    eax, eax
    jnz     .create
    invoke  GetLastError
    cmp     eax, ERROR_CLASS_ALREADY_EXISTS
    jne     .fail
  .create:
    mov     dword [menuHoverDelay], 200
    invoke  SystemParametersInfoW, STYLE_SPI_GETMENUSHOWDELAY, 0, addr menuHoverDelay, 0
    ; A short delay lets the cursor cross other rows on the way to a submenu.
    mov     eax, 150
    cmp     [menuHoverDelay], eax
    cmovb   eax, [menuHoverDelay]
    add     eax, 100
    mov     [menuHoverDelay], eax
    lea     rbx, [styledPopups]
    mov     rax, [menuRoot]
    mov     [rbx+STYLED_POPUP.source], rax
    fastcall CreateStyledPopup, rbx, [trayMenuCursor.x], [trayMenuCursor.y], [flags]
    test    eax, eax
    jz      .fail
    invoke  ShowWindow, [rbx+STYLED_POPUP.window], SW_SHOWNA
    invoke  SetForegroundWindow, [rbx+STYLED_POPUP.window]
    invoke  SetFocus, [rbx+STYLED_POPUP.listbox]
    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp

proc StyledPopupWidth
    invoke  GetMenuItemCount, rcx
    mov     ecx, 332
    cmp     eax, 20
    jb      .size
    mov     ecx, 192
  .size:
    fastcall MenuPx, rcx
    ret
endp

proc CreateStyledPopup uses rbx rsi rdi r12 r13 r14 r15, popup, x, y, flags
    locals
        rowText rw 128
        count dd ?
        itemHeight dd ?
        listStyle dd ?
        instance dq ?
    endl
    mov     rbx, rcx
    mov     r14d, edx
    mov     r15d, r8d
    mov     [flags], r9
    mov     dword [rbx+STYLED_POPUP.openedRow], -1
    mov     dword [rbx+STYLED_POPUP.pendingRow], -1
    invoke  GetMenuItemCount, [rbx+STYLED_POPUP.source]
    test    eax, eax
    jle     .fail
    mov     [count], eax
    fastcall StyledPopupWidth, [rbx+STYLED_POPUP.source]
    mov     r12d, eax
    lea     rax, [styledPopups]
    mov     ecx, 40
    cmp     rbx, rax
    je      .row_size
    mov     ecx, 32
    cmp     dword [count], 20
    jb      .row_size
    mov     ecx, 24
  .row_size:
    fastcall MenuPx, rcx
    mov     [itemHeight], eax
    xor     esi, esi
    xor     r13d, r13d
  .size_rows:
    invoke  GetMenuStringW, [rbx+STYLED_POPUP.source], esi, addr rowText, 128, MF_BYPOSITION
    mov     edi, [itemHeight]
    test    eax, eax
    jnz     .size_add
    fastcall MenuPx, 4
    mov     edi, eax
  .size_add:
    add     r13d, edi
    inc     esi
    cmp     esi, [count]
    jb      .size_rows
    mov     dword [listStyle], WS_CHILD or WS_VISIBLE or STYLE_LBS
    mov     eax, dword [trayMenuMonitorInfo+32]
    sub     eax, dword [trayMenuMonitorInfo+24]
    cmp     r13d, eax
    jle     .position
    mov     r13d, eax
    or      dword [listStyle], WS_VSCROLL
  .position:
    test    dword [flags], TPM_RIGHTALIGN
    jz      .left
    sub     r14d, r12d
  .left:
    test    dword [flags], TPM_BOTTOMALIGN
    jz      .clamp
    sub     r15d, r13d
  .clamp:
    mov     eax, dword [trayMenuMonitorInfo+28]
    sub     eax, r12d
    cmp     r14d, eax
    cmovg   r14d, eax
    cmp     r14d, dword [trayMenuMonitorInfo+20]
    cmovl   r14d, dword [trayMenuMonitorInfo+20]
    mov     eax, dword [trayMenuMonitorInfo+32]
    sub     eax, r13d
    cmp     r15d, eax
    cmovg   r15d, eax
    cmp     r15d, dword [trayMenuMonitorInfo+24]
    cmovl   r15d, dword [trayMenuMonitorInfo+24]
    invoke  GetModuleHandleW, 0
    mov     [instance], rax
    xor     esi, esi
    lea     rax, [styledPopups]
    cmp     rbx, rax
    je      .create
    mov     rsi, [rbx-sizeof.STYLED_POPUP+STYLED_POPUP.window]
  .create:
    invoke  CreateWindowExW, WS_EX_TOPMOST, addr szStyledMenuClass, addr szTrayTip, WS_POPUP, r14d, r15d, r12d, r13d, rsi, 0, [instance], 0
    test    rax, rax
    jz      .fail
    mov     [rbx+STYLED_POPUP.window], rax
    invoke  SetWindowLongPtrW, rax, STYLE_GWLP_USERDATA, rbx
    fastcall MenuPx, 18
    mov     esi, eax
    invoke  CreateRoundRectRgn, 0, 0, r12d, r13d, esi, esi
    test    rax, rax
    jz      .list
    mov     rsi, rax
    invoke  SetWindowRgn, [rbx+STYLED_POPUP.window], rsi, FALSE
    test    eax, eax
    jnz     .list
    invoke  DeleteObject, rsi
  .list:
    invoke  CreateWindowExW, 0, addr szListBoxClass, 0, [listStyle], 0, 0, r12d, r13d, [rbx+STYLED_POPUP.window], 0, [instance], 0
    test    rax, rax
    jz      .destroy
    mov     [rbx+STYLED_POPUP.listbox], rax
    invoke  SetWindowLongPtrW, rax, STYLE_GWLP_USERDATA, rbx
    invoke  SetWindowLongPtrW, [rbx+STYLED_POPUP.listbox], STYLE_GWLP_WNDPROC, addr StyledMenuListProc
    mov     [rbx+STYLED_POPUP.listProc], rax
    xor     esi, esi
  .rows:
    mov     word [rowText], 0
    invoke  GetMenuStringW, [rbx+STYLED_POPUP.source], esi, addr rowText, 128, MF_BYPOSITION
    mov     edi, [itemHeight]
    test    eax, eax
    jnz     .add
    fastcall MenuPx, 4
    mov     edi, eax
  .add:
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_ADDSTRING, 0, addr rowText
    test    eax, eax
    js      .destroy
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_SETITEMHEIGHT, esi, edi
    inc     esi
    cmp     esi, [count]
    jb      .rows
    mov     eax, TRUE
    ret
  .destroy:
    fastcall CloseStyledBranch, rbx
  .fail:
    xor     eax, eax
    ret
endp

proc CloseStyledBranch uses rbx
    mov     rbx, rcx
    cmp     qword [rbx+STYLED_POPUP.window], 0
    je      .done
    lea     rcx, [rbx+sizeof.STYLED_POPUP]
    fastcall CloseStyledBranch, rcx
    mov     rcx, [rbx+STYLED_POPUP.window]
    mov     qword [rbx+STYLED_POPUP.window], 0
    invoke  DestroyWindow, rcx
    mov     qword [rbx+STYLED_POPUP.listbox], 0
  .done:
    ret
endp

proc CloseStyledRoot
    cmp     qword [styledPopups+STYLED_POPUP.window], 0
    je      .done
    fastcall CloseStyledBranch, addr styledPopups
    invoke  DestroyMenu, [menuRoot]
    call    EndMenuStyle
    mov     dword [dwMenuOpen], FALSE
  .done:
    ret
endp

proc IsStyledMenuWindow uses rbx rsi
    mov     rsi, rcx
    lea     rbx, [styledPopups]
    mov     ecx, STYLE_MENU_MAX_DEPTH
  .next:
    mov     rax, [rbx+STYLED_POPUP.window]
    test    rax, rax
    jz      .no
    cmp     rsi, rax
    je      .yes
    add     rbx, sizeof.STYLED_POPUP
    loop    .next
  .no:
    xor     eax, eax
    ret
  .yes:
    mov     eax, TRUE
    ret
endp

proc StyledMenuListProc uses rbx rsi, hwnd, message, wParam, lParam
    mov     [hwnd], rcx
    mov     [message], rdx
    mov     [wParam], r8
    mov     [lParam], r9
    invoke  GetWindowLongPtrW, [hwnd], STYLE_GWLP_USERDATA
    mov     rbx, rax
    cmp     dword [message], WM_MOUSEMOVE
    je      .hover
    cmp     dword [message], WM_LBUTTONUP
    je      .click
    cmp     dword [message], WM_KEYDOWN
    jne     .default
    cmp     dword [wParam], VK_ESCAPE
    je      .close
    cmp     dword [wParam], VK_LEFT
    je      .back
    cmp     dword [wParam], VK_RETURN
    je      .selected
    cmp     dword [wParam], VK_RIGHT
    jne     .default
  .selected:
    invoke  SendMessageW, [hwnd], STYLE_LB_GETCURSEL, 0, 0
    test    eax, eax
    js      .handled
    mov     esi, eax
    cmp     dword [wParam], VK_RIGHT
    jne     .dispatch
    invoke  GetSubMenu, [rbx+STYLED_POPUP.source], esi
    test    rax, rax
    jz      .handled
    jmp     .dispatch
  .back:
    invoke  PostMessageW, [rbx+STYLED_POPUP.window], WM_STYLED_MENU_BACK, 0, 0
    jmp     .handled
  .close:
    invoke  PostMessageW, qword [styledPopups+STYLED_POPUP.window], WM_CLOSE, 0, 0
    jmp     .handled
  .click:
    invoke  SendMessageW, [hwnd], STYLE_LB_ITEMFROMPOINT, 0, [lParam]
    test    eax, 0FFFF0000h
    jnz     .default
    mov     esi, eax
    invoke  CallWindowProcW, [rbx+STYLED_POPUP.listProc], [hwnd], [message], [wParam], [lParam]
  .dispatch:
    invoke  PostMessageW, [rbx+STYLED_POPUP.window], WM_STYLED_MENU_SELECT, esi, TRUE
    jmp     .handled
  .hover:
    invoke  SendMessageW, [hwnd], STYLE_LB_ITEMFROMPOINT, 0, [lParam]
    test    eax, 0FFFF0000h
    jnz     .handled
    mov     esi, eax
    fastcall HoverStyledRow, rbx, rsi
    jmp     .handled
  .default:
    invoke  CallWindowProcW, [rbx+STYLED_POPUP.listProc], [hwnd], [message], [wParam], [lParam]
    ret
  .handled:
    xor     eax, eax
    ret
endp

proc HoverStyledRow uses rbx rsi, popup, row
    mov     rbx, rcx
    mov     esi, edx
    invoke  GetMenuItemID, [rbx+STYLED_POPUP.source], esi
    test    eax, eax
    jz      .done
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_GETCURSEL, 0, 0
    cmp     eax, esi
    je      .timer
    ; LB_SETCURSEL repaints even if the pointer never left the same row.
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_SETCURSEL, esi, 0
  .timer:
    cmp     [rbx+STYLED_POPUP.pendingRow], esi
    je      .done
    invoke  KillTimer, [rbx+STYLED_POPUP.window], STYLE_TIMER_HOVER
    mov     dword [rbx+STYLED_POPUP.pendingRow], -1
    cmp     [rbx+STYLED_POPUP.openedRow], esi
    je      .done
    invoke  GetSubMenu, [rbx+STYLED_POPUP.source], esi
    test    rax, rax
    jnz     .schedule
    cmp     dword [rbx+STYLED_POPUP.openedRow], -1
    je      .done
  .schedule:
    invoke  SetTimer, [rbx+STYLED_POPUP.window], STYLE_TIMER_HOVER, [menuHoverDelay], 0
    test    rax, rax
    jz      .done
    mov     [rbx+STYLED_POPUP.pendingRow], esi
  .done:
    ret
endp

proc StyledHoverTimer uses rbx rsi, popup
    locals
        pointer POINT
    endl
    mov     rbx, rcx
    invoke  KillTimer, [rbx+STYLED_POPUP.window], STYLE_TIMER_HOVER
    mov     esi, [rbx+STYLED_POPUP.pendingRow]
    mov     dword [rbx+STYLED_POPUP.pendingRow], -1
    cmp     esi, -1
    je      .done
    invoke  GetCursorPos, addr pointer
    test    eax, eax
    jz      .done
    invoke  WindowFromPoint, qword [pointer]
    cmp     rax, [rbx+STYLED_POPUP.listbox]
    jne     .done
    invoke  ScreenToClient, [rbx+STYLED_POPUP.listbox], addr pointer
    mov     eax, [pointer.y]
    shl     eax, 16
    mov     ax, word [pointer.x]
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_ITEMFROMPOINT, 0, rax
    cmp     eax, esi
    jne     .done
    fastcall SelectStyledRow, rbx, rsi, FALSE
  .done:
    ret
endp

proc StyledPopupProc uses rbx, hwnd, message, wParam, lParam
    mov     [hwnd], rcx
    mov     [message], rdx
    mov     [wParam], r8
    mov     [lParam], r9
    invoke  GetWindowLongPtrW, [hwnd], STYLE_GWLP_USERDATA
    mov     rbx, rax
    test    rbx, rbx
    jz      .default
    cmp     qword [rbx+STYLED_POPUP.window], 0
    je      .default
    mov     eax, dword [message]
    cmp     eax, WM_DRAWITEM
    je      .draw
    cmp     eax, WM_MEASUREITEM
    je      .measure
    cmp     eax, WM_CTLCOLORLISTBOX
    je      .background
    cmp     eax, WM_TIMER
    je      .timer
    cmp     eax, WM_CLOSE
    je      .close
    cmp     eax, WM_ACTIVATE
    je      .activate
    cmp     eax, WM_STYLED_MENU_FOCUS
    je      .focus_check
    cmp     eax, WM_STYLED_MENU_SELECT
    je      .select
    cmp     eax, WM_STYLED_MENU_BACK
    je      .back
  .default:
    invoke  DefWindowProcW, [hwnd], [message], [wParam], [lParam]
    ret
  .measure:
    mov     rax, [lParam]
    mov     dword [rax+MEASUREITEMSTRUCT.itemHeight], 32
    mov     eax, TRUE
    ret
  .draw:
    fastcall DrawStyledRow, rbx, [lParam]
    ret
  .background:
    mov     rax, [menuBrush]
    ret
  .timer:
    fastcall StyledHoverTimer, rbx
    jmp     .done
  .select:
    fastcall SelectStyledRow, rbx, [wParam], [lParam]
    jmp     .done
  .back:
    lea     rax, [styledPopups]
    cmp     rbx, rax
    je      .done
    sub     rbx, sizeof.STYLED_POPUP
    invoke  SetForegroundWindow, [rbx+STYLED_POPUP.window]
    invoke  SetFocus, [rbx+STYLED_POPUP.listbox]
    lea     rcx, [rbx+sizeof.STYLED_POPUP]
    fastcall CloseStyledBranch, rcx
    mov     dword [rbx+STYLED_POPUP.openedRow], -1
    jmp     .done
  .activate:
    cmp     word [wParam], 0
    jne     .done
    invoke  PostMessageW, qword [styledPopups+STYLED_POPUP.window], WM_STYLED_MENU_FOCUS, 0, 0
    jmp     .done
  .focus_check:
    invoke  GetForegroundWindow
    fastcall IsStyledMenuWindow, rax
    test    eax, eax
    jnz     .done
  .close:
    call    CloseStyledRoot
  .done:
    xor     eax, eax
    ret
endp

proc DrawStyledRow uses rbx rsi rdi, popup, item
    mov     rdi, rcx
    mov     rbx, rdx
    mov     esi, [rbx+DRAWITEMSTRUCT.itemID]
    cmp     esi, -1
    je      .done
    invoke  GetMenuState, [rdi+STYLED_POPUP.source], esi, MF_BYPOSITION
    test    eax, MF_CHECKED
    jz      .paint
    or      dword [rbx+DRAWITEMSTRUCT.itemState], ODS_CHECKED
  .paint:
    mov     rax, [rdi+STYLED_POPUP.source]
    mov     [rbx+DRAWITEMSTRUCT.hwndItem], rax
    mov     dword [rbx+DRAWITEMSTRUCT.CtlType], ODT_MENU
    mov     dword [rbx+DRAWITEMSTRUCT.itemData+4], esi
    fastcall DrawTrayMenuItem, rbx
  .done:
    mov     eax, TRUE
    ret
endp

proc SelectStyledRow uses rbx rsi rdi r12 r13, popup, row, activate
    locals
        rc RECT
        origin RECT
    endl
    mov     rbx, rcx
    mov     esi, edx
    mov     [activate], r8
    invoke  KillTimer, [rbx+STYLED_POPUP.window], STYLE_TIMER_HOVER
    mov     dword [rbx+STYLED_POPUP.pendingRow], -1
    invoke  GetSubMenu, [rbx+STYLED_POPUP.source], esi
    mov     r13, rax
    lea     rdi, [rbx+sizeof.STYLED_POPUP]
    lea     rax, [styledPopups+STYLE_MENU_MAX_DEPTH*sizeof.STYLED_POPUP]
    cmp     rdi, rax
    jae     .leaf
    cmp     [rbx+STYLED_POPUP.openedRow], esi
    je      .focus_child
    test    r13, r13
    jz      .dismiss_child
    fastcall CloseStyledBranch, rdi
    mov     dword [rbx+STYLED_POPUP.openedRow], -1
    invoke  SendMessageW, [rbx+STYLED_POPUP.listbox], STYLE_LB_GETITEMRECT, esi, addr rc
    test    eax, eax
    js      .done
    invoke  GetWindowRect, [rbx+STYLED_POPUP.window], addr origin
    test    eax, eax
    jz      .done
    fastcall StyledPopupWidth, r13
    mov     ecx, [origin.left]
    sub     ecx, dword [trayMenuMonitorInfo+20]
    mov     edx, dword [trayMenuMonitorInfo+28]
    sub     edx, [origin.right]
    lea     r9, [styledPopups]
    cmp     rbx, r9
    jne     .inherit_side
    ; Start toward the side with room for more than one cascade level.
    cmp     ecx, edx
    jge     .prefer_left
    jmp     .prefer_right
  .inherit_side:
    cmp     dword [rbx+STYLED_POPUP.side], TPM_RIGHTALIGN
    je      .prefer_left
  .prefer_right:
    cmp     edx, eax
    jge     .right
    cmp     ecx, edx
    jge     .left
    jmp     .right
  .prefer_left:
    cmp     ecx, eax
    jge     .left
    cmp     edx, ecx
    jle     .left
  .right:
    mov     r12d, [origin.right]
    xor     r9d, r9d
    jmp     .create
  .left:
    mov     r12d, [origin.left]
    mov     r9d, TPM_RIGHTALIGN
  .create:
    mov     [rdi+STYLED_POPUP.side], r9d
    mov     eax, [origin.top]
    add     eax, [rc.top]
    mov     [rdi+STYLED_POPUP.source], r13
    fastcall CreateStyledPopup, rdi, r12d, eax, r9
    test    eax, eax
    jz      .done
    mov     [rbx+STYLED_POPUP.openedRow], esi
    invoke  ShowWindow, [rdi+STYLED_POPUP.window], SW_SHOWNA
  .focus_child:
    cmp     qword [activate], FALSE
    je      .done
    invoke  SetForegroundWindow, [rdi+STYLED_POPUP.window]
    invoke  SetFocus, [rdi+STYLED_POPUP.listbox]
    invoke  SendMessageW, [rdi+STYLED_POPUP.listbox], STYLE_LB_GETCURSEL, 0, 0
    test    eax, eax
    jns     .done
    invoke  SendMessageW, [rdi+STYLED_POPUP.listbox], STYLE_LB_SETCURSEL, 0, 0
    jmp     .done
  .dismiss_child:
    fastcall CloseStyledBranch, rdi
    mov     dword [rbx+STYLED_POPUP.openedRow], -1
  .leaf:
    cmp     qword [activate], FALSE
    je      .done
    invoke  GetMenuItemID, [rbx+STYLED_POPUP.source], esi
    test    eax, eax
    jle     .done
    mov     esi, eax
    call    CloseStyledRoot
    invoke  PostMessageW, [menuTrayOwner], WM_COMMAND, esi, 0
  .done:
    ret
endp
