; Owner-draw the existing HMENU so Windows still handles mouse, keyboard,
; submenu placement and accessibility. GDI resources only exist while open.
MENU_ICON_WIDTH = 16
STYLE_MENU_BACKGROUND = 002A2A2Ah
STYLE_MENU_SELECTED = 003D3D3Dh
STYLE_MENU_DIVIDER = 00393939h
STYLE_SPI_GETHIGHCONTRAST = 42h
STYLE_HCF_HIGHCONTRASTON = 1
STYLE_LOGPIXELSY = 90
STYLE_MIM_BACKGROUND = 2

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

proc StyleMenuTree uses rbx rsi rdi, hPopup
    locals
        mi MENUITEMINFO
        info rb 40
    endl
    mov     rbx, rcx
    lea     rdi, [info]
    xor     eax, eax
    mov     ecx, 5
    rep stosq
    mov     dword [info], 40
    mov     dword [info+4], STYLE_MIM_BACKGROUND
    mov     rax, [menuBrush]
    mov     qword [info+16], rax
    invoke  SetMenuInfo, rbx, addr info
    xor     esi, esi
  .next:
    invoke  GetSubMenu, rbx, esi
    test    rax, rax
    jz      .item
    fastcall StyleMenuTree, rax
  .item:
    invoke  GetMenuState, rbx, esi, MF_BYPOSITION
    cmp     eax, -1
    je      .done
    lea     rdi, [mi]
    xor     eax, eax
    mov     ecx, sizeof.MENUITEMINFO/8
    rep stosq
    mov     dword [mi.cbSize], sizeof.MENUITEMINFO
    mov     dword [mi.fMask], MIIM_FTYPE or MIIM_DATA
    mov     dword [mi.fType], MFT_OWNERDRAW
    mov     qword [mi.dwItemData], 0
    invoke  GetMenuItemInfoW, rbx, esi, TRUE, addr mi
    test    eax, eax
    jz      .advance
    test    dword [mi.fType], MFT_OWNERDRAW
    jnz     .advance
    or      dword [mi.fType], MFT_OWNERDRAW
    mov     rdx, [mi.dwItemData]
    test    rdx, rdx
    jz      .pack
    lea     rax, [szMenuFont]
    sub     rdx, rax
  .pack:
    mov     eax, esi
    shl     rax, 32
    or      rax, rdx
    mov     [mi.dwItemData], rax
    invoke  SetMenuItemInfoW, rbx, esi, TRUE, addr mi
  .advance:
    inc     esi
    jmp     .next
  .done:
    ret
endp

proc MeasureTrayMenuItem uses rbx
    mov     rbx, rcx
    cmp     dword [rbx+MEASUREITEMSTRUCT.CtlType], ODT_MENU
    jne     .skip
    fastcall MenuPx, 297
    mov     [rbx+MEASUREITEMSTRUCT.itemWidth], eax
    mov     ecx, 32
    mov     eax, [rbx+MEASUREITEMSTRUCT.itemID]
    cmp     eax, 300
    jb      .normal_row
    cmp     eax, 1200
    jae     .normal_row
    mov     ecx, 24
    jmp     .height
  .normal_row:
    mov     ecx, 40
    cmp     eax, 0
    jne     .height
    mov     ecx, 3
  .height:
    fastcall MenuPx, rcx
    mov     [rbx+MEASUREITEMSTRUCT.itemHeight], eax
    mov     eax, TRUE
    ret
  .skip:
    xor     eax, eax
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
    cmp     rsi, [menuRoot]
    jne     .read_submenu
    invoke  GetMenuStringW, rsi, r12d, addr textBuffer, 128, MF_BYPOSITION
    test    eax, eax
    jz      .separator
    lea     rax, [textBuffer]
    jmp     .draw
  .read_submenu:
    mov     eax, dword [rbx+DRAWITEMSTRUCT.itemData]
    test    eax, eax
    jz      .separator
    lea     rdx, [szMenuFont]
    add     rax, rdx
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

; The root is a real ListBox, so the compact custom frame keeps native
; accessibility, selection, and keyboard navigation. Cascades stay native.
STYLE_LBS = 0161h ; notify | ownerdraw variable | strings | no integral height
STYLE_LB_GETCURSEL = 0188h
STYLE_LB_SETCURSEL = 0186h
STYLE_LB_SETITEMHEIGHT = 01A0h
STYLE_LB_ADDSTRING = 0180h
STYLE_LB_GETITEMRECT = 0198h
STYLE_LB_ITEMFROMPOINT = 01A9h
STYLE_GWLP_WNDPROC = -4
WM_STYLED_MENU_SELECT = 8004h

