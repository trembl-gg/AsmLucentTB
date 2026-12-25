;================================================================
; registry.asm — работа с HKCU
;
; Все функции принимают подключ относительно HKEY_CURRENT_USER.
; Возвращают LSTATUS (0 = ERROR_SUCCESS), кроме RegValueExists (TRUE/FALSE).
;================================================================

; On Windows 10 the blur accent can succeed but draw an opaque surface
; when system transparency is off. Leave the user's Windows setting alone.
proc ReadSystemTransparency
    locals
        value dd ?
        bytes dd ?
    endl
    mov     dword [bytes], 4
    invoke  RegGetValueW, HKEY_CURRENT_USER, addr szPersonalizeKey, addr szEnableTransparency,\
            10h, 0, addr value, addr bytes   ; RRF_RT_REG_DWORD
    test    eax, eax
    jnz     .default
    mov     eax, [value]
    jmp     .store
  .default:
    mov     eax, TRUE
  .store:
    mov     [dwSystemTransparency], eax
    ret
endp

;------------------------------------------------
; RegValueExists(pSubKey, pName) — TRUE, если значение существует
;------------------------------------------------
proc RegValueExists uses rbx, pSubKey, pName
    locals
        hKey dq ?
    endl

    mov     [pSubKey], rcx
    mov     [pName], rdx

    invoke  RegOpenKeyExW, HKEY_CURRENT_USER, [pSubKey], 0, KEY_QUERY_VALUE, addr hKey
    test    eax, eax
    jnz     .no

    ; Нужно только знать, есть ли значение — буфер не требуется
    invoke  RegQueryValueExW, [hKey], [pName], 0, 0, 0, 0
    mov     ebx, eax
    invoke  RegCloseKey, [hKey]

    xor     eax, eax
    test    ebx, ebx
    setz    al
    ret
  .no:
    xor     eax, eax
    ret
endp

;------------------------------------------------
; RegDeleteHKCUValue(pSubKey, pName)
;------------------------------------------------
proc RegDeleteHKCUValue uses rbx, pSubKey, pName
    locals
        hKey dq ?
    endl

    mov     [pSubKey], rcx
    mov     [pName], rdx

    invoke  RegOpenKeyExW, HKEY_CURRENT_USER, [pSubKey], 0, KEY_SET_VALUE, addr hKey
    test    eax, eax
    jnz     .out

    invoke  RegDeleteValueW, [hKey], [pName]
    mov     ebx, eax
    invoke  RegCloseKey, [hKey]
    mov     eax, ebx
  .out:
    ret
endp

;------------------------------------------------
; RegWriteHKCUValue(pSubKey, pName, dwType, pData, cbData)
; Создаёт ключ, если его нет.
;------------------------------------------------
proc RegWriteHKCUValue uses rbx, pSubKey, pName, dwType, pData, cbData
    locals
        hKey dq ?
    endl

    mov     [pSubKey], rcx
    mov     [pName], rdx
    mov     [dwType], r8
    mov     [pData], r9

    invoke  RegCreateKeyExW, HKEY_CURRENT_USER, [pSubKey], 0, 0, REG_OPTION_NON_VOLATILE,\
            KEY_SET_VALUE, 0, addr hKey, 0
    test    eax, eax
    jnz     .out

    invoke  RegSetValueExW, [hKey], [pName], 0, [dwType], [pData], [cbData]
    mov     ebx, eax
    invoke  RegCloseKey, [hKey]
    mov     eax, ebx
  .out:
    ret
endp

;------------------------------------------------
; Startup script fallback — Run key may be read-only on managed systems.
;------------------------------------------------
proc GetStartupScriptPath uses rsi rdi
    invoke  SHGetFolderPathW, 0, CSIDL_STARTUP, 0, SHGFP_TYPE_CURRENT, addr startupScriptPath
    test    eax, eax
    jnz     .fail
    invoke  lstrlenW, addr startupScriptPath
    lea     rdi, [startupScriptPath]
    lea     rdi, [rdi + rax*2]
    lea     rsi, [szAutostartScriptName]
  .append:
    lodsw
    stosw
    test    ax, ax
    jnz     .append
    mov     eax, TRUE
    ret
  .fail:
    mov     [dwAutostartError], eax
    xor     eax, eax
    ret
endp

proc WriteAutostartText uses r12, hFile, pText
    mov     [hFile], rcx
    mov     [pText], rdx
    invoke  lstrlenW, [pText]
    shl     eax, 1
    mov     r12d, eax
    invoke  WriteFile, [hFile], [pText], r12d, addr autostartBytesWritten, 0
    test    eax, eax
    jz      .api_error
    cmp     [autostartBytesWritten], r12d
    jne     .short_write
    mov     eax, TRUE
    ret
  .api_error:
    xor     eax, eax
    ret
  .short_write:
    mov     dword [dwAutostartError], ERROR_WRITE_FAULT
    xor     eax, eax
    ret
