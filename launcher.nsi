Unicode true
RequestExecutionLevel user
SilentInstall silent
AutoCloseWindow true
Name "Calix Companion"
OutFile "${OUTPUT}"
Icon "${MARK}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Calix Companion"
VIAddVersionKey "FileDescription" "Calix Companion"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "© Lutein Studio"
!include FileFunc.nsh
!include LogicLib.nsh
!include x64.nsh
!macro Intent id
  ${If} $0 == "calix-companion://open/${id}"
  ${OrIf} $0 == '"calix-companion://open/${id}"'
    StrCpy $1 "${id}"
  ${EndIf}
!macroend
Section
  SetShellVarContext current
  ${GetParameters} $0
  StrCpy $1 "home"
  !insertmacro Intent home
  !insertmacro Intent story
  !insertmacro Intent gallery
  !insertmacro Intent archive
  !insertmacro Intent settings
  !insertmacro Intent room
  !insertmacro Intent bond
  !insertmacro Intent map
  !insertmacro Intent orchard
  !insertmacro Intent world-end
  !insertmacro Intent genesis
  !insertmacro Intent return-route
  !insertmacro Intent graduation
  !insertmacro Intent comedy
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
  ; Prefer the registered Aurora 2 host, including custom installation folders.
  ReadRegStr $2 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix Aurora 2.0 Beta" "InstallLocation"
  ReadRegStr $6 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix Aurora 2.0 Beta" "DisplayVersion"
  StrCmp $2 "" 0 +2
    StrCpy $2 "$LOCALAPPDATA\Programs\Calix Aurora 2.0 Beta"
  StrCpy $3 $2 1
  StrCmp $3 '"' 0 +2
    StrCpy $2 $2 -1 1
  IfFileExists "$2\Calix.exe" 0 stable
  StrCmp $6 "2.0.0-beta.1" legacy
  StrCmp $6 "2.0.0-beta.2" legacy
  ClearErrors
  GetDLLVersion "$2\Calix.exe" $4 $5
  IfErrors stable
  IntCmpU $4 0x00020000 preview stable preview
preview:
  ClearErrors
  Exec '"$2\Calix.exe" --companion=$1'
  IfErrors stable
  Goto finish
stable:
  ReadRegStr $2 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix Aurora" "InstallLocation"
  StrCpy $3 $2 1
  StrCmp $3 '"' 0 +2
    StrCpy $2 $2 -1 1
  StrCmp $2 "" legacy
  IfFileExists "$2\Calix.exe" 0 legacy
  ClearErrors
  GetDLLVersion "$2\Calix.exe" $4 $5
  IfErrors legacy
  IntCmpU $4 0x00020000 previewStable legacy previewStable
previewStable:
  Exec '"$2\Calix.exe" --companion=$1'
  IfErrors missing
  Goto finish
legacy:
  ; An earlier pack can coexist, but only its 1.x host can read those scripts.
  IfFileExists "$EXEDIR\companion.json" 0 missing
  ReadRegStr $2 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix" "InstallLocation"
  ${If} $2 == ""
    SetRegView 32
    ReadRegStr $2 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Calix" "InstallLocation"
  ${EndIf}
  StrCpy $3 $2 1
  ${If} $3 == '"'
    StrCpy $2 $2 -1 1
  ${EndIf}
  ${If} $2 == ""
    StrCpy $2 "$LOCALAPPDATA\Calix"
  ${EndIf}
  IfFileExists "$2\calix-desktop.exe" ready missing
ready:
  ; Older Aurora releases pin their own Companion modules. Do not launch a
  ; mismatched host that would present this install as damaged.
  ClearErrors
  GetDLLVersion "$2\calix-desktop.exe" $4 $5
  IfErrors missing
  IntCmpU $4 0x0001000A sameSeries missing compatible
sameSeries:
  IntCmpU $5 0x00070000 compatible missing compatible
compatible:
  ClearErrors
  Exec '"$2\calix-desktop.exe" --companion=$1'
  IfErrors missing
  Goto finish
missing:
  MessageBox MB_OK|MB_ICONINFORMATION "Calix Aurora 2.0.0 Beta 3 이상을 설치하세요."
  SetErrorLevel 2
finish:
SectionEnd