proc ShowStyledRoot uses rbx rsi rdi r12 r13 r14 r15, owner, flags
    locals
        wc WNDCLASSEX
        rowText rw 128
    endl
    mov     [owner], rcx
    mov     [flags], rdx
    mov     [menuTrayOwner], rcx
    lea     rdi, [wc]
    xor     eax, eax
    mov     ecx, sizeof.WNDCLASSEX/8
    rep stosq
    mov     dword [wc.cbSize], sizeof.WNDCLASSEX
    lea     rax, [StyledRootWndProc]
    mov     [wc.lpfnWndProc], rax
    invoke  GetModuleHandleW, 0
    mov     [wc.hInstance], rax
    mov     rbx, rax
    lea     rax, [szStyledMenuClass]
    mov     [wc.lpszClassName], rax
    invoke  LoadCursorW, 0, IDC_ARROW
    mov     [wc.hCursor], rax
    invoke  RegisterClassExW, addr wc
    test    eax, eax
    jnz     .sized
    invoke  GetLastError
    cmp     eax, ERROR_CLASS_ALREADY_EXISTS
    jne     .fail
  .sized:
    fastcall MenuPx, 332
    mov     r12d, eax
    fastcall MenuPx, 408
    mov     r13d, eax
    mov     r14d, [trayMenuCursor.x]
    mov     r15d, [trayMenuCursor.y]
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
    invoke  CreateWindowExW, WS_EX_TOPMOST, addr szStyledMenuClass, addr szTrayTip, WS_POPUP, r14d, r15d, r12d, r13d, 0, 0, rbx, 0
    test    rax, rax
    jz      .fail
    mov     [menuHostWnd], rax
    invoke  CreateRoundRectRgn, 0, 0, r12d, r13d, 18, 18
    test    rax, rax
    jz      .list
    mov     rsi, rax
    invoke  SetWindowRgn, [menuHostWnd], rsi, FALSE
    test    eax, eax
    jnz     .list
    invoke  DeleteObject, rsi
  .list:
    invoke  CreateWindowExW, 0, addr szListBoxClass, 0, WS_CHILD or WS_VISIBLE or STYLE_LBS, 0, 0, r12d, r13d, [menuHostWnd], 0, rbx, 0
    test    rax, rax
    jz      .destroy
    mov     [menuListWnd], rax
    invoke  SetWindowLongPtrW, rax, STYLE_GWLP_WNDPROC, addr StyledMenuListProc
    mov     [menuListOriginalProc], rax
    xor     esi, esi
  .rows:
    mov     word [rowText], 0
    invoke  GetMenuStringW, [menuRoot], esi, addr rowText, 128, MF_BYPOSITION
    mov     edi, 40
    test    eax, eax
    jnz     .add
    mov     edi, 4
  .add:
    invoke  SendMessageW, [menuListWnd], STYLE_LB_ADDSTRING, 0, addr rowText
    fastcall MenuPx, rdi
    invoke  SendMessageW, [menuListWnd], STYLE_LB_SETITEMHEIGHT, esi, rax
    inc     esi
    cmp     esi, trayRootIconCount
    jb      .rows
    invoke  ShowWindow, [menuHostWnd], 5
    invoke  SetForegroundWindow, [menuHostWnd]
    invoke  SetFocus, [menuListWnd]
    mov     eax, TRUE
    ret
  .destroy:
    invoke  DestroyWindow, [menuHostWnd]
    mov     qword [menuHostWnd], 0
  .fail:
    xor     eax, eax
    ret
endp

proc CloseStyledRoot
    mov     rcx, [menuHostWnd]
    test    rcx, rcx
    jz      .done
    mov     qword [menuHostWnd], 0
    invoke  DestroyWindow, rcx
    invoke  DestroyMenu, [menuRoot]
    call    EndMenuStyle
    mov     qword [menuListWnd], 0
    mov     dword [dwMenuOpen], FALSE
  .done:
    ret
endp

proc StyledMenuListProc uses rbx, hwnd, message, wParam, lParam
    mov     [hwnd], rcx
    mov     [message], rdx
    mov     [wParam], r8
    mov     [lParam], r9
    cmp     edx, WM_KEYDOWN
    jne     .mouse
    cmp     r8d, VK_ESCAPE
    je      .close
    cmp     r8d, VK_RETURN
    je      .selected
    cmp     r8d, VK_RIGHT
    je      .selected
    jmp     .default
  .mouse:
    cmp     edx, WM_MOUSEMOVE
    je      .hover
    cmp     edx, WM_LBUTTONUP
    jne     .default
    invoke  SendMessageW, [hwnd], STYLE_LB_ITEMFROMPOINT, 0, [lParam]
    test    eax, 0FFFF0000h
    jnz     .default
    mov     ebx, eax
    invoke  CallWindowProcW, [menuListOriginalProc], [hwnd], [message], [wParam], [lParam]
    jmp     .dispatch
  .hover:
    invoke  SendMessageW, [hwnd], STYLE_LB_ITEMFROMPOINT, 0, [lParam]
    test    eax, 0FFFF0000h
    jnz     .default
    cmp     eax, 6
    je      .default
    cmp     eax, 9
    je      .default
    invoke  SendMessageW, [hwnd], STYLE_LB_SETCURSEL, rax, 0
    jmp     .default
  .selected:
    invoke  SendMessageW, [hwnd], STYLE_LB_GETCURSEL, 0, 0
    test    eax, eax
    js      .default
    mov     ebx, eax
  .dispatch:
    invoke  PostMessageW, [menuHostWnd], WM_STYLED_MENU_SELECT, rbx, 0
    xor     eax, eax
    ret
  .close:
    invoke  PostMessageW, [menuHostWnd], WM_CLOSE, 0, 0
    xor     eax, eax
    ret
  .default:
    invoke  CallWindowProcW, [menuListOriginalProc], [hwnd], [message], [wParam], [lParam]
    ret