endp

proc RemoveStartupScript
    call    GetStartupScriptPath
    test    eax, eax
    jz      .fail
    invoke  DeleteFileW, addr startupScriptPath
    test    eax, eax
    jnz     .success
    invoke  GetLastError
    cmp     eax, ERROR_FILE_NOT_FOUND
    jne     .save_error
  .success:
    mov     eax, TRUE
    ret
  .save_error:
    mov     [dwAutostartError], eax
  .fail:
    xor     eax, eax
    ret
endp

proc WriteStartupScript uses rbx
    call    GetStartupScriptPath
    test    eax, eax
    jz      .fail
    invoke  CreateFileW, addr startupScriptPath, GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp     rax, -1
    je      .file_error
    mov     rbx, rax
    invoke  WriteFile, rbx, addr szAutostartScriptBom, 2, addr autostartBytesWritten, 0
    test    eax, eax
    jz      .write_error
    cmp     dword [autostartBytesWritten], 2
    jne     .write_error
    fastcall WriteAutostartText, rbx, addr szAutostartScriptHeader
    test    eax, eax
    jz      .write_error
    fastcall WriteAutostartText, rbx, addr szAutostartScriptPrefix
    test    eax, eax
    jz      .write_error
    fastcall WriteAutostartText, rbx, addr autostartPath
    test    eax, eax
    jz      .write_error
    fastcall WriteAutostartText, rbx, addr szAutostartScriptSuffix
    test    eax, eax
    jz      .write_error
    invoke  CloseHandle, rbx
    mov     eax, TRUE
    ret
  .write_error:
    cmp     dword [dwAutostartError], 0
    jne     .close_write_error
    invoke  GetLastError
    test    eax, eax
    jnz     .save_write_error
    mov     eax, ERROR_WRITE_FAULT
  .save_write_error:
    mov     [dwAutostartError], eax
  .close_write_error:
    invoke  CloseHandle, rbx
    invoke  DeleteFileW, addr startupScriptPath
    xor     eax, eax
    ret
  .file_error:
    invoke  GetLastError
    mov     [dwAutostartError], eax
  .fail:
    xor     eax, eax
    ret
endp

; Remove both supported per-user startup entries; absence is a success.
proc RemoveAutostart uses rbx
    mov     dword [dwAutostartError], 0
    call    RemoveStartupScript
    mov     ebx, eax
    fastcall RegDeleteHKCUValue, addr szRunKey, addr szRunValueName
    test    eax, eax
    jz      .check_script
    cmp     eax, ERROR_FILE_NOT_FOUND
    je      .check_script
    mov     [dwAutostartError], eax
    xor     ebx, ebx
  .check_script:
    test    ebx, ebx
    jz      .failed
    mov     eax, TRUE
    ret
  .failed:
    xor     eax, eax
    ret
endp

; InstallAutostart — writes the Run value or falls back to the user's Startup folder.
proc InstallAutostart uses rbx
    mov     dword [dwAutostartError], 0
    invoke  GetModuleFileNameW, 0, addr autostartPath, 32768
    test    eax, eax
    jz      .path_error
    cmp     eax, 32768                  ; путь усечён — не рискуем
    jae     .path_too_long

    ; Кавычки нужны для путей с пробелами
    invoke  wsprintfW, addr autostartCommand, addr szFmtQuoted, addr autostartPath
    invoke  lstrlenW, addr autostartCommand
    lea     ebx, [eax*2 + 2]            ; размер в байтах с завершающим нулём

    fastcall RegWriteHKCUValue, addr szRunKey, addr szRunValueName, REG_SZ, addr autostartCommand, rbx
    test    eax, eax
    jz      .registry_success
    mov     [dwAutostartError], eax
    call    WriteStartupScript
    test    eax, eax
    jz      .fail
    mov     dword [dwAutostartError], 0
    mov     eax, TRUE
    ret
  .registry_success:
    call    RemoveStartupScript
    mov     dword [dwAutostartError], 0
    mov     eax, TRUE
    ret
  .path_error:
    invoke  GetLastError
    mov     [dwAutostartError], eax
    jmp     .fail
  .path_too_long:
    mov     dword [dwAutostartError], 206 ; ERROR_FILENAME_EXCED_RANGE
    jmp     .fail
  .fail:
    xor     eax, eax
    ret
endp

proc ShowAutostartError
    mov     eax, [dwAutostartError]
    test    eax, eax
    jnz     .format
    mov     eax, 31                       ; ERROR_GEN_FAILURE fallback
  .format:
    invoke  wsprintfW, addr autostartErrorText, addr szFmtAutostartError, eax
    invoke  MessageBoxW, 0, addr autostartErrorText, addr szMsgTitle, MB_FATAL
    ret
endp
