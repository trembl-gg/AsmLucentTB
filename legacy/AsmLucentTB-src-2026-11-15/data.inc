;================================================================
; data.inc — строки (.rdata) и изменяемые данные (.data / .bss)
;================================================================

;================================================================
; .rdata — только для чтения
;================================================================
section '.rdata' data readable

;------------------------------------------------
; Wide-строки (du) — первыми, чтобы не ломать выравнивание
;------------------------------------------------
szUser32            du 'user32.dll',0
szMutexName         du 'Local\AsmLucentTB',0

szTaskbarClass      du 'Shell_TrayWnd',0
szSecondaryClass    du 'Shell_SecondaryTrayWnd',0

szRunKey            du 'Software\Microsoft\Windows\CurrentVersion\Run',0
szAppKey            du 'Software\AsmLucentTB',0
szRunValueName      du 'AsmLucentTB',0
szNoPromptValue     du 'NoPrompt',0
szLegacyNoPrompt    du 'AsmLucentTB.NoPrompt',0       ; старая версия писала это в Run

szTTBRunValue1      du 'TranslucentTB',0
szTTBRunValue2      du 'TranslucentTB.exe',0
szTTBProcess        du 'TranslucentTB.exe',0

szCfgFileName       du 'AsmLucentTB.cfg',0

szArgOneshot        du '--oneshot',0
szArgEvent          du '--event',0

szFmtQuoted         du '"%s"',0

szMsgTitle          du 'AsmLucentTB',0
szMsgAsk            du 'TranslucentTB was not detected.',13,10,\
                       'Add AsmLucentTB to Windows startup?',0
szMsgReplaced       du 'TranslucentTB was detected and stopped.',13,10,\
                       'Its Run entries were removed.',13,10,\
                       'AsmLucentTB autostart installed.',0
szMsgInitFailed     du 'Failed to initialize AsmLucentTB.',13,10,\
                       'SetWindowCompositionAttribute is not available.',0
szMsgHookFailed     du 'Failed to initialize AsmLucentTB.',13,10,\
                       'Could not install the window event hook.',0
szMsgAutostartError du 'Failed to install AsmLucentTB autostart.',13,10,\
                       'Check registry permissions.',0

; WinHTTP работает только с wide-строками
szUserAgent         du 'AsmLucentTB/',CURRENT_VERSION,0
szApiHost           du 'api.github.com',0
szApiPath           du '/repos/trembl-gg/AsmLucentTB/releases/latest',0
szGet               du 'GET',0

szUpdateTitle       du 'AsmLucentTB - Update',0
szFmtUpdate         du 'A new version is available!',13,10,13,10,\
                       'Current:  %s',13,10,\
                       'Latest:   %S',13,10,13,10,\
                       'Open the releases page?',0
szCurrentVersionW   du CURRENT_VERSION,0
szOpen              du 'open',0
szReleasesUrl       du 'https://github.com/trembl-gg/AsmLucentTB/releases/latest',0

;------------------------------------------------
; ANSI-строки (db)
;------------------------------------------------
szSetWindowCompAttr db 'SetWindowCompositionAttribute',0
szCurrentVersion    db CURRENT_VERSION,0

szKeyTransparency   db 'transparency',0
szKeyAutostart      db 'autostart',0
szValYes            db '1',0
szValNo             db '0',0
szValAsk            db 'ask',0
szAliasYes1         db 'yes',0
szAliasYes2         db 'true',0
szAliasYes3         db 'on',0
szAliasNo1          db 'no',0
szAliasNo2          db 'false',0
szAliasNo3          db 'off',0

; Таблицы допустимых значений autostart (0 — конец таблицы)
align 8
tblYes              dq szValYes, szAliasYes1, szAliasYes2, szAliasYes3, 0
tblNo               dq szValNo,  szAliasNo1,  szAliasNo2,  szAliasNo3,  0

szFmtConfig         db '; AsmLucentTB configuration',13,10,\
                       ';',13,10,\
                       '; transparency - 0..100 (percent)',13,10,\
                       ';     100 = fully transparent taskbar, 0 = opaque black',13,10,\
                       '; autostart    - 1 = start with Windows, 0 = do not start,',13,10,\
                       ';                ask = ask on the next launch',13,10,\
                       ';',13,10,\
                       '; Changes are applied after restarting AsmLucentTB.',13,10,\
                       13,10,\
                       'transparency=%d',13,10,\
                       'autostart=%s',13,10,0
szTagNameKey        db '"tag_name"',0
TAG_NAME_KEY_LEN    = $ - szTagNameKey - 1

;================================================================
; .data — изменяемые данные с начальными значениями
;================================================================
section '.data' data readable writeable

align 8

; ACCENT_POLICY: State, Flags, GradientColor (ARGB), AnimationId
accentPolicy:
    dd ACCENT_ENABLE_TRANSPARENTGRADIENT
    dd 2
accentColor:
    dd 00000000h                ; заполняется из конфига (UpdateAccentColor)
    dd 0

; WINDOWCOMPOSITIONATTRIBDATA: Attrib, (pad), pvData, cbData
compositionData:
    dd WCA_ACCENT_POLICY
    dd 0
    dq accentPolicy
    dq 16

dwRunMode           dd MODE_EVENT
dwTransparency      dd DEFAULT_TRANSPARENCY
dwAutostart         dd AUTOSTART_ASK

;================================================================
; .bss — нулевые данные (в файле места не занимают)
;================================================================
section '.bss' data readable writeable

align 8

pfnSetWindowCompositionAttribute    dq ?
hWinEventHook                       dq ?

cfgBuffer           rb CFG_BUFFER_SIZE
updateBuffer        rb UPDATE_BUFFER_SIZE
latestVersion       rb VERSION_BUFFER_SIZE
