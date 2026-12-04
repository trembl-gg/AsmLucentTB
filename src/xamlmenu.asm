; Desktop XAML MenuFlyout bridge. A native HMENU remains the command source and
; fallback, while this module translates it into the Windows XAML flyout.
;================================================================

proc XamlCall0 uses rbx rsi, pObject, slot
    mov     [pObject], rcx
    mov     [slot], rdx
    mov     rbx, [pObject]
    mov     rsi, [slot]
    mov     rcx, rbx
    mov     rax, [rbx]
    sub     rsp, 32
    call    qword [rax+rsi*8]
    add     rsp, 32
    ret
endp

proc XamlCall1 uses rbx rsi, pObject, slot, argument
    mov     [pObject], rcx
    mov     [slot], rdx
    mov     [argument], r8
    mov     rbx, [pObject]
    mov     rsi, [slot]
    mov     rcx, rbx
    mov     rdx, [argument]
    mov     rax, [rbx]
    mov     rax, [rax+rsi*8]
    sub     rsp, 32
    call    rax
    add     rsp, 32
    ret
endp

proc XamlCall2 uses rbx rsi rdi, pObject, slot, argument1, argument2
    mov     [pObject], rcx
    mov     [slot], rdx
    mov     [argument1], r8
    mov     [argument2], r9
    mov     rbx, [pObject]
    mov     rsi, [slot]
    mov     rcx, rbx
    mov     rdx, [argument1]
    mov     r8, [argument2]
    mov     rax, [rbx]
    mov     rax, [rax+rsi*8]
    sub     rsp, 32
    call    rax
    add     rsp, 32
    ret
endp

proc XamlReleaseObject uses rbx, pObject
    mov     rbx, [pObject]
    test    rbx, rbx
    jz      .done
    mov     rcx, rbx
    mov     rax, [rbx]
    sub     rsp, 32
    call    qword [rax+16]
    add     rsp, 32
  .done:
    ret
endp

proc XamlQueryInterface uses rbx, pObject, pIid
    mov     [pObject], rcx
    mov     [pIid], rdx
    locals
        pResult dq ?
    endl

    mov     qword [pResult], 0
    fastcall XamlCall2, [pObject], 1, [pIid], addr pResult
    test    eax, eax
    js      .failed
    mov     rax, [pResult]
    ret
  .failed:
    xor     eax, eax
    ret
endp

proc XamlCreateString uses rbx, pText, pString
    mov     [pText], rcx
    mov     [pString], rdx
    invoke  lstrlenW, [pText]
    invoke  WindowsCreateString, [pText], eax, [pString]
    ret
endp

proc XamlActivateClass uses rbx rsi, pClassName
    mov     [pClassName], rcx
    locals
        hClassName dq ?
        pInstance dq ?
    endl

    mov     qword [hClassName], 0
    mov     qword [pInstance], 0
    fastcall XamlCreateString, [pClassName], addr hClassName
    test    eax, eax
    js      .failed
    invoke  RoActivateInstance, [hClassName], addr pInstance
    mov     ebx, eax
    invoke  WindowsDeleteString, [hClassName]
    test    ebx, ebx
    js      .failed
    mov     rax, [pInstance]
    ret
  .failed:
    xor     eax, eax
    ret
endp

proc XamlGetFactory uses rbx rsi, pClassName, pIid
    mov     [pClassName], rcx
    mov     [pIid], rdx
    locals
        hClassName dq ?
        pFactory dq ?
    endl

    mov     qword [hClassName], 0
    mov     qword [pFactory], 0
    fastcall XamlCreateString, [pClassName], addr hClassName
    test    eax, eax
    js      .failed
    invoke  RoGetActivationFactory, [hClassName], [pIid], addr pFactory
    mov     ebx, eax
    invoke  WindowsDeleteString, [hClassName]
    test    ebx, ebx
    js      .failed
    mov     rax, [pFactory]
    ret
  .failed:
    xor     eax, eax
    ret
endp

