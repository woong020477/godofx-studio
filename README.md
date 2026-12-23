# GodoFX Studio

Godot용 전투 이펙트 편집기입니다. 베지어 패스로 검광을 그리고, 레이어와 3D 메시를 애니메이션으로 만든 뒤 Godot 장면으로 내보낼 수 있습니다.

![GodoFX Studio에서 편집 중인 리본 검광](docs/preview.png)

## AI와 시작하기 · AI quick start

**[SKILL.md](SKILL.md) · [JSON command manifest](godofx.json) · [Editable example](examples/ribbon.json)**

Any assistant with repository access can start from the root SKILL.md. No vendor login or hidden directory is required. A chat-only assistant can return editable JSON. Running Godot requires a local execution environment.

링크를 읽을 수 있는 AI에는 아래 문장을 전달하세요. 도구별 자동 탐색을 지원하지 않아도 루트 파일만으로 작업 절차를 확인할 수 있습니다.

> https://github.com/woong020477/godofx-studio 의 SKILL.md와 godofx.json을 읽고 원하는 이펙트를 만들어줘. 실행 환경이 있으면 하네스로 검증하고, 없으면 examples/ribbon.json을 바탕으로 편집한 전체 JSON을 줘.

```sh
git clone https://github.com/woong020477/godofx-studio.git
cd godofx-studio
python3 harness/run.py describe
python3 harness/run.py check --json
python3 harness/run.py render examples/ribbon.json
# Optional local video, inclusive source frames
python3 harness/run.py extract local/clip.mp4 --start 44 --end 67
```

Python 3.9 이상과 Godot 4.7.2를 사용합니다. godot 실행 파일을 찾지 못하면 환경 변수 GODOT에 실행 파일 경로를 지정하세요. check는 화면 없이 실행할 수 있습니다. render와 extract는 그래픽 세션이 필요합니다. 영상 분석에는 FFmpeg가 필요합니다.

실행마다 output/ 아래 새 폴더에 effect.tscn, preview.png, report.json을 저장합니다. extract는 tracks.json도 기록합니다. 장면을 다시 불러와 키 시간 순서와 메시 데이터를 검사합니다. 미리보기는 한 프레임이므로 전체 동작은 Godot에서 Slash 애니메이션을 재생해 확인하세요.

**AI 요청 예시**

> godofx-studio 스킬을 읽고 examples/ribbon.json을 복사해 푸른 반달 검광을 만들어줘. F10에서 타격하고 F20까지 잔광을 줄여줘. 하네스로 렌더링해서 장면과 검증 결과를 알려줘.

## 복합 연출과 자동 시각 검수

[아트 디렉팅 가이드](docs/art-direction.md)에 따라 여러 단계의 공격을 독립 실행 가능한 장면으로 만드세요. 아래 명령은 신뢰하는 로컬 장면 코드를 실행합니다. 실제 길이와 예상 타격 프레임으로 숫자를 바꾸세요.

```sh
python3 harness/visual.py local/demo.tscn --frames 180 --fps 30 --beats 60 90 120
```

화면 출력이 가능한 Godot과 libx264를 지원하는 FFmpeg가 필요합니다. output/visual-*/ 아래에 재생 영상, 요약 이미지, 프레임별 PNG와 수치, 판정 보고서를 기록합니다. 정지 화면, 과도한 흰색, 타격 부근의 변화 부족을 검사하고 밝은 화면 경계와 급격한 변화는 경고합니다. 캐릭터 수와 명중 순서는 별도 확인하세요.

## 편집기 실행


macOS에서 Godot 4.7.2로 테스트했다. GodoFX.command를 실행하거나 project.godot을 Godot에서 열고 F5를 누른다. FFmpeg는 영상 비교에만 필요하다.

전체 양손 단검 연출은 Sequencer → Full Cut에서 재생한다. 자세한 조작법은 [전체 연출 안내](sequence/README.md)에 있다. 빠른 섬광을 포함한다.

