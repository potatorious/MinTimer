# MinTimer

항상 위에 띄워 쓰는 **164 × 28 픽셀 Windows 스톱워치**입니다. 화면 한쪽에 두고 다른 일을 하면서 시간을 잴 수 있어요. ㅇㅅㅇ

![MinTimer 미리보기](assets/preview.png)

- ▶로 시작·일시정지, ↻로 초기화. 숫자 부분을 끌어서 이동할 수 있어요.
- 우클릭으로 항상 위 표시와 크기(100%, 125%, 150%, 200%)를 바꿀 수 있어요.
- 경과 시간 기준으로 초·분·시 알림을 각각 켜고, 음량(0~200%)과 음원도 따로 고를 수 있어요. 음량 조절바의 빨간 표시는 100%입니다. 알림은 처음에 모두 꺼져 있고, 시·분·초 경계가 겹치면 켜진 항목 중 가장 큰 단위의 소리만 재생합니다.

## 실행

### Python 없이 실행하기

[Releases](https://github.com/potatorious/MinTimer/releases/latest)에서 **MinTimer-portable.zip**을 받아 원하는 곳에 압축을 풀고, 풀린 **MinTimer** 폴더의 **MinTimer.exe**를 실행하세요. Python을 따로 설치할 필요가 없어요. 함께 있는 DLL 파일과 **runtime** 폴더는 실행에 필요하니 지우거나 옮기지 마세요.

MinTimer.exe는 Python 공식 배포판에 들어 있는 서명된 실행 파일이라 Smart App Control이 켜져 있어도 실행돼요. 파일 탐색기에서는 Python 아이콘으로 보이지만, 실행하면 창과 작업표시줄에는 MinTimer 아이콘이 표시됩니다. 이 버전에서 사용자 음원은 44.1 kHz 모노 16비트 WAV만 쓸 수 있어요.

### Python으로 실행하기

1. Windows에 Tkinter가 포함된 [Python 3.12 이상](https://www.python.org/downloads/windows/)을 설치합니다.
2. 이 저장소를 내려받아 압축을 푼 뒤 `MinTimer.pyw`를 더블클릭합니다. 터미널에서는 폴더를 열고 `pythonw MinTimer.pyw`로 실행할 수 있어요.
3. **우클릭 → 소리 설정…**에서 알림을 고릅니다. 기본음과 44.1 kHz 모노 16비트 WAV는 바로 재생할 수 있어요. MP3, WMA, 다른 WAV 형식은 같은 Python에 `python -m pip install av`를 실행해 PyAV를 설치하면 됩니다.

단축키는 `Space` 시작·일시정지, `R` 초기화, `Esc` 종료예요. 설정은 `%LOCALAPPDATA%\MinTimer`에 저장하며, 새 설정 파일이 아직 없으면 이전 버전의 설정을 읽어요.

<details>
<summary>Python 없이 실행되는 ZIP 만들기</summary>

Python 공식 임베디드 패키지, Tkinter, MinTimer 소스를 묶어 `dist\MinTimer-portable.zip`을 만듭니다. 같은 버전(기본값 3.12.10)의 64비트 Python이 설치되어 있어야 하며, 처음 실행할 때 인터넷 연결이 필요해요.

```powershell
powershell -ExecutionPolicy Bypass -File tools\build-portable.ps1
```

스크립트는 받은 패키지의 SHA-256과 서명을 확인합니다. Python 버전을 바꿀 때는 `-PythonVersion`과 `-EmbedSha256`을 함께 지정하세요.

</details>

아이콘의 출처와 라이선스는 [외부 구성 요소 안내](assets/THIRD_PARTY_NOTICES.md)에 있습니다.
