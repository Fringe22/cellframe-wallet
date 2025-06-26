; ***************************************************************
; * Authors:
; * Konstantin Papizh <papizh.konstantin@demlabs.net>
; * DeM Labs Inc.   https://demlabs.net
; * Cellframe Project https://gitlab.demlabs.net/cellframe
; * Copyright  (c) 2020
; * All rights reserved.
; ***************************************************************

!define MULTIUSER_EXECUTIONLEVEL Admin
;!include "MultiUser.nsh"
!include "MUI2.nsh"
!include "x64.nsh"
Unicode true
!include "nsis.defines.nsh"		   

!define MUI_ICON "icon_win32.ico"
!define MUI_UNICON "icon_win32.ico"

!define NODE_NAME		"cellframe-node"
!define EXE_NAME		"${APP_EXE_NAME}.exe"
!define PUBLISHER		"Cellframe Network"

!define UNINSTALL_PATH "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_NAME}"

!define MUI_COMPONENTSPAGE_TEXT_TOP ""

Name 	"${APP_NAME}"
OutFile	"${APP_NAME} ${APP_VER} installer.exe"
BrandingText "${APP_NAME} by ${PUBLISHER}"

!define MUI_FINISHPAGE_NOAUTOCLOSE

Var CommonDocuments
Var ConfigPath

VIAddVersionKey "ProductName"		"Cellframe Wallet"
VIAddVersionKey "CompanyName"		"${PUBLISHER}"
VIAddVersionKey "LegalCopyright"	"${PUBLISHER} 2022"
VIAddVersionKey "FileDescription"	"Cellframe Wallet Application"
VIAddVersionKey "FileVersion"		"${APP_VER}"
VIAddVersionKey "ProductVersion"	"${APP_VER}"
VIProductVersion "${APP_VERSION}"

Function .onInit
	${If} ${RunningX64}
		${EnableX64FSRedirection}
		SetRegView 64
	${else}
        MessageBox MB_OK "${APP_NAME} supports x64 architectures only"
        Abort
    ${EndIf}
	ReadRegStr $CommonDocuments HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders" "Common Documents"
	StrCpy $ConfigPath "$CommonDocuments\${NODE_NAME}"
    CreateDirectory "$CommonDocuments\${APP_NAME}\data"
    CreateDirectory "$CommonDocuments\${APP_NAME}\data\wallet"
FunctionEnd

Function UninstPrev
    # Checking for previus installation
    ReadRegStr $R0 HKLM "${UNINSTALL_PATH}" "UninstallString"
    ${If} $R0 == ""
        Goto Fin
    ${EndIf}
    
    # Try to stop proce
    nsExec::ExecToStack 'taskkill /f /im ${EXE_NAME}'
    
    # giving time for proc to stop
    Sleep 2000
    
    # del version
    ExecWait '"$R0" /S _?=$INSTDIR'
    
    # waiting uninstall proc
    Sleep 2000
    
    Fin:
FunctionEnd

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES  

!insertmacro MUI_LANGUAGE 	"English"
!insertmacro MUI_LANGUAGE 	"Russian"

!macro killAll
    nsExec::ExecToLog /OEM 'taskkill /f /im ${EXE_NAME}'
!macroend

InstallDir "$PROGRAMFILES64\${APP_NAME}"

!define PRODUCT_NAME "${APP_NAME}"
!define PRODUCT_VERSION "${APP_VER}"
!define PRODUCT_FULLNAME "${APP_NAME} ${APP_VER}"
!define PRODUCT_UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT_FULLNAME}"
!define PRODUCT_UNINST_ROOT_KEY "HKLM"
!define PRODUCT_UNINSTALL_EXE "uninstall.exe"

Section -UninstallPrevious
    Call UninstPrev
SectionEnd

Section "${APP_NAME}" CORE
	SectionIn RO
	SetOutPath "$INSTDIR"
	
	# stopping proc
	nsExec::ExecToStack 'taskkill /f /im ${EXE_NAME}'
	Sleep 1000
	
	# Copy main files
	File "${APP_EXE_NAME}.exe"
	File "icon_win32.ico"
	#File "*.dll"
		
	# Standart installation proce
	WriteRegStr HKLM "${UNINSTALL_PATH}" "DisplayName" "Cellframe Wallet ${APP_VER}"
	WriteRegStr HKLM "${UNINSTALL_PATH}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegStr HKLM "${UNINSTALL_PATH}" "DisplayVersion" "${APP_VERSION}"
	WriteRegStr HKLM "${UNINSTALL_PATH}" "Publisher" "${PUBLISHER}"
	WriteRegStr HKLM "${UNINSTALL_PATH}" "DisplayIcon" "$INSTDIR\icon_win32.ico"
	WriteUninstaller "$INSTDIR\Uninstall.exe"
	CreateShortCut "$DESKTOP\Cellframe Wallet.lnk" "$INSTDIR\${EXE_NAME}" "" "$INSTDIR\icon_win32.ico"
SectionEnd

Function un.onInit
	SetRegView 64
FunctionEnd

Section "Uninstall"
	SetRegView 64
	!insertmacro killAll

	Sleep 2000
	Delete "$INSTDIR\${APP_EXE_NAME}.exe"
	IfFileExists "$INSTDIR\${APP_EXE_NAME}.exe" 0 +3
	    Sleep 2000
	    Delete "$INSTDIR\${APP_EXE_NAME}.exe"

	Delete "$INSTDIR\Uninstall.exe"
	Delete "$INSTDIR\icon_win32.ico"
	Delete "$DESKTOP\Cellframe Wallet.lnk"
	DeleteRegKey HKLM "${UNINSTALL_PATH}"
	RMDir "$INSTDIR"
SectionEnd