## 영상 분석과 AI 교환

1. Texture Lab → Reference 또는 Sequencer → Reference Lab → Import video에서 로컬 MP4, MOV, MKV, WebM을 연다. FFmpeg의 showinfo와 fps_mode passthrough가 필요하다. 원본 시각을 첫 프레임 기준으로 기록하고 가로 최대 960px의 JPG를 프레임마다 생성한다. 긴 영상은 디스크 여유를 확인한다. Show captures로 앱 데이터 폴더 안의 해당 캐시를 열 수 있다.
2. 좌우 방향키, 번호 입력, 그래프 드래그로 원본 프레임을 고른다. Prev peak와 Next peak는 변화량이 3을 넘는 국소 최대점을 찾는다. 96×54 축소 화면에서 평균 밝기, 밝기 218 초과 비율, 직전 프레임과 RGB 절대 차이 평균을 계산한다. 변화 중심은 좌상단 기준 정규화 좌표다. 카메라 이동과 장면 전환도 반영되며 인물이나 관절을 추적하지 않는다.
3. Sync to stage는 시각상 가장 가까운 30fps 편집 프레임으로 이동한다. 편집 범위는 F0~599이다. 그 이후도 분석 및 캡처는 가능하다. 긴 영상 후반을 트랙에 적용하려면 해당 부분을 별도 클립으로 잘라 가져온다.
4. In과 Out에 원본 프레임 번호를 입력하고 AI kit ZIP을 누른다. 양 끝을 포함한 JPG와 frames.json, prompt.txt가 들어간다. 직접 선택한 AI에 필요한 자료만 전달한다. 외부 API 호출이나 자동 업로드는 없다.
5. AI의 응답을 붙여 넣거나 Open JSON으로 열고 Validate → Apply로 적용한다. 아래 예시는 F44를 포함한 영상에 쓴다. 프레임 번호는 원본 기준이다. 전체 8트랙 한도 안에서 Burst, Ring, Flash, Trail을 추가한다. 기본 프로젝트에는 두 자리가 남아 있다. Undo로 일괄 취소한다.

```json
{"events":[{"frame":44,"kind":"Ring","x":0.63,"y":0.46,"power":1.2,"color":"a8edff"}]}
```

## 캐릭터 분리와 메시 자동 생성

1. Reference Lab에서 영상을 열고 In과 Out을 정한다. Separate FX를 누르면 선택 구간을 컴퓨터 안에서 처리한다. 먼저 20~30프레임으로 시험한다. macOS의 Swift 실행 환경과 Vision을 쓸 수 있으면 인물 분할을 적용한다. 사용할 수 없으면 밝기, 색 대비와 프레임 차이로 추정한다. 판정 방식은 오른쪽 아래에 표시된다.
2. Overlay의 민트색은 캐릭터 후보, 주황색은 효과 후보다. Character와 Effects에서 따로 검토한다. Light를 올리면 밝은 영역 위주로 남는다. 조정 후 Separate FX를 다시 누른다. Paint actor, Paint FX, Erase를 고르고 정지 화면에서 왼쪽 버튼으로 칠한다. 놓을 때 해당 프레임의 윤곽선을 다시 계산하고 저장한다. 같은 Light 값으로 다시 처리해도 교정한 프레임은 유지된다.
3. 현재 프레임부터 Out까지 최대 28장을 편집하려면 3D → Lab을 누른다. 기존 작업은 Undo로 복구한다. Contour는 닫힌 베지어 패스의 앞면과 뒷면을 삼각형으로 나누고 옆면으로 연결한다. Mask에서 앵커와 핸들을 편집하고 3D mesh에서 Depth로 두께를 조절한다. Grid로 옆면을 확인한다. F1부터 원본 한 장당 키 하나가 들어간다. 같은 ID의 연속 마스크는 Linear로 보간하고 큰 변화나 삼각분할 실패 시 이전 형태를 유지한다. Hold로 바꾸면 해당 레이어의 중간 형태를 끈다. F0과 F29 및 남은 구간은 비운다. 편집본은 Save as와 Texture Lab의 TSCN을 사용한다.
4. Reference Lab의 TSCN은 In부터 Out까지 원본 시각을 사용해 자동 생성한 메시를 직접 저장한다. 같은 효과가 이어지는 25ms 초과 간격에만 유효한 중간 메시 키를 추가한다. 기본 두께는 0.045이고 각 윤곽의 대표 색을 정점에 기록한다. Texture Lab에서 추가로 수정한 키는 이 경로에 반영되지 않는다. 긴 구간은 메시 수에 비례해 메모리와 파일 크기가 커진다.
5. AI kit ZIP에는 현재 분리한 프레임에 한해 separation 폴더에 라벨 PNG와 베지어 JSON이 추가된다. 라벨의 8비트 픽셀 값은 배경 0, 캐릭터 1, 효과 2다. JSON의 점은 850×425에 종횡비를 유지해 맞춘 캔버스의 앵커, 진입 핸들, 진출 핸들 순이다.

