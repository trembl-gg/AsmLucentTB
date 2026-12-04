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
align 2
szUser32            du 'user32.dll',0
align 2
szMutexName         du 'Local\AsmLucentTB',0

align 2
szTaskbarClass      du 'Shell_TrayWnd',0
align 2
szSecondaryClass    du 'Shell_SecondaryTrayWnd',0
align 2
szTaskViewClass     du 'MultitaskingViewFrame',0
align 2
szTaskViewClass2    du 'XamlExplorerHostIslandWindow',0
align 2
szDesktopClass      du 'Progman',0
align 2
szDesktopClass2     du 'WorkerW',0
align 2
szPeekButtonClass   du 'TrayShowDesktopButtonWClass',0
align 2
szPeekButtonClass2  du 'TrayShowDesktopButton',0

align 2
szRunKey            du 'Software\Microsoft\Windows\CurrentVersion\Run',0
align 2
szAppKey            du 'Software\AsmLucentTB',0
align 2
szRunValueName      du 'AsmLucentTB',0
align 2
szNoPromptValue     du 'NoPrompt',0
align 2
szLegacyNoPrompt    du 'AsmLucentTB.NoPrompt',0       ; старая версия писала это в Run

align 2
szStartProcess      du 'StartMenuExperienceHost.exe',0
align 2
szSearchProcess     du 'SearchHost.exe',0
align 2
szSearchProcess2    du 'SearchApp.exe',0
align 2
szSearchProcess3    du 'SearchUI.exe',0

align 2
szCfgFileName       du 'AsmLucentTB.cfg',0
align 2
szTtbSettingsFileName du 'settings.json',0

align 2
szArgOneshot        du '--oneshot',0
align 2
szArgEvent          du '--event',0
align 2
szArgMenu           du '--menu',0

align 2
szFmtQuoted         du '"%s"',0
align 2
szAutostartScriptName   du '\AsmLucentTB.vbs',0
align 2
szAutostartScriptHeader du 'Set WshShell = CreateObject("WScript.Shell")',13,10,0
align 2
szAutostartScriptPrefix du 'WshShell.Run """',0
align 2
szAutostartScriptSuffix du '""", 0, False',13,10,0
szAutostartScriptBom    dw 0FEFFh

align 2
szMsgTitle          du 'AsmLucentTB',0
align 2
szMsgAsk            du 'Start AsmLucentTB with Windows?',0
align 2
szMsgInitFailed     du 'Failed to initialize AsmLucentTB.',13,10,\
                       'SetWindowCompositionAttribute is not available.',0
align 2
szMsgAccentFailed   du 'Windows rejected the taskbar transparency effect.',13,10,\
                       'The app is running, but the effect could not be applied.',0
align 2
szFmtAutostartError du 'Failed to install AsmLucentTB autostart (Windows error %u).',0

; WinHTTP работает только с wide-строками
align 2
szUserAgent         du 'AsmLucentTB/',CURRENT_VERSION,0
align 2
szApiHost           du 'api.github.com',0
align 2
szApiPath           du '/repos/trembl-gg/AsmLucentTB/releases/latest',0
align 2
szGet               du 'GET',0

align 2
szUpdateTitle       du 'AsmLucentTB - Update',0
align 2
szFmtUpdate         du 'A new version is available!',13,10,13,10,\
                       'Current:  %s',13,10,\
                       'Latest:   %S',13,10,13,10,\
                       'Open the releases page?',0
