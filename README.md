# Layout Preset (macOS)

SwiftUI 기반 macOS 앱으로, 실행 중 창 배치를 저장하고 복원합니다.

현재 버전은 모니터 구분 없이 **전체 창 배치 1개**를 통합해서 저장/복원합니다.

## 포함 기능

- 현재 실행 중 창 상태(위치/크기) 전체 저장
- 저장한 레이아웃 불러오기/복원
- 저장한 레이아웃 삭제
- 저장한 레이아웃 새로고침

## 실행 방법

```bash
cd /Users/tk/Desktop/project/layout-preset
swift run
```

## 동작 방식

- 저장 시 현재 열려 있는 모든 창을 `하나의 레이아웃`으로 저장
- 복원 시 저장된 레이아웃의 창 정보를 기반으로 모든 창 복원

## 권한

다른 앱 창을 읽고 이동하려면 **시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용(접근성)** 에서
`LayoutPreset`를 허용해야 합니다.

## 저장 위치

`~/Library/Application Support/LayoutPreset/layouts.json`

## 단축키

- `⌘ S`: 현재 창 배치 저장
- `⌘ R`: 레이아웃 새로고침
- `⌘ O`: 선택한 레이아웃 복원