분석용 마스크는 최대 384×216이다. 프레임마다 면적이 큰 외곽선 8개를 각 24개 이내의 앵커로 근사한다. Track IDs에서 L은 편집 레이어, #은 분석 구간 안의 추적 번호다. 위치와 이동량, 경계 상자 겹침, 크기, 방향, 색을 비교해 같은 효과를 연결한다. 한 프레임이 누락되면 빈 레이어가 남아 있는 경우에 한해 다시 연결한다. 분기와 합류가 있으면 ID가 바뀌거나 서로 다른 효과가 한 ID로 이어질 수 있다. 작은 불꽃, 내부 구멍, 화면 전체를 덮는 섬광은 생략되거나 채워질 수 있다. 캐릭터와 광선이 겹치거나 배경이 밝으면 오분류가 생길 수 있다. 메시 두께는 사용자가 정하며 실제 공간 깊이와 가려진 부분은 복원하지 않는다.

## 3D 메시 선택

Texture Lab → 3D mesh에서 오른쪽 Grid 왼쪽의 Ribbon 목록을 연다. Ribbon, Blade, Wave, Tube는 베지어 경로를 따라간다. Ring, Spiral, Funnel, Sphere, Torus는 자체 중심축을 사용한다. Grid로 격자를 확인하고 Span으로 폭이나 단면을, Tilt와 Turn으로 미리보기 각도를 조절한다. Depth와 Bank는 형태에 따라 적용된다. Save as로 형태를 포함한 편집 설정을 저장한다. Mesh .tres는 메시만, TSCN은 1초의 메시와 텍스처를 저장한다. 추적한 Contour는 초당 60번, 일반 구성은 초당 30번 샘플링한다.

## 첫 참격 만들기

1. Amethyst, Glacier, Solar ink 중 하나를 선택한다. F10은 중심광과 별빛이 겹치는 구간이다.
2. 타임라인 왼쪽의 점으로 표시를 전환한다. 막대 중앙을 끌면 이동하고 양 끝을 끌면 길이가 바뀐다. 숫자가 큰 레이어가 위에 합성된다. 최대 8개다.
3. 오른쪽에서 브러시 종류, 색, 합성 방법과 강도를 조절한다. Grain과 Seed는 주로 붓결과 파편에 적용된다. Bend는 호의 반각, Angle은 합성 화면 회전, Tilt와 Turn은 3D 미리보기 회전이다.
4. Space로 재생하고 방향키로 프레임을 이동한다. 한 루프는 30fps에서 1초다. F0과 F29는 투명하다.
5. Composite에서 Export PNG를 누르면 1536×768 투명 합성 이미지가 저장된다. UV strip과 3D mesh에서는 메시용 평면 텍스처가 저장된다. Flipbook은 현재 방식의 512×256 셀 30장을 가로 6칸 세로 5칸 순서로 저장한다.
6. Mesh .tres로 내보낸 ArrayMesh는 UV를 포함한다. Godot MeshInstance3D에 지정하고 재질을 Unshaded, Transparency Alpha, Cull Disabled로 설정한 뒤 UV strip을 Albedo에 연결한다. 미리보기 회전과 재질은 메시 파일에 포함되지 않는다.
7. 보이는 프레임에서 Apply to trails를 누르면 UV 한 장을 모든 기존 Trail에 적용한다. 두 손이 교차하거나 급회전하면 리본이 접힐 수 있다. 필요하면 Length를 줄인다. 시퀀서에서 Undo로 적용을 취소할 수 있다.