align 2
szCurrentVersionW   du CURRENT_VERSION,0
align 2
szOpen              du 'open',0
align 2
szReleasesUrl       du 'https://github.com/trembl-gg/AsmLucentTB/releases/latest',0
align 2
szTrayClass         du 'AsmLucentTB.TrayHost',0
align 2
szTrayTip           du 'AsmLucentTB taskbar effects',0
align 2
szTaskbarCreated    du 'TaskbarCreated',0
align 2
szStyledMenuClass   du 'AsmLucentTB.StyledMenu',0
align 2
szListBoxClass      du 'LISTBOX',0
align 2
szMenuFont          du 'Segoe UI',0
align 2
szMenuIconFont      du 'Segoe MDL2 Assets',0
trayRootIcons       dw 0E7F4h,0E737h,0E740h,0E782h,0E721h,0E7C4h,0,0E713h,0,0,0EA80h,0E7E8h
trayRootIconCount   = ($-trayRootIcons)/2
align 2
szMenuBaseTitle     du 'Default appearance',0
align 2
szMenuMaxTitle      du 'Maximized window',0
align 2
szMenuStartTitle    du 'Start opened',0
align 2
szMenuSearchTitle   du 'Search opened',0
align 2
szMenuVisibleTitle  du 'Visible window',0
align 2
szMenuTaskViewTitle du 'Task View opened',0
align 2
szMenuDesktopTitle  du 'Desktop',0
align 2
szMenuBatteryTitle  du 'Battery saver',0
align 2
szMenuPeekTitle     du 'Aero Peek',0
align 2
szMenuAdvanced      du 'Advanced',0
align 2
szMenuTransparencyProfiles du 'Transparency by profile',0
align 2
szMenuNormal        du 'Normal',0
align 2
szMenuOpaque        du 'Opaque',0
align 2
szMenuClear         du 'Clear',0
align 2
szMenuBlur          du 'Blur',0
align 2
szMenuAcrylic       du 'Acrylic',0
align 2
szMenuAlpha0        du '0%',0
align 2
szMenuAlpha5        du '5%',0
align 2
szMenuAlpha10       du '10%',0
align 2
szMenuAlpha15       du '15%',0
align 2
szMenuAlpha20       du '20%',0
align 2
szMenuAlpha25       du '25%',0
align 2
szMenuAlpha30       du '30%',0
align 2
szMenuAlpha35       du '35%',0
align 2
szMenuAlpha40       du '40%',0
align 2
szMenuAlpha45       du '45%',0
align 2
szMenuAlpha50       du '50%',0
align 2
szMenuAlpha55       du '55%',0
align 2
szMenuAlpha60       du '60%',0
align 2
szMenuAlpha65       du '65%',0
align 2
szMenuAlpha70       du '70%',0
align 2
szMenuAlpha75       du '75%',0
align 2
szMenuAlpha80       du '80%',0
align 2
szMenuAlpha85       du '85%',0
align 2
szMenuAlpha90       du '90%',0
align 2
szMenuAlpha95       du '95%',0
align 2
szMenuAlpha100      du '100%',0
align 2
szMenuInherit       du 'Inherit',0
align 2
szMenuColor         du 'Choose tint color...',0
align 2
szMenuInheritColor  du 'Inherit tint',0
align 2
szMenuShowPeek      du 'Show Peek',0
align 2
szMenuShowLine      du 'Show line',0
align 2
szMenuDisableSaving du 'Disable saving',0
align 2
szMenuHideTray      du 'Hide tray icon',0
align 2
szMenuUseXamlContextMenu du 'Styled tray menu',0
align 2
szMenuResetDynamicState du 'Reset dynamic state',0
align 2
szMenuResetSettings du 'Reset settings',0
align 2
szMenuResetSettingsQuestion du 'Reset all AsmLucentTB settings to their defaults?',0
align 2
szMenuAutoStart     du 'Open at boot',0
align 2
szMenuConfig        du 'Edit configuration file...',0
align 2
szMenuImport        du 'Import settings...',0
align 2
szMenuExport        du 'Export settings...',0
align 2
szMenuTips          du 'Tips and tricks',0
align 2
szMenuTipsText      du 'Left-click the tray icon to open these settings.',13,10,13,10,\
                       'Use Advanced to change the default effect, Aero Peek, profile transparency,',13,10,\
                       'or edit and import configuration files.',13,10,13,10,\
                       'If the icon is in the hidden tray overflow, enable AsmLucentTB in Windows taskbar settings.',0
