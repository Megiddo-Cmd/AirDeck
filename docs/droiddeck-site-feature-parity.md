# AirDeck과 DroidDeck 공식 사이트 기능 대조

DroidDeck 공식 사이트에 적힌 기능을 Desktop 모드만 제외해 정리했다. AirDeck에서 이미 동작하거나 이번 변경으로 구현한 기능은 그대로 표시했고, iOS에서 동등하게 제공할 수 없는 기능은 Android 전용·미지원으로 구분했다. [1]

## Steam 게임 실행과 서비스

| 사이트 기능 | AirDeck 상태 | AirDeck 대응 |
|---|---|---|
| Gaming Mode와 실제 Steam 클라이언트 | 지원 | Valve의 Steam 클라이언트를 `-gamepadui`로 실행한다. AirDeck은 iOS 실행 환경과 Proton 연결을 제공한다. `app/App.m`, `app/Setup.m` |
| Windows 게임과 Proton | 지원 | Steam이 내려받은 Proton으로 Windows 게임을 실행한다. 호환 여부와 성능은 게임·기기별로 다르다. `app/Games.m`, `app/Proton.m` |
| Steam Input | 지원 | Steam Input 가상 컨트롤러와 AirDeck 화면 컨트롤을 연결한다. `app/SteamInput.m`, `app/DeckPad.m`, `app/Controls.m` |
| Steam Cloud 저장, 도전 과제, Remote Play | Steam 클라이언트 기능으로 제공 | 별도 AirDeck 서비스가 아니라 Valve 클라이언트가 담당한다. 기능 제공 여부는 Steam 클라이언트와 계정·게임에 따른다. |
| 게임별 anti-cheat 동작 | 제한 | 사이트도 커널 anti-cheat 게임은 온라인 플레이가 안 되는 경우가 많다고 안내한다. Proton 호환 한계를 AirDeck에서 해제하지 않는다. |

## 게임 스토어와 클라우드 플레이

| 사이트 기능 | AirDeck 상태 | AirDeck 대응 |
|---|---|---|
| Steam 라이브러리·스토어 | 지원 | Valve 클라이언트에서 제공한다. |
| GOG, Epic Games, Xbox, Battle.net, Amazon Games, itch.io, Game Jolt, EA, Ubisoft Connect, Rockstar Games 통합 라이브러리 | 미지원 | AirDeck에는 이 스토어들의 계정·카탈로그·설치 백엔드가 없다. `app/OwnGames.m`에서 Files로 고른 Windows 게임 폴더를 수동으로 가져와 Steam에 비Steam 게임으로 등록할 수 있지만, 스토어 통합 기능과는 다르다. |
| Xbox Cloud Gaming | 외부 Safari 바로가기 추가 | Stores 화면의 바로가기가 `xbox.com/play`를 Safari에서 연다. 런처를 벗어나는 웹 실행이며, DroidDeck의 통합 실행과 동일한 경험은 아니다. |

## 성능, 컨트롤러와 화면

| 사이트 기능 | AirDeck 상태 | AirDeck 대응 |
|---|---|---|
| Performance HUD | 부분 지원 | `app/Gamescope.m`과 `app/mangohud/Meter.mm`에서 FPS·프레임 시간·CPU/GPU 부하·메모리·배터리를 표시한다. iOS가 기기 온도와 클럭을 앱에 제공하지 않아 해당 값은 표시하지 않는다. Components 화면에도 지원 범위를 안내한다. |
| 한 기기에서 여러 컨트롤러를 쓰는 로컬 멀티플레이 | 부분 지원 | AirDeck은 화면 컨트롤과 실제 게임패드를 지원한다. Steam Input 계층은 최대 네 슬롯을 다루지만, AirDeck의 실제 컨트롤러 입력은 단일 `Pad` 상태로 합쳐진다. 사이트가 말하는 여러 플레이어의 동등한 로컬 협동 기능은 제공하지 않는다. `app/Controls.m`, `app/SteamInput.m` |
| SteamVR·Quest·Joy-Con 카메라 손 추적 | 미지원 | AirDeck에는 SteamVR 런타임이나 헤드셋 스트리밍·추적 경로가 없다. |
| 두 번째 화면을 키보드·트랙패드·대시보드로 사용 | 미지원 | 현재 AirDeck은 보조 디스플레이 전용 UI를 만들지 않는다. |
| 런처 색상 테마 | 부분 지원 | 기존 고정 파랑 대신 Steam Blue·Violet·Green·Amber 강조색을 선택할 수 있다. 사용자 지정 색상·그라디언트 편집은 포함하지 않았다. |

## 추가 기능

