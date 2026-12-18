# 灰线 · 隔离外环

独立的单人 Godot 第一阶段试玩版。启动文件为 Play.cmd。已在本机 Godot 4.7.2、Forward+、RTX 2060 下验证。压缩包仅含工程和运行资源，解压到可写目录，首次导入会稍久。其他电脑可用 Godot 4.7.2 导入 project.godot 并按 F5。

## 游戏画面

![第一阶段主菜单](preview/title.png)

| 城市战斗 | Tab 战况 |
| --- | --- |
| ![城市街道](preview/battle.png) | ![角色与装备](preview/tab.png) |
| ![社区诊所](preview/clinic.png) | ![破门者首领战](preview/boss.png) |

[查看设施实机图集](preview/facilities/index.html)

## 游戏特点

- 三阶段远征的第一阶段，576 米城市路线与遭遇值共同决定首领登场。
- 三种初始武器、五件主动道具、七件特殊被动、属性与枪械配件，以及三种可挂在胸前的投掷物。
- 可探索诊所、维修站，沿途包含可选精英战、随机事件、商人和资源补给。
- 自带可运行的 Godot 工程，以及流程测试脚本。

## 第一次玩

在主界面点击三把起始装备和五件主动中的各一件。推荐先选脉冲投射器与战术墨镜。按 Enter 进入固定种子 38016，第一次事件为救护车。选择「随机路线」会改变街区、敌人、物资与事件，关键节点位置固定。主街向北，侧街可绕路返回。全程 576 米，击杀普通敌人 +1 遭遇值，精英 +20，完成事件 +15。没有角色等级、局外解锁和无尽续关。

| 按键 | 动作 |
| --- | --- |
| WASD、空格、Shift | 移动、跳跃、冲刺 |
| 左键、右键、R | 射击、瞄准、换能。换能条进入蓝区再按 R 提前完成，强化接下来 5 发 |
| Q | 击杀充满后发动主动。武士刀用左键挥击，右键收刀。激光与刀可再按 Q 提前结束 |
| E | 靠近并面向物资、行商、事件或闸机交互。菜单可点选，也支持对应数字键 |
| 低头、左键、G | 用视线指向挂件查看名称，左键选中。抬头按 G 快投，长按预瞄，右键取消。空位自动拾取，满载后 E 替换 |
| Ctrl、F | 获得义腿后解锁滑铲，获得义手后解锁钩锁。空格取消牵引 |
| 按住 Tab | 暂停，查看地图、旧币、遭遇值、主动、被动及三格挂具。悬停查看属性与搭配，松开恢复 |
| Esc、F2、F3、M、F11 | 暂停或返回、镜头强度、画质、静音、全屏 |

左上方由上至下为生命、护甲和充能。取得板甲或纳米机器人之前护甲条隐藏。没有声纳时不显示雷达。

## 沿途地标

- 约 42 米，主路右侧领取第一件被动和手雷。72 米处左转可进诊所，击败精英后在里面找金色补给。
- 312 米处右侧可进维修站。约 337 米处西侧巷口有拖链者，击杀可替换主动。主动槽只有一个，替换会保留充能。
- 421 米处选择事件。警报结束后回原地按 E 回收。电台任务需先到北侧开关再返回。污染样本牺牲生命上限。
- 499 米处交易，544 米处补满一次主动。若不足 100 遭遇值，留在引道处理增援。靠近中央闸杆按 E 确认进入首领战。
- 破门者压肩时看地面红线，冲撞前侧向避让，诱导它撞水泥岛。撞柱硬直时直击伤害提高 50%。生命低于 55% 呼叫两翼援军并开始连续冲撞。
- 胜利领取纪念道具后结束，未领取也可跳过。R 同种子重试，Enter 新局，T 回标题。物资不带到下一局。

## 测试与范围

tests/smoke.gd 覆盖 25 个流程检查。tests/road.gd 从入口模拟向北行走、自动瞄准、交易和实战过闸，测试角色未获得无敌或额外物资。tests/review.gd 用预设状态生成 preview 下的截图，截图中的库存和进度用于展示。可用 Godot 参数 --headless --path . --script res://tests/smoke.gd 或 --headless --path . --script res://tests/road.gd 复测，截图脚本需图形模式。

主街和两座可进入建筑构成一个可折返的原型街区，暂不封闭已走过的分岔。现有武器共享主体模型，挂具、刀、行商与首领外观采用原型资产。实际时长、难度、打击感仍需玩家验证。没有第二关。原 Greyline 工程独立保留。

## 项目结构

| 路径 | 内容 |
| --- | --- |
| project.godot、main.tscn | Godot 工程与启动场景 |
| game.gd | 游戏流程、战斗、经济、事件及首领 |
| city.gd | 随机街区与交互设施 |
| horde.gd | 感染者渲染 |
| gear.gd | 主动、被动道具与实体挂具 |
| hud.gd | 极简 HUD、商店及 Tab 界面 |
| art/、addons/ | 运行素材、反馈组件与第三方许可文件 |
| tests/ | 自动流程验证及截图工具 |
| preview/ | 实机截图 |

## 资源与许可

- [Poly Haven](https://polyhaven.com/license) 的 CC0 资源包括 modular_factory_facade、modular_urban_apartments_facade、concrete_road_barrier_02、covered_car、trashbag、metal_trash_can、worn_asphalt、road_damaged_clean、cracked_concrete、rusty_painted_metal 和 overcast_industrial_courtyard。公园树冠来自此前本地素材 assets/surfaces/canopy.png。
- [Mint 感染者](https://mint.gg/free-3d-models/collection/zombies-skeletons-and-undead/realistic) 和 [Mint 科幻道具](https://mint.gg/free-3d-models/category/sci-fi) 的 CC0 模型。使用 realistic-zombie-man、zombie-office-worker、zombie-woman-character、crawling-zombie、sci-fi-energy-blaster-pistol、sci-fi-energy-cell、sci-fi-supply-box。对网格进行了减面、合批及动态姿势处理。
- [SimpleFPSController](https://github.com/majikayogames/SimpleFPSController) 的步态参考与贴花场景、贴图和对象池改编，CC0。场景已改为本地相对资源树，池按场景管理并跟踪区块卸载。
- [Whumpkit Lite](https://github.com/pnscripts/godot-whumpkit-lite) 的 3D 震动与组件基类，MIT。修改了依赖路径，使用独立取样相机。
- [Kenney Starter Kit FPS](https://github.com/KenneyNL/Starter-Kit-FPS) 的移动惯性、落地缓冲参考和音效，MIT。许可副本位于 addons/greyline_fps/vendor。环境风声为程序合成。
- 用户提供的两段音频单独管理，公开发行前需另行确认使用权限。