align 2
szMenuExit          du 'Exit',0
align 2
szMenuImportDone    du 'Settings imported and applied.',0
align 2
szMenuExportDone    du 'Settings exported.',0
align 2
szMenuSettingsError du 'Could not read or write the settings file.',0
szLanguageEnglish   db 'en-US',0
szLanguageRussian   db 'ru-RU',0
szLanguageRussianShort db 'ru',0
align 2
szMenuRuBaseTitle   du 'Оформление по умолчанию',0
align 2
szMenuRuMaxTitle    du 'При развёрнутом окне',0
align 2
szMenuRuStartTitle  du 'При открытом меню Пуск',0
align 2
szMenuRuSearchTitle du 'При открытом Поиске',0
align 2
szMenuRuVisibleTitle du 'При видимом окне',0
align 2
szMenuRuTaskViewTitle du 'При открытом Представлении задач',0
align 2
szMenuRuDesktopTitle du 'На рабочем столе',0
align 2
szMenuRuBatteryTitle du 'Экономия заряда',0
align 2
szMenuRuAdvanced    du 'Дополнительные',0
align 2
szMenuRuTransparencyProfiles du 'Прозрачность профилей',0
align 2
szMenuRuNormal      du 'Обычный',0
align 2
szMenuRuOpaque      du 'Непрозрачный',0
align 2
szMenuRuClear       du 'Прозрачный',0
align 2
szMenuRuBlur        du 'Размытие',0
align 2
szMenuRuAcrylic     du 'Акрил',0
align 2
szMenuRuInherit     du 'Наследовать',0
align 2
szMenuRuColor       du 'Выбрать цвет...',0
align 2
szMenuRuInheritColor du 'Наследовать цвет',0
align 2
szMenuRuShowPeek    du 'Показывать Peek',0
align 2
szMenuRuShowLine    du 'Показывать линию',0
align 2
szMenuRuDisableSaving du 'Не сохранять настройки',0
align 2
szMenuRuHideTray    du 'Скрыть значок в трее',0
align 2
szMenuRuXamlContextMenu du 'Оформленное меню',0
align 2
szMenuRuResetDynamicState du 'Сбросить динамическое состояние',0
align 2
szMenuRuResetSettings du 'Сбросить настройки',0
align 2
szMenuRuResetSettingsQuestion du 'Сбросить все настройки AsmLucentTB?',0
align 2
szMenuRuAutoStart   du 'Автозагрузка при включении системы',0
align 2
szMenuRuConfig      du 'Открыть файл настроек...',0
align 2
szMenuRuImport      du 'Импортировать настройки...',0
align 2
szMenuRuExport      du 'Экспортировать настройки...',0
align 2
szMenuRuTips        du 'Советы',0
align 2
szMenuRuTipsText    du 'Нажмите значок в трее, чтобы открыть настройки.',13,10,13,10,\
                       'В разделе «Дополнительные» можно изменить эффект по умолчанию, Aero Peek,',13,10,\
                       'прозрачность профилей или открыть файл настроек.',13,10,13,10,\
                       'Если значок скрыт, включите AsmLucentTB в настройках панели задач Windows.',0
align 2
szMenuRuExit        du 'Закрыть',0
align 2
szMenuRuImportDone  du 'Настройки импортированы и применены.',0
align 2
szMenuRuExportDone  du 'Настройки экспортированы.',0
align 2
szMenuRuSettingsError du 'Не удалось прочитать или записать файл настроек.',0
align 2
szConfigExtension   du 'cfg',0
align 2
szConfigDialogFilter du 'AsmLucentTB settings (*.cfg)',0,'*.cfg',0,\
                         'All files (*.*)',0,'*.*',0,0
align 2
szConfigImportFilter du 'Settings files (*.cfg;*.json)',0,'*.cfg;*.json',0,\
                         'AsmLucentTB settings (*.cfg)',0,'*.cfg',0,\
                         'TranslucentTB settings (*.json)',0,'*.json',0,\
                         'All files (*.*)',0,'*.*',0,0
align 8
tblMenuAlpha        dq szMenuAlpha0, szMenuAlpha5, szMenuAlpha10, szMenuAlpha15,\
                       szMenuAlpha20, szMenuAlpha25, szMenuAlpha30, szMenuAlpha35,\
                       szMenuAlpha40, szMenuAlpha45, szMenuAlpha50, szMenuAlpha55,\
                       szMenuAlpha60, szMenuAlpha65, szMenuAlpha70, szMenuAlpha75,\
                       szMenuAlpha80, szMenuAlpha85, szMenuAlpha90, szMenuAlpha95,\
                       szMenuAlpha100
