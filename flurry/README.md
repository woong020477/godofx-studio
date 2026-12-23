# Afterglow · F44–67

Godot 4.7.2에서 project.godot을 열고 flurry/stage.tscn을 F6으로 실행한다. Space로 정지, 방향키로 프레임 이동, S로 ¼배속, V로 효과 켜기와 끄기, C로 측면 확인을 할 수 있다. 측면은 3D 메시만 검사하도록 화면 섬광과 불꽃을 끈다.

Studio의 Sequencer → Open → flurry/Afterglow.json을 선택하면 F44–67을 반복한다. Afterglow 동작을 반영한 Parallax FBX의 재생 시점, 카메라, 양손 잔상의 길이와 세기를 편집할 수 있다. Texture Lab의 Silk.json은 무기용 붓결이다. 큰 검광에는 flurry/silk.png를 사용한다. 기존 Cut0–2와 waves는 이전 비교용 자료다.

sweeps.gd에서 각 검광의 3D 베지어 제어점, 회전각과 타이밍을 지정한다. 오른손, 왼손, 오른손 순으로 레이어 표시 여부에 연동된다. slash.gdshader에서 회전하는 메시의 표적 쪽 정점과 발광을 조절한다. 표적의 반응과 접점은 F50, F57, F62에 연출용으로 지정했다. 충돌 판정이나 음향은 포함하지 않는다. impact.gd는 화면 섬광, 돌진선과 파편만 담당한다.

이 장면은 Studio 프로젝트 안에서 실행한다. 게임 빌드로 내보낼 때는 모든 리소스와 *.json을 포함한다.

Blender의 Afterglow Cut 액션은 30fps이며 Blender 45~68이 영상 F44~67에 대응한다. 골반 회전과 척추 굽힘, 어깨와 손목 회전은 FBX에 베이크했다. 회전 중 체공과 F67 도약 높이는 골반에 기록했다. 전진 이동과 카메라 추적, 표적 반응은 Godot의 stage_set.gd에서 더한다. path.json은 같은 골격에서 샘플링한 양손의 칼끝과 손잡이 위치다.
