# 设备操作与验证

## 先读状态

从用户给出的面板、Settings 或当前设备信息确定地址。DHCP 地址会变。若面板显示 `clocteck-cubic.local`，可用该主机名。不要将用户的 IP、SSID、完整状态响应、个人账号或设备备份写入仓库。

以下是 Bash 示例。设置 `CUBIC_ORIGIN` 为已确认的设备地址，带协议且不含 `/main` 和末尾斜杠。局域网请求直连并设置超时。检查 HTTP 状态和 JSON 内的 `ok`、`error`，不要自动跟随重定向。

```bash
set -eo pipefail
base=${CUBIC_ORIGIN:?请先设置设备地址}
cubic_request() {
  curl --noproxy '*' --max-time 15 -fsS "$@"
}
cubic_request "$base/api/system/state" | python3 -c '
import json,sys
d=json.load(sys.stdin)
if not d.get("ok"):
    raise SystemExit(d.get("error", "state failed"))
print(d.get("current_app"), [a["id"] for a in d["apps"]])'
cubic_request "$base/api/system/fs/list?path=/sd/apps"
```

- `current_app` 是当前前台应用，`apps` 是可启动列表，文件系统的 `entries` 是磁盘内容。三者分别检查。记录当前前台和目标版本，确认目录没有与系统应用、用户已有项目或大小写不同的 ID 冲突。
- DevTools 存在时可读 `GET /devtools/api/info` 确认 `chunk_size`、`run_app_main`。旧接口 `GET /devtools/api/list?path=...` 返回 `items`，`GET /devtools/api/read?path=...&offset=0&size=...` 返回文件片段，按实际长度推进偏移量。不要把 `items` 和原生接口的 `entries` 混用。

## 写入和回读

仅在任务包含实机部署时执行写入。下表接口相对 `$base`，查询参数按值做 URL 编码。目标目录为 `/sd/apps/<id>`，源为工程的 `package/`。

| 场景 | 请求与判据 |
| --- | --- |
| 更新 | 先保存本次会覆盖的旧文件到本地临时目录。若运行的是目标应用，重新核对 `current_app.id` 后用 `POST /api/system/exit`，再确认已退出。该接口会退出当前前台，无目标 ID。避免中断无关任务。 |
| 新建 | 只对缺失目录调用 `POST /api/system/fs/mkdir?path=...`，有子目录时先建父目录。 |
| 上传 | 用 `PUT /api/system/fs/upload?path=...` 发送文件原始字节，curl 用 `--data-binary @文件`。先传资源和入口，最后传 `app.info`。逐个核对 `ok` 和 `entry.size`。 |
| 验证 | 通过 `GET /api/system/fs/list?path=...` 核对文件名和大小。对小包或要求精确比对的文件，使用 `GET /api/system/fs/file?path=...` 与本地逐字节比较。 |
| 启动 | 重扫后用 `POST /api/system/launch?id=<id>`。稍候再次读取 `/api/system/state`，核对 `current_app.id` 和声明的版本。运行一段时间后复查。 |

以下示例用于已确认要更新的入口文件，依赖 curl 的 `--url-query` 选项。从应用工程目录执行，`id` 为已确认的目录名。

```bash
target="/sd/apps/${id:?请先设置目标应用 ID}/main.lua"
cubic_request -X PUT --url-query "path=$target" --data-binary @package/main.lua \
  "$base/api/system/fs/upload" | python3 -c '
import json,os,sys
d=json.load(sys.stdin)
if not d.get("ok") or d["entry"]["size"] != os.path.getsize("package/main.lua"):
    raise SystemExit(d.get("error", "upload mismatch"))'
cubic_request -G --data-urlencode "path=$target" "$base/api/system/fs/file" | cmp - package/main.lua
```

超时或上传中断先查实际状态和回读结果。无法确认完整性时暂停启动，按需恢复已备份的目标文件，再次核对。不要盲目重放写入或清空整个目录。

## 目录存在但启动报错

首次安装可能出现 `app not found`，更新后列表也可能仍显示旧版本。先核对目录层级、入口与清单，再刷新启动器索引。

1. 在已验证的 Launcher 上短按下方向键会调用 `app.rescan()`。已有受控 Lua 执行环境时也可直接调用它。检查 `apps` 中是否出现目标 ID 和新版本。
2. 本次验证过的 DevTools 在 `POST /devtools/api/code/run` 内会请求重扫，同时会覆盖并执行 DevRun、切换前台。仅在允许这些副作用且已核对服务实现时用此途径。普通文件上传不依赖该服务。
3. 若使用原样重跑方式，先用 `GET /devtools/api/code/read` 保存原始字节到临时文件。仅当内容确认为可安全重跑的默认示例时，写前再读一次并逐字节比对，用 `Content-Type: text/plain; charset=utf-8` 和 `--data-binary @原始文件` 原样提交。结束后再次比对。遇到自定义脚本、内容变化或无法判定时改用启动器重扫。不要将新应用代码写进 DevRun 来触发刷新。
4. `rescan_requested` 只说明请求已发出。以应用列表和启动后状态为准。一次重扫未生效时先检查清单和固件行为，避免反复启动或重启设备。

## 启动后验证与清理

- 启动接口返回成功后，若前台很快变空或没有新帧，先排查初始化和首帧。可在临时副本中分别用 `pcall` 包住入口与定时回调，记录失败阶段、错误和首次成功提交的帧。入口成功时仍返回原应用对象，回调失败时停止该计时器。每轮使用新的记录名或标记，避免把上一轮遗留的报错当成本轮结果。
- 需要测帧率、排查画布分配失败或验证画面时，按[画布缓存、计时与画面验证](canvas.md)选择方法。程序触发交互能验证业务逻辑，实体按键需要单独验证。
- `current_webui=false` 时，任意子路径可能以 HTTP 302 跳到 `/main`。仅注册统计子路由不能保证可读。可在目标应用目录内使用不与现有文件冲突的临时文件，用 `file.putcontents` 低频写入少量统计，再通过文件接口读回。避免每帧写 SD 卡。
- 测试完退出临时版本，换回正式文件。只对本次创建的临时文件使用 `DELETE /api/system/fs/remove?path=...`。核对目录和正式版本。若实测后调整了代码，重新打包并比对 ZIP 解压内容、`package/` 与设备回读字节。按任务要求启动或恢复原来前台。