align 8
tblRussianMenuTexts  dq szMenuBaseTitle, szMenuRuBaseTitle,\
                        szMenuMaxTitle, szMenuRuMaxTitle,\
                        szMenuStartTitle, szMenuRuStartTitle,\
                        szMenuSearchTitle, szMenuRuSearchTitle,\
                        szMenuVisibleTitle, szMenuRuVisibleTitle,\
                        szMenuTaskViewTitle, szMenuRuTaskViewTitle,\
                        szMenuDesktopTitle, szMenuRuDesktopTitle,\
                        szMenuBatteryTitle, szMenuRuBatteryTitle,\
                        szMenuAdvanced, szMenuRuAdvanced,\
                        szMenuTransparencyProfiles, szMenuRuTransparencyProfiles,\
                        szMenuNormal, szMenuRuNormal,\
                        szMenuOpaque, szMenuRuOpaque,\
                        szMenuClear, szMenuRuClear,\
                        szMenuBlur, szMenuRuBlur,\
                        szMenuAcrylic, szMenuRuAcrylic,\
                        szMenuInherit, szMenuRuInherit,\
                        szMenuColor, szMenuRuColor,\
                        szMenuInheritColor, szMenuRuInheritColor,\
                        szMenuShowPeek, szMenuRuShowPeek,\
                        szMenuShowLine, szMenuRuShowLine,\
                        szMenuDisableSaving, szMenuRuDisableSaving,\
                        szMenuHideTray, szMenuRuHideTray,\
                        szMenuUseXamlContextMenu, szMenuRuXamlContextMenu,\
                        szMenuResetDynamicState, szMenuRuResetDynamicState,\
                        szMenuResetSettings, szMenuRuResetSettings,\
                        szMenuResetSettingsQuestion, szMenuRuResetSettingsQuestion,\
                        szMenuAutoStart, szMenuRuAutoStart,\
                        szMenuConfig, szMenuRuConfig,\
                        szMenuImport, szMenuRuImport,\
                        szMenuExport, szMenuRuExport,\
                        szMenuTips, szMenuRuTips,\
                        szMenuTipsText, szMenuRuTipsText,\
                        szMenuExit, szMenuRuExit,\
                        szMenuImportDone, szMenuRuImportDone,\
                        szMenuExportDone, szMenuRuExportDone,\
                        szMenuSettingsError, szMenuRuSettingsError,\
                        0, 0

;------------------------------------------------
; ANSI-строки (db)
;------------------------------------------------
szSetWindowCompAttr db 'SetWindowCompositionAttribute',0
szGetWindowCompAttr db 'GetWindowCompositionAttribute',0
szCurrentVersion    db CURRENT_VERSION,0
szConfigMagic       db '; AsmLucentTB configuration',0