proc XamlSetText uses rbx, pObject, slot, pText
    mov     [pObject], rcx
    mov     [slot], rdx
    mov     [pText], r8
    locals
        hText dq ?
    endl

    mov     qword [hText], 0
    fastcall XamlCreateString, [pText], addr hText
    test    eax, eax
    js      .done
    fastcall XamlCall1, [pObject], [slot], [hText]
    mov     ebx, eax
    invoke  WindowsDeleteString, [hText]
    mov     eax, ebx
  .done:
    ret
endp

proc XamlCreateCommand uses rbx, commandId
    mov     [commandId], rcx
    invoke  GetProcessHeap
    mov     rbx, rax
    invoke  HeapAlloc, rbx, HEAP_ZERO_MEMORY, 24
    test    rax, rax
    jz      .done
    lea     rdx, [xamlCommandVtable]
    mov     [rax], rdx
    mov     dword [rax+8], 1
    mov     edx, dword [commandId]
    mov     dword [rax+12], edx
    mov     rdx, [hTrayWindow]
    mov     [rax+16], rdx
  .done:
    ret
endp

proc XamlCreateClosedHandler uses rbx, generation
    mov     [generation], rcx
    invoke  GetProcessHeap
    mov     rbx, rax
    invoke  HeapAlloc, rbx, HEAP_ZERO_MEMORY, 24
    test    rax, rax
    jz      .done
    lea     rdx, [xamlClosedHandlerVtable]
    mov     [rax], rdx
    mov     dword [rax+8], 1
    mov     edx, dword [generation]
    mov     dword [rax+12], edx
  .done:
    ret
endp

proc XamlHostWndProc, hwnd, message, wParam, lParam
    cmp     rdx, WM_ERASEBKGND
    jne     .default
    mov     eax, TRUE
    ret
  .default:
    invoke  DefWindowProcW, rcx, rdx, r8, r9
    ret
endp

proc RegisterXamlHostClass uses rbx
    cmp     dword [dwXamlHostClassReady], TRUE
    je      .ready
    mov     dword [xamlHostWindowClass.cbSize], sizeof.WNDCLASSEX
    lea     rax, [XamlHostWndProc]
    mov     [xamlHostWindowClass.lpfnWndProc], rax
    invoke  GetModuleHandleW, 0
    mov     [xamlHostWindowClass.hInstance], rax
    lea     rax, [szXamlHostClass]
    mov     [xamlHostWindowClass.lpszClassName], rax
    invoke  RegisterClassExW, addr xamlHostWindowClass
    test    eax, eax
    jnz     .registered
    invoke  GetLastError
    cmp     eax, ERROR_CLASS_ALREADY_EXISTS
    jne     .failed
  .registered:
    mov     dword [dwXamlHostClassReady], TRUE
  .ready:
    mov     eax, TRUE
    ret
  .failed:
    xor     eax, eax
    ret
endp

proc XamlCommandQueryInterface uses rbx rsi rdi, pThis, pIid, ppv
    mov     rbx, rcx
    mov     rsi, rdx
    mov     rdi, r8
    mov     qword [rdi], 0
    lea     rdi, [iidIUnknown]
    mov     rcx, 2
    repe    cmpsq
    je      .supported
    mov     rsi, rdx
    lea     rdi, [iidIInspectable]
    mov     rcx, 2
    repe    cmpsq
    je      .supported
    mov     rsi, rdx
    lea     rdi, [iidICommand]
    mov     rcx, 2
    repe    cmpsq
    jne     .no_interface
  .supported:
    mov     [r8], rbx
    lock    inc dword [rbx+8]
    xor     eax, eax
    ret
  .no_interface:
    mov     eax, HRESULT_E_NOINTERFACE
    ret
endp

proc XamlClosedQueryInterface uses rbx rsi rdi, pThis, pIid, ppv
    mov     rbx, rcx
    mov     rsi, rdx
    mov     rdi, r8
    mov     qword [rdi], 0
    lea     rdi, [iidIUnknown]
    mov     rcx, 2
    repe    cmpsq
    je      .supported
    mov     rsi, rdx
    lea     rdi, [iidIEventHandlerObject]
    mov     rcx, 2
    repe    cmpsq
    jne     .no_interface
  .supported:
    mov     [r8], rbx
    lock    inc dword [rbx+8]
    xor     eax, eax
    ret
  .no_interface:
    mov     eax, HRESULT_E_NOINTERFACE
    ret
