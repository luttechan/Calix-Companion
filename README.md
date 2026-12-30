<p align="center"><img src="companion.svg" width="88" height="88" alt="Calix Companion"></p>
<h1 align="center">Calix Companion</h1>
<p align="center">메인 스토리 · 별빛 과수원 · 소꿉집 · 추억 서랍</p>
<p align="center"><a href="https://github.com/luttechan/Calix-Companion/releases/latest"><strong>Windows용 설치 파일</strong></a>　·　<a href="https://github.com/luttechan/Calix/releases/tag/v2.0.0-beta.3">Calix Aurora</a></p>

## 1.0.3

Windows 10·11 x64에서 Calix Aurora 2.0.0 Beta 3 이상과 함께 사용합니다. 설치 후 Aurora에서 어시스턴트를 선택하세요. 기존 1.0.2 위에 설치할 수 있습니다.

- 메인 스토리 EP.01 삽화 32장 · 클로네 「이번 학기부터는 진짜로」와 가나 「아침에 일어나는 방법」
- EP.02~20 공개 예정. 가나 편은 해당 캐릭터를 해금한 프로필에서 열립니다.
- 어시스턴트 세 명의 대기, 걷기, 인사, 돌보기, 선물, 볼 반응과 축하 동작 240컷
- 메뉴 효과음 68종과 장면별 효과음 97종
- 졸업식과 추억 서랍의 그림 및 음향

Companion은 Aurora와 별도로 배포합니다. 설치한 PC에서는 Aurora의 **업데이트 확인**에서 두 제품의 버전을 함께 확인합니다. 어시스턴트의 해금 조건과 개인 기록은 Aurora가 관리합니다.

[1.x용 Companion 1.0.2](https://github.com/luttechan/Calix/releases/tag/companion-v1.0.2) · [공식 사이트](https://lutein-studio.org/)

[1.0.3 전체 소스](https://github.com/luttechan/Calix-Companion/archive/refs/tags/v1.0.3.zip)

## 빌드

Python 3.11 이상, `cryptography`, FFmpeg(libwebp), NSIS 3(Unicode)가 필요합니다. FFmpeg와 makensis를 PATH에 등록하거나 `CALIX_FFMPEG`와 `MAKENSIS`에 각각 실행 파일 경로를 지정합니다. Aurora 소스와 설치본 없이 패키지를 빌드할 수 있습니다.

```powershell
python -m pip install -r requirements.txt
python -B build.py --isolated
```

격리 빌드는 임시 키로 서명하며 `build/qa` 아래에만 설치합니다. Windows 시작 메뉴와 등록 정보를 수정하지 않습니다. 공식 앱은 이 임시 서명을 신뢰하지 않습니다. 직접 배포할 때는 저장소 외부에 보관한 암호화된 P-256 PEM 파일을 `--key`로 지정하고, 호스트에도 대응하는 공개 키를 등록합니다. 배포 키는 소스에 포함하지 않습니다.

## 배포 파일

| 파일 | 용도 |
| --- | --- |
| `Calix-Companion-1.0.3-Setup-x64.exe` | 사용자별 설치기와 실행 도구 |
| `Calix-Companion.json` | 최신 안정판, 설치 파일 크기, 파일명, SHA-256, 콘텐츠 목록 지문 및 서명 |
| `SHA256SUMS.txt` | 설치기와 업데이트 목록의 SHA-256 |

설치 폴더의 `content/companion.json`은 미디어의 상대 경로, 길이, SHA-256을 기록합니다. 호스트는 서명된 목록에서 빌드 시 지정한 이미지, 음향과 스프라이트 좌표만 읽습니다. 대본 재생, 프로필 저장 및 실행 코드는 [Aurora](https://github.com/luttechan/Calix/tree/release/2.0.0-beta.3)에 있습니다.

## 사용권

자체 코드는 [GNU AGPL 3.0](LICENSE)을 따릅니다. [이전 고지](notices/MIT.txt)와 기존에 부여된 권한은 유지됩니다. 캐릭터, 삽화, 음악, 로고 및 표장은 각 권리자에게 귀속됩니다. 코드 사용권으로 별도의 상표권이나 독립적인 미술·음악 이용 권한을 부여하지 않습니다.

[메뉴 효과음](notices/MENU_SOURCES.md) · [장면 효과음](notices/SOUND_SOURCES.md) · [외부 구성 요소](notices/README.md)