szKeyTransparency   db 'transparency',0
szKeyColor          db 'color',0
szKeyAutostart      db 'autostart',0
szKeyAppearance     db 'appearance',0
szKeyMaximized      db 'maximized',0
szKeyStartMenu      db 'startmenu',0
szKeySearch         db 'search',0
szKeyVisible        db 'visiblewindow',0
szKeyTaskView       db 'taskview',0
szKeyDesktop        db 'desktop',0
szKeyBattery        db 'batterysaver',0
szKeyPeek           db 'aeropeek',0
szKeyBaseBlurRadius db 'blur_radius',0
szKeyHideTray       db 'hidetray',0
szKeyDisableSaving  db 'disablesaving',0
szKeyXamlContextMenu db 'use_xaml_context_menu',0
szKeyLanguage       db 'language',0
szKeyVisibleProcess db 'visiblewindow_process',0
szKeyVisibleClass   db 'visiblewindow_class',0
szKeyVisibleTitle   db 'visiblewindow_title',0
szKeyIgnoredProcess db 'ignored_process_name',0
szKeyIgnoredClass   db 'ignored_window_class',0
szKeyIgnoredTitle   db 'ignored_window_title',0
szKeyMaxTransparency db 'transparency_maximized',0
szKeyStartTransparency db 'transparency_startmenu',0
szKeySearchTransparency db 'transparency_search',0
szKeyTaskViewTransparency db 'transparency_taskview',0
szKeyDesktopTransparency db 'transparency_desktop',0
szKeyBatteryTransparency db 'transparency_batterysaver',0
szKeyPeekTransparency db 'transparency_aeropeek',0
szKeyVisibleTransparency db 'transparency_visiblewindow',0
szKeyMaxColor       db 'color_maximized',0
szKeyStartColor     db 'color_startmenu',0
szKeySearchColor    db 'color_search',0
szKeyTaskViewColor  db 'color_taskview',0
szKeyDesktopColor   db 'color_desktop',0
szKeyBatteryColor   db 'color_batterysaver',0
szKeyPeekColor      db 'color_aeropeek',0
szKeyVisibleColor    db 'color_visiblewindow',0
szKeyMaxBlurRadius   db 'blur_radius_maximized',0
szKeyStartBlurRadius db 'blur_radius_startmenu',0
szKeySearchBlurRadius db 'blur_radius_search',0
szKeyTaskViewBlurRadius db 'blur_radius_taskview',0
szKeyDesktopBlurRadius db 'blur_radius_desktop',0
szKeyBatteryBlurRadius db 'blur_radius_batterysaver',0
szKeyPeekBlurRadius  db 'blur_radius_aeropeek',0
szKeyVisibleBlurRadius db 'blur_radius_visiblewindow',0
szKeyMaxShowPeek    db 'show_peek_maximized',0
szKeyStartShowPeek  db 'show_peek_startmenu',0
szKeySearchShowPeek db 'show_peek_search',0
szKeyTaskViewShowPeek db 'show_peek_taskview',0
szKeyDesktopShowPeek db 'show_peek_desktop',0
szKeyBatteryShowPeek db 'show_peek_batterysaver',0
szKeyPeekShowPeek   db 'show_peek_aeropeek',0
szKeyVisibleShowPeek db 'show_peek_visiblewindow',0
szKeyMaxShowLine    db 'show_line_maximized',0
szKeyStartShowLine  db 'show_line_startmenu',0
szKeySearchShowLine db 'show_line_search',0
szKeyTaskViewShowLine db 'show_line_taskview',0
szKeyDesktopShowLine db 'show_line_desktop',0
szKeyBatteryShowLine db 'show_line_batterysaver',0
szKeyPeekShowLine   db 'show_line_aeropeek',0
szKeyVisibleShowLine db 'show_line_visiblewindow',0
szAppearanceNormal  db 'normal',0
szAppearanceOpaque  db 'opaque',0
szAppearanceClear   db 'clear',0
szAppearanceBlur    db 'blur',0
szAppearanceAcrylic db 'acrylic',0
szAppearanceLegacyFluent db 'fluent',0
szAppearanceInherit db 'inherit',0
szValYes            db '1',0
szValNo             db '0',0
szValAsk            db 'ask',0
szJsonTrue          db 'true',0
szJsonFalse         db 'false',0
szJsonAccent        db 'accent',0
szJsonColor         db 'color',0
szJsonEnabled       db 'enabled',0
szJsonShowPeek      db 'show_peek',0
szJsonShowLine      db 'show_line',0
szJsonBlurRadius    db 'blur_radius',0
szJsonRules         db 'rules',0
szJsonDesktop       db 'desktop_appearance',0
szJsonVisible       db 'visible_window_appearance',0
szJsonMaximized     db 'maximized_window_appearance',0
szJsonStart         db 'start_opened_appearance',0
szJsonSearch        db 'search_opened_appearance',0
szJsonTaskView      db 'task_view_opened_appearance',0
szJsonBattery       db 'battery_saver_appearance',0
szJsonIgnored       db 'ignored_windows',0
szJsonWindowClass   db 'window_class',0
szJsonWindowTitle   db 'window_title',0
szJsonProcessName   db 'process_name',0
szJsonInactive      db 'inactive',0
szKeyRule           db 'rule',0
szJsonHideTray      db 'hide_tray',0
szJsonDisableSaving db 'disable_saving',0
szJsonXamlContextMenu db 'use_xaml_context_menu',0
szJsonLanguage      db 'language',0
szJsonSchema        db '$schema',0
szHexDigits         db '0123456789ABCDEF',0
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