endp

proc XamlCommandAddRef, pThis
    lock    inc dword [rcx+8]
    mov     eax, dword [rcx+8]
    ret
endp

proc XamlCommandRelease uses rbx, pThis
    mov     rbx, rcx
    lock    dec dword [rbx+8]
    jnz     .alive
    invoke  GetProcessHeap
    invoke  HeapFree, rax, 0, rbx
    xor     eax, eax
    ret
  .alive:
    mov     eax, dword [rbx+8]
    ret
endp

proc XamlGetIids uses rbx rsi rdi, pCount, ppIids, pIid
    mov     [pCount], rcx
    mov     [ppIids], rdx
    mov     [pIid], r8
    locals
        pArray dq ?
    endl
    cmp     qword [pCount], 0
    je      .bad_pointer
    cmp     qword [ppIids], 0
    je      .bad_pointer
    mov     dword [rcx], 0
    mov     qword [rdx], 0
    invoke  CoTaskMemAlloc, 16
    test    rax, rax
    jz      .out_of_memory
    mov     [pArray], rax
    mov     rbx, rax
    mov     rsi, [pIid]
    mov     rdi, rbx
    mov     ecx, 2
    rep     movsq
    mov     rax, [pCount]
    mov     dword [rax], 1
    mov     rax, [ppIids]
    mov     rdx, [pArray]
    mov     [rax], rdx
    xor     eax, eax
    ret
  .bad_pointer:
    mov     eax, HRESULT_E_POINTER
    ret
  .out_of_memory:
    mov     eax, HRESULT_E_OUTOFMEMORY
    ret
endp

proc XamlCommandGetIids, pThis, pCount, ppIids
    fastcall XamlGetIids, rdx, r8, addr iidICommand
    ret
endp

proc XamlCommandGetRuntimeClassName, pThis, phName
    fastcall XamlCreateString, addr szXamlCommandRuntimeName, rdx
    ret
endp

proc XamlCommandGetTrustLevel, pThis, pTrustLevel
    mov     dword [rdx], 0
    xor     eax, eax
    ret
endp

proc XamlCommandAddCanExecuteChanged, pThis, pHandler, pToken
    mov     qword [r8], 0
    xor     eax, eax
    ret
endp

proc XamlCommandRemoveCanExecuteChanged, pThis, token
    xor     eax, eax
    ret
endp

proc XamlCommandCanExecute, pThis, pParameter, pCanExecute
    mov     byte [r8], TRUE
    xor     eax, eax
    ret
endp

proc XamlCommandExecute, pThis, pParameter
    mov     r9d, [rcx+12]
    mov     r10, [rcx+16]
    invoke  PostMessageW, r10, WM_COMMAND, r9, 0
    test    eax, eax
    jz      .failed
    xor     eax, eax
    ret
  .failed:
    mov     eax, HRESULT_E_FAIL
    ret
endp

proc XamlClosedInvoke, pThis, pSender, pArguments
    mov     r8d, [rcx+12]
    invoke  PostMessageW, [hTrayWindow], WM_XAML_MENU_CLOSE, r8, 0
    xor     eax, eax
    ret
endp