endp

proc StyledRootWndProc, hwnd, message, wParam, lParam
    mov     [hwnd], rcx
    mov     [message], rdx
    mov     [wParam], r8
    mov     [lParam], r9
    cmp     edx, WM_DRAWITEM
    je      .draw
    cmp     edx, WM_MEASUREITEM
    je      .measure
    cmp     edx, WM_ERASEBKGND
    je      .erase
    cmp     edx, WM_CLOSE
    je      .close
    cmp     edx, WM_ACTIVATE
    je      .activate
    cmp     edx, WM_STYLED_MENU_SELECT
    je      .select
    invoke  DefWindowProcW, [hwnd], [message], [wParam], [lParam]
    ret
  .measure:
    cmp     dword [r9+MEASUREITEMSTRUCT.CtlType], ODT_MENU
    je      .measure_submenu
    mov     dword [r9+MEASUREITEMSTRUCT.itemHeight], 40
    mov     eax, TRUE
    ret
  .measure_submenu:
    fastcall MeasureTrayMenuItem, r9
    ret
  .draw:
    cmp     dword [r9+DRAWITEMSTRUCT.CtlType], ODT_MENU
    je      .draw_submenu
    fastcall DrawStyledRootRow, r9
    ret
  .draw_submenu:
    fastcall DrawTrayMenuItem, r9
    ret
  .erase:
    mov     eax, TRUE
    ret
  .select:
    fastcall SelectStyledRootRow, r8
    jmp     .done
  .activate:
    test    r8w, r8w
    jnz     .done
    cmp     dword [menuTrackingSub], TRUE
    je      .done
  .close:
    call    CloseStyledRoot
  .done:
    xor     eax, eax
    ret
endp

proc DrawStyledRootRow uses rbx rsi, item
    mov     rbx, rcx
    mov     esi, [rbx+DRAWITEMSTRUCT.itemID]
    cmp     esi, trayRootIconCount
    jae     .done
    mov     rax, [menuRoot]
    mov     [rbx+DRAWITEMSTRUCT.hwndItem], rax
    mov     dword [rbx+DRAWITEMSTRUCT.CtlType], ODT_MENU
    mov     dword [rbx+DRAWITEMSTRUCT.itemData+4], esi
    cmp     esi, 8
    jne     .paint
    cmp     dword [dwAutostart], AUTOSTART_YES
    jne     .paint
    or      dword [rbx+DRAWITEMSTRUCT.itemState], ODS_CHECKED
  .paint:
    fastcall DrawTrayMenuItem, rbx
  .done:
    mov     eax, TRUE
    ret
endp

proc SelectStyledRootRow uses rbx rsi rdi, row
    locals
        rc RECT
        origin RECT
    endl
    mov     esi, ecx
    cmp     esi, trayRootIconCount
    jae     .done
    invoke  GetSubMenu, [menuRoot], esi
    test    rax, rax
    jz      .command
    mov     rbx, rax
    invoke  SendMessageW, [menuListWnd], STYLE_LB_GETITEMRECT, esi, addr rc
    test    eax, eax
    js      .done
    invoke  GetWindowRect, [menuHostWnd], addr origin
    fastcall StyleMenuTree, rbx
    mov     esi, [origin.top]
    add     esi, [rc.top]
    mov     edi, [origin.right]
    fastcall MenuPx, 330
    add     eax, edi
    mov     edi, [origin.right]
    mov     edx, TPM_RETURNCMD or TPM_RIGHTBUTTON
    cmp     eax, dword [trayMenuMonitorInfo+28]
    jle     .track
    mov     edi, [origin.left]
    or      edx, TPM_RIGHTALIGN
  .track:
    mov     dword [menuTrackingSub], TRUE
    invoke  TrackPopupMenu, rbx, rdx, edi, esi, 0, [menuHostWnd], 0
    mov     dword [menuTrackingSub], FALSE
    test    eax, eax
    jz      .verify_focus
    jmp     .post
  .verify_focus:
    invoke  GetForegroundWindow
    cmp     rax, [menuHostWnd]
    je      .done
    call    CloseStyledRoot
    jmp     .done
  .command:
    invoke  GetMenuItemID, [menuRoot], esi
    test    eax, eax
    jle     .done
  .post:
    mov     ebx, eax
    call    CloseStyledRoot
    invoke  PostMessageW, [menuTrayOwner], WM_COMMAND, rbx, 0
  .done:
    ret
endp