align 8
tblProfileTransparencyKeys dq szKeyMaxTransparency, szKeyStartTransparency, szKeySearchTransparency,\
                              szKeyTaskViewTransparency, szKeyDesktopTransparency, szKeyBatteryTransparency,\
                              szKeyPeekTransparency, szKeyVisibleTransparency
tblProfileColorKeys dq szKeyMaxColor, szKeyStartColor, szKeySearchColor,\
                       szKeyTaskViewColor, szKeyDesktopColor, szKeyBatteryColor, szKeyPeekColor, szKeyVisibleColor
tblProfileBlurKeys dq szKeyBaseBlurRadius, szKeyMaxBlurRadius, szKeyStartBlurRadius, szKeySearchBlurRadius,\
                      szKeyTaskViewBlurRadius, szKeyDesktopBlurRadius, szKeyBatteryBlurRadius,\
                      szKeyPeekBlurRadius, szKeyVisibleBlurRadius
tblProfileShowPeekKeys dq szJsonShowPeek, szKeyMaxShowPeek, szKeyStartShowPeek, szKeySearchShowPeek,\
                          szKeyTaskViewShowPeek, szKeyDesktopShowPeek, szKeyBatteryShowPeek,\
                          szKeyPeekShowPeek, szKeyVisibleShowPeek
tblProfileShowLineKeys dq szJsonShowLine, szKeyMaxShowLine, szKeyStartShowLine, szKeySearchShowLine,\
                          szKeyTaskViewShowLine, szKeyDesktopShowLine, szKeyBatteryShowLine,\
                          szKeyPeekShowLine, szKeyVisibleShowLine
tblProfileTitles dq szMenuMaxTitle, szMenuStartTitle, szMenuSearchTitle,\
                    szMenuTaskViewTitle, szMenuDesktopTitle, szMenuBatteryTitle, szMenuPeekTitle, szMenuVisibleTitle
tblProfileAppearancePtrs dq dwAppearance, dwMaximizedAppearance, dwStartAppearance, dwSearchAppearance,\
                            dwTaskViewAppearance, dwDesktopAppearance, dwBatteryAppearance, dwPeekAppearance, dwVisibleAppearance
align 8
tblTrayProfileTitles dq szMenuDesktopTitle, szMenuVisibleTitle, szMenuMaxTitle, szMenuStartTitle,\
                              szMenuSearchTitle, szMenuTaskViewTitle, szMenuBatteryTitle
tblTrayProfileAppearancePtrs dq dwDesktopAppearance, dwVisibleAppearance, dwMaximizedAppearance, dwStartAppearance,\
                                dwSearchAppearance, dwTaskViewAppearance, dwBatteryAppearance
tblTrayProfileCommands dd TRAY_COMMAND_DESKTOP, TRAY_COMMAND_VISIBLE, TRAY_COMMAND_MAXIMIZED, TRAY_COMMAND_STARTMENU,\
                         TRAY_COMMAND_SEARCH, TRAY_COMMAND_TASKVIEW, TRAY_COMMAND_BATTERY
tblTrayProfileIds dd PROFILE_DESKTOP, PROFILE_VISIBLE, PROFILE_MAXIMIZED, PROFILE_STARTMENU,\
                           PROFILE_SEARCH, PROFILE_TASKVIEW, PROFILE_BATTERY