proc XamlAppendItem uses rbx rsi rdi, pVector, commandId, pText
    mov     [pVector], rcx
    mov     [commandId], rdx
    mov     [pText], r8
    locals
        pObject dq ?
        pItemInterface dq ?
        pItemBaseInterface dq ?
        pCommand dq ?
    endl

    mov     qword [pObject], 0
    mov     qword [pItemInterface], 0
    mov     qword [pItemBaseInterface], 0
    mov     qword [pCommand], 0
    fastcall XamlActivateClass, addr szXamlItemClass
    test    rax, rax
    jz      .failed
    mov     [pObject], rax
    fastcall XamlQueryInterface, rax, addr iidIMenuFlyoutItem
    test    rax, rax
    jz      .failed
    mov     [pItemInterface], rax
    fastcall XamlSetText, [pItemInterface], 7, [pText]
    test    eax, eax
    js      .failed
    fastcall XamlCreateCommand, [commandId]
    test    rax, rax
    jz      .failed
    mov     [pCommand], rax
    fastcall XamlCall1, [pItemInterface], 9, [pCommand]
    test    eax, eax
    js      .failed
    fastcall XamlReleaseObject, [pCommand]
    mov     qword [pCommand], 0
    fastcall XamlQueryInterface, [pObject], addr iidIMenuFlyoutItemBase
    test    rax, rax
    jz      .failed
    mov     [pItemBaseInterface], rax
    fastcall XamlCall1, [pVector], 13, [pItemBaseInterface]
    test    eax, eax
    js      .failed
    fastcall XamlReleaseObject, [pItemBaseInterface]
    mov     qword [pItemBaseInterface], 0
    fastcall XamlReleaseObject, [pItemInterface]
    fastcall XamlReleaseObject, [pObject]
    mov     eax, TRUE
    ret
  .failed:
    fastcall XamlReleaseObject, [pCommand]
    fastcall XamlReleaseObject, [pItemBaseInterface]
    fastcall XamlReleaseObject, [pItemInterface]
    fastcall XamlReleaseObject, [pObject]
    xor     eax, eax
    ret
endp

proc XamlAppendSubmenu uses rbx rsi rdi r12, pVector, hSubmenu, pText
    mov     [pVector], rcx
    mov     [hSubmenu], rdx
    mov     [pText], r8
    locals
        pObject dq ?
        pSubItemInterface dq ?
        pSubItemBaseInterface dq ?
        pChildVector dq ?
    endl

    mov     qword [pObject], 0
    mov     qword [pSubItemInterface], 0
    mov     qword [pSubItemBaseInterface], 0
    mov     qword [pChildVector], 0
    fastcall XamlActivateClass, addr szXamlSubItemClass
    test    rax, rax
    jz      .failed
    mov     [pObject], rax
    fastcall XamlQueryInterface, rax, addr iidIMenuFlyoutSubItem
    test    rax, rax
    jz      .failed
    mov     [pSubItemInterface], rax
    fastcall XamlSetText, [pSubItemInterface], 8, [pText]
    test    eax, eax
    js      .failed
    fastcall XamlCall1, [pSubItemInterface], 6, addr pChildVector
    test    eax, eax
    js      .failed
    cmp     qword [pChildVector], 0
    je      .failed
    fastcall XamlAppendMenuItems, [hSubmenu], [pChildVector]
    test    eax, eax
    jz      .failed
    fastcall XamlReleaseObject, [pChildVector]
    mov     qword [pChildVector], 0
    fastcall XamlReleaseObject, [pSubItemInterface]
    mov     qword [pSubItemInterface], 0
    fastcall XamlQueryInterface, [pObject], addr iidIMenuFlyoutItemBase
    test    rax, rax
    jz      .failed
    mov     [pSubItemBaseInterface], rax
    fastcall XamlCall1, [pVector], 13, [pSubItemBaseInterface]
    test    eax, eax
    js      .failed
    fastcall XamlReleaseObject, [pSubItemBaseInterface]
    mov     qword [pSubItemBaseInterface], 0
    fastcall XamlReleaseObject, [pObject]
    mov     eax, TRUE
    ret
  .failed:
    fastcall XamlReleaseObject, [pChildVector]
    fastcall XamlReleaseObject, [pSubItemBaseInterface]
    fastcall XamlReleaseObject, [pSubItemInterface]
    fastcall XamlReleaseObject, [pObject]
    xor     eax, eax
    ret
endp

proc XamlAppendSeparator uses rbx, pVector
    mov     [pVector], rcx
    locals
        pObject dq ?
        pItemBaseInterface dq ?
    endl

    mov     qword [pObject], 0
    mov     qword [pItemBaseInterface], 0
    fastcall XamlActivateClass, addr szXamlSeparatorClass
    test    rax, rax
    jz      .failed
    mov     [pObject], rax
    fastcall XamlQueryInterface, [pObject], addr iidIMenuFlyoutItemBase
    test    rax, rax
    jz      .failed
    mov     [pItemBaseInterface], rax
    fastcall XamlCall1, [pVector], 13, [pItemBaseInterface]
    mov     ebx, eax
    fastcall XamlReleaseObject, [pItemBaseInterface]
    mov     qword [pItemBaseInterface], 0
    fastcall XamlReleaseObject, [pObject]
    mov     qword [pObject], 0
    mov     qword [pObject], 0
    test    ebx, ebx
    js      .failed
    mov     eax, TRUE
    ret
  .failed:
    fastcall XamlReleaseObject, [pItemBaseInterface]
    fastcall XamlReleaseObject, [pObject]
    xor     eax, eax
    ret
