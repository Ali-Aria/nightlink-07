# 墙上的末班车 · NIGHTLINK 07

驾驶一节磁悬浮末班车穿过港城，在栖桥站接上六位乘客。信号发生故障后，选择急坡线或海湾线，再沿半径 93 米的弯轨驶上大厦外墙，停在高 463 米的天际站。

[制作提示词与三次追加要求](PROMPTS.md) · [Godot 工程](game/project.godot) · [Blender 源模型](art/Nightlink07/Tern07.blend)

![高架试车](checks/display_driving.png)

## 运行

1. 下载或克隆完整仓库，保留 `game/` 下的目录结构。
2. 用 Windows Godot 4.5.1 Stable Mono 导入 [game/project.godot](game/project.godot)。项目采用 GDScript 和 Forward+，使用本地 GLB、WAV、SVG 与着色器。
3. 首次导入结束后按 F5 启动。按住 **W** 发车，按 **Esc** 查看驾驶指南。

工程已包含全部运行资源。只有重新生成列车和音频时才需要 Blender 或 Python。仓库提供 Windows 导出预设，若需构建可执行文件，请在仓库根目录创建 `windows/`，用匹配的 Godot 导出模板导出 Windows Desktop 预设。

## 驾驶

| 操作 | 按键 |
| --- | --- |
| 牵引，松开惰行 | W 或 ↑ |
| 常用制动，按住停车 | S 或 ↓ |
| 紧急制动 | 空格 |
| 以 4.5 km/h 微动对位 | Shift + W |
| 停稳后切换前进和倒车挡 | X |
| 选择急坡线或海湾线 | A 或 ← 选左，D 或 → 选右 |
| 按住侧看，松开恢复跟车 | C |
| 隐藏或恢复界面，行车继续 | F2 |
| 暂停与驾驶指南 | Esc 或 F1 |
| 切换静音 | M |
| 重开，保留声音偏好 | R |

左下方的白色数字表示车速，琥珀色三角标出当前限速。右下方显示目的地和距离。持续超速约 1.85 秒或超出限速 14 km/h 以上会触发保护制动。

### 栖桥站接客

距站约 158 米时，右下方出现停车尺。白线表示车位，橙点表示此刻按住 S 的预计停车位置。**橙点进入绿色带时按住 S**。列车中心在站台中心前后 3.2 米内，松开牵引、车速低于 0.18 m/s 并停稳 0.55 秒后，车门自动开启。六位乘客上车后，松开再按住 W 关门发车。

![栖桥站开门](checks/long_boarding.png)

### 道岔选线

在分流点前 12 米锁定线路。锁闭前可以改选，以不超过 45 km/h 的速度通过锁闭点。

| 选择 | 岔道长度 | 分段限速 | 上墙弯轨限速 | 垂直段限速 | 垂直段满速制动距离 |
| --- | ---: | ---: | ---: | ---: | ---: |
| A 急坡线 | 1,160 m | 35–63 km/h | 46 km/h | 38 km/h | 约 18 m |
| D 海湾线 | 2,165 m | 55–88 km/h | 54 km/h | 59 km/h | 约 43 m |

漏选或超速入岔会进入待避段。用 S 停稳，按 X 换向，再按住 W 退回。到达锁闭点前 48 米处时列车恢复前进挡，重新按 A 或 D 选路。

### 天际站停车

上墙时继续用 W 控制牵引，镜头逐渐移向车侧。天际站允许的停车偏差缩小到 **±1.65 米**。停稳开门后显示行车时间、偏差与失误次数。按 R 可清空行程、选线、车门及乘客状态，重新出发。

越站时先制动到零，按 X 换向，用 W 退回，接近停车点后用 Shift + W 微动，再按 S 停稳。带速通过或停在范围外都无法完成停靠。

| 上墙 | 终站停车尺 |
| --- | --- |
| ![上墙](checks/short_wall.png) | ![垂直停车](checks/short_precision.png) |

## 源码与资产

| 位置 | 内容 |
| --- | --- |
| [game/src](game/src) | 线路、驾驶、跟车镜头、乘客、车门、场景、音频和仪表的 GDScript 脚本及实时着色器 |
| [game/assets/Nightlink07](game/assets/Nightlink07) | 游戏直接加载的列车 GLB、图标和 13 个音频文件 |
| [art/Nightlink07](art/Nightlink07) | Blender 5.2.5 LTS 列车源文件、建模导出脚本和音频合成脚本 |
| [checks](checks) | 两线回放、越站恢复、边界与视线抽查、界面操作和 Blender 枢轴核对脚本，以及四张游戏实机截图 |

车体在 Blender 中朝 +Y，导入后车头朝 Godot 的 −Z。车壳、两组转向架和八扇门各自独立。转向架枢轴相距 8.552 米，随前后两处轨道切线转动。右侧四片车门打开时先外移再沿车身滑动。

[build_train.py](art/Nightlink07/build_train.py) 需要在 Blender 中运行，会覆盖同目录的源模型及游戏中的 GLB。[soundscape.py](art/Nightlink07/soundscape.py) 使用 Python 和 NumPy 重新合成配乐和音效。手动修改资产后，请先备份再重新生成。

## 测试与限制

在 Windows、Godot 4.5.1 Stable Mono、Forward+ 和 RTX 3060 Ti 上，使用独立测试脚本向运行中的游戏发送键盘输入。急坡线的行车时间为 4 分 36.02 秒，终站偏差 0.033 米。海湾线为 4 分 45.78 秒，偏差 0.026 米。两次越站并从待避段退回后也可完成关卡。越站后按 R 已验证可以清空行程。

上述时间来自熟悉路线后的键盘回放。初次盲玩 4–6 分钟是设计目标，尚未安排真人盲测。两条线路均在画面调整后用固定步长复测，固定步长下的游戏内时间与现实耗时不同。

在仓库根目录打开 PowerShell。把 `$godot` 设为本机的 Godot 控制台程序绝对路径后，可运行以下命令。

```powershell
$game = (Resolve-Path -LiteralPath '.\game').Path
$test = (Resolve-Path -LiteralPath '.\checks\drive_test.gd').Path
& $godot --version
& $godot --headless --path $game --import
& $godot --path $game --script $test -- short
& $godot --path $game --script $test -- long
& $godot --headless --path $game --fixed-fps 12 --script $test -- recovery
& $godot --headless --path $game --fixed-fps 12 --script $test -- restart
```

窗后空间与水面倒影使用近似算法，车窗反射分段刷新。人物和远景做了简化，快速转弯时细小反光可能有轻微拖影。中文界面使用系统字体，字形和间距因设备而异。其他平台与硬件尚未验证。
