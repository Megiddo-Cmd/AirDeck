# DroidDeck 최신 기능 검증 및 AirDeck 기능 이식 보고서

**조사 기준일:** 2026-12-26 (KST)
**AirDeck 기준 커밋:** `1dc675d` (`main`, 태그 `v0.0.3`)
**DroidDeck 기준:** 공식 stable `0.9.0`, 릴리스 커밋 `c7231bb6b5937b17510cadb86012bca36dca0b0d`
**작업 결과:** 터치 레이아웃 편집 기능 코드 추가. 소스 정적 검사 통과, iOS 빌드 및 실기기 검증은 환경 부재로 미완료.

## 요약

공식 릴리스 페이지와 0.9.0 릴리스 노트, DroidDeck 관련 Kotlin/Java 구현 모듈 및 최신 `main`의 XR 개발 문서를 함께 대조했다. 0.9.0은 단순한 Steam 게임 런처를 넘어 Android/Linux 기기에서 통합 라이브러리, 스토어 설치·업데이트 경로, 화면 컨트롤 레이아웃, 외부 입력장치, HUD, 일부 XR 하드웨어 연동 등을 제공한다. 다만 `main`에만 존재하는 XR/카메라 실험 설계를 0.9.0 정식 APK 기능으로 간주하지 않았다.

AirDeck은 iOS 앱 한 프로세스 안에서 Steam, Proton/Wine/FEX/DXMT 등의 실행 환경, Steam Input 브리지 및 게임 오버레이를 구성하는 별도 아키텍처다. Steam 실행, 화면 컨트롤, 키보드 오버레이, 일부 성능 HUD, 게임별 Steam 설정 및 외부 게임패드 등은 이미 코드가 있으므로 중복 구현하지 않았다. 누락된 기능 중 iOS 앱만으로 현실적으로 구현 가능한 컨트롤 배치 편집을 추가했다. 계정별 타사 스토어 연동, iOS 시스템 온도·클럭, SteamVR 호스트 기능 등은 API·권한 또는 플랫폼이 없어 이식 가능한 기능이 아니다.

## 기준과 검증 범위

DroidDeck stable 및 기능 근거:

