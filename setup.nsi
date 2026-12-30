Unicode true
RequestExecutionLevel user
CRCCheck force
SetCompressor /SOLID lzma
SetCompressorDictSize 16
Name "Calix Companion"
OutFile "${OUTPUT}"
BrandingText "Lutein Studio"
InstallDir "$LOCALAPPDATA\Programs\Calix Companion"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Calix Companion"
VIAddVersionKey "FileDescription" "Calix Companion Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "© Lutein Studio"
!include MUI2.nsh
!include LogicLib.nsh
!include x64.nsh
!define MUI_ICON "${MARK}"
!define MUI_UNICON "${MARK}"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Calix Companion"
!define MUI_WELCOMEPAGE_TEXT "별빛 과수원 · 소꿉집 · 추억 서랍$\r$\n$\r$\nCalix Aurora 2.0.0 Beta 3 이상에서 사용할 수 있습니다.$\r$\n$\r$\n$INSTDIR"
!define MUI_WELCOMEPAGE_TITLE_3LINES
!define MUI_FINISHPAGE_TITLE "Calix Companion"
!define MUI_FINISHPAGE_TEXT "Calix에서 어시스턴트를 선택하세요."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Calix Companion.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Companion 열기"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!define MUI_COMPONENTSPAGE_NODESC
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix Companion"
!define PROTOCOL "Software\Classes\calix-companion"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Korean"
!include "${LIST}"

!macro session
  SetShellVarContext current
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
  System::Call 'kernel32::CreateMutexW(p 0, i 0, w "Local\CalixCompanion.Install.1") p.r8 ?e'
  Pop $9
  ${If} $9 != 0
    SetErrorLevel 3
    Abort
  ${EndIf}
!macroend

!macro rejectLink DIR
  System::Call 'kernel32::GetFileAttributesW(w "${DIR}") i.r9'
  ${If} $9 != -1
    IntOp $9 $9 & 1024
    ${If} $9 != 0
      SetErrorLevel 4
      Abort
    ${EndIf}
  ${EndIf}
!macroend
!macro checkDirs
  !insertmacro rejectLink "$INSTDIR"
  !insertmacro rejectLink "$INSTDIR\content"
  !insertmacro rejectLink "$INSTDIR\notices"
  !insertmacro rejectLink "$INSTDIR\install.id"
  !insertmacro rejectLink "$INSTDIR\updating"
  !insertmacro rejectLink "$INSTDIR\Calix Companion.exe"
  !insertmacro rejectLink "$INSTDIR\Uninstall.exe"
  !insertmacro rejectLink "$INSTDIR\.companion-next"
  !insertmacro rejectLink "$INSTDIR\.companion-prior"
!macroend

Function .onInit
  !insertmacro session
!ifdef ISOLATED
  StrCpy $INSTDIR "${ISOLATED}"
!else
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\Calix Companion"
!endif
  !insertmacro checkDirs
FunctionEnd

Function un.onInit
  !insertmacro session
!ifdef ISOLATED
  StrCpy $INSTDIR "${ISOLATED}"
!else
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\Calix Companion"
!endif
  !insertmacro checkDirs
FunctionEnd

Section
  SetOutPath "$INSTDIR"
  ClearErrors
  FileOpen $0 "$INSTDIR\updating" w
  FileClose $0
  IfErrors failed
  ClearErrors
  ; Stage first, then commit one complete catalogue. Never edit a profile or
  ; overwrite a legacy 1.0.2 receipt with a new protocol identifier.
  IfFileExists "$INSTDIR\.companion-prior\companion.json" 0 stage
  IfFileExists "$INSTDIR\content\companion.json" cleanupPrior 0
  Rename "$INSTDIR\.companion-prior" "$INSTDIR\content"
  IfErrors failed
  Goto stage
cleanupPrior:
  !insertmacro drop_assets "$INSTDIR\.companion-prior"
  RMDir "$INSTDIR\.companion-prior"
stage:
  SetOutPath "$INSTDIR\.companion-next"
  IfErrors failed
  !insertmacro put_assets
  IfErrors failed
  SetOutPath "$INSTDIR"
  File "/oname=Calix Companion.exe" "${LAUNCHER}"
  File "LICENSE"
  File "README.md"
  SetOutPath "$INSTDIR\notices"
  File "notices\MIT.txt"
  File "notices\MENU_SOURCES.md"
  File "notices\SOUND_SOURCES.md"
  File "notices\README.md"
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  IfErrors failed
  IfFileExists "$INSTDIR\content\*.*" 0 promote
  Rename "$INSTDIR\content" "$INSTDIR\.companion-prior"
  IfErrors failed