align 2
szConfigTempSuffix  du '.tmp',0
szFmtConfig         db '; AsmLucentTB configuration',13,10,\
                       'transparency=%d',13,10,\
                       'color=%06X',13,10,\
                       'appearance=%s',13,10,\
                       'maximized=%s',13,10,\
                       'visiblewindow=%s',13,10,\
                       'startmenu=%s',13,10,\
                       'search=%s',13,10,\
                       'taskview=%s',13,10,\
                       'desktop=%s',13,10,\
                       'batterysaver=%s',13,10,\
                       'aeropeek=%s',13,10,\
                       'hidetray=%s',13,10,\
                       'disablesaving=%s',13,10,\
                       'use_xaml_context_menu=%s',13,10,'language=%s',13,10,\
                       'autostart=%s',13,10,0
szTagNameKey        db '"tag_name"',0
TAG_NAME_KEY_LEN    = $ - szTagNameKey - 1
szFmtProfileTransparency db '%s=%d',13,10,0
szFmtProfileColor db '%s=%06X',13,10,0
szFmtProfileBlurRadius db '%s=%d.%d',13,10,0
szFmtProfileBoolean db '%s=%s',13,10,0
szFmtVisibleProcess db 'visiblewindow_process=%s',13,10,0
szFmtVisibleClass   db 'visiblewindow_class=%s',13,10,0
szFmtVisibleTitle   db 'visiblewindow_title=%s',13,10,0
szFmtIgnoredProcess db 'ignored_process_name=%s',13,10,0
szFmtIgnoredClass   db 'ignored_window_class=%s',13,10,0
szFmtIgnoredTitle   db 'ignored_window_title=%s',13,10,0
szFmtWindowRule     db 'rule=%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%s',13,10,0

;================================================================
; .data — изменяемые данные с начальными значениями
;================================================================
section '.data' data readable writeable

align 8

; ACCENT_POLICY: State, Flags, GradientColor (ARGB), AnimationId
accentPolicy:
    dd ACCENT_ENABLE_TRANSPARENTGRADIENT
    dd ACCENT_FLAG_USE_GRADIENT
accentColor:
    dd 00000000h                ; заполняется из конфига (UpdateAccentColor)
    dd 0

; WINDOWCOMPOSITIONATTRIBDATA: Attrib, (pad), pvData, cbData
compositionData:
    dd WCA_ACCENT_POLICY
    dd 0
    dq accentPolicy
    dq 16

dwOpenMenu          dd FALSE
dwRunMode           dd MODE_EVENT
dwTransparency      dd DEFAULT_TRANSPARENCY
dwTintColor         dd 000000h
dwAutostart         dd AUTOSTART_ASK
dwHideTray          dd FALSE
dwTrayIconInstalled dd FALSE
dwTrayIconVersion   dd 0
dwDynamicHotkeyRegistered dd FALSE
dwAutostartError    dd 0
dwDisableSaving     dd FALSE
dwUseXamlContextMenu dd TRUE
dwMenuLanguage      dd MENU_LANGUAGE_ENGLISH
dwAppearance        dd APPEARANCE_CLEAR
dwMaximizedAppearance dd APPEARANCE_INHERIT
dwStartAppearance   dd APPEARANCE_INHERIT
dwSearchAppearance  dd APPEARANCE_INHERIT
dwVisibleAppearance dd APPEARANCE_INHERIT
dwTaskViewAppearance dd APPEARANCE_INHERIT
dwDesktopAppearance dd APPEARANCE_INHERIT
dwBatteryAppearance dd APPEARANCE_INHERIT
dwPeekAppearance    dd APPEARANCE_INHERIT
dwProfileTransparency dd 0FFFFFFFFh, 8 dup (0FFFFFFFFh)
dwProfileTintColors dd 0FFFFFFFFh, 8 dup (0FFFFFFFFh)
dwActiveTransparency dd DEFAULT_TRANSPARENCY
dwActiveTintColor dd 0
dwActiveProfile dd PROFILE_BASE
dwProfileShowPeek dd FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE, TRUE, TRUE
dwProfileShowLine dd FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE
dwProfileBlur10 dd 90, 8 dup (90)
dwAccentApplyFailed dd FALSE
dwRestoreTaskbars   dd FALSE
;================================================================
; .bss — нулевые данные (в файле места не занимают)
;================================================================
section '.bss' data readable writeable

align 8