endp

proc XamlAppendMenuItems uses rbx rsi rdi r12 r13, hMenu, pVector
    mov     [hMenu], rcx
    mov     [pVector], rdx
    locals
        itemCommand dq ?
    endl
    mov     rbx, [hMenu]
    mov     rdi, [pVector]
    invoke  GetMenuItemCount, rbx
    test    eax, eax
    js      .failed
    mov     r12d, eax
    xor     esi, esi
  .next_item:
    cmp     esi, r12d
    jae     .success
    invoke  GetMenuState, rbx, rsi, MF_BYPOSITION
    mov     r13d, eax
    invoke  GetSubMenu, rbx, rsi
    test    rax, rax
    jz      .regular_item
    mov     [hMenu], rax
    invoke  GetMenuStringW, rbx, rsi, addr xamlMenuTextBuffer, MAX_PATH, MF_BYPOSITION
    test    eax, eax
    jz      .failed
    test    r13d, MF_CHECKED
    jz      .submenu_text_ready
    mov     word [xamlMenuDisplayTextBuffer], 2713h
    mov     word [xamlMenuDisplayTextBuffer+2], 20h
    lea     rcx, [xamlMenuDisplayTextBuffer+4]
    lea     rdx, [xamlMenuTextBuffer]
    invoke  lstrcpyW, rcx, rdx
    jmp     .append_submenu
  .submenu_text_ready:
    invoke  lstrcpyW, addr xamlMenuDisplayTextBuffer, addr xamlMenuTextBuffer
  .append_submenu:
    fastcall XamlAppendSubmenu, rdi, [hMenu], addr xamlMenuDisplayTextBuffer
    test    eax, eax
    jz      .failed
    jmp     .advance
  .regular_item:
    invoke  GetMenuItemID, rbx, rsi
    cmp     eax, 0FFFFFFFFh
    jne     .append_item
    test    r13d, MF_SEPARATOR
    jz      .advance
    fastcall XamlAppendSeparator, rdi
    test    eax, eax
    jz      .failed
    jmp     .advance
  .append_item:
    mov     dword [itemCommand], eax
    mov     dword [itemCommand+4], 0
    invoke  GetMenuStringW, rbx, rsi, addr xamlMenuTextBuffer, MAX_PATH, MF_BYPOSITION
    test    eax, eax
    jz      .failed
    test    r13d, MF_CHECKED
    jz      .item_text_ready
    mov     word [xamlMenuDisplayTextBuffer], 2713h
    mov     word [xamlMenuDisplayTextBuffer+2], 20h
    lea     rcx, [xamlMenuDisplayTextBuffer+4]
    lea     rdx, [xamlMenuTextBuffer]
    invoke  lstrcpyW, rcx, rdx
    jmp     .append_normal_item
  .item_text_ready:
    invoke  lstrcpyW, addr xamlMenuDisplayTextBuffer, addr xamlMenuTextBuffer
  .append_normal_item:
    fastcall XamlAppendItem, rdi, [itemCommand], addr xamlMenuDisplayTextBuffer
    test    eax, eax
    jz      .failed
  .advance:
    inc     esi
    jmp     .next_item
  .success:
    mov     eax, TRUE
    ret
  .failed:
    xor     eax, eax
    ret
endp