promote:
  Rename "$INSTDIR\.companion-next" "$INSTDIR\content"
  IfErrors rollback
  ; A repair preserves a valid installation, but replaces a truncated receipt.
  IfFileExists "$INSTDIR\install.id" 0 issue
  ClearErrors
  FileOpen $0 "$INSTDIR\install.id" r
  IfErrors failed
  FileSeek $0 0 END $3
  FileSeek $0 0 SET
  FileRead $0 $2 40
  FileClose $0
  StrCmp $3 38 0 issue
  StrLen $3 $2
  StrCmp $3 38 0 issue
  StrCpy $3 $2 1
  StrCmp $3 "{" 0 issue
  System::Call 'ole32::CLSIDFromString(w r2, g .r4) i.r3'
  StrCmp $3 0 valid
issue:
  ClearErrors
  System::Call 'ole32::CoCreateGuid(g .r2) i.r3'
  StrCmp $3 0 0 failed
  StrLen $3 $2
  StrCmp $3 38 0 failed
  FileOpen $0 "$INSTDIR\install.id" w
  FileWrite $0 "$2"
  FileClose $0
  IfErrors failed
valid:
!ifndef ISOLATED
  ClearErrors
  CreateShortCut "$SMPROGRAMS\Calix Companion.lnk" "$INSTDIR\Calix Companion.exe"
  WriteRegStr HKCU "${KEY}" "DisplayName" "Calix Companion"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "Publisher" "Lutein Studio"
  WriteRegStr HKCU "${KEY}" "URLInfoAbout" "https://github.com/luttechan/Calix-Companion/tree/v${VERSION}"
  WriteRegStr HKCU "${KEY}" "URLUpdateInfo" "https://github.com/luttechan/Calix-Companion/releases/latest"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" '"$INSTDIR\Calix Companion.exe"'
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
  WriteRegDWORD HKCU "${KEY}" "EstimatedSize" ${SIZE}
  WriteRegStr HKCU "${PROTOCOL}" "" "URL:Calix Companion"
  WriteRegStr HKCU "${PROTOCOL}" "URL Protocol" ""
  WriteRegStr HKCU "${PROTOCOL}\DefaultIcon" "" '"$INSTDIR\Calix Companion.exe",0'
  WriteRegStr HKCU "${PROTOCOL}\shell\open\command" "" '"$INSTDIR\Calix Companion.exe" "%1"'
  IfErrors failed
!endif
  !insertmacro drop_assets "$INSTDIR\.companion-prior"
  RMDir "$INSTDIR\.companion-prior"
  Delete "$INSTDIR\removed"
  ClearErrors
  Delete "$INSTDIR\updating"
  IfErrors failed
  Goto done
rollback:
  Rename "$INSTDIR\.companion-prior" "$INSTDIR\content"
failed:
  SetOutPath "$INSTDIR"
  !insertmacro drop_assets "$INSTDIR\.companion-next"
  RMDir "$INSTDIR\.companion-next"
  Delete "$INSTDIR\updating"
  SetErrorLevel 2
  Abort "설치 폴더를 확인한 후 다시 시도하세요."
done:
SectionEnd

Section "Uninstall"
  SetOutPath "$TEMP"
  FileOpen $0 "$INSTDIR\updating" w
  FileClose $0
  !insertmacro drop_assets "$INSTDIR\content"
  RMDir "$INSTDIR\content"
  !insertmacro drop_assets "$INSTDIR\.companion-next"
  RMDir "$INSTDIR\.companion-next"
  !insertmacro drop_assets "$INSTDIR\.companion-prior"
  RMDir "$INSTDIR\.companion-prior"
  Delete "$INSTDIR\notices\README.md"
  Delete "$INSTDIR\notices\MENU_SOURCES.md"
  Delete "$INSTDIR\notices\SOUND_SOURCES.md"
  Delete "$INSTDIR\notices\MIT.txt"
  RMDir "$INSTDIR\notices"
  Delete "$INSTDIR\README.md"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\Calix Companion.exe"
  Delete "$INSTDIR\install.id"
  IfFileExists "$INSTDIR\install.id" failed 0
  Delete "$INSTDIR\Uninstall.exe"
!ifndef ISOLATED
  Delete "$SMPROGRAMS\Calix Companion.lnk"
  DeleteRegKey HKCU "${KEY}"
  ReadRegStr $3 HKCU "${PROTOCOL}\shell\open\command" ""
  StrCmp $3 '"$INSTDIR\Calix Companion.exe" "%1"' 0 +2
    DeleteRegKey HKCU "${PROTOCOL}"
!endif
  Delete "$INSTDIR\updating"
  ClearErrors
  RMDir "$INSTDIR"
  IfErrors 0 done
  FileOpen $0 "$INSTDIR\removed" w
  FileClose $0
  Goto done
failed:
  SetErrorLevel 2
  Abort "파일을 닫은 후 다시 시도하세요."
done:
SectionEnd