| 사이트 기능 | AirDeck 상태 | AirDeck 대응 |
|---|---|---|
| VITURE·RayNeo·XREAL 1S·Rokid 안경용 헤드 트래킹 | 미지원 | 기기별 추적 입력과 안경 제어 연동이 없다. |
| Lossless Scaling의 LSFG 프레임 생성 | 미지원 | 외부 Windows 앱과 화면 합성에 의존하며 AirDeck/iOS 경로가 없다. |
| 화면 컨트롤과 터치 입력 | 지원 | 가상 버튼·십자키·스틱·트랙패드, 크기·투명도·진동 설정을 제공한다. DroidDeck의 별도 전체 제스처 세트와는 다르다. `app/Controls.m` |
| 게임패드 프로필과 스틱 dead zone | 부분 지원 | Steam Input 프로필은 Steam 클라이언트에서 관리한다. AirDeck에는 전체 프로필 편집기가 없지만, 이번 변경으로 터치 스틱과 실제 컨트롤러 스틱의 dead zone을 끄거나 5·10·15%로 조절할 수 있다. `app/Setup.m`, `app/Controls.m` |
| Flathub의 Linux 앱·에뮬레이터 | 미지원 | AirDeck은 Flatpak·Flathub 패키지 관리자나 Android/Linux 앱 설치 백엔드를 포함하지 않는다. |
| 기기 간 폴더 동기화 | 미지원 | Steam 게임의 클라우드 저장은 Steam이 처리한다. AirDeck 자체 게임 폴더 동기화 서비스는 없다. |
| SD 카드·USB 드라이브에 게임 설치 | 부분 지원 | Files 앱에서 외장 드라이브의 폴더를 골라 AirDeck의 `Documents/Games`로 복사해 가져올 수 있다. 외장 드라이브 위치에서 직접 실행하거나 Steam 기본 설치 위치로 쓰지는 않는다. `app/OwnGames.m` |
| 휴대폰 세로 모드 | 부분 지원 | AirDeck 홈·설정은 세로 화면을 지원한다. Steam 게임 화면은 가로 모드로 고정된다. `app/Setup.m` |
| Android 앱과 위젯 | 미지원 | APK 실행과 Android 홈 화면 위젯은 iOS에서 제공할 수 없다. |

## 설치·업데이트·지원 안내

DroidDeck 사이트는 Android 기기 확인, APK 설치, Linux 런타임 설치, Steam 로그인 순서로 설정을 안내한다. AirDeck은 이와 다른 iOS 설정을 사용한다. Valve 런타임 다운로드 뒤 Developer Mode 페어링과 JIT 활성화, AirDeck 자체 잠금 해제 또는 StikDebug 선택, 필요한 경우 Clash Mi VPN 연결을 거쳐 Steam을 실행한다. `app/Setup.m`, `app/Unlock.m`

DroidDeck의 Android 9 이상 요구사항, Adreno·Mali GPU 지원표, root 불필요 안내, Android 12–14 개발자 옵션은 AirDeck의 iOS 요구사항이 아니다. AirDeck의 그래픽은 iOS Metal 경로를 사용하며, 기기별 제한은 iOS의 메모리 권한과 Metal 호환성에 따른다. `app/MetalFix.m`, `app/angle.metal`, `app/Games.m`

사이트는 Preview 빌드 채널과 게임 호환성 커뮤니티 보고도 제공한다. AirDeck에는 인앱 Preview 업데이트 채널이나 게임별 커뮤니티 호환 데이터베이스가 없다. AirDeck은 시작 로그 공유와 게임 실행 실패 로그 공유를 지원한다. `app/Setup.m`, `app/Games.m`

## 이번 AirDeck 변경

`app/Setup.m`에서 게임 커버 아트 대신 회색 플레이스홀더를 사용하고, 로딩 로고 호흡·준비 상태 회전·탭 전환·버튼 누름 모션을 추가했다. 화면 움직임 줄이기 설정이 켜져 있으면 해당 모션을 생략한다. Input 탭도 추가했다.

같은 파일에서 강조색 선택과 Xbox Cloud Gaming Safari 바로가기를 연결했고, 성능 HUD의 실제 지원 지표와 iOS에서 읽을 수 없는 센서를 안내한다. `app/Controls.m`에서 사용자가 선택한 dead zone을 터치 스틱과 외부 게임패드의 아날로그 축에 적용한다.

이번 기능 대조와 구현은 Desktop 모드를 제외했다. DroidDeck 사이트의 “A full Linux desktop” 항목은 이 문서와 AirDeck UI에 포함하지 않았다. 사이트 안의 별도 기능인 Performance HUD·로컬 멀티플레이·SteamVR·Xbox Cloud Gaming·Dual screens·Themes는 Desktop 항목과 구분해 표에 남겼다.

## References

[1]: https://droid-deck.dev/ "DroidDeck official features and setup"