- [공식 0.9.0 릴리스](https://github.com/Droid-Deck/DroidDeck/releases/tag/0.9.0) 및 [공식 릴리스 목록](https://github.com/Droid-Deck/DroidDeck/releases): 조회 당시 최신 정식 릴리스가 0.9.0임을 확인했다. GitHub 상대 날짜 표시는 “2 days ago”였으며 보고서 기준일은 2026-12-26이다.
- 코드 근거: `OnScreenLayout.kt`, `InputLayoutFile.kt`(컨트롤 레이아웃), `StoresPage.kt`(스토어/라이브러리 흐름), `HudMetrics.java`(HUD), `DiscordRpc.kt`(Discord 상태), 릴리스 커밋 `c7231bb6b5937b17510cadb86012bca36dca0b0d`.
- 최신 개발 코드와 stable을 구분하기 위해 `docs/development/android-xr.md`도 확인했다. 문서화된 최신 Android XR·카메라 핸드 트래킹 방향은 실험/개발 단계이며, 정식 0.9.0에 완성 기능이 포함되었다는 근거로 사용하지 않았다.
- AirDeck 검토 파일: `app/Setup.m`, `app/Controls.m`, `app/SteamInput.m`, `app/Games.m`, `app/DeckPad.m`, `app/Gamescope.m`, `app/mangohud/Meter.mm`, `app/OwnGames.m`, `app/Info.plist`, `build.sh`, `README.md`.

## DroidDeck 0.9.0에서 확인한 실제 기능

릴리스 노트의 기능 주장과 관련 실행 모듈·설정을 대조한 결과다. “지원”은 DroidDeck의 Android/Linux 런타임 범위 내 의미이며, iOS 호환을 뜻하지 않는다.

| 기능 | 0.9.0 상태 및 플랫폼 | 코드·릴리스 근거 | AirDeck 대조 |
|---|---|---|---|
| Steam 라이브러리/게임 실행 | Android에서 Linux 런타임 기반 Steam 실행 및 라이브러리 제공 | 게임/스토어 화면 구현 및 릴리스 설명 | Steam 자체 UI와 게임 실행을 이미 통합 |
| 통합 게임 라이브러리 | Steam과 여러 비Steam 게임 소스를 한 라이브러리 흐름에 표시 | `StoresPage.kt`; 0.9.0 노트의 Battle.net/Humble/Nexus Mods 및 라이브러리 개선 | Steam 라이브러리 제공. 타사 스토어 계정 카탈로그 통합 없음 |
| 스토어 설치·업데이트 | 일부 출처에 대해서만 실제 설치/업데이트 흐름. 0.9.0 노트에서 Epic 업데이트를 명시 | `StoresPage.kt`, 릴리스 노트 | 타사 계정/API 연동 없음. Files를 통한 임의 Windows 게임 폴더 복사만 지원 |
| Android 네이티브 앱/Flatpak·Linux 앱 | Android/Linux 기반 실행환경 기능이며 iOS 기능 아님 | DroidDeck 런타임 구조/공식 설치 안내 | 구현 불가한 플랫폼 기능 |
| 화면 가상 컨트롤러 | 컨트롤 배치/레이아웃 파일 기반 구현 및 Android 입력 연결 | `OnScreenLayout.kt`, `InputLayoutFile.kt` | 가상 버튼·스틱·십자키·트랙패드 구현. 기존 배치는 크기/표시 설정 외 편집 불가였음 |
| 제스처 및 멀티터치 | 화면 제스처/입력 경로는 Android 터치 계층에서 처리 | 화면 레이아웃 및 입력 코드 | UIKit 다중 터치로 자체 오버레이 입력 구현. DroidDeck과 동일한 제스처 기능 전체는 아님 |
| Switch Pro 매핑 | 0.9.0 변경사항에서 Pro 컨트롤러 매핑 호환 개선 | 릴리스 노트 및 SDL/Linux 컨트롤러 스택 | GameController의 표준 확장 게임패드 경로는 있으나 기종별 동등 보장은 별도 실기기 확인 필요 |
| 2015 Steam Controller BLE | 0.9.0에서 BLE 지원 추가 | 릴리스 노트 및 Android 입력/SDL 경로 | iOS GameController 공개 입력 API로 연결되는 범위만 가능. 시스템 입력 드라이버와 동등하지 않음 |
| 성능 HUD | 프레임/기기 지표 수집 및 표시 모듈 구현 | `HudMetrics.java` | FPS, 프레임타임, CPU/GPU 부하, 메모리, 배터리 HUD 구현. 온도·클럭은 iOS 제한으로 제공 불가 |
| 센서/기기 모니터링 | Android 센서·시스템 인터페이스에 종속 | HUD/기기 API 경로 | GameController에서 허용하는 모션 데이터만 일부 사용 가능 |
| 저장장치 로딩 개선 | 릴리스 변경사항으로 SD 카드 로딩 개선 | 0.9.0 릴리스 노트 | 외부 드라이브에서 Files를 통해 복사 임포트. 외장 볼륨에 게임을 직접 설치·실행하는 동작과 다름 |
| XREAL One SteamVR | 지원 기기/SteamVR 및 호스트 환경 조건에 종속된 0.9.0 추가 연동 | 릴리스 노트의 XREAL One SteamVR 항목 | iOS 앱에 SteamVR 런타임/드라이버 없음 |
| Discord Rich Presence | 게임 상태를 Discord에 보고하는 기능 | `DiscordRpc.kt`, 0.9.0 노트 | 구현 없음. iOS 백그라운드/Discord 연동 방식과 실제 호스트 게임 상태 제공 경로 설계 필요 |
| 듀얼 스크린 companion | 보조 화면을 별도 기능으로 사용하는 companion 흐름 | 0.9.0 릴리스 노트 | AirDeck에 보조 디스플레이 전용 companion UI 없음 |
| XR/카메라 핸드 트래킹 | 최신 `main`의 실험 설계/개발 코드와 stable 기능을 구분해야 함 | `docs/development/android-xr.md`; 릴리스 노트만으로 stable 완성 여부를 단정하지 않음 | 일반 iOS 앱의 카메라·게임패드 API만으로 SteamVR 입력 장치를 만들 수 없음 |

### 릴리스에서 확인한 주요 변경

0.9.0 노트에서 확인한 것은 듀얼스크린 companion, Machlator, Nexus Mods, Battle.net/Humble 연계, 통합 라이브러리, Epic 업데이트, 2015 Steam Controller BLE, Switch Pro 매핑, XREAL One SteamVR, Discord 상태, SD 카드 로딩 및 런타임 개선이다. 릴리스 노트의 항목은 각 코드 경로가 보이는 범위에서 실제 구현과 대조했다. 이 목록은 Android/Linux 빌드가 제공하는 기능 범위이며 iOS에서 그대로 재현된다는 뜻이 아니다.

## AirDeck의 기존 아키텍처 및 상태

AirDeck은 일반 iOS의 앱 간 프로세스 실행 모델을 우회해 모든 구성요소를 단일 앱 프로세스 안에 연결한다. `Setup.m`은 설정·런처·JIT 흐름을, `Games.m`은 Steam/Proton 게임 시작을, `Controls.m`은 자체 오버레이와 GameController 입력을, `SteamInput.m`/`DeckPad.m`은 Steam 입력 브리지를, `Gamescope.m`은 합성·프레임 및 디스플레이 옵션을, `Meter.mm`는 HUD 데이터를 담당한다. `OwnGames.m`은 Files에서 게임 폴더를 수동 복사해 Steam에 비Steam 게임으로 등록한다.

| 영역 | 실제 구현 상태 | 근거/한계 |
|---|---|---|
| Steam 런처·게임 실행 | 구현됨 | `Setup.m`, `Games.m`; 단일 앱 프로세스 구조 |
| Proton/Wine Windows 게임 | 구현됨(게임별 호환성 제한) | `Games.m`, Proton/Wine/FEX/DXMT 구성. 커널 anti-cheat 등 모든 게임 호환을 보장하지 않음 |
| Steam Input/HID | 구현됨 | `SteamInput.m`, `DeckPad.m`; 게임별 Steam 프로필은 Steam 클라이언트에 위임 |
| 화면 게임패드/키보드 오버레이 | 구현됨 | `Controls.m`; 버튼/스틱/십자키/트랙패드 및 키 오버레이 |
| 화면 오버레이 크기/불투명도 | 구현됨 | `Controls.m`의 옵션 메뉴 |
| 게임별 컨트롤 레이아웃 편집 | 이번 변경 전 미구현, 이번 변경 후 코드 구현(실기기 검증 미완료) | 본 작업의 추가 기능. 전역 키 기반 레이아웃이며 게임별 프로필이 아님 |
| 외부 컨트롤러 | 부분 구현 | `GameController`에서 확장 게임패드 입력을 읽어 AirDeck/Steam으로 합성. 여러 기기별 동등성은 검증 안 됨 |
| Gyro aiming | 부분 구현 | 연결 컨트롤러의 `GCMotion`을 오른쪽 스틱 입력으로 사용. 카메라/VR 포즈 추적 아님 |
| HUD | 부분 구현 | FPS, 프레임타임, CPU/GPU 부하, 메모리, 배터리. iOS가 공개하지 않는 온도·클럭·전력 수치는 없음 |
| 외부 스토어 | 미구현 | 스토어 계정/카탈로그 API 및 다운로드 백엔드 없음 |
| 보조 화면/XR/Discord | 미구현 | 해당 서비스 통신·렌더러 경로 없음 |
| 기기 지원 | 조건부 | README 기준 iOS/iPadOS 26 이상, A15 이상 요구. 실제 설치·실행은 서명, 메모리 entitlement 및 JIT 설정에 좌우됨 |

## 기능 비교·후속 구현표

상태 표기: **VERIFIED** = 실제 실행 시험 완료, **IMPLEMENTED** = 코드 구현 완료·실기기 시험 미완료, **PARTIAL** = 일부 경로만 구현, **BLOCKED** = 플랫폼/외부 구성요소 때문에 현재 iOS 앱만으로 불가, **NOT IMPLEMENTED** = 미구현.

| 기능 | DroidDeck 지원/근거 | AirDeck 상태 | iOS 가능성 및 구현 접근 | API/라이브러리 및 수정 대상 | 우선순위·검증 방법 |
|---|---|---|---|---|---|
| Steam 라이브러리/게임 실행 | 지원; 런처 및 게임 실행 코드 | **IMPLEMENTED** | 이미 구현. Steam 클라이언트가 관리 | `Setup.m`, `Games.m` | 높음; 기존 정상 실행 회귀 테스트 필요 |
| 타사 런처 통합·Epic/GOG 등 계정 연결 | 0.9.0에서 일부 라이브러리/스토어 흐름 및 Epic 업데이트 확인. 모든 상점·게임이 동일하게 지원되는 것은 아님; `StoresPage.kt` | **NOT IMPLEMENTED** | 조건부: 각 업체의 공식 API·OAuth, PC 호스트 또는 명시적 다운로드 권한 필요. iOS에서 임의 PC 클라이언트 실행 불가. 수동 파일 임포트는 대안일 뿐 통합이 아님 | 공식 스토어 API, 안전한 OAuth 백엔드가 선행되어야 함; 추후 `OwnGames.m` 및 별도 서버 설계 | 중간; 공급자별 인증·목록·설치·업데이트 검증 |
| 네이티브 Android 앱/Flatpak | Android/Linux에 종속 | **BLOCKED** | 불가. iOS는 APK/Flatpak 실행 런타임을 제공하지 않음 | 적용 가능한 iOS API 없음 | 낮음; 기능을 만들지 않는 것이 검증 |
| 터치 패드·가상 스틱·버튼 | 지원; `OnScreenLayout.kt` | **IMPLEMENTED** | UIKit 터치 및 자체 입력 브리지 | `UIKit`, `Controls.m`, `SteamInput.m` | 높음; 기존 버튼/스틱 및 Steam 전달 회귀 시험 |
| 버튼 배치·크기 편집·저장 | 지원; `OnScreenLayout.kt`, `InputLayoutFile.kt` | **IMPLEMENTED** (새 코드, 실기기 미검증) | iOS에서 가능. 이번 변경은 기본 컨트롤을 드래그, 정규화 좌표로 저장하는 전역 레이아웃 편집 | `UIKit`, `NSUserDefaults`; `Controls.m` | 높음; 이동 후 재실행/회전·크기 변경 저장 복원, 입력 억제 시험 |
| 게임별 레이아웃 프로필 | 레이아웃 구조는 있으나 본 조사 근거로 모든 게임 자동 프로필 전환을 확정하지 않음 | **PARTIAL** | 가능하나 현재 구현은 전역 레이아웃 한 벌. 게임 ID별 키 저장·로드는 추가 작업 | `NSUserDefaults` 또는 파일 저장, 게임 ID 연결; `Controls.m`, `Games.m` | 중간; 2개 게임별 레이아웃 분리·재시작 시험 |
| 터치 제스처/멀티터치 | Android 터치 입력 코드 | **PARTIAL** | UIKit 다중 터치는 구현되어 있으나 입력 제스처 세트는 다름 | `UIKit`; `Controls.m` | 중간; 다중 동시 버튼, 취소 이벤트, 화면 전환 시험 |
| 외부 Bluetooth 컨트롤러 | 지원; Android 입력 및 SDL 경로 | **PARTIAL** | GameController가 제공하는 컨트롤러만 가능. 모델별 지원·버튼 매핑 차이 있음 | `GameController.framework`; `Controls.m`, `SteamInput.m` | 높음; 실제 기종별 연결/재연결/입력 시험 |
| Switch Pro/Steam Controller BLE | 0.9.0에서 Pro 매핑 및 Steam Controller BLE 변경사항 확인 | **PARTIAL** | GameController 공개 API로 노출되는 기기만 사용 가능. iOS 시스템 드라이버나 임의 BLE HID 권한이 필요한 경로는 제공 불가 | `GameController.framework`; 외부 기기 실험이 필요 | 중간; 지원 iPhone/iOS에서 각 기종별 연결·버튼 시험 |
| FPS·프레임타임·성능 HUD | 지원; `HudMetrics.java` | **PARTIAL** | 기존 구현 유지. 일부 시스템 지표는 iOS 제한 | `Gamescope.m`, `Meter.mm` | 높음; 실제 게임에서 수치 갱신/종료 후 정리 시험 |
| 온도·클럭·전력 | Android 기기 API 범위에서 지표 활용 가능 | **BLOCKED** | 일반 iOS 앱은 다른 프로세스/기기의 이 값에 접근하는 공개 API가 없음. 허위 수치를 노출하지 말 것 | 공개 API 없음 | 낮음; UI에 미지원임을 명시 |
| Proton/Windows 게임 | Android Linux 런타임에서 Proton 사용 | **IMPLEMENTED** (게임별 제한) | AirDeck의 기존 단일 프로세스 빌드·실행 경로. iOS 앱이 외부 프로세스로 실행하는 방식은 아님 | Wine/FEX/DXMT/Mesa 구성; `Games.m` | 높음; 지원 기기에서 게임별 실행·로그 시험 |
| SteamVR/OpenXR/Quest/XREAL/VR 포즈·햅틱 | XREAL One SteamVR 연동은 릴리스 노트에 확인; 나머지는 기기·호스트 의존 | **BLOCKED** | iPhone 앱을 SteamVR/OpenXR 호스트나 Quest 런타임으로 바꿀 수 없음. 외부 Windows PC의 SteamVR와 별도 헤드셋 클라이언트가 대안 | PC 측 VR 서버/SteamVR 드라이버, 헤드셋 공식 앱; iOS에 SteamVR 드라이버 API 없음 | 낮음; 호스트/헤드셋 요구사항 확인 |
| 카메라 핸드 트래킹→SteamVR 가상 컨트롤러 | 최신 `main` 설계와 stable 0.9.0을 구분. 완성 stable 기능이라고 보고하지 않음 | **BLOCKED** | 카메라 프레임 처리만으로도 SteamVR 가상 장치를 iOS 앱에서 등록할 수 없음. 별도 PC Companion/SteamVR 드라이버가 필요 | PC 측 OpenVR/OpenXR 구성요소, 네트워크 프로토콜, iOS 카메라 권한; 현 작업에서는 미구현 | 낮음; 별도 제품 범위로 설계 필요 |
| Discord Rich Presence/플레이 시간 | `DiscordRpc.kt`; 0.9.0 노트 확인 | **NOT IMPLEMENTED** | 조건부. Discord 승인 연동 방식 및 게임 상태 전달 경로 필요. iOS 백그라운드 제한과 앱 전환 정책을 고려 | Discord 공식 SDK/API 확인 후; `Games.m`에서 게임 시작/종료 상태 전달 설계 | 낮음; 실제 Discord 앱에 게임 상태·시간 전달 검증 |
| 두 번째 화면 companion | 0.9.0 릴리스 기능 | **NOT IMPLEMENTED** | 조건부 가능: iPad 외부 화면/멀티윈도우 UI는 만들 수 있지만 일반 iOS에서 별도 Steam 입력 시스템을 보장하지 않음 | UIKit scene/외부 디스플레이 지원; 신규 companion 화면 | 낮음; 지원 iPad/외부 화면 연결 시험 |
| PC Companion 및 PC 프로세스 제어 | Android 앱 자체 기능과 별개 | **NOT IMPLEMENTED** | PC Companion이 있으면 PC 측 게임 상태/스토어 API/입력 처리를 제공할 수 있으나, iOS 앱 단독으로 임의 PC 프로세스 제어는 불가 | 별도 PC 서비스, TLS 인증·페어링·권한 있는 명령 API 필요 | 중간; 명시적 동의·인증·게임 수명주기 통합 시험 |

### DroidDeck에 없거나 이번 조사에서 확인되지 않은 기능

다음은 DroidDeck의 공식 0.9.0 기능으로 검증하지 못했으므로 비교표에서 “DroidDeck 기능”처럼 다루지 않는다: AirDeck의 iOS 단일 프로세스 Steam/Proton 실행 구조, Apple JIT 페어링/LocalDevVPN 흐름, iOS GameController 기반 `GCMotion` 조준 적용, AirDeck 고유의 Files 앱 게임 폴더 복사 방식, AirDeck의 특정 MangoHud iOS 지표 연결. 부재는 조사 범위의 코드·릴리스 근거에서 확인되지 않았다는 뜻이며, 모든 미공개 브랜치에 기능이 전혀 없다고 단정하는 의미는 아니다.

## 이번에 실제 수정한 기능

`app/Controls.m`에 기존 화면 컨트롤의 드래그 배치 및 저장을 추가했다.

- 설정 메뉴에 `Edit touch layout` 토글과 `Reset touch layout` 초기화 항목을 연결했다.
- 편집 중에는 컨트롤을 청록색 강조로 보여주고 드래그된 중심 좌표를 화면 너비/높이에 대해 정규화해 `NSUserDefaults`의 `controlsCustomLayout`에 저장한다. 다음 오버레이 생성에서 저장 좌표로 복원한다.
- 편집 모드에서는 화면 입력 패드 상태를 0으로 게시해 배치 조정 동작이 게임 입력으로 들어가지 않게 한다.
- 편집 모드 전환 시 기존 터치·지연 입력·키 홀드를 정리하여 토글 시점에 따라 게임 입력이 다시 발생하는 위험을 줄였다.
- 레이아웃 키는 기본 컨트롤 생성 시점의 버튼 이름/좌우 기본 위치에서 만들어져, 저장한 컨트롤이 화면 중앙을 넘어 이동해도 좌우 스틱 항목 키가 바뀌지 않는다.
- 새 라이브러리·의존성은 추가하지 않았다. 기존 UIKit 및 Foundation/UserDefaults만 사용한다.

**중요한 범위:** 이번 구현은 전역 컨트롤 레이아웃 한 벌이다. 게임별 프로필, 개별 크기 변경, 모든 버튼을 재배열하는 설정 파일 내보내기는 구현하지 않았다. 초기화는 저장 레이아웃 전체를 지운다.

## 검사 및 테스트 결과

| 검사 | 결과 | 세부 |
|---|---|---|
| 변경사항 검토 | **PARTIAL** | `app/Controls.m` diff 검토. 편집 중 입력 게시 억제, 저장 좌표, 터치 해제 경로 및 레이아웃 키를 확인하고 전환 시 상태 정리 코드를 추가 |
| `git diff --check` | **VERIFIED** | 공백 오류 없음 |
| `bash -n build.sh dev.sh` | **VERIFIED** | 셸 문법 검사 통과 |
| iOS 앱 빌드 (`bash build.sh code`) | **BLOCKED** | 실행 시 `/c/Program Files/LLVM/bin/clang: No such file or directory`. 현재 Linux Sandbox에 `xcodebuild`, Xcode iOS SDK, 프로젝트 설정의 `src/sdks/*.sdk`가 없음. 해당 빌드는 컴파일·링크되지 않음 |
| plist 검사 | **BLOCKED** | `plutil` 실행 파일 없음. `app/Info.plist`를 이 작업에서 수정하지 않았으나 XML plist 검증을 완료했다고 주장하지 않음 |
| Objective-C 컴파일/타입 검사 | **BLOCKED** | iOS SDK 및 컴파일러 도구체인 부재. `clang`도 PATH에 없음 |
| 시뮬레이터/실기기 동작 및 회귀 | **NOT VERIFIED** | iOS 시뮬레이터·iPhone/iPad가 연결되지 않아 편집, 재시작 복원, 터치 입력, 기존 오버레이·Steam 게임 동작을 실행 확인하지 못함 |
| 기존 CI/릴리스 빌드 | **기존 기준만 확인** | 이전 `v0.0.3` CI 성공 이력은 이번 소스 수정의 빌드 성공 증거가 아님 |

따라서 새 레이아웃 기능은 상태 분류상 **IMPLEMENTED**이며 **VERIFIED가 아니다**. 실제 사용자 기기에서 작동하는 것으로 보고하지 않는다.

## 제한사항 및 다음 단계

1. Mac/Xcode 또는 저장소가 요구하는 적합한 iPhoneOS SDK가 있는 환경에서 `bash build.sh code`를 실행하고, Objective-C 컴파일 경고/오류를 수정한다.
2. iPhone과 iPad에서 컨트롤러 메뉴의 편집 모드 진입, 컨트롤 이동, 앱 재시작 후 복원, 화면 크기·회전 변화, 초기화, 취소 터치, 키 오버레이와 실물 컨트롤러 회귀를 시험한다. 필요하면 잘못된 좌표 복원/작은 화면 겹침을 보정한다.
3. 실기기 검증 후에만 `VERIFIED`로 승격한다. 지금은 변경사항이 커밋·푸시되지 않았고 새 릴리스도 만들지 않았다.
4. 타사 스토어 통합을 원한다면 지원 공급자를 먼저 확정하고, 각 공식 API의 OAuth·다운로드 권한 및 게임 파일 실행 라이선스를 검토한다. 임의 스토어 UI를 만든 뒤 작동하는 것처럼 표시하지 않는다.
5. PC 프로세스 상태나 SteamVR 가상 장치가 필요한 기능은 AirDeck 앱 단독 범위가 아니다. 후속 개발은 PC Companion, 페어링/인증, 암호화된 상태 이벤트 프로토콜 및 필요 시 SteamVR 측 드라이버를 별도 구성요소로 설계한다.
6. Xcode가 있는 개발 장비에서 빌드가 통과하기 전에는 코드가 컴파일된 것으로 간주하지 말고, 승인 없이 커밋·푸시·배포하지 않는다.

## 참고 링크

- [DroidDeck 0.9.0 공식 릴리스](https://github.com/Droid-Deck/DroidDeck/releases/tag/0.9.0)
- [DroidDeck 공식 릴리스 전체](https://github.com/Droid-Deck/DroidDeck/releases)
- [DroidDeck 컨트롤 레이아웃 코드](https://github.com/Droid-Deck/DroidDeck)
- [AirDeck 저장소](https://github.com/Megiddo-Cmd/AirDeck)
- AirDeck README의 설치·아키텍처·빌드 요구사항: 저장소 `README.md`
