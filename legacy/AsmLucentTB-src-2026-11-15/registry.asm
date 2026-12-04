;================================================================
; registry.asm — работа с HKCU
;
; Все функции принимают подключ относительно HKEY_CURRENT_USER.
; Возвращают LSTATUS (0 = ERROR_SUCCESS), кроме RegValueExists (TRUE/FALSE).
;================================================================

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
; RemoveTTBAutostart — удаляет Run-записи TranslucentTB
; TRUE, если хотя бы одна запись была удалена
;------------------------------------------------
proc RemoveTTBAutostart uses rbx
    xor     ebx, ebx

    fastcall RegDeleteHKCUValue, addr szRunKey, addr szTTBRunValue1
    test    eax, eax
    jnz     .second
    mov     ebx, TRUE
  .second:
    fastcall RegDeleteHKCUValue, addr szRunKey, addr szTTBRunValue2
    test    eax, eax
    jnz     .done
    mov     ebx, TRUE
  .done:
    mov     eax, ebx
    ret
endp

;------------------------------------------------
; InstallAutostart — прописывает "<путь к exe>" в Run; TRUE при успехе
;------------------------------------------------
proc InstallAutostart uses rbx
    locals
        szPath rw MAX_PATH
        szCmd  rw MAX_PATH + 2
    endl

    invoke  GetModuleFileNameW, 0, addr szPath, MAX_PATH
    test    eax, eax
    jz      .fail
    cmp     eax, MAX_PATH               ; путь усечён — не рискуем
    jae     .fail

    ; Кавычки нужны для путей с пробелами
    invoke  wsprintfW, addr szCmd, addr szFmtQuoted, addr szPath
    invoke  lstrlenW, addr szCmd
    lea     ebx, [eax*2 + 2]            ; размер в байтах с завершающим нулём

    fastcall RegWriteHKCUValue, addr szRunKey, addr szRunValueName, REG_SZ, addr szCmd, rbx
    test    eax, eax
    jnz     .fail

    mov     eax, TRUE
    ret
  .fail:
    xor     eax, eax
    ret
endp