proc InitXamlMenu uses rbx rsi rdi
    cmp     dword [dwXamlInitialized], TRUE
    je      .ready
    cmp     dword [dwXamlUnavailable], TRUE
    je      .failed

    invoke  RoInitialize, RO_INIT_SINGLETHREADED
    test    eax, eax
    js      .unavailable
    mov     dword [dwXamlRoInitialized], TRUE
    fastcall XamlGetFactory, addr szXamlManagerClass, addr iidIWindowsXamlManagerStatics
    test    rax, rax
    jz      .unavailable
    mov     [pXamlManagerStatics], rax
    fastcall XamlCall1, [pXamlManagerStatics], 6, addr pXamlManager
    test    eax, eax
    js      .unavailable
    cmp     qword [pXamlManager], 0
    je      .unavailable

    call    RegisterXamlHostClass
    test    eax, eax
    jz      .unavailable
    invoke  GetModuleHandleW, 0
    mov     rbx, rax
    invoke  CreateWindowExW, WS_EX_TOOLWINDOW, addr szXamlHostClass, 0, WS_POPUP,\
            0, 0, 1, 1, 0, 0, rbx, 0
    test    rax, rax
    jz      .unavailable
    mov     [hXamlHostWindow], rax

    fastcall XamlActivateClass, addr szXamlSourceClass
    test    rax, rax
    jz      .unavailable
    fastcall XamlQueryInterface, rax, addr iidIDesktopWindowXamlSource
    mov     [pXamlSource], rax
    fastcall XamlReleaseObject, rax
    cmp     qword [pXamlSource], 0
    je      .unavailable
    fastcall XamlQueryInterface, [pXamlSource], addr iidIDesktopWindowXamlSourceNative
    mov     [pXamlSourceNative], rax
    test    rax, rax
    jz      .unavailable
    fastcall XamlCall1, [pXamlSourceNative], 3, [hXamlHostWindow]
    test    eax, eax
    js      .unavailable
    fastcall XamlCall1, [pXamlSourceNative], 4, addr hXamlIslandWindow
    test    eax, eax
    js      .unavailable
    cmp     qword [hXamlIslandWindow], 0
    je      .unavailable
    invoke  SetWindowPos, [hXamlIslandWindow], 0, 0, 0, 1, 1, SWP_NOZORDER or SWP_NOACTIVATE
    test    eax, eax
    jz      .unavailable

    fastcall XamlActivateClass, addr szXamlGridClass
    test    rax, rax
    jz      .unavailable
    fastcall XamlQueryInterface, rax, addr iidIUIElement
    mov     [pXamlAnchor], rax
    fastcall XamlReleaseObject, rax
    cmp     qword [pXamlAnchor], 0
    je      .unavailable
    fastcall XamlCall1, [pXamlSource], 7, [pXamlAnchor]
    test    eax, eax
    js      .unavailable
    mov     dword [dwXamlInitialized], TRUE
  .ready:
    mov     eax, TRUE
    ret
  .unavailable:
    call    CleanupXamlMenu
    mov     dword [dwXamlUnavailable], TRUE
  .failed:
    xor     eax, eax
    ret
endp

proc CloseLastXamlFlyout
    cmp     qword [pXamlLastFlyout], 0
    je      .hide_host
    fastcall XamlReleaseObject, [pXamlLastFlyout]
    mov     qword [pXamlLastFlyout], 0
  .hide_host:
    cmp     qword [hXamlHostWindow], 0
    je      .done
    invoke  ShowWindow, [hXamlHostWindow], SW_HIDE
  .done:
    ret
endp

proc CleanupXamlMenu
    call    CloseLastXamlFlyout
    fastcall XamlReleaseObject, [pXamlAnchor]
    mov     qword [pXamlAnchor], 0
    fastcall XamlReleaseObject, [pXamlSourceNative]
    mov     qword [pXamlSourceNative], 0
    mov     qword [hXamlIslandWindow], 0
    fastcall XamlReleaseObject, [pXamlSource]
    mov     qword [pXamlSource], 0
    fastcall XamlReleaseObject, [pXamlManager]
    mov     qword [pXamlManager], 0
    fastcall XamlReleaseObject, [pXamlManagerStatics]
    mov     qword [pXamlManagerStatics], 0
    cmp     qword [hXamlHostWindow], 0
    je      .ro_uninitialize
    invoke  DestroyWindow, [hXamlHostWindow]
    mov     qword [hXamlHostWindow], 0
  .ro_uninitialize:
    cmp     dword [dwXamlRoInitialized], TRUE
    jne     .done
    sub     rsp, 32
    call    RoUninitialize
    add     rsp, 32
    mov     dword [dwXamlRoInitialized], FALSE
  .done:
    mov     dword [dwXamlInitialized], FALSE
    ret