Texture Lab의 Save as는 편집 가능한 합성 설정을 저장한다. Sequencer의 Save as는 적용된 텍스처를 포함한 트랙을 저장한다. 두 JSON 형식은 별개다. 예제 slash.json은 Texture Lab에서, dual.json은 Sequencer에서 연다. 영상은 저장하지 않는다. Reference Lab에서 영상을 다시 선택하면 이전 캡처와 분석을 재사용한다.

## 자유형 패스와 마스크

1. 타임라인에서 레이어를 고른 뒤 Composite에서 Pen을 켠다. 빈 곳을 클릭하고 드래그해 핸들을 만든다. 점이 두 개 이상이면 해당 브러시가 새 선을 따라간다. Shift를 누르고 점을 끌면 접혀 있는 핸들을 꺼낼 수 있다. Alt 또는 Option을 누르고 핸들을 끌면 한쪽만 수정한다. 점을 우클릭하면 삭제한다.
2. Mask를 켜고 세 점 이상을 찍으면 영역이 닫힌다. Invert는 안팎을 바꾼다. 오른쪽 숫자는 경계 흐림 폭이다. Pen이나 Mask를 다시 누르면 편집선만 숨겨진다. Clear는 선택한 도구의 도형과 해당 도형의 키 전체를 지운다. Undo로 복구할 수 있다.
3. 레이어마다 열린 패스 하나와 닫힌 마스크 하나를 각각 최대 24개 점으로 편집할 수 있다. 좌표는 850×425 캔버스 기준이다. 직접 그린 패스는 3D 메시의 중심선으로도 사용할 수 있다. Pen과 Mask 편집은 Composite 화면에서 진행된다.

## 레이어별 애니메이션

시간 눈금을 눌러 프레임을 선택한다. 재생 바의 속성 목록에서 Opacity, Width, Offset, Grain, Seed, Feather, Path, Mask, Color 중 하나를 고른 뒤 + Key를 누른다. 다른 프레임에서 같은 속성을 수정하면 자동으로 키가 생긴다. 첫 키를 만들기 전에는 전체 구간에 적용된다. 속성별 Linear, Smooth, Hold를 선택할 수 있다. 모양의 점 개수가 다르면 다음 키까지 이전 모양을 유지한다.

마름모를 좌우로 끌면 시점을 바꾼다. 해당 프레임에서 − Key를 누르면 키가 삭제된다. 클립 중앙을 끌면 레이어의 모든 키가 함께 이동한다. 끝을 끌어 자를 때는 키 시점이 유지된다. 기본 브러시의 등장과 소멸은 키와 함께 적용된다. Bend, Angle, Twist, Tilt, Turn은 전체 설정이다.

Texture Lab에서 examples/contour.json을 열면 S자 패스와 움직이는 마스크, 폭 키를 확인할 수 있다. 이전 ink1 파일도 열 수 있다. 저장은 ink2 형식이다.


## 베지어 리본 메시