taskbarAccentCache                  rb ACCENT_CACHE_SLOTS*sizeof.CACHED_ACCENT
pfnSetWindowCompositionAttribute    dq ?
pfnGetWindowCompositionAttribute    dq ?
hWinEventHook                       dq ?
hForegroundHook                    dq ?
hAeroPeekTaskbar                  dq ?
hAeroPeekHit                      dq ?
hTrayWindow                         dq ?
hTrayIcon                           dq ?
uTaskbarCreatedMessage              dd ?
align 8
trayWindowClass                     WNDCLASSEX
align 8
trayIconData                        NOTIFYICONDATAW_FULL
align 8
trayMenuCursor                      POINT
trayMenuMonitorInfo                 rb TRAY_MONITORINFO_SIZE
align 8
menuBrush                           dq ?
menuSelectionBrush                  dq ?
menuDividerBrush                    dq ?
menuFont                            dq ?
menuIconFont                        dq ?
menuRoot                            dq ?
menuDpi                             dd ?
dwMenuOpen                          dd ?
align 8
styledPopups                       rb (STYLE_MENU_MAX_DEPTH+1)*sizeof.STYLED_POPUP
menuHoverDelay                     dd ?
menuTrayOwner                       dq ?
align 8
aeroPeekCursor                      POINT
dwAeroPeekCacheValid                dd FALSE
align 8
trayCustomColors                    rd 16
dialogFilePath                      rw MAX_PATH
autostartErrorText                  rw 128
autostartPath                       rw 32768
autostartCommand                    rw 32770
startupScriptPath                   rw MAX_PATH + 64
autostartBytesWritten                dd ?

cfgBuffer           rb CFG_BUFFER_SIZE
jsonCursor          dq ?
jsonStringLength    dd ?
jsonSkipDepth       dd ?
jsonSkipStack       rb JSON_MAX_DEPTH
jsonStringBuffer    rb JSON_STRING_SIZE
jsonNormalizedColor rb 9
jsonParsedColor     dd ?
jsonParsedAlpha     dd ?
jsonProfileId       dd ?
jsonOptionalProfile dd ?
jsonAppearanceValue dd ?
jsonColorValue      dd ?
jsonTransparencyValue dd ?
jsonShowPeekValue   dd ?
jsonShowLineValue   dd ?
jsonBlurRadiusValue dd ?
jsonEnabledValue    dd ?
jsonEnabledSeen     dd ?
jsonRuleProfile     dd ?
jsonRuleKind        dd ?
jsonRuleInactive    dd ?
jsonRuleInactiveEnabled dd ?
jsonRuleEnabled     dd ?
jsonRuleSlot         dq ?
jsonRulePattern      rb MAX_PATH
windowRuleHex        rb MAX_PATH*2
windowRuleResolved  dd ?
windowRuleAccent    dd ?
windowRuleColor     dd ?
windowRuleAlpha     dd ?
windowRuleShowPeek  dd ?
windowRuleShowLine  dd ?
windowRuleBlur10    dd ?
updateBuffer        rb UPDATE_BUFFER_SIZE
latestVersion       rb VERSION_BUFFER_SIZE
foregroundPath      rw MAX_PATH
foregroundPathLength dd ?
foregroundProcessId dd ?
hForegroundProcess  dq ?
foregroundClass     rw CLASS_NAME_CCH
foregroundTitle     rw MAX_PATH
visibleProcessRule  rb MAX_PATH
visibleClassRule    rb MAX_PATH
visibleTitleRule    rb MAX_PATH
dwIgnoredWindowCount dd ?
ignoredProcessRules rb IGNORED_RULE_BUFFER_SIZE
ignoredClassRules   rb IGNORED_RULE_BUFFER_SIZE
ignoredTitleRules   rb IGNORED_RULE_BUFFER_SIZE
dwWindowRuleCount   dd ?
windowRuleTable     rb MAX_WINDOW_RULES*WINDOW_RULE_STRIDE
languageTag         rb 16
configStateBackup   rb CONFIG_STATE_CORE_BYTES + CONFIG_STATE_RULE_BYTES
systemPowerStatus   rb 12