endp

proc ShowXamlTrayMenu uses rbx rsi rdi r12 r13 r14 r15, hMenu
    mov     [hMenu], rcx
    locals
        pFlyoutObject dq ?
        pFlyoutInterface dq ?
        pFlyoutBase dq ?
        pItems dq ?
        pClosedHandler dq ?
        eventToken dq ?
        placement dq ?
    endl

    mov     qword [pFlyoutObject], 0
    mov     qword [pFlyoutInterface], 0
    mov     qword [pFlyoutBase], 0
    mov     qword [pItems], 0
    mov     qword [pClosedHandler], 0
    mov     qword [eventToken], 0
    call    InitXamlMenu
    test    eax, eax
    jz      .failed
    call    CloseLastXamlFlyout

    fastcall XamlActivateClass, addr szXamlFlyoutClass
    test    rax, rax
    jz      .failed
    mov     [pFlyoutObject], rax
    fastcall XamlQueryInterface, rax, addr iidIMenuFlyout
    test    rax, rax
    jz      .failed
    mov     [pFlyoutInterface], rax
    fastcall XamlQueryInterface, [pFlyoutObject], addr iidIFlyoutBase
    test    rax, rax
    jz      .failed
    mov     [pFlyoutBase], rax
    fastcall XamlCall1, [pFlyoutInterface], 6, addr pItems
    test    eax, eax
    js      .failed
    cmp     qword [pItems], 0
    je      .failed
    fastcall XamlAppendMenuItems, [hMenu], [pItems]
    test    eax, eax
    jz      .failed

    inc     dword [dwXamlFlyoutGeneration]
    jnz     .new_generation
    inc     dword [dwXamlFlyoutGeneration]
  .new_generation:
    fastcall XamlCreateClosedHandler, [dwXamlFlyoutGeneration]
    test    rax, rax
    jz      .failed
    mov     [pClosedHandler], rax
    fastcall XamlCall2, [pFlyoutBase], 10, [pClosedHandler], addr eventToken
    mov     ebx, eax
    fastcall XamlReleaseObject, [pClosedHandler]
    mov     qword [pClosedHandler], 0
    test    ebx, ebx
    js      .failed

    call    GetTrayMenuMonitorWorkArea
    mov     eax, XAML_PLACEMENT_BOTTOM
    mov     edx, dword [trayMenuMonitorInfo+24]
    mov     ecx, dword [trayMenuMonitorInfo+32]
    sub     ecx, edx
    shr     ecx, 1
    add     ecx, edx
    cmp     [trayMenuCursor.y], ecx
    jb      .set_placement
    mov     eax, XAML_PLACEMENT_TOP
  .set_placement:
    mov     [placement], rax
    fastcall XamlCall1, [pFlyoutBase], 7, [placement]
    test    eax, eax
    js      .failed

    invoke  SetWindowPos, [hXamlHostWindow], HWND_TOPMOST, [trayMenuCursor.x],\
            [trayMenuCursor.y], 0, 0, SWP_NOSIZE or SWP_NOACTIVATE
    test    eax, eax
    jz      .failed
    invoke  ShowWindow, [hXamlHostWindow], SW_SHOWNA
    fastcall XamlCall1, [pFlyoutBase], 14, [pXamlAnchor]
    test    eax, eax
    js      .failed

    mov     rax, [pFlyoutObject]
    mov     [pXamlLastFlyout], rax
    mov     qword [pFlyoutObject], 0
    fastcall XamlReleaseObject, [pItems]
    fastcall XamlReleaseObject, [pFlyoutBase]
    fastcall XamlReleaseObject, [pFlyoutInterface]
    mov     eax, TRUE
    ret
  .failed:
    invoke  ShowWindow, [hXamlHostWindow], SW_HIDE
    fastcall XamlReleaseObject, [pClosedHandler]
    fastcall XamlReleaseObject, [pItems]
    fastcall XamlReleaseObject, [pFlyoutBase]
    fastcall XamlReleaseObject, [pFlyoutInterface]
    fastcall XamlReleaseObject, [pFlyoutObject]
    xor     eax, eax
    ret
endp