1. Texture Lab의 Open에서 examples/ribbon.json을 연 뒤 3D mesh와 Grid를 누른다. 시간 눈금을 F6에서 F15까지 끌면 메시와 중심선이 변한다. Grid는 미리보기용 보조선이다.
2. 새 장면에서는 Pen으로 두 점 이상 그린다. 첫 유효 패스가 기본 중심선이다. 여러 패스 중 하나를 고정하려면 해당 레이어를 선택하고 3D mesh에서 Use path를 누른다. Auto로 해제한다. 패스가 없으면 기본 호를 쓴다. 레이어 표시 여부와 중심선 선택은 독립적이다.
3. Depth는 Z축으로 솟는 높이, Bank는 양쪽 끝을 반대 방향으로 비트는 각도, Span은 전체 폭이다. Tilt와 Turn은 미리보기 회전이다. 깊이와 폭은 전체 프레임 공통이다. 경사가 급한 곳에서는 자동으로 폭을 줄인다. 자기 교차와 급격한 방향 반전에서는 면이 겹칠 수 있다.
4. 패스가 있는 경우 UV strip은 중심선을 따라 펼친 텍스처다. 하나의 리본이 모든 레이어를 공유하며 마스크와 다른 패스는 리본 영역 안에 투영된다. 멀리 떨어진 패스는 별도 메시로 나눠 저장한다.
5. Mesh .tres는 현재 프레임의 정적 ArrayMesh를 저장한다. 같은 프레임의 UV strip PNG를 함께 사용한다. 애니메이션 편집은 Save as로 JSON에 보존한다.

## 단일 장면 내보내기

Texture Lab 상단 TSCN 버튼으로 저장한다. 현재 합성의 F0–29를 30fps로 렌더링한다. 1536×768 RGBA 텍스처, 프레임별 메시, 재질과 AnimationPlayer가 장면 안에 들어간다. Studio, FBX, 별도 PNG가 필요 없다. 기준 패스 및 깊이와 비틀림은 메시로 반영되고 편집용 그리드와 미리보기의 Tilt, Turn은 제외된다.

내보낸 .tscn을 Godot 4.7.2 프로젝트에 복사한다. F6 단독 실행 시 내장 스크립트가 카메라를 만든다. 다른 장면의 자식으로 배치하면 게임 카메라를 사용한다. Slash 애니메이션이 1초마다 반복된다. 한 번만 재생하려면 AnimationPlayer에서 Slash의 반복을 끈다. 게임에서 효과를 회전하거나 확대할 때는 GodoFX 루트를 조절한다.

각 프레임마다 메시와 재질을 교체하므로 중간 포즈는 보간되지 않는다. 모든 RGBA 값이 0인 외곽을 프레임별로 잘라내고 선형 필터용 여백과 UV 보정을 적용한다. 이미지 크기를 축소하지 않는다. 예제의 RGBA8 텍스처 데이터는 135 MiB에서 34.34 MiB로 줄었다. 실제 절감량은 이미지에서 효과가 차지하는 면적에 따라 달라진다. 같은 PackedScene을 한 번 로드해 여러 번 instantiate()하면 재질과 텍스처가 공유된다. 각 인스턴스의 AnimationPlayer는 개별적으로 pause(), play(), stop()을 사용할 수 있다. 내장 스크립트에서 advance()를 호출하므로 외부에서 중복 호출하지 않는다. 편집을 계속하려면 Save as로 JSON도 저장한다. 장면은 이펙트 단독이며 캐릭터와 전투 시퀀서는 포함하지 않는다.

## 3D 레퍼런스 검수

`python3 harness/references.py stone floor`로 Poly Haven의 재질을 검색합니다. [예시 파일](examples/ember-references.json)에 출처, 관찰 사항, 적용 방식과 확인할 항목을 기록하세요. visual.py에 `--references examples/ember-references.json`을 추가하면 review.html에 참고 링크와 실제 렌더 프레임이 함께 표시됩니다. 고정 카메라 장면에서는 `--angle -38 --focus 0 1.55 0`처럼 카메라의 회전 각도와 기준점을 지정할 수 있습니다. [검수 가이드](docs/art-direction.md)를 참고하세요.
