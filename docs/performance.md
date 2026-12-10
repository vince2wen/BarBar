# 怎样测 BarBar 的速度和内存

“缓存几张缩略图”和“整个 App 占了多少内存”是两件事。BarBar 只为屏幕上看得到的卡片请求截图，同时最多两张。缓存按每张图的实际每行字节数 × 高度计费，合计上限 **4 MiB**（4,194,304 字节）。可见窗口多时先降低分辨率，再按真实大小检查是否能放下。切到列表、管理页或收起面板都会清空预览；已发出的截图可以完成，但不能把晚到的结果放回已清空的缓存。

AppKit、字体、图层、正在交付的截图和系统服务不由这份缓存管理。不要把 4 MiB 当成整个进程、显存或 WindowServer 的上限。收起后，文字和窗口目标最多再留约 25 秒，方便很快再次展开；要求系统分配器立刻把释放的内存还给操作系统，也不是检验缓存是否清空的办法。

## 测正在使用的 App

在项目根目录运行下面两行。第一行确认只有一个正在运行的 BarBar；如有多份，选择你要测的 PID，替换第二行的命令替换部分。

```sh
pgrep -lx BarBar
Tests/performance.sh monitor "$(pgrep -x BarBar)" 121 500 > /tmp/barbar-memory.csv
```

这会每 500 毫秒采一次，共约 60 秒。可以收起一段时间，展开列表或横向卡片、来回滚动，再收起至少 25 秒。CSV 只记录数字，不存标题或画面。看 `phys_bytes / 1048576` 得到 MiB；`panel_onscreen` 标记采样当时是否有切换面板；`lifetime_peak_phys_bytes` 包括监测开始之前的峰值。不要用 RSS 代替物理占用作前后对比；[Apple 对 memory footprint 的解释](https://developer.apple.com/videos/play/wwdc2021/10180/?time=776)说明了两者为何不同。

如果要把整进程内存当作回归门槛，可以自行设定预算，例如：
```sh
FOOTPRINT_LIMIT_MIB=32 Tests/performance.sh monitor "$(pgrep -x BarBar)" 121 500 > /tmp/barbar-budget.csv
```
采样期间任一点的物理占用超过指定值，监测器退出码是 3，CSV 仍会保留；不会强杀或重启 BarBar。32 只是示例，不是产品承诺，采样间隔之间的瞬间峰值也可能漏掉。

## 分开复测“打开”和“换图”

在有图形会话的 Mac 上运行。面板测试不显示第二个切换器，不移动鼠标，不激活其他 App。

```sh
# 读取当前勾选的真实 App，列表从调用展开到出现可点击行；不计用户设置的延迟和动画。
Tests/performance.sh panel --tracked-list 32 0 > /tmp/barbar-open.csv

# 用同样的卡片和每轮不同的真位图测试 UI；0 是列表、1 是横向卡片。
Tests/performance.sh panel 6   32 1 > /tmp/barbar-grid-6.csv
Tests/performance.sh panel 128 32 1 > /tmp/barbar-grid-128.csv
```

`show_retained` 是刚收起又展开，`show_expired` 是文字缓存已过期，需要重新向正在运行的 App 读取窗口；`show_first` 单列，不混进热态数据。`preview` **只计**新图交给界面后到更新回调返回，不包含系统截图或显示器合成；`requested` 是该轮实际交付的新图数，`rows` 是实际创建的视图数。测试检查每张新图确实装到了对应的卡片，还会滚到底部和顶部检查点击目标。比较修改前后时，保持同一显示器、应用选择和窗口数量，指定 `SOURCES_DIR=/绝对路径/到/旧版/Sources` 运行同一脚本，并交替先后顺序。

## 验证截图和缓存上限

以下命令需要 macOS 14+ 以及执行终端已有的屏幕录制权限；没有权限会返回 77，不会触发授权弹窗。测试创建自己的纯色窗口，放在普通窗口后方且不接收鼠标，只截属于这个测试进程的窗口，不保存图像。

```sh
Tests/performance.sh capture load 16             # 16 个测试窗口，每一张都要收到
Tests/performance.sh capture clear-in-flight 16  # 先清空，再交付已经发出的截图
Tests/performance.sh capture soak 6              # 30 次实际截图、清空、再截图
```

正常捕获应满足 `max_inflight <= 2`、`bitmap_bytes <= 4194304`；中途清空后应为 `cached=0, bitmap_bytes=0, updated=0`；连续开合每轮的 `after_hide_bytes` 都应为 0。这些是可重复验证的边界，不是永久无泄漏、每个版本常驻固定字节数或整款应用加速 100 倍的承诺。

若要回归权限助手的释放行为，可运行 `Tests/performance.sh guide`。测试在屏幕外重复两种关闭方式，不打开系统设置或更改权限。
